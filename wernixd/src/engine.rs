//! The daemon core: owns the index, the watcher, the scanner thread and frecency,
//! and exposes the operations the socket server needs.

use crate::config::Config;
use crate::frecency::{self, Frecency};
use crate::ignore::Rules;
use crate::index::{Index, Meta};
use crate::paths;
use crate::scanner;
use crate::search::{Kind, Query};
use notify::{EventKind, RecommendedWatcher, RecursiveMode, Watcher};
use serde::Serialize;
use std::collections::HashSet;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::mpsc::{channel, Receiver, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex, RwLock};
use std::time::{Duration, Instant};

pub const VERSION: &str = env!("CARGO_PKG_VERSION");
const DEBOUNCE_QUIET: Duration = Duration::from_millis(80);
const DEBOUNCE_MAX: Duration = Duration::from_millis(400);
const EVENT_STORM_LIMIT: usize = 20_000;

enum ScanCmd {
    Full,
    Quit,
}

#[derive(Default)]
struct State {
    scanning: bool,
    pending: Vec<PathBuf>,
    last_scan: i64,
}

#[derive(Serialize, Clone, Debug)]
pub struct Status {
    pub files: usize,
    pub dirs: usize,
    pub indexing: bool,
    pub watching: bool,
    pub last_scan: i64,
    pub index_bytes: usize,
    pub version: &'static str,
    pub unwatched_dirs: usize,
}

#[derive(Serialize, Clone, Debug)]
pub struct SearchResult {
    pub path: String,
    pub name: String,
    pub kind: &'static str,
    pub score: f32,
    pub mtime: i64,
    pub size: u64,
    pub hl: Vec<[u32; 2]>,
}

enum Action {
    Upsert(String, Meta),
    Remove(String),
}

pub struct Engine {
    index: RwLock<Index>,
    cfg: RwLock<Arc<Config>>,
    rules: RwLock<Arc<Rules>>,
    frecency: Mutex<Frecency>,
    state: Mutex<State>,
    watcher: Mutex<Option<RecommendedWatcher>>,
    unwatched: Mutex<HashSet<PathBuf>>,
    watched: AtomicUsize,
    limit_logged: AtomicBool,
    scan_tx: Mutex<Sender<ScanCmd>>,
    events_tx: Mutex<Sender<notify::Result<notify::Event>>>,
    subs: Mutex<Vec<Sender<()>>>,
    index_dirty: AtomicBool,
    pub shutdown: AtomicBool,
    ignore_stamp: Mutex<Option<(std::time::SystemTime, u64)>>,
}

fn file_stamp(p: &Path) -> Option<(std::time::SystemTime, u64)> {
    fs::metadata(p)
        .ok()
        .and_then(|m| Some((m.modified().ok()?, m.len())))
}

pub fn build_rules(cfg: &Config) -> Rules {
    let roots = cfg.resolved_roots(&paths::home());
    let ig = paths::ignore_file();
    Rules::build(
        &roots,
        cfg.use_default_ignores,
        &cfg.ignore,
        Some(&ig),
        cfg.include_hidden,
    )
}

/// Did adding an inotify watch fail because `fs.inotify.max_user_watches` is exhausted?
pub fn is_watch_limit(e: &notify::Error) -> bool {
    matches!(e.kind, notify::ErrorKind::MaxFilesWatch)
        || matches!(&e.kind, notify::ErrorKind::Io(io) if io.raw_os_error() == Some(libc::ENOSPC))
}

fn root_strings(rules: &Rules) -> Vec<String> {
    rules
        .roots()
        .map(|r| r.to_string_lossy().into_owned())
        .collect()
}

impl Engine {
    /// Create the engine and start its background threads.
    pub fn start(cfg: Config) -> Arc<Engine> {
        let rules = Arc::new(build_rules(&cfg));
        let roots = root_strings(&rules);
        if roots.is_empty() {
            log::warn!("no valid roots configured; nothing will be indexed");
        }
        let frecency = match Frecency::load(&paths::frecency_file()) {
            Ok(f) => f,
            Err(e) => {
                log::debug!("no frecency data ({e})");
                Frecency::default()
            }
        };
        let (scan_tx, scan_rx) = channel();
        let (ev_tx, ev_rx) = channel();
        let eng = Arc::new(Engine {
            index: RwLock::new(Index::new(roots)),
            cfg: RwLock::new(Arc::new(cfg)),
            rules: RwLock::new(rules),
            frecency: Mutex::new(frecency),
            state: Mutex::new(State {
                scanning: true,
                ..Default::default()
            }),
            watcher: Mutex::new(None),
            unwatched: Mutex::new(HashSet::new()),
            watched: AtomicUsize::new(0),
            limit_logged: AtomicBool::new(false),
            scan_tx: Mutex::new(scan_tx),
            events_tx: Mutex::new(ev_tx),
            subs: Mutex::new(Vec::new()),
            index_dirty: AtomicBool::new(false),
            shutdown: AtomicBool::new(false),
            ignore_stamp: Mutex::new(file_stamp(&paths::ignore_file())),
        });
        let e = eng.clone();
        std::thread::Builder::new()
            .name("scanner".into())
            .spawn(move || e.scanner_loop(scan_rx))
            .expect("spawn scanner");
        let e = eng.clone();
        std::thread::Builder::new()
            .name("events".into())
            .spawn(move || e.event_loop(ev_rx))
            .expect("spawn events");
        let e = eng.clone();
        std::thread::Builder::new()
            .name("maint".into())
            .spawn(move || e.maintenance_loop())
            .expect("spawn maint");
        eng
    }

    pub fn config(&self) -> Arc<Config> {
        self.cfg.read().unwrap().clone()
    }

    // ---------------------------------------------------------------- API

    pub fn status(&self) -> Status {
        let (files, dirs, bytes) = {
            let i = self.index.read().unwrap();
            (i.files(), i.dirs_count(), i.heap_bytes())
        };
        let st = self.state.lock().unwrap();
        let cfg = self.config();
        Status {
            files,
            dirs,
            indexing: st.scanning,
            watching: cfg.watch
                && self.watcher.lock().unwrap().is_some()
                && self.watched.load(Ordering::Relaxed) > 0,
            last_scan: st.last_scan,
            index_bytes: bytes,
            version: VERSION,
            unwatched_dirs: self.unwatched.lock().unwrap().len(),
        }
    }

    pub fn search(&self, text: &str, limit: Option<usize>, kind: Kind) -> Vec<SearchResult> {
        let max = self.config().max_results;
        let limit = limit.unwrap_or(20).clamp(1, max);
        let now = paths::now();
        let q = Query::parse(text, kind, limit);
        if q.is_empty() {
            // nothing typed: show what the user opens most. (Take the frecency list first and
            // release its lock before touching the index: refresh_boosts locks them in that order.)
            let ranked: Vec<(String, f32)> = {
                let fr = self.frecency.lock().unwrap();
                fr.ranked(now)
                    .into_iter()
                    .take(limit * 4 + 50)
                    .map(|(p, v)| (p.to_string(), v))
                    .collect()
            };
            let idx = self.index.read().unwrap();
            let mut out = Vec::new();
            for (p, v) in ranked {
                if let Some(id) = idx.lookup(&p) {
                    let (mtime, size, dir) = idx.info(id);
                    if (kind == Kind::Dir && !dir) || (kind == Kind::File && dir) {
                        continue;
                    }
                    out.push(result(
                        &idx,
                        id,
                        frecency::bonus(v),
                        mtime,
                        size,
                        dir,
                        Vec::new(),
                    ));
                    if out.len() >= limit {
                        break;
                    }
                }
            }
            return out;
        }
        let idx = self.index.read().unwrap();
        idx.search(&q, now)
            .into_iter()
            .map(|h| {
                let (mtime, size, dir) = idx.info(h.id);
                result(
                    &idx,
                    h.id,
                    h.score,
                    mtime,
                    size,
                    dir,
                    idx.highlight(h.id, &q),
                )
            })
            .collect()
    }

    /// Record that the user opened `path`.
    pub fn opened(&self, path: &str) -> Result<(), String> {
        if !Path::new(path).is_absolute() || path.len() > 4096 {
            return Err("path must be absolute".into());
        }
        let now = paths::now();
        let v = self.frecency.lock().unwrap().bump(path, now);
        let mut idx = self.index.write().unwrap();
        if let Some(id) = idx.lookup(path) {
            idx.set_boost(id, frecency::bonus(v));
        }
        Ok(())
    }

    pub fn reindex(&self) {
        let _ = self.scan_tx.lock().unwrap().send(ScanCmd::Full);
    }

    pub fn subscribe(&self) -> Receiver<()> {
        let (tx, rx) = channel();
        self.subs.lock().unwrap().push(tx);
        rx
    }

    fn notify_status(&self) {
        self.subs.lock().unwrap().retain(|s| s.send(()).is_ok());
    }

    /// Persist everything (called on shutdown too).
    pub fn flush(&self) {
        self.save_index();
        let now = paths::now();
        let mut f = self.frecency.lock().unwrap();
        if f.dirty {
            if let Err(e) = f.save(&paths::frecency_file(), now) {
                log::warn!("could not save frecency: {e}");
            }
        }
    }

    pub fn stop(&self) {
        self.shutdown.store(true, Ordering::SeqCst);
        let _ = self.scan_tx.lock().unwrap().send(ScanCmd::Quit);
        self.flush();
    }

    // ------------------------------------------------------------- config

    /// Re-read config.toml and the ignore file; apply what changed.
    pub fn reload_config(&self) {
        let path = paths::config_file();
        let new = match Config::load(&path) {
            Ok(c) => c,
            Err(e) => {
                log::warn!("config reload failed, keeping old settings: {e}");
                return;
            }
        };
        let stamp = file_stamp(&paths::ignore_file());
        let ignore_changed = {
            let mut s = self.ignore_stamp.lock().unwrap();
            let ch = *s != stamp;
            *s = stamp;
            ch
        };
        let old = self.config();
        if *old == new && !ignore_changed {
            return;
        }
        log::info!("configuration changed; applying");
        let rescan = old.needs_rescan(&new) || ignore_changed;
        let watch_changed = old.watch != new.watch;
        *self.rules.write().unwrap() = Arc::new(build_rules(&new));
        *self.cfg.write().unwrap() = Arc::new(new.clone());
        if watch_changed && !new.watch {
            *self.watcher.lock().unwrap() = None;
            self.watched.store(0, Ordering::Relaxed);
        }
        if rescan {
            self.reindex();
        }
        self.notify_status();
    }

    // ---------------------------------------------------------- scanning

    fn scanner_loop(self: Arc<Self>, rx: Receiver<ScanCmd>) {
        scanner::set_idle_io_priority();
        // 1. warm start from the on-disk cache
        let roots = root_strings(&self.rules.read().unwrap());
        match Index::load(&paths::index_file(), &roots) {
            Ok(idx) => {
                log::info!("loaded index cache: {} entries", idx.live());
                *self.index.write().unwrap() = idx;
                self.state.lock().unwrap().last_scan = self.index.read().unwrap().last_scan;
                self.refresh_boosts();
            }
            Err(e) => log::info!("no usable index cache ({e})"),
        }
        let mut next = Instant::now();
        loop {
            let wait = next.saturating_duration_since(Instant::now());
            match rx.recv_timeout(wait) {
                Ok(ScanCmd::Quit) | Err(RecvTimeoutError::Disconnected) => return,
                Ok(ScanCmd::Full) => {
                    while let Ok(c) = rx.try_recv() {
                        if matches!(c, ScanCmd::Quit) {
                            return;
                        }
                    }
                }
                Err(RecvTimeoutError::Timeout) => {}
            }
            if self.shutdown.load(Ordering::SeqCst) {
                return;
            }
            self.run_scan();
            let cfg = self.config();
            let mut iv = cfg.rescan();
            if !self.unwatched.lock().unwrap().is_empty() {
                iv = iv.min(cfg.unwatched_rescan());
            }
            next = Instant::now() + iv;
        }
    }

    fn run_scan(self: &Arc<Self>) {
        {
            let mut st = self.state.lock().unwrap();
            st.scanning = true;
            st.pending.clear();
        }
        self.notify_status();
        let t0 = Instant::now();
        let rules = self.rules.read().unwrap().clone();
        self.unwatched.lock().unwrap().clear();
        self.ensure_watcher();
        let new = scanner::scan(&rules, &|p| self.add_watch(p), &|| {
            self.shutdown.load(Ordering::Relaxed)
        });
        if self.shutdown.load(Ordering::Relaxed) {
            return;
        }
        log::info!(
            "scan finished: {} entries in {:.2}s ({} unwatched dirs)",
            new.live(),
            t0.elapsed().as_secs_f64(),
            self.unwatched.lock().unwrap().len()
        );
        let last = new.last_scan;
        *self.index.write().unwrap() = new;
        self.refresh_boosts();
        {
            let mut st = self.state.lock().unwrap();
            st.last_scan = last;
            st.scanning = false;
            let pending = std::mem::take(&mut st.pending);
            if !pending.is_empty() {
                let set: HashSet<PathBuf> = pending.into_iter().collect();
                self.apply_paths(set);
            }
        }
        self.index_dirty.store(true, Ordering::Relaxed);
        self.save_index();
        self.notify_status();
    }

    fn save_index(&self) {
        if !self.index_dirty.swap(false, Ordering::Relaxed) {
            return;
        }
        {
            let mut w = self.index.write().unwrap();
            if w.needs_compaction() {
                w.compact();
            }
        }
        let r = self.index.read().unwrap().save(&paths::index_file());
        if let Err(e) = r {
            log::warn!("could not write index cache: {e}");
            self.index_dirty.store(true, Ordering::Relaxed);
        }
    }

    fn refresh_boosts(&self) {
        let now = paths::now();
        let fr = self.frecency.lock().unwrap();
        let mut idx = self.index.write().unwrap();
        idx.clear_boosts();
        for (p, v) in fr.ranked(now) {
            if let Some(id) = idx.lookup(p) {
                idx.set_boost(id, frecency::bonus(v));
            }
        }
    }

    // ----------------------------------------------------------- watching

    fn ensure_watcher(&self) {
        if !self.config().watch {
            return;
        }
        let mut w = self.watcher.lock().unwrap();
        if w.is_some() {
            return;
        }
        let tx = self.events_tx.lock().unwrap().clone();
        match RecommendedWatcher::new(
            move |res| {
                let _ = tx.send(res);
            },
            notify::Config::default(),
        ) {
            Ok(x) => *w = Some(x),
            Err(e) => {
                log::error!("cannot start inotify watcher ({e}); relying on periodic rescans")
            }
        }
    }

    fn add_watch(&self, dir: &Path) {
        let mut guard = self.watcher.lock().unwrap();
        let Some(w) = guard.as_mut() else { return };
        match w.watch(dir, RecursiveMode::NonRecursive) {
            Ok(()) => {
                self.watched.fetch_add(1, Ordering::Relaxed);
            }
            Err(e) => {
                if is_watch_limit(&e) {
                    self.unwatched.lock().unwrap().insert(dir.to_path_buf());
                    if !self.limit_logged.swap(true, Ordering::Relaxed) {
                        log::error!(
                            "inotify watch limit reached; some directories are not watched live. \
                             Raise it with: sudo sysctl fs.inotify.max_user_watches=524288 \
                             (persist in /etc/sysctl.d/). Unwatched directories are rescanned every {:?}.",
                            self.config().unwatched_rescan()
                        );
                    }
                } else {
                    log::debug!("watch {}: {e}", dir.display());
                }
            }
        }
    }

    fn event_loop(self: Arc<Self>, rx: Receiver<notify::Result<notify::Event>>) {
        let mut batch: HashSet<PathBuf> = HashSet::new();
        loop {
            let first = match rx.recv_timeout(Duration::from_secs(1)) {
                Ok(e) => e,
                Err(RecvTimeoutError::Timeout) => {
                    if self.shutdown.load(Ordering::Relaxed) {
                        return;
                    }
                    continue;
                }
                Err(RecvTimeoutError::Disconnected) => return,
            };
            let start = Instant::now();
            Self::collect(first, &mut batch);
            loop {
                let left = DEBOUNCE_MAX.saturating_sub(start.elapsed());
                if left.is_zero() {
                    break;
                }
                match rx.recv_timeout(DEBOUNCE_QUIET.min(left)) {
                    Ok(e) => Self::collect(e, &mut batch),
                    Err(_) => break,
                }
            }
            if batch.len() > EVENT_STORM_LIMIT {
                log::info!(
                    "event storm ({} paths): scheduling a full rescan",
                    batch.len()
                );
                batch.clear();
                self.reindex();
                continue;
            }
            let set = std::mem::take(&mut batch);
            if set.is_empty() {
                continue;
            }
            let mut st = self.state.lock().unwrap();
            if st.scanning {
                st.pending.extend(set);
                if st.pending.len() > 4 * EVENT_STORM_LIMIT {
                    st.pending.clear();
                }
            } else {
                self.apply_paths(set);
            }
        }
    }

    fn collect(ev: notify::Result<notify::Event>, batch: &mut HashSet<PathBuf>) {
        match ev {
            Ok(e) => {
                if matches!(e.kind, EventKind::Access(_)) {
                    return;
                }
                batch.extend(e.paths);
            }
            Err(e) => log::debug!("watch error: {e}"),
        }
    }

    /// Bring the index in line with the filesystem for these paths.
    /// Idempotent: every path is simply re-stat'ed, so event kinds do not matter.
    fn apply_paths(&self, set: HashSet<PathBuf>) {
        let rules = self.rules.read().unwrap().clone();
        let mut paths_sorted: Vec<PathBuf> = set.into_iter().collect();
        paths_sorted.sort();
        let mut actions: Vec<Action> = Vec::new();
        let mut walked: Vec<PathBuf> = Vec::new();
        {
            let idx = self.index.read().unwrap();
            for p in &paths_sorted {
                let Some(ps) = p.to_str() else { continue };
                if rules.root_of(p).is_none() || walked.iter().any(|w| p.starts_with(w)) {
                    continue;
                }
                match fs::symlink_metadata(p) {
                    Ok(md) => {
                        let is_dir = md.is_dir();
                        if rules.is_ignored_deep(p, is_dir) {
                            actions.push(Action::Remove(ps.to_string()));
                            continue;
                        }
                        // make sure ancestors exist (e.g. mkdir -p a/b/c)
                        let mut missing = Vec::new();
                        for a in p.ancestors().skip(1) {
                            if rules.root_of(a).is_none() {
                                break;
                            }
                            match a.to_str() {
                                Some(s) if idx.lookup(s).is_none() => missing.push(a.to_path_buf()),
                                _ => break,
                            }
                        }
                        for a in missing.iter().rev() {
                            if let (Some(s), Ok(m)) = (a.to_str(), fs::symlink_metadata(a)) {
                                actions.push(Action::Upsert(s.to_string(), scanner::meta_of(&m)));
                            }
                        }
                        actions.push(Action::Upsert(ps.to_string(), scanner::meta_of(&md)));
                        let is_new_dir = is_dir && idx.lookup(ps).is_none();
                        let git = p.file_name().is_some_and(|n| n == ".git");
                        if is_new_dir && !git {
                            walked.push(p.clone());
                            scanner::walk(
                                &rules,
                                p,
                                &|d| self.add_watch(d),
                                &|| self.shutdown.load(Ordering::Relaxed),
                                &mut |cp, m| actions.push(Action::Upsert(cp.to_string(), m)),
                            );
                        }
                    }
                    Err(e)
                        if matches!(e.kind(), std::io::ErrorKind::NotFound)
                            || e.raw_os_error() == Some(libc::ENOTDIR) =>
                    {
                        actions.push(Action::Remove(ps.to_string()));
                    }
                    Err(_) => {}
                }
            }
        }
        if actions.is_empty() {
            return;
        }
        let compacted;
        {
            let mut idx = self.index.write().unwrap();
            for a in actions {
                match a {
                    Action::Upsert(p, m) => {
                        idx.upsert(&p, m);
                    }
                    Action::Remove(p) => {
                        idx.remove(&p);
                    }
                }
            }
            compacted = idx.needs_compaction();
            if compacted {
                idx.compact();
            }
        }
        if compacted {
            self.refresh_boosts();
        }
        self.index_dirty.store(true, Ordering::Relaxed);
        self.notify_status();
    }

    // -------------------------------------------------------- maintenance

    fn maintenance_loop(self: Arc<Self>) {
        let mut tick = 0u64;
        let mut cfg_stamp = file_stamp(&paths::config_file());
        loop {
            std::thread::sleep(Duration::from_secs(1));
            if self.shutdown.load(Ordering::Relaxed) {
                return;
            }
            tick += 1;
            // live config reload: poll mtime/size of config.toml and the ignore file
            if tick % 2 == 0 {
                let s = file_stamp(&paths::config_file());
                let ig = file_stamp(&paths::ignore_file());
                let ig_changed = *self.ignore_stamp.lock().unwrap() != ig;
                if s != cfg_stamp || ig_changed {
                    cfg_stamp = s;
                    self.reload_config();
                }
            }
            if tick % 30 == 0 {
                self.flush_if_idle();
            }
            if tick % 600 == 0 {
                self.refresh_boosts();
            }
        }
    }

    fn flush_if_idle(&self) {
        if !self.state.lock().unwrap().scanning {
            self.flush();
        }
    }
}

fn result(
    idx: &Index,
    id: u32,
    score: f32,
    mtime: i64,
    size: u64,
    dir: bool,
    hl: Vec<[u32; 2]>,
) -> SearchResult {
    SearchResult {
        path: idx.path(id).to_string(),
        name: idx.name(id).to_string(),
        kind: if dir { "dir" } else { "file" },
        score: (score * 10.0).round() / 10.0,
        mtime,
        size,
        hl,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn detects_inotify_limit() {
        assert!(is_watch_limit(&notify::Error::new(
            notify::ErrorKind::MaxFilesWatch
        )));
        assert!(is_watch_limit(&notify::Error::io(
            std::io::Error::from_raw_os_error(libc::ENOSPC)
        )));
        assert!(!is_watch_limit(&notify::Error::path_not_found()));
        assert!(!is_watch_limit(&notify::Error::io(
            std::io::Error::from_raw_os_error(libc::EACCES)
        )));
    }
}
