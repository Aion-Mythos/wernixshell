//! Filesystem walker that builds a fresh [`Index`].

use crate::ignore::{Rules, NO_DESCEND};
use crate::index::{Index, Meta};
use std::fs;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

/// Lower this thread's IO priority to the idle class (best effort).
pub fn set_idle_io_priority() {
    // ioprio_set(IOPRIO_WHO_PROCESS, 0 = calling thread, IOPRIO_CLASS_IDLE << 13)
    // SAFETY: plain syscall with integer arguments.
    unsafe {
        libc::syscall(libc::SYS_ioprio_set, 1, 0, 3 << 13);
    }
}

pub fn meta_of(md: &fs::Metadata) -> Meta {
    Meta {
        dir: md.is_dir(),
        mtime: md.mtime(),
        size: if md.is_dir() { 0 } else { md.len() },
    }
}

/// Walk all roots. `on_dir` is called for each directory *before* it is listed
/// (so a watch can be installed without a gap). `cancelled` aborts the walk.
pub fn scan(rules: &Rules, on_dir: &dyn Fn(&Path), cancelled: &dyn Fn() -> bool) -> Index {
    let roots: Vec<PathBuf> = rules.roots().map(|p| p.to_path_buf()).collect();
    let mut idx = Index::with_capacity(
        roots
            .iter()
            .map(|r| r.to_string_lossy().into_owned())
            .collect(),
        100_000,
    );
    for root in &roots {
        walk(rules, root, on_dir, cancelled, &mut |p, m| {
            idx.upsert(p, m);
        });
    }
    idx.last_scan = crate::paths::now();
    let n = idx.slots();
    idx.finalize_order(n);
    idx
}

/// Walk one subtree (the directory itself is *not* reported), calling `emit(path, meta)`.
/// Entries are emitted in depth-first preorder, i.e. every directory is immediately
/// followed by its whole subtree; the index relies on this for fast path matching.
pub fn walk(
    rules: &Rules,
    start: &Path,
    on_dir: &dyn Fn(&Path),
    cancelled: &dyn Fn() -> bool,
    emit: &mut dyn FnMut(&str, Meta),
) {
    const MAX_DEPTH: usize = 128;
    let mut stack: Vec<fs::ReadDir> = Vec::new();
    on_dir(start);
    match fs::read_dir(start) {
        Ok(rd) => stack.push(rd),
        Err(e) => {
            log::debug!("read_dir {}: {e}", start.display());
            return;
        }
    }
    let mut n = 0u32;
    while let Some(top) = stack.last_mut() {
        n = n.wrapping_add(1);
        if n % 1024 == 0 && cancelled() {
            return;
        }
        let Some(ent) = top.next() else {
            stack.pop();
            continue;
        };
        let Ok(ent) = ent else { continue };
        let path = ent.path();
        let Some(ps) = path.to_str() else { continue }; // non-UTF-8: skipped (see docs)
        let Ok(md) = ent.metadata() else { continue };
        let is_dir = md.is_dir();
        if rules.is_ignored(&path, is_dir) {
            continue;
        }
        emit(ps, meta_of(&md));
        if is_dir && stack.len() < MAX_DEPTH {
            let name = ent.file_name();
            if NO_DESCEND.iter().any(|n| name == **n) {
                continue;
            }
            on_dir(&path);
            match fs::read_dir(&path) {
                Ok(rd) => stack.push(rd),
                Err(e) => log::debug!("read_dir {}: {e}", path.display()),
            }
        }
    }
}
