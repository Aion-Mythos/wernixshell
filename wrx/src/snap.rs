//! Named btrfs snapshots of the root subvolume and rolling back to one.
//!
//! Snapshots live in a top-level `@snapshots` subvolume. Every snapshot also
//! carries the kernel and initramfs files from /boot (a vfat partition no
//! snapshot covers), so a fallback boots the exact kernel that matched that root.
//! Runs as root, from the daemon.

use crate::runner::Runner;
use anyhow::{Context, Result, anyhow, bail};
use std::path::{Path, PathBuf};

const SNAP_DIR: &str = "@snapshots";
/// Where, inside the root subvolume, a snapshot keeps its copy of /boot.
const BOOT_COPY: &str = "var/lib/wrx/boot";
/// The same in snapshots Ortiplex made; read on fallback, never written.
const OLD_BOOT_COPY: &str = "var/lib/ortiplex/boot";

pub struct Layout<'a> {
    /// The mounted /boot.
    pub boot: &'a Path,
    /// Where the btrfs top level (subvolid 5) gets mounted.
    pub mnt: &'a Path,
    /// The live root; "/" outside tests.
    pub live_root: &'a Path,
}

pub fn valid_name(n: &str) -> bool {
    (1..=64).contains(&n.len())
        && n.bytes()
            .all(|b| b.is_ascii_alphanumeric() || b"._-".contains(&b))
        && !n.starts_with(['.', '-'])
}

/// `/dev/nvme0n1p2[/@]` -> ("/dev/nvme0n1p2", "@").
fn parse_source(s: &str) -> Result<(String, String)> {
    let s = s.trim();
    let (dev, rest) = s
        .split_once('[')
        .ok_or_else(|| anyhow!("root is not a btrfs subvolume ({s})"))?;
    let sub = rest.trim_end_matches(']').trim_start_matches('/');
    if sub.is_empty() || sub.contains('/') {
        bail!("unsupported root subvolume layout ({s})");
    }
    Ok((dev.to_string(), sub.to_string()))
}

fn root_source(r: &dyn Runner) -> Result<(String, String)> {
    let out = r.output(&["findmnt", "-no", "SOURCE", "/"], None)?;
    parse_source(&String::from_utf8_lossy(&out))
}

/// Mount the btrfs top level, run `f` on it, always unmount.
fn with_top<T>(
    r: &dyn Runner,
    l: &Layout,
    dev: &str,
    f: impl FnOnce(&Path) -> Result<T>,
) -> Result<T> {
    std::fs::create_dir_all(l.mnt)?;
    let mnt = l.mnt.to_string_lossy();
    r.output(&["mount", "-o", "subvolid=5", dev, &mnt], None)?;
    let res = f(l.mnt);
    let un = r.output(&["umount", &mnt], None);
    let res = res?;
    un.context("unmounting the btrfs top level")?;
    Ok(res)
}

fn is_boot_file(name: &str) -> bool {
    name.starts_with("vmlinuz") || name.starts_with("initramfs") || name.ends_with("ucode.img")
}

/// Copy kernels, initramfs and microcode (top level only) from `from` to `to`.
fn copy_boot(from: &Path, to: &Path) -> Result<usize> {
    std::fs::create_dir_all(to)?;
    let mut n = 0;
    for e in std::fs::read_dir(from)
        .with_context(|| format!("reading {}", from.display()))?
        .flatten()
    {
        let name = e.file_name().to_string_lossy().into_owned();
        if e.file_type().is_ok_and(|t| t.is_file()) && is_boot_file(&name) {
            // Copy aside, then rename: a cut copy must never look like a kernel.
            let tmp = to.join(format!(".{name}.wrx-tmp"));
            std::fs::copy(e.path(), &tmp)?;
            std::fs::rename(&tmp, to.join(&name))?;
            n += 1;
        }
    }
    Ok(n)
}

pub fn create(r: &dyn Runner, l: &Layout, name: &str) -> Result<String> {
    if !valid_name(name) {
        bail!("bad snapshot name '{name}': use 1-64 of A-Z a-z 0-9 . _ -");
    }
    let (dev, sub) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let snaps = top.join(SNAP_DIR);
        if !snaps.exists() {
            r.output(
                &["btrfs", "subvolume", "create", &snaps.to_string_lossy()],
                None,
            )?;
        }
        let dest = snaps.join(name);
        if dest.exists() {
            bail!("a snapshot named '{name}' already exists");
        }
        // The copy goes into the live root so the snapshot below contains it.
        let copy = l.live_root.join(BOOT_COPY).join(name);
        let saved = copy_boot(l.boot, &copy);
        let snap = saved.and_then(|n| {
            r.output(&["sync"], None)?;
            r.output(
                &[
                    "btrfs",
                    "subvolume",
                    "snapshot",
                    "-r",
                    &top.join(&sub).to_string_lossy(),
                    &dest.to_string_lossy(),
                ],
                None,
            )?;
            Ok(n)
        });
        let _ = std::fs::remove_dir_all(&copy); // live root doesn't need it
        let n = snap?;
        Ok(if n == 0 {
            format!("snapshot '{name}' created (no kernel files found in /boot to save)")
        } else {
            format!("snapshot '{name}' created ({n} kernel files saved)")
        })
    })
}

pub fn list(r: &dyn Runner, l: &Layout) -> Result<String> {
    let (dev, _) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let mut names: Vec<_> = std::fs::read_dir(top.join(SNAP_DIR))
            .map(|d| {
                d.flatten()
                    .map(|e| e.file_name().to_string_lossy().into_owned())
                    .collect()
            })
            .unwrap_or_default();
        names.sort();
        Ok(names.join("\n"))
    })
}

/// Delete the snapshot `name`.
pub fn delete(r: &dyn Runner, l: &Layout, name: &str) -> Result<String> {
    if !valid_name(name) {
        bail!("bad snapshot name '{name}'");
    }
    let (dev, _) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let snap = top.join(SNAP_DIR).join(name);
        if !snap.is_dir() {
            bail!("no snapshot named '{name}'");
        }
        r.output(
            &["btrfs", "subvolume", "delete", &snap.to_string_lossy()],
            None,
        )?;
        Ok(format!("snapshot '{name}' deleted"))
    })
}

/// Prefix of the snapshots `wrx update` takes; only these are ever pruned.
pub const AUTO: &str = "auto-";

/// The automatic snapshots beyond the newest `keep`. Their names sort by date.
fn expired(names: &[String], keep: usize) -> Vec<String> {
    let mut auto: Vec<_> = names
        .iter()
        .filter(|n| n.starts_with(AUTO))
        .cloned()
        .collect();
    auto.sort();
    auto.truncate(auto.len().saturating_sub(keep));
    auto
}

/// Take an automatic snapshot and delete all but the last five of them.
pub fn auto(r: &dyn Runner, l: &Layout, stamp: &str) -> Result<String> {
    let made = create(r, l, &format!("{AUTO}{stamp}"))?;
    // `list` and `delete` each ask where the root is and mount it themselves.
    let names: Vec<String> = list(r, l)?.lines().map(String::from).collect();
    for old in expired(&names, 5) {
        delete(r, l, &old)?;
    }
    Ok(made)
}

/// How much each snapshot takes (btrfs: total, exclusive, shared).
pub fn sizes(r: &dyn Runner, l: &Layout) -> Result<String> {
    let (dev, _) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let mut dirs: Vec<_> = std::fs::read_dir(top.join(SNAP_DIR))
            .map(|d| d.flatten().map(|e| e.path()).collect())
            .unwrap_or_default();
        dirs.sort();
        let mut out = vec!["     Total   Exclusive  Set shared  Snapshot".to_string()];
        for d in dirs {
            let du = r.output(
                &["btrfs", "filesystem", "du", "-s", &d.to_string_lossy()],
                None,
            )?;
            let du = String::from_utf8_lossy(&du);
            let line = du.lines().last().unwrap_or_default();
            let sizes: Vec<_> = line.split_whitespace().take(3).collect();
            let name = d
                .file_name()
                .unwrap_or_default()
                .to_string_lossy()
                .into_owned();
            let col = |i: usize| sizes.get(i).copied().unwrap_or("-");
            out.push(format!(
                "{:>10}  {:>10}  {:>10}  {name}",
                col(0),
                col(1),
                col(2)
            ));
        }
        Ok(out.join("\n"))
    })
}

/// pacman's local database: one folder per package, `name-version-release`.
const PACMAN_DB: &str = "var/lib/pacman/local";

fn installed(root: &Path) -> Result<Vec<String>> {
    let db = root.join(PACMAN_DB);
    Ok(std::fs::read_dir(&db)
        .with_context(|| format!("reading {}", db.display()))?
        .flatten()
        .filter(|e| e.path().is_dir())
        .map(|e| e.file_name().to_string_lossy().into_owned())
        .collect())
}

fn changes(was: &[String], is: &[String]) -> Vec<String> {
    let split = |list: &[String]| -> std::collections::BTreeMap<String, String> {
        list.iter()
            .filter_map(|p| {
                let mut i = p.rsplitn(3, '-');
                let (rel, ver, name) = (i.next()?, i.next()?, i.next()?);
                Some((name.to_string(), format!("{ver}-{rel}")))
            })
            .collect()
    };
    let (was, is) = (split(was), split(is));
    let mut out = Vec::new();
    for (name, old) in &was {
        match is.get(name) {
            None => out.push(format!("removed {name} {old}")),
            Some(new) if new != old => out.push(format!("changed {name} {old} -> {new}")),
            Some(_) => {}
        }
    }
    for (name, new) in is.iter().filter(|(n, _)| !was.contains_key(*n)) {
        out.push(format!("added {name} {new}"));
    }
    out
}

fn snapshot_dir(top: &Path, name: &str) -> Result<PathBuf> {
    let dir = top.join(SNAP_DIR).join(name);
    if !valid_name(name) || !dir.is_dir() {
        bail!("no snapshot named '{name}'");
    }
    Ok(dir)
}

/// Packages added, removed or changed since the snapshot.
pub fn diff(r: &dyn Runner, l: &Layout, name: &str) -> Result<String> {
    let (dev, _) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let was = installed(&snapshot_dir(top, name)?)?;
        let lines = changes(&was, &installed(l.live_root)?);
        Ok(if lines.is_empty() {
            format!("no package changes since '{name}'")
        } else {
            lines.join("\n")
        })
    })
}

/// Copy the regular file `file` from the snapshot tree back into the live one,
/// keeping the current file beside it. Runs as root, so no link is followed on
/// either side.
fn restore_file(snap: &Path, live: &Path, file: &str, stamp: &str) -> Result<String> {
    use std::os::unix::fs::{MetadataExt, OpenOptionsExt, PermissionsExt};
    let rel = Path::new(file)
        .strip_prefix("/")
        .context("give the file's full path")?;
    if !rel
        .components()
        .all(|c| matches!(c, std::path::Component::Normal(_)))
    {
        bail!("give a plain path, without '..'");
    }
    let (snap, live) = (snap.canonicalize()?, live.canonicalize()?);
    let (src, dest) = (snap.join(rel), live.join(rel));
    // canonicalize resolves links, so a difference means there is one in the way
    if src.canonicalize().ok().as_deref() != Some(src.as_path()) || !src.is_file() {
        bail!("no regular file {file} in that snapshot (links are not followed)");
    }
    let parent = dest.parent().context("no folder to restore into")?;
    if parent.canonicalize().ok().as_deref() != Some(parent) {
        bail!("the folder of {file} is missing or is a link");
    }
    let meta = src.metadata()?;
    let mut from = std::fs::File::open(&src)?;
    let mut kept = String::new();
    if dest.symlink_metadata().is_ok() {
        let mut aside = dest.clone().into_os_string();
        aside.push(format!(".before-restore-{stamp}"));
        std::fs::rename(&dest, &aside)?;
        kept = format!(
            "; the current one is kept as {}",
            Path::new(&aside).display()
        );
    }
    // create_new never opens something that already exists, including a link
    let mut to = std::fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(0o600)
        .open(&dest)?;
    std::io::copy(&mut from, &mut to)?;
    std::os::unix::fs::fchown(&to, Some(meta.uid()), Some(meta.gid()))?;
    to.set_permissions(std::fs::Permissions::from_mode(meta.mode() & 0o7777))?;
    Ok(format!("restored {file}{kept}"))
}

pub fn restore(r: &dyn Runner, l: &Layout, name: &str, file: &str, stamp: &str) -> Result<String> {
    let (dev, _) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        restore_file(&snapshot_dir(top, name)?, l.live_root, file, stamp)
    })
}

/// Make `name` the root at the next boot. The current root is kept, renamed
/// `<root>.before-<name>-<stamp>`; `stamp` makes the names unique.
pub fn fallback(r: &dyn Runner, l: &Layout, name: &str, stamp: &str) -> Result<String> {
    if !valid_name(name) {
        bail!("bad snapshot name '{name}'");
    }
    let (dev, sub) = root_source(r)?;
    with_top(r, l, &dev, |top| {
        let src = top.join(SNAP_DIR).join(name);
        if !src.exists() {
            bail!("no snapshot named '{name}'");
        }
        // Build the new root next to the old one first; nothing live is touched yet.
        let new: PathBuf = top.join(format!("{sub}.new-{stamp}"));
        r.output(
            &[
                "btrfs",
                "subvolume",
                "snapshot",
                &src.to_string_lossy(),
                &new.to_string_lossy(),
            ],
            None,
        )?;
        let saved = [BOOT_COPY, OLD_BOOT_COPY]
            .iter()
            .map(|d| src.join(d).join(name))
            .find(|d| d.is_dir());
        let kernels = match saved {
            Some(d) => copy_boot(&d, l.boot)?,
            None => 0,
        };
        let old = top.join(format!("{sub}.before-{name}-{stamp}"));
        std::fs::rename(top.join(&sub), &old)?;
        if let Err(e) = std::fs::rename(&new, top.join(&sub)) {
            let _ = std::fs::rename(&old, top.join(&sub)); // put the old root back
            return Err(e).context("switching the root subvolume");
        }
        Ok(format!(
            "'{name}' is the root at the next boot ({kernels} kernel files restored); \
             the previous root is kept as {}",
            old.file_name().unwrap_or_default().to_string_lossy()
        ))
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::runner::FakeRunner;
    use std::fs;

    #[test]
    fn names() {
        assert!(valid_name("x3") && valid_name("letmeripp-20261129.1"));
        for bad in ["", ".hidden", "-rf", "a/b", "a b", "../x", &"a".repeat(65)] {
            assert!(!valid_name(bad), "{bad}");
        }
    }

    #[test]
    fn source_parsing() {
        assert_eq!(
            parse_source("/dev/nvme0n1p2[/@]\n").unwrap(),
            ("/dev/nvme0n1p2".into(), "@".into())
        );
        assert!(parse_source("/dev/sda1").is_err());
        assert!(parse_source("/dev/sda1[/a/b]").is_err());
    }

    #[test]
    fn copies_only_boot_files() {
        let t = tempfile::tempdir().unwrap();
        let (b, c) = (t.path().join("boot"), t.path().join("copy"));
        fs::create_dir_all(b.join("EFI")).unwrap();
        for f in [
            "vmlinuz-linux",
            "initramfs-linux.img",
            "intel-ucode.img",
            "limine.conf",
        ] {
            fs::write(b.join(f), f).unwrap();
        }
        assert_eq!(copy_boot(&b, &c).unwrap(), 3);
        assert!(c.join("vmlinuz-linux").is_file() && !c.join("limine.conf").exists());
        assert_eq!(fs::read_dir(&c).unwrap().count(), 3, "no temp files left");
    }

    fn layout(t: &Path) -> (PathBuf, PathBuf, PathBuf) {
        let (boot, mnt, root) = (t.join("boot"), t.join("mnt"), t.join("root"));
        for d in [&boot, &mnt, &root] {
            fs::create_dir_all(d).unwrap();
        }
        (boot, mnt, root)
    }

    #[test]
    fn create_runs_btrfs_and_cleans_live_copy() {
        let t = tempfile::tempdir().unwrap();
        let (boot, mnt, root) = layout(t.path());
        fs::write(boot.join("vmlinuz-linux"), "k").unwrap();
        fs::create_dir_all(mnt.join("@snapshots")).unwrap();
        let r = FakeRunner::default();
        r.push_output(b"/dev/x[/@]\n".to_vec());
        let l = Layout {
            boot: &boot,
            mnt: &mnt,
            live_root: &root,
        };
        let msg = create(&r, &l, "x3").unwrap();
        assert!(msg.contains("1 kernel files saved"), "{msg}");
        let calls = r.calls();
        assert_eq!(calls[1][..4], ["mount", "-o", "subvolid=5", "/dev/x"]);
        assert_eq!(
            calls[3][..5],
            [
                "btrfs",
                "subvolume",
                "snapshot",
                "-r",
                &format!("{}/@", mnt.display())
            ]
        );
        assert_eq!(calls.last().unwrap()[0], "umount");
        assert!(!root.join(BOOT_COPY).join("x3").exists());
        // An existing name is refused.
        fs::create_dir_all(mnt.join("@snapshots/x3")).unwrap();
        r.push_output(b"/dev/x[/@]\n".to_vec());
        assert!(
            create(&r, &l, "x3")
                .unwrap_err()
                .to_string()
                .contains("already exists")
        );
        assert!(create(&r, &l, "../x").is_err());
    }

    #[test]
    fn fallback_swaps_root_and_restores_kernels() {
        let t = tempfile::tempdir().unwrap();
        let (boot, mnt, root) = layout(t.path());
        fs::create_dir_all(mnt.join("@")).unwrap();
        fs::write(mnt.join("@/live"), "live").unwrap();
        let saved = mnt.join("@snapshots/x3").join(BOOT_COPY).join("x3");
        fs::create_dir_all(&saved).unwrap();
        fs::write(saved.join("vmlinuz-linux"), "old kernel").unwrap();
        // What `btrfs subvolume snapshot` would have made:
        fs::create_dir_all(mnt.join("@.new-S")).unwrap();
        fs::write(mnt.join("@.new-S/from-x3"), "x3").unwrap();
        let r = FakeRunner::default();
        r.push_output(b"/dev/x[/@]\n".to_vec());
        let l = Layout {
            boot: &boot,
            mnt: &mnt,
            live_root: &root,
        };
        let msg = fallback(&r, &l, "x3", "S").unwrap();
        assert!(msg.contains("@.before-x3-S"), "{msg}");
        assert!(mnt.join("@/from-x3").is_file());
        assert!(mnt.join("@.before-x3-S/live").is_file());
        assert_eq!(
            fs::read_to_string(boot.join("vmlinuz-linux")).unwrap(),
            "old kernel"
        );
        r.push_output(b"/dev/x[/@]\n".to_vec());
        assert!(
            fallback(&r, &l, "nope", "S")
                .unwrap_err()
                .to_string()
                .contains("no snapshot")
        );
    }

    #[test]
    fn fallback_reads_ortiplex_boot_copy() {
        let t = tempfile::tempdir().unwrap();
        let (boot, mnt, root) = layout(t.path());
        fs::create_dir_all(mnt.join("@")).unwrap();
        let saved = mnt.join("@snapshots/x3/var/lib/ortiplex/boot/x3");
        fs::create_dir_all(&saved).unwrap();
        fs::write(saved.join("vmlinuz-linux"), "ortiplex kernel").unwrap();
        fs::create_dir_all(mnt.join("@.new-S")).unwrap();
        let r = FakeRunner::default();
        r.push_output(b"/dev/x[/@]\n".to_vec());
        let l = Layout {
            boot: &boot,
            mnt: &mnt,
            live_root: &root,
        };
        let msg = fallback(&r, &l, "x3", "S").unwrap();
        assert!(msg.contains("1 kernel files restored"), "{msg}");
        assert_eq!(
            fs::read_to_string(boot.join("vmlinuz-linux")).unwrap(),
            "ortiplex kernel"
        );
    }

    fn fake() -> FakeRunner {
        let r = FakeRunner::default();
        r.push_output(b"/dev/x[/@]\n".to_vec());
        r
    }

    #[test]
    fn delete_removes_only_an_existing_snapshot() {
        let t = tempfile::tempdir().unwrap();
        let (boot, mnt, root) = layout(t.path());
        fs::create_dir_all(mnt.join("@snapshots/x3")).unwrap();
        let l = Layout {
            boot: &boot,
            mnt: &mnt,
            live_root: &root,
        };
        let r = fake();
        delete(&r, &l, "x3").unwrap();
        assert!(
            r.calls()
                .iter()
                .any(|c| c[..3] == ["btrfs", "subvolume", "delete"]
                    && c[3].ends_with("@snapshots/x3"))
        );
        assert!(delete(&fake(), &l, "nope").is_err());
        assert!(delete(&FakeRunner::default(), &l, "../@").is_err());
    }

    #[test]
    fn auto_keeps_the_last_five_and_leaves_named_ones() {
        let names: Vec<String> = [
            "auto-20270101",
            "auto-20270102",
            "mine",
            "auto-20270103",
            "auto-20270104",
            "auto-20270105",
            "auto-20270106",
        ]
        .map(String::from)
        .to_vec();
        assert_eq!(expired(&names, 5), ["auto-20270101"]);
        assert!(expired(&names[..3], 5).is_empty());
    }

    #[test]
    fn package_changes_since_a_snapshot() {
        let was = ["a-1.0-1", "b-2.0-1", "lib32-c-3-2"].map(String::from);
        let is = ["a-1.1-1", "lib32-c-3-2", "d-1-1"].map(String::from);
        assert_eq!(
            changes(&was, &is),
            [
                "upgraded a 1.0-1 -> 1.1-1",
                "removed b 2.0-1",
                "added d 1-1"
            ]
            .map(|l| l.replace("upgraded", "changed"))
        );
    }

    #[test]
    fn restore_brings_one_file_back_and_keeps_the_current_one() {
        let t = tempfile::tempdir().unwrap();
        let t = t.path().canonicalize().unwrap();
        let (snap, live) = (t.join("snap"), t.join("live"));
        fs::create_dir_all(snap.join("etc")).unwrap();
        fs::create_dir_all(live.join("etc")).unwrap();
        fs::write(snap.join("etc/a.conf"), "old").unwrap();
        fs::write(live.join("etc/a.conf"), "new").unwrap();
        restore_file(&snap, &live, "/etc/a.conf", "S").unwrap();
        assert_eq!(fs::read_to_string(live.join("etc/a.conf")).unwrap(), "old");
        assert_eq!(
            fs::read_to_string(live.join("etc/a.conf.before-restore-S")).unwrap(),
            "new"
        );
    }

    #[test]
    fn restore_never_leaves_the_snapshot_or_follows_links() {
        let t = tempfile::tempdir().unwrap();
        let t = t.path().canonicalize().unwrap();
        let (snap, live) = (t.join("snap"), t.join("live"));
        fs::create_dir_all(&snap).unwrap();
        fs::create_dir_all(live.join("real")).unwrap();
        fs::write(t.join("secret"), "secret").unwrap();
        fs::write(snap.join("f"), "x").unwrap();
        std::os::unix::fs::symlink(t.join("secret"), snap.join("link")).unwrap();
        std::os::unix::fs::symlink(live.join("real"), live.join("dir")).unwrap();
        fs::create_dir_all(snap.join("dir")).unwrap();
        fs::write(snap.join("dir/f"), "x").unwrap();
        for bad in ["relative", "/../secret", "/link", "/missing", "/dir/f"] {
            assert!(restore_file(&snap, &live, bad, "S").is_err(), "{bad}");
        }
        assert!(!live.join("link").exists() && !live.join("real/f").exists());
    }
}
