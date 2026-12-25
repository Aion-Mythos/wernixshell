//! Minimal stderr logger (journald captures stderr under systemd).

use log::{Level, LevelFilter, Log, Metadata, Record};

struct Logger;
static LOGGER: Logger = Logger;

impl Log for Logger {
    fn enabled(&self, m: &Metadata) -> bool {
        m.level() <= log::max_level()
            && (m.target().starts_with("wernixd") || m.level() <= Level::Warn)
    }
    fn log(&self, r: &Record) {
        if self.enabled(r.metadata()) {
            let tag = match r.level() {
                Level::Error => "ERROR",
                Level::Warn => "WARN",
                Level::Info => "INFO",
                Level::Debug => "DEBUG",
                Level::Trace => "TRACE",
            };
            eprintln!("{tag} {}", r.args());
        }
    }
    fn flush(&self) {}
}

/// Level comes from `WERNIXD_LOG` (error|warn|info|debug|trace), else `default`.
pub fn init(default: LevelFilter) {
    let level = std::env::var("WERNIXD_LOG")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(default);
    let _ = log::set_logger(&LOGGER);
    log::set_max_level(level);
}
