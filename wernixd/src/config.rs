//! `~/.config/wernixd/config.toml`.

use serde::Deserialize;
use std::path::{Path, PathBuf};
use std::time::Duration;

/// A duration written either as integer seconds or as text like `"6h"`, `"30m"`, `"90s"`, `"1d"`.
#[derive(Deserialize, Clone, Debug, PartialEq)]
#[serde(untagged)]
pub enum Dur {
    Secs(u64),
    Text(String),
}

impl Dur {
    pub fn parse_text(s: &str) -> Option<Duration> {
        let s = s.trim();
        let (num, unit) = match s.find(|c: char| !c.is_ascii_digit()) {
            Some(i) => s.split_at(i),
            None => (s, "s"),
        };
        let n: u64 = num.parse().ok()?;
        let mult = match unit.trim() {
            "s" | "sec" | "secs" => 1,
            "m" | "min" | "mins" => 60,
            "h" | "hr" | "hrs" => 3600,
            "d" | "day" | "days" => 86400,
            _ => return None,
        };
        Some(Duration::from_secs(n * mult))
    }

    pub fn get(&self, fallback: Duration) -> Duration {
        match self {
            Dur::Secs(s) => Duration::from_secs(*s),
            Dur::Text(t) => Dur::parse_text(t).unwrap_or(fallback),
        }
    }
}

#[derive(Deserialize, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Config {
    /// Directories to index. `~` expands to $HOME. Default: `["~"]`.
    pub roots: Vec<String>,
    /// Extra gitignore-style patterns (relative to each root).
    pub ignore: Vec<String>,
    /// Apply the built-in ignore list (node_modules, target, .cache, ...).
    pub use_default_ignores: bool,
    /// Index dotfiles (ranked lower). If false they are skipped entirely.
    pub include_hidden: bool,
    /// Interval of the full reconcile scan.
    pub rescan_interval: Dur,
    /// Interval of the rescan used while some directories could not be watched.
    pub unwatched_rescan_interval: Dur,
    /// Upper bound for `limit` in search requests.
    pub max_results: usize,
    /// Use inotify to follow changes live.
    pub watch: bool,
}

impl Default for Config {
    fn default() -> Self {
        Config {
            roots: vec!["~".into()],
            ignore: vec![],
            use_default_ignores: true,
            include_hidden: true,
            rescan_interval: Dur::Text("6h".into()),
            unwatched_rescan_interval: Dur::Text("15m".into()),
            max_results: 50,
            watch: true,
        }
    }
}

impl Config {
    pub fn rescan(&self) -> Duration {
        self.rescan_interval.get(Duration::from_secs(6 * 3600))
    }
    pub fn unwatched_rescan(&self) -> Duration {
        self.unwatched_rescan_interval
            .get(Duration::from_secs(15 * 60))
    }

    /// Parse TOML text; clamps silly values.
    pub fn parse(text: &str) -> Result<Config, String> {
        let mut c: Config = toml::from_str(text).map_err(|e| e.to_string())?;
        c.max_results = c.max_results.clamp(1, 1000);
        if c.rescan() < Duration::from_secs(60) {
            c.rescan_interval = Dur::Secs(60);
        }
        if c.unwatched_rescan() < Duration::from_secs(60) {
            c.unwatched_rescan_interval = Dur::Secs(60);
        }
        Ok(c)
    }

    /// Load from disk. Missing file -> defaults. Parse error -> `Err` (caller keeps old config).
    pub fn load(path: &Path) -> Result<Config, String> {
        match std::fs::read_to_string(path) {
            Ok(t) => Config::parse(&t),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(Config::default()),
            Err(e) => Err(e.to_string()),
        }
    }

    /// Expand and normalise the roots: existing dirs only, no duplicates, no nested roots.
    pub fn resolved_roots(&self, home: &Path) -> Vec<PathBuf> {
        let mut out: Vec<PathBuf> = Vec::new();
        for r in &self.roots {
            let p = if r == "~" {
                home.to_path_buf()
            } else if let Some(rest) = r.strip_prefix("~/") {
                home.join(rest)
            } else {
                PathBuf::from(r)
            };
            if !p.is_absolute() {
                log::warn!("ignoring non-absolute root {r:?}");
                continue;
            }
            let p = std::fs::canonicalize(&p).unwrap_or(p);
            if !p.is_dir() {
                log::warn!("root {} is not a directory, skipping", p.display());
                continue;
            }
            out.push(p);
        }
        out.sort();
        out.dedup();
        let snapshot = out.clone();
        out.retain(|p| !snapshot.iter().any(|q| q != p && p.starts_with(q)));
        out
    }

    /// Does a config change require a re-walk of the filesystem?
    pub fn needs_rescan(&self, other: &Config) -> bool {
        self.roots != other.roots
            || self.ignore != other.ignore
            || self.use_default_ignores != other.use_default_ignores
            || self.include_hidden != other.include_hidden
            || self.watch != other.watch
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_and_parse() {
        let c = Config::parse("").unwrap();
        assert_eq!(c, Config::default());
        assert_eq!(c.rescan(), Duration::from_secs(6 * 3600));
        let c = Config::parse(
            "rescan_interval = \"30m\"\nmax_results = 5000\ninclude_hidden = false\nignore=[\"*.o\"]",
        )
        .unwrap();
        assert_eq!(c.rescan(), Duration::from_secs(1800));
        assert_eq!(c.max_results, 1000);
        assert!(!c.include_hidden);
        let c = Config::parse("rescan_interval = 7200").unwrap();
        assert_eq!(c.rescan(), Duration::from_secs(7200));
    }

    #[test]
    fn bad_toml_is_error() {
        assert!(Config::parse("roots = 5").is_err());
    }

    #[test]
    fn duration_text() {
        assert_eq!(Dur::parse_text("2h"), Some(Duration::from_secs(7200)));
        assert_eq!(Dur::parse_text("1d"), Some(Duration::from_secs(86400)));
        assert_eq!(Dur::parse_text("abc"), None);
    }
}
