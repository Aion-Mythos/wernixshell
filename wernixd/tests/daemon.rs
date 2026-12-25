//! End-to-end tests: run the real binary on a temp tree and talk to its socket.
//! The daemon refuses to run as root, so these tests are skipped for uid 0
//! (and `refuses_root` runs instead).

use serde_json::{json, Value};
use std::fs;
use std::io::{BufRead, BufReader, Write};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::net::UnixStream;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::time::{Duration, Instant};

fn is_root() -> bool {
    // SAFETY: no preconditions.
    unsafe { libc::geteuid() == 0 }
}

struct Daemon {
    child: Child,
    root: PathBuf,
}

impl Daemon {
    fn sock(&self) -> PathBuf {
        self.root.join("run/wernixd.sock")
    }
}

fn setup(name: &str) -> PathBuf {
    let root = std::env::temp_dir().join(format!("wxd-{name}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&root);
    for d in ["home", "config", "cache", "state", "run"] {
        fs::create_dir_all(root.join(d)).unwrap();
    }
    fs::set_permissions(root.join("run"), fs::Permissions::from_mode(0o700)).unwrap();
    root
}

fn spawn(root: &Path) -> Daemon {
    let child = Command::new(env!("CARGO_BIN_EXE_wernixd"))
        .arg("--foreground")
        .env("HOME", root.join("home"))
        .env("XDG_CONFIG_HOME", root.join("config"))
        .env("XDG_CACHE_HOME", root.join("cache"))
        .env("XDG_STATE_HOME", root.join("state"))
        .env("XDG_RUNTIME_DIR", root.join("run"))
        .env("WERNIXD_LOG", "warn")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .spawn()
        .expect("spawn wernixd");
    let d = Daemon {
        child,
        root: root.to_path_buf(),
    };
    wait_for(Duration::from_secs(10), "socket", || {
        UnixStream::connect(d.sock()).is_ok()
    });
    d
}

impl Drop for Daemon {
    fn drop(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
        let _ = fs::remove_dir_all(&self.root);
    }
}

fn wait_for(limit: Duration, what: &str, mut f: impl FnMut() -> bool) -> Duration {
    let t = Instant::now();
    while t.elapsed() < limit {
        if f() {
            return t.elapsed();
        }
        std::thread::sleep(Duration::from_millis(20));
    }
    panic!("timed out after {limit:?} waiting for {what}");
}

fn req(d: &Daemon, v: Value) -> Value {
    let mut s = UnixStream::connect(d.sock()).unwrap();
    s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
    writeln!(s, "{v}").unwrap();
    let mut line = String::new();
    BufReader::new(s).read_line(&mut line).unwrap();
    serde_json::from_str(&line).unwrap_or_else(|e| panic!("bad response {line:?}: {e}"))
}

fn search(d: &Daemon, q: &str) -> Vec<String> {
    let r = req(
        d,
        json!({"id": 1, "cmd": "search", "query": q, "limit": 50}),
    );
    assert_eq!(r["ok"], true, "{r}");
    r["results"]
        .as_array()
        .unwrap()
        .iter()
        .map(|x| x["path"].as_str().unwrap().to_string())
        .collect()
}

fn ready(d: &Daemon) {
    wait_for(Duration::from_secs(15), "initial scan", || {
        let s = req(d, json!({"id": 1, "cmd": "status"}));
        s["indexing"] == false && s["files"].as_u64().unwrap_or(0) > 0
    });
}

fn touch(p: &Path) {
    fs::create_dir_all(p.parent().unwrap()).unwrap();
    fs::write(p, b"x").unwrap();
}

#[test]
fn refuses_root() {
    if !is_root() {
        eprintln!("skipped: only meaningful as root");
        return;
    }
    let root = setup("root");
    let out = Command::new(env!("CARGO_BIN_EXE_wernixd"))
        .env("XDG_RUNTIME_DIR", root.join("run"))
        .output()
        .unwrap();
    assert!(!out.status.success());
    assert!(String::from_utf8_lossy(&out.stderr).contains("refusing to run as root"));
    let _ = fs::remove_dir_all(root);
}

#[test]
fn protocol_search_and_live_updates() {
    if is_root() {
        eprintln!("skipped: daemon refuses to run as root; run this test as a normal user");
        return;
    }
    let root = setup("main");
    let home = root.join("home");
    touch(&home.join("repos/wernixshell/main.qml"));
    touch(&home.join("repos/other/readme.md"));
    touch(&home.join("Documents/report-final.pdf"));
    touch(&home.join(".hidden/readme.md"));
    touch(&home.join("proj/node_modules/pkg/index.js"));
    touch(&home.join("proj/target/debug/app"));
    touch(&home.join(".cache/junk/cachedfile.bin"));
    touch(&home.join(".git/config"));
    let d = spawn(&root);
    ready(&d);

    // socket security
    let mode = fs::metadata(d.sock()).unwrap().permissions().mode() & 0o777;
    assert_eq!(mode, 0o600);

    // basic search + response shape
    let r = req(
        &d,
        json!({"id": 7, "cmd": "search", "query": "wernixsh", "limit": 5, "kind": "dir"}),
    );
    assert_eq!(r["id"], 7);
    assert_eq!(r["ok"], true);
    assert!(r["took_us"].is_u64());
    let first = &r["results"][0];
    assert_eq!(first["name"], "wernixshell");
    assert_eq!(first["kind"], "dir");
    assert!(first["score"].is_number() && first["mtime"].is_i64() && first["size"].is_u64());
    assert_eq!(first["hl"], json!([[0, 8]]));
    assert_eq!(
        search(&d, "rep sh"),
        vec![home.join("repos/wernixshell").to_str().unwrap()]
    );

    // ignore rules; hidden files are indexed but ranked below visible ones
    assert!(search(&d, "index.js").is_empty());
    assert!(search(&d, "cachedfile").is_empty());
    assert!(search(&d, "app").iter().all(|p| !p.contains("/target/")));
    let r = search(&d, "readme");
    assert_eq!(r.len(), 2, "{r:?}");
    assert!(r[1].contains("/.hidden/"), "hidden must rank last: {r:?}");
    assert!(
        search(&d, ".git").iter().any(|p| p.ends_with("/.git")),
        ".git itself is indexed"
    );
    assert!(
        search(&d, "config").iter().all(|p| !p.contains("/.git/")),
        ".git internals are not"
    );

    // status
    let s = req(&d, json!({"id": 3, "cmd": "status"}));
    assert_eq!(s["ok"], true);
    assert_eq!(s["indexing"], false);
    assert_eq!(s["watching"], true);
    assert!(s["files"].as_u64().unwrap() >= 4 && s["dirs"].as_u64().unwrap() >= 5);
    assert_eq!(s["version"], env!("CARGO_PKG_VERSION"));
    assert!(s["index_bytes"].as_u64().unwrap() > 0 && s["last_scan"].as_i64().unwrap() > 0);

    // errors
    let e = req(&d, json!({"id": 9, "cmd": "nope"}));
    assert_eq!((e["id"].clone(), e["ok"].clone()), (json!(9), json!(false)));
    assert!(e["error"].as_str().unwrap().contains("unknown cmd"));
    let e = req(&d, json!({"cmd": "status"}));
    assert_eq!(e["ok"], false);
    assert!(req(&d, json!({"id": 1, "cmd": "search"}))["error"].is_string());
    assert!(
        req(
            &d,
            json!({"id": 1, "cmd": "search", "query": "a", "kind": "zzz"})
        )["ok"]
            == false
    );
    assert!(req(&d, json!({"id": 1, "cmd": "opened", "path": "relative"}))["ok"] == false);
    {
        let mut s = UnixStream::connect(d.sock()).unwrap();
        writeln!(s, "this is not json").unwrap();
        let mut line = String::new();
        BufReader::new(s).read_line(&mut line).unwrap();
        let v: Value = serde_json::from_str(&line).unwrap();
        assert_eq!(
            (v["ok"].clone(), v["id"].clone()),
            (json!(false), Value::Null)
        );
    }

    // several requests on one connection, in order
    {
        let mut s = UnixStream::connect(d.sock()).unwrap();
        for i in 0..3 {
            writeln!(s, "{}", json!({"id": i, "cmd": "status"})).unwrap();
        }
        let mut rd = BufReader::new(s);
        for i in 0..3 {
            let mut line = String::new();
            rd.read_line(&mut line).unwrap();
            assert_eq!(serde_json::from_str::<Value>(&line).unwrap()["id"], i);
        }
    }

    // ---- live updates (each must show up within ~1 s) ----
    let mut worst = Duration::ZERO;
    let mut track = |t: Duration| worst = worst.max(t);

    touch(&home.join("Documents/brand-new-file.txt"));
    track(wait_for(Duration::from_millis(1500), "create", || {
        !search(&d, "brand-new-file").is_empty()
    }));

    fs::rename(
        home.join("Documents/brand-new-file.txt"),
        home.join("Documents/renamed-thing.txt"),
    )
    .unwrap();
    track(wait_for(Duration::from_millis(1500), "rename", || {
        search(&d, "brand-new-file").is_empty() && !search(&d, "renamed-thing").is_empty()
    }));

    fs::remove_file(home.join("Documents/renamed-thing.txt")).unwrap();
    track(wait_for(Duration::from_millis(1500), "delete", || {
        search(&d, "renamed-thing").is_empty()
    }));

    touch(&home.join("fresh/deep/er/treasure.txt")); // mkdir -p + file in one go
    track(wait_for(Duration::from_millis(1500), "new tree", || {
        !search(&d, "treasure").is_empty()
    }));
    // a later file in the freshly created directory proves the new dir got a watch
    touch(&home.join("fresh/deep/er/second.txt"));
    track(wait_for(
        Duration::from_millis(1500),
        "file in new dir",
        || !search(&d, "second.txt").is_empty(),
    ));

    // renaming a directory moves its whole subtree
    fs::rename(home.join("fresh"), home.join("moved")).unwrap();
    track(wait_for(Duration::from_millis(1500), "dir rename", || {
        search(&d, "treasure")
            == vec![home
                .join("moved/deep/er/treasure.txt")
                .to_str()
                .unwrap()
                .to_string()]
    }));

    fs::remove_dir_all(home.join("moved")).unwrap();
    track(wait_for(Duration::from_millis(1500), "dir delete", || {
        search(&d, "treasure").is_empty() && search(&d, "second.txt").is_empty()
    }));

    // ignored paths never appear
    touch(&home.join("proj/node_modules/pkg/late.js"));
    std::thread::sleep(Duration::from_millis(400));
    assert!(search(&d, "late.js").is_empty());
    eprintln!("slowest live update: {worst:?}");

    // ---- frecency ----
    touch(&home.join("a/notes-todo.txt"));
    touch(&home.join("b/c/notes-todo.txt"));
    wait_for(Duration::from_millis(1500), "notes", || {
        search(&d, "notes-todo").len() == 2
    });
    let before = search(&d, "notes-todo");
    assert!(before[0].contains("/a/"), "shallower first: {before:?}");
    let deep = home.join("b/c/notes-todo.txt");
    for _ in 0..3 {
        assert_eq!(
            req(&d, json!({"id": 2, "cmd": "opened", "path": deep}))["ok"],
            true
        );
    }
    assert_eq!(search(&d, "notes-todo")[0], deep.to_str().unwrap());
    // empty query lists the most frequently opened items
    let r = req(
        &d,
        json!({"id": 4, "cmd": "search", "query": "", "limit": 5}),
    );
    assert_eq!(r["results"][0]["path"], deep.to_str().unwrap());

    // ---- subscription ----
    {
        let mut s = UnixStream::connect(d.sock()).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
        writeln!(
            s,
            "{}",
            json!({"id": 1, "cmd": "subscribe", "topic": "status"})
        )
        .unwrap();
        let mut rd = BufReader::new(s);
        let mut line = String::new();
        rd.read_line(&mut line).unwrap();
        assert_eq!(serde_json::from_str::<Value>(&line).unwrap()["ok"], true);
        // an immediate snapshot follows the ack
        line.clear();
        rd.read_line(&mut line).unwrap();
        let snap: Value = serde_json::from_str(&line).unwrap();
        assert_eq!(snap["event"], "status");
        let files = snap["files"].as_u64().unwrap();
        // and a new one when something changes
        touch(&home.join("sub-trigger.txt"));
        loop {
            line.clear();
            rd.read_line(&mut line).unwrap();
            let ev: Value = serde_json::from_str(&line).unwrap();
            assert_eq!(ev["event"], "status");
            if ev["files"].as_u64().unwrap() > files {
                break;
            }
        }
    }

    // ---- reindex ----
    assert_eq!(req(&d, json!({"id": 5, "cmd": "reindex"}))["ok"], true);
    ready(&d);
    assert!(!search(&d, "sub-trigger").is_empty());
    assert_eq!(search(&d, "notes-todo").len(), 2);
}

#[test]
fn restart_uses_cache_and_config_reloads() {
    if is_root() {
        eprintln!("skipped: run as a normal user");
        return;
    }
    let root = setup("cfg");
    let home = root.join("home");
    for i in 0..50 {
        touch(&home.join(format!("data/file{i}.txt")));
    }
    touch(&home.join("data/debug.log"));
    let mut d = spawn(&root);
    ready(&d);
    assert!(!search(&d, "debug.log").is_empty());

    // live config reload: a new ignore pattern removes existing matches
    fs::write(root.join("config/wernixd/config.toml"), "").unwrap_or_else(|_| {
        fs::create_dir_all(root.join("config/wernixd")).unwrap();
        fs::write(root.join("config/wernixd/config.toml"), "").unwrap();
    });
    fs::write(
        root.join("config/wernixd/config.toml"),
        "ignore = [\"*.log\"]\n",
    )
    .unwrap();
    wait_for(Duration::from_secs(8), "config reload", || {
        search(&d, "debug.log").is_empty()
    });
    assert!(!search(&d, "file7").is_empty());
    // the extra gitignore-style file works too
    fs::write(root.join("config/wernixd/ignore"), "file1*\n").unwrap();
    wait_for(Duration::from_secs(8), "ignore file", || {
        search(&d, "file12").is_empty()
    });

    let opened = home.join("data/file7.txt");
    assert_eq!(
        req(&d, json!({"id": 2, "cmd": "opened", "path": opened}))["ok"],
        true
    );

    // graceful stop writes the cache; the next start serves from it immediately
    // SAFETY: plain kill(2) on our own child.
    unsafe { libc::kill(d.child.id() as i32, libc::SIGTERM) };
    let _ = d.child.wait();
    assert!(root.join("cache/wernixd/index.bin").exists());
    assert!(!d.sock().exists(), "socket removed on clean shutdown");
    let mode = fs::metadata(root.join("cache/wernixd/index.bin"))
        .unwrap()
        .permissions()
        .mode()
        & 0o777;
    assert_eq!(mode, 0o600);
    let d2 = spawn(&root);
    wait_for(Duration::from_secs(5), "warm start", || {
        req(&d2, json!({"id": 1, "cmd": "status"}))["files"]
            .as_u64()
            .unwrap_or(0)
            > 0
    });
    ready(&d2);
    assert!(!search(&d2, "file7").is_empty());
    // frecency survived the restart
    let r = req(
        &d2,
        json!({"id": 4, "cmd": "search", "query": "", "limit": 3}),
    );
    assert_eq!(r["results"][0]["path"], opened.to_str().unwrap());
    assert!(root.join("state/wernixd/frecency.db").exists());
    // our own state is never indexed
    assert!(search(&d2, "frecency").is_empty());
    std::mem::forget(d); // already reaped; avoid double kill of a reused pid
}

#[test]
fn second_instance_is_refused() {
    if is_root() {
        return;
    }
    let root = setup("dup");
    touch(&root.join("home/x.txt"));
    let d = spawn(&root);
    let out = Command::new(env!("CARGO_BIN_EXE_wernixd"))
        .env("HOME", root.join("home"))
        .env("XDG_CONFIG_HOME", root.join("config"))
        .env("XDG_CACHE_HOME", root.join("cache"))
        .env("XDG_STATE_HOME", root.join("state"))
        .env("XDG_RUNTIME_DIR", root.join("run"))
        .output()
        .unwrap();
    assert!(!out.status.success());
    assert!(String::from_utf8_lossy(&out.stderr).contains("already listening"));
    drop(d);
}

/// With live watching off (the same code path as "inotify limit reached"), changes are
/// picked up by rescans only.
#[test]
fn rescan_fallback_without_watches() {
    if is_root() {
        return;
    }
    let root = setup("nowatch");
    let home = root.join("home");
    touch(&home.join("a/one.txt"));
    fs::create_dir_all(root.join("config/wernixd")).unwrap();
    fs::write(root.join("config/wernixd/config.toml"), "watch = false\n").unwrap();
    let d = spawn(&root);
    ready(&d);
    let s = req(&d, json!({"id": 1, "cmd": "status"}));
    assert_eq!(s["watching"], false);
    touch(&home.join("a/two.txt"));
    std::thread::sleep(Duration::from_millis(500));
    assert!(
        search(&d, "two.txt").is_empty(),
        "no live updates without watches"
    );
    assert_eq!(req(&d, json!({"id": 2, "cmd": "reindex"}))["ok"], true);
    wait_for(Duration::from_secs(5), "rescan", || {
        !search(&d, "two.txt").is_empty()
    });
}
