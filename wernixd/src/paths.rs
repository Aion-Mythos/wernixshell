//! Resolution of the XDG directories and the socket path.
//!
//! Everything is derived from environment variables at call time so tests can
//! redirect the daemon into a temporary directory.

use std::env;
use std::path::PathBuf;

fn env_path(name: &str) -> Option<PathBuf> {
    env::var_os(name)
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
}

pub fn home() -> PathBuf {
    env_path("HOME").unwrap_or_else(|| PathBuf::from("/"))
}

pub fn config_dir() -> PathBuf {
    env_path("XDG_CONFIG_HOME")
        .unwrap_or_else(|| home().join(".config"))
        .join("wernixd")
}

pub fn cache_dir() -> PathBuf {
    env_path("XDG_CACHE_HOME")
        .unwrap_or_else(|| home().join(".cache"))
        .join("wernixd")
}

pub fn state_dir() -> PathBuf {
    env_path("XDG_STATE_HOME")
        .unwrap_or_else(|| home().join(".local/state"))
        .join("wernixd")
}

pub fn config_file() -> PathBuf {
    config_dir().join("config.toml")
}

pub fn ignore_file() -> PathBuf {
    config_dir().join("ignore")
}

pub fn index_file() -> PathBuf {
    cache_dir().join("index.bin")
}

pub fn frecency_file() -> PathBuf {
    state_dir().join("frecency.db")
}

/// `$XDG_RUNTIME_DIR/wernixd.sock`, falling back to `/run/user/<uid>`.
pub fn socket_path() -> PathBuf {
    let dir = env_path("XDG_RUNTIME_DIR").unwrap_or_else(|| {
        // SAFETY: getuid has no preconditions.
        let uid = unsafe { libc::getuid() };
        PathBuf::from(format!("/run/user/{uid}"))
    });
    dir.join("wernixd.sock")
}

/// Current unix time in seconds.
pub fn now() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

/// Write a file atomically (temp file in the same directory + rename), mode 0600.
pub fn atomic_write<F>(path: &std::path::Path, f: F) -> std::io::Result<()>
where
    F: FnOnce(&mut std::io::BufWriter<std::fs::File>) -> std::io::Result<()>,
{
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let dir = path.parent().unwrap_or(std::path::Path::new("."));
    std::fs::create_dir_all(dir)?;
    let tmp = dir.join(format!(
        ".{}.tmp{}",
        path.file_name().and_then(|n| n.to_str()).unwrap_or("f"),
        std::process::id()
    ));
    let file = std::fs::OpenOptions::new()
        .write(true)
        .create(true)
        .truncate(true)
        .mode(0o600)
        .open(&tmp)?;
    let mut w = std::io::BufWriter::with_capacity(1 << 20, file);
    let res = f(&mut w).and_then(|_| w.flush());
    match res {
        Ok(()) => {
            w.get_ref().sync_all().ok();
            drop(w);
            std::fs::rename(&tmp, path)
        }
        Err(e) => {
            drop(w);
            let _ = std::fs::remove_file(&tmp);
            Err(e)
        }
    }
}
