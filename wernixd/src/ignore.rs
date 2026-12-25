//! Ignore rules: built-in defaults + config globs + `~/.config/wernixd/ignore`,
//! all with gitignore syntax, evaluated relative to each root.

use ignore::gitignore::{Gitignore, GitignoreBuilder};
use std::path::{Path, PathBuf};

/// Built-in ignore patterns (gitignore syntax, relative to the root).
pub const DEFAULT_IGNORES: &[&str] = &[
    ".cache/",
    ".local/share/Trash/",
    "node_modules/",
    "target/",
    "__pycache__/",
    ".venv/",
    ".npm/",
    ".cargo/registry/",
    ".rustup/",
    ".local/share/Steam/",
    ".var/app/*/cache/",
];

/// Directories that are indexed as an entry but never descended into.
pub const NO_DESCEND: &[&str] = &[".git"];

pub struct Rules {
    roots: Vec<(PathBuf, Gitignore)>,
    excluded: Vec<PathBuf>,
    include_hidden: bool,
}

impl Rules {
    pub fn build(
        roots: &[PathBuf],
        use_defaults: bool,
        extra: &[String],
        ignore_file: Option<&Path>,
        include_hidden: bool,
    ) -> Rules {
        let mut out = Vec::new();
        for root in roots {
            let mut b = GitignoreBuilder::new(root);
            if use_defaults {
                for p in DEFAULT_IGNORES {
                    let _ = b.add_line(None, p);
                }
            }
            for p in extra {
                if let Err(e) = b.add_line(None, p) {
                    log::warn!("bad ignore pattern {p:?}: {e}");
                }
            }
            if let Some(f) = ignore_file {
                if f.exists() {
                    if let Some(e) = b.add(f) {
                        log::warn!("ignore file {}: {e}", f.display());
                    }
                }
            }
            match b.build() {
                Ok(g) => out.push((root.clone(), g)),
                Err(e) => {
                    log::warn!("could not build ignore rules for {}: {e}", root.display());
                    out.push((root.clone(), Gitignore::empty()));
                }
            }
        }
        Rules {
            roots: out,
            excluded: Vec::new(),
            include_hidden,
        }
    }

    /// Unconditionally ignore everything at or below `path`.
    pub fn exclude(mut self, path: PathBuf) -> Rules {
        self.excluded.push(path);
        self
    }

    pub fn roots(&self) -> impl Iterator<Item = &Path> {
        self.roots.iter().map(|(r, _)| r.as_path())
    }

    /// The root that contains `path` (and `path != root`).
    pub fn root_of(&self, path: &Path) -> Option<&Path> {
        self.roots
            .iter()
            .map(|(r, _)| r.as_path())
            .find(|r| path.starts_with(r) && path != *r)
    }

    /// Check a single entry. The walker prunes ignored directories so it can use this.
    pub fn is_ignored(&self, path: &Path, is_dir: bool) -> bool {
        self.check(path, is_dir, false)
    }

    /// Like `is_ignored` but also considers every ancestor (for watcher events).
    pub fn is_ignored_deep(&self, path: &Path, is_dir: bool) -> bool {
        self.check(path, is_dir, true)
    }

    fn check(&self, path: &Path, is_dir: bool, parents: bool) -> bool {
        if self.excluded.iter().any(|e| path.starts_with(e)) {
            return true;
        }
        let Some((root, gi)) = self
            .roots
            .iter()
            .find(|(r, _)| path.starts_with(r) && path != r)
        else {
            return true;
        };
        if !self.include_hidden {
            if let Ok(rel) = path.strip_prefix(root) {
                if rel
                    .components()
                    .any(|c| c.as_os_str().as_encoded_bytes().first() == Some(&b'.'))
                {
                    return true;
                }
            }
        }
        if parents {
            gi.matched_path_or_any_parents(path, is_dir).is_ignore()
        } else {
            gi.matched(path, is_dir).is_ignore()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rules(extra: &[&str], hidden: bool) -> Rules {
        let extra: Vec<String> = extra.iter().map(|s| s.to_string()).collect();
        Rules::build(&[PathBuf::from("/home/u")], true, &extra, None, hidden)
    }

    #[test]
    fn defaults() {
        let r = rules(&[], true);
        for (p, d) in [
            ("/home/u/.cache", true),
            ("/home/u/code/app/node_modules", true),
            ("/home/u/code/app/target", true),
            ("/home/u/.local/share/Trash", true),
            ("/home/u/.cargo/registry", true),
            ("/home/u/.var/app/org.x.Y/cache", true),
            ("/home/u/.local/share/Steam", true),
            ("/home/u/code/__pycache__", true),
        ] {
            assert!(r.is_ignored(Path::new(p), d), "{p}");
        }
        for (p, d) in [
            ("/home/u/code", true),
            ("/home/u/.config", true),
            ("/home/u/.cargo/bin", true),
            ("/home/u/.var/app/org.x.Y/config", true),
            ("/home/u/notes/target.txt", false),
            ("/home/u/.git", true),
        ] {
            assert!(!r.is_ignored(Path::new(p), d), "{p}");
        }
    }

    #[test]
    fn deep_check_and_outside_root() {
        let r = rules(&[], true);
        assert!(r.is_ignored_deep(Path::new("/home/u/x/node_modules/a/b.js"), false));
        assert!(!r.is_ignored_deep(Path::new("/home/u/x/a/b.js"), false));
        assert!(r.is_ignored(Path::new("/etc/passwd"), false));
    }

    #[test]
    fn user_patterns_negation() {
        let r = rules(&["*.o", "build/", "!keep.o", "/Downloads"], true);
        assert!(r.is_ignored(Path::new("/home/u/a/x.o"), false));
        assert!(r.is_ignored(Path::new("/home/u/p/build"), true));
        assert!(!r.is_ignored(Path::new("/home/u/a/keep.o"), false));
        assert!(r.is_ignored(Path::new("/home/u/Downloads"), true));
        assert!(!r.is_ignored(Path::new("/home/u/x/Downloads"), true));
    }

    #[test]
    fn explicit_exclusions() {
        let r = rules(&[], true).exclude(PathBuf::from("/home/u/.local/state/wernixd"));
        assert!(r.is_ignored(Path::new("/home/u/.local/state/wernixd/frecency.db"), false));
        assert!(!r.is_ignored(Path::new("/home/u/.local/state/other"), true));
    }

    #[test]
    fn hidden_excluded_when_disabled() {
        let r = rules(&[], false);
        assert!(r.is_ignored(Path::new("/home/u/.bashrc"), false));
        assert!(r.is_ignored(Path::new("/home/u/.config/a"), false));
        assert!(!r.is_ignored(Path::new("/home/u/a"), false));
    }
}
