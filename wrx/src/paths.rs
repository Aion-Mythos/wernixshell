use std::path::{Path, PathBuf};

// Not read yet: `wrx update` keeps its item list and build state here.
#[allow(dead_code)]
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Paths {
    pub config_dir: PathBuf,
    pub state_dir: PathBuf,
    pub cache_dir: PathBuf,
}

#[allow(dead_code)]
impl Paths {
    /// Resolve all paths from an environment lookup and the home directory.
    /// Empty variables are treated as unset.
    pub fn from_env(env: &dyn Fn(&str) -> Option<String>, home: &Path) -> Paths {
        let xdg = |var: &str, default: &str| {
            env(var)
                .filter(|v| !v.is_empty())
                .map(PathBuf::from)
                .unwrap_or_else(|| home.join(default))
                .join("wrx")
        };
        Paths {
            config_dir: xdg("XDG_CONFIG_HOME", ".config"),
            state_dir: xdg("XDG_STATE_HOME", ".local/state"),
            cache_dir: xdg("XDG_CACHE_HOME", ".cache"),
        }
    }

    /// Resolve from the real process environment and `$HOME`.
    pub fn from_system() -> anyhow::Result<Paths> {
        let home = std::env::var_os("HOME")
            .filter(|h| !h.is_empty())
            .map(PathBuf::from)
            .ok_or_else(|| anyhow::anyhow!("HOME is not set"))?;
        Ok(Paths::from_env(&|k| std::env::var(k).ok(), &home))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn xdg_overrides() {
        let p = Paths::from_env(&|k| Some(format!("/{k}")), Path::new("/h"));
        assert_eq!(p.config_dir, PathBuf::from("/XDG_CONFIG_HOME/wrx"));
        assert_eq!(p.state_dir, PathBuf::from("/XDG_STATE_HOME/wrx"));
        assert_eq!(p.cache_dir, PathBuf::from("/XDG_CACHE_HOME/wrx"));
    }

    #[test]
    fn unset_or_empty_defaults_under_home() {
        for v in [None, Some(String::new())] {
            let p = Paths::from_env(&|_| v.clone(), Path::new("/h"));
            assert_eq!(p.config_dir, PathBuf::from("/h/.config/wrx"));
            assert_eq!(p.state_dir, PathBuf::from("/h/.local/state/wrx"));
            assert_eq!(p.cache_dir, PathBuf::from("/h/.cache/wrx"));
        }
    }
}
