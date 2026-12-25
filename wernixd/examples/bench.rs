//! Benchmark: `cargo run --release --example bench -- [N_PATHS] [--naive] [--fs]`
//!
//! Builds a synthetic index of ~N paths (default 1,000,000) directly in memory and
//! reports build time, RSS, save/load time and p50/p99 query latency.
//! `--fs` additionally creates a real tree on /dev/shm and times the scanner.

use std::time::Instant;
use wernixd::index::{Index, Meta};
use wernixd::search::{Kind, Query};

struct Rng(u64);
impl Rng {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }
    fn below(&mut self, n: usize) -> usize {
        (self.next() % n as u64) as usize
    }
}

fn rss_mb() -> f64 {
    std::fs::read_to_string("/proc/self/status")
        .ok()
        .and_then(|s| {
            s.lines()
                .find(|l| l.starts_with("VmRSS:"))
                .and_then(|l| l.split_whitespace().nth(1)?.parse::<f64>().ok())
        })
        .unwrap_or(0.0)
        / 1024.0
}

fn vocab(r: &mut Rng) -> Vec<String> {
    const SYL: &[&str] = &[
        "ka", "to", "mi", "re", "so", "lu", "an", "ex", "or", "in", "pa", "ve", "ri", "do", "ma",
        "ne", "ti", "sho", "pro", "con", "dat", "log", "img", "doc", "app", "sys", "net", "bin",
        "lib", "cfg", "tmp", "bk",
    ];
    let mut v: Vec<String> = [
        "main",
        "readme",
        "report",
        "invoice",
        "notes",
        "config",
        "wernixshell",
        "repos",
        "src",
        "lib",
        "build",
        "photos",
        "music",
        "projects",
        "backup",
        "school",
        "draft",
        "final",
        "resume",
        "todo",
        "index",
        "test",
        "docs",
        "assets",
        "images",
    ]
    .iter()
    .map(|s| s.to_string())
    .collect();
    for _ in 0..4000 {
        let n = 2 + r.below(3);
        v.push((0..n).map(|_| SYL[r.below(SYL.len())]).collect());
    }
    v
}

const EXTS: &[&str] = &[
    "txt", "md", "rs", "py", "jpg", "png", "pdf", "qml", "toml", "json", "mp3", "c", "h", "html",
    "css",
];

fn build(n: usize) -> Index {
    let mut r = Rng(0x9E3779B97F4A7C15);
    let words = vocab(&mut r);
    // random directory tree (parent index, name)
    let ndirs = n / 12;
    let mut dir_path: Vec<String> = vec!["/home/user".into()];
    let mut depth: Vec<usize> = vec![0];
    let mut children: Vec<Vec<usize>> = vec![vec![]];
    while dir_path.len() < ndirs {
        let p = r.below(dir_path.len());
        if depth[p] >= 7 {
            continue;
        }
        let mut name = words[r.below(words.len())].clone();
        if r.below(10) == 0 {
            name.insert(0, '.');
        }
        let path = format!("{}/{name}{}", dir_path[p], r.below(50));
        children[p].push(dir_path.len());
        dir_path.push(path);
        depth.push(depth[p] + 1);
        children.push(vec![]);
    }
    // files per directory
    let nfiles = n - ndirs;
    let mut files: Vec<Vec<(String, i64)>> = vec![vec![]; dir_path.len()];
    for _ in 0..nfiles {
        let d = r.below(dir_path.len());
        let a = &words[r.below(words.len())];
        let name = match r.below(4) {
            0 => format!("{a}.{}", EXTS[r.below(EXTS.len())]),
            1 => format!(
                "{a}_{}.{}",
                words[r.below(words.len())],
                EXTS[r.below(EXTS.len())]
            ),
            2 => format!("{a}-{}.{}", r.below(3000), EXTS[r.below(EXTS.len())]),
            _ => format!("IMG_{:05}.jpg", r.below(99999)),
        };
        files[d].push((name, r.below(86400 * 600) as i64));
    }
    // insert in depth-first preorder, like the scanner does
    let mtime = 1_733_380_000 - 86400 * 20;
    let mut idx = Index::with_capacity(vec!["/home/user".into()], n);
    let mut stack = vec![0usize];
    while let Some(d) = stack.pop() {
        if d != 0 {
            idx.upsert(
                &dir_path[d],
                Meta {
                    dir: true,
                    mtime,
                    size: 0,
                },
            );
        }
        for (name, age) in &files[d] {
            idx.upsert(
                &format!("{}/{name}", dir_path[d]),
                Meta {
                    dir: false,
                    mtime: mtime - age,
                    size: 1234,
                },
            );
        }
        for &c in children[d].iter().rev() {
            stack.push(c);
        }
    }
    let slots = idx.slots();
    idx.finalize_order(slots);
    for _ in 0..2000 {
        let id = r.below(idx.slots()) as u32;
        idx.set_boost(id, 20.0);
    }
    idx
}

fn pct(v: &mut [u128], p: f64) -> f64 {
    v.sort_unstable();
    v[((v.len() as f64 - 1.0) * p) as usize] as f64 / 1000.0
}

fn run(idx: &Index, label: &str, iters: usize, queries: &[&str], baseline: bool) {
    println!("\n{label}");
    println!(
        "{:<16} {:>8} {:>9} {:>9} {:>9} {:>9}",
        "query", "results", "min ms", "p50 ms", "p99 ms", "max ms"
    );
    let now = 1_733_380_000;
    let mut worst = 0f64;
    for qs in queries {
        let q = Query::parse(qs, Kind::Any, 20);
        let mut n = 0;
        let mut lat = Vec::with_capacity(iters);
        for _ in 0..iters {
            let t = Instant::now();
            let r = if baseline {
                let n = idx.search_baseline(&q);
                vec![
                    wernixd::search::Hit {
                        id: 0,
                        score: n as f32
                    };
                    n.min(20)
                ]
            } else {
                idx.search(&q, now)
            };
            // include highlight work for the returned page, like the server does
            for h in &r {
                std::hint::black_box(idx.highlight(h.id, &q));
            }
            lat.push(t.elapsed().as_nanos());
            n = r.len();
        }
        let max = *lat.iter().max().unwrap() as f64 / 1000.0;
        let min = *lat.iter().min().unwrap() as f64 / 1000.0;
        let p99 = pct(&mut lat, 0.99);
        worst = worst.max(p99);
        println!(
            "{:<16} {:>8} {:>9.2} {:>9.2} {:>9.2} {:>9.2}",
            qs,
            n,
            min / 1000.0,
            pct(&mut lat, 0.5) / 1000.0,
            p99 / 1000.0,
            max / 1000.0
        );
    }
    println!("worst p99: {:.2} ms", worst / 1000.0);
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let n: usize = args
        .iter()
        .find_map(|a| a.parse().ok())
        .unwrap_or(1_000_000);
    let rss0 = rss_mb();
    let t = Instant::now();
    let idx = build(n);
    let build_s = t.elapsed().as_secs_f64();
    println!(
        "entries: {} ({} files, {} dirs) | build {:.2}s | RSS +{:.0} MiB | heap_bytes {:.0} MiB",
        idx.live(),
        idx.files(),
        idx.dirs_count(),
        build_s,
        rss_mb() - rss0,
        idx.heap_bytes() as f64 / 1048576.0
    );
    let f = std::env::temp_dir().join("wernixd-bench-index.bin");
    let t = Instant::now();
    idx.save(&f).unwrap();
    let save = t.elapsed().as_secs_f64();
    let size = std::fs::metadata(&f).unwrap().len() as f64 / 1048576.0;
    let rss_before_load = rss_mb();
    let t = Instant::now();
    let loaded = Index::load(&f, idx.roots()).unwrap();
    println!(
        "index.bin {:.0} MiB | save {:.2}s | load {:.2}s ({} entries)",
        size,
        save,
        t.elapsed().as_secs_f64(),
        loaded.live()
    );
    println!(
        "resident cost of a freshly loaded index (what the daemon holds): +{:.0} MiB",
        rss_mb() - rss_before_load
    );
    std::fs::remove_file(&f).ok();
    drop(loaded);

    let queries = [
        "main",
        "rep sh",
        "readme",
        "invoice 2024",
        "cfg",
        "wernixshell",
        "a",
        "tx",
        "pdf",
        "src/lib",
        "report final",
        "IMG_0042",
        "zzqx",
    ];
    run(
        &idx,
        "bitmap-signature search + nucleo rescoring (default)",
        300,
        &queries,
        false,
    );
    if args.iter().any(|a| a == "--naive") {
        run(
            &idx,
            "BASELINE: nucleo on every entry's basename, no signatures",
            5,
            &queries,
            true,
        );
    }
    if args.iter().any(|a| a == "--fs") {
        fs_bench(n.min(300_000));
    }
}

fn fs_bench(n: usize) {
    use std::path::PathBuf;
    let root = PathBuf::from("/dev/shm/wernixd-bench");
    let _ = std::fs::remove_dir_all(&root);
    let t = Instant::now();
    let mut created = 0;
    'o: for a in 0..100 {
        for b in 0..30 {
            let d = root.join(format!("d{a}/sub{b}"));
            std::fs::create_dir_all(&d).unwrap();
            for f in 0..(n / 3000).max(1) {
                std::fs::write(d.join(format!("file{f}.txt")), b"").unwrap();
                created += 1;
            }
            if created >= n {
                break 'o;
            }
        }
    }
    println!(
        "\ncreated {created} files on tmpfs in {:.1}s",
        t.elapsed().as_secs_f64()
    );
    let rules = wernixd::ignore::Rules::build(std::slice::from_ref(&root), true, &[], None, true);
    let t = Instant::now();
    let idx = wernixd::scanner::scan(&rules, &|_| {}, &|| false);
    println!(
        "scanner: {} entries in {:.2}s",
        idx.live(),
        t.elapsed().as_secs_f64()
    );
    let _ = std::fs::remove_dir_all(&root);
}
