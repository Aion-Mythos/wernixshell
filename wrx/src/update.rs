//! `wrx update` and `wrx rollback`: packages, the projects in items.json, the kernel.

use crate::paths::Paths;
use crate::pkg::{self, PkgOp};
use crate::runner::Runner;
use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

const KERNEL_REPO: &str = "Aion-Mythos/WernixOS-kernel";
const KERNELS: [&str; 4] = [
    "linux-wernix-generic",
    "linux-wernix-v2",
    "linux-wernix-v3",
    "linux-wernix-v4",
];

#[derive(Debug, Serialize, Deserialize)]
struct Item {
    name: String,
    dir: String,
    /// Run with `sh` in `dir`; `$noconfirm` is `--noconfirm` under `wrx update -y`.
    install: String,
    #[serde(default)]
    restart_shell: bool,
}

/// name, folder, install command, restart the shell
const DEFAULTS: [(&str, &str, &str, bool); 8] = [
    ("wernixshell", "~/code/wernixshell", "true", true),
    (
        "wernixd",
        "~/code/wernixshell/wernixd",
        "cargo install --locked --force --path . --root ~/.local && systemctl --user try-restart wernixd",
        false,
    ),
    (
        "pbd",
        "~/code/wernixshell/pbd",
        "bash ../packaging/build-package.sh && sudo pacman -U $noconfirm \"$(ls -t ../dist/pbd-[0-9]*.pkg.tar.zst | head -1)\"",
        false,
    ),
    (
        "monitor",
        "~/code/wernixshell/monitor",
        "PATH=\"$HOME/.blood/bin:$PATH\" ./build.sh && systemctl --user try-restart wernix-monitor-record",
        false,
    ),
    (
        "exts",
        "~/code/wernixshell/exts",
        "cargo install --locked --force --path . --root ~/.local",
        false,
    ),
    (
        "oyster",
        "~/Projects/oyster",
        "cargo build --release --locked -p oyster && install -Dm755 target/release/oyster ~/.local/bin/oyster",
        false,
    ),
    (
        "extilon",
        "~/Projects/extilon",
        "cargo build --release --locked && install -Dm755 -t ~/.local/bin target/release/extilon target/release/extilon-mux",
        false,
    ),
    // Build folders go to the cache: anything left in the clone would pile up there.
    (
        "wrx",
        "~/code/wernixshell/wrx",
        "cd packaging && c=~/.cache/wrx/makepkg && BUILDDIR=$c PKGDEST=$c SRCDEST=$c makepkg -sfi $noconfirm",
        false,
    ),
];

#[derive(Default)]
struct Summary {
    updated: Vec<String>,
    skipped: Vec<String>,
    failed: Vec<String>,
}

impl Summary {
    /// Print the lists; the exit code is non-zero if anything failed.
    fn finish(&self) -> i32 {
        println!();
        for (title, list) in [
            ("Updated", &self.updated),
            ("Skipped", &self.skipped),
            ("Failed", &self.failed),
        ] {
            for line in list {
                println!("{title}: {line}");
            }
        }
        if self.updated.is_empty() && self.failed.is_empty() {
            println!("Nothing new to build.");
        }
        i32::from(!self.failed.is_empty())
    }
}

/// Which clone commit each item was last built from, saved after every success.
struct Built {
    file: PathBuf,
    map: BTreeMap<String, String>,
}

impl Built {
    fn load(p: &Paths) -> Built {
        let file = p.state_dir.join("built.json");
        // Unreadable state only means everything is built again.
        let map = std::fs::read(&file)
            .ok()
            .and_then(|b| serde_json::from_slice(&b).ok())
            .unwrap_or_default();
        Built { file, map }
    }
}

fn write_json(file: &Path, value: &impl Serialize) -> Result<()> {
    if let Some(dir) = file.parent() {
        std::fs::create_dir_all(dir)?;
    }
    std::fs::write(file, serde_json::to_vec_pretty(value)?)
        .with_context(|| format!("writing {}", file.display()))
}

fn expand(dir: &str, home: &Path) -> PathBuf {
    match dir.strip_prefix("~/") {
        Some(rest) => home.join(rest),
        None => PathBuf::from(dir),
    }
}

fn load_items(p: &Paths) -> Result<Vec<Item>> {
    let file = p.config_dir.join("items.json");
    match std::fs::read(&file) {
        Ok(b) => serde_json::from_slice(&b).with_context(|| format!("bad {}", file.display())),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => {
            let items: Vec<Item> = DEFAULTS
                .iter()
                .filter(|d| expand(d.1, &p.home).is_dir())
                .map(|&(name, dir, install, restart_shell)| Item {
                    name: name.into(),
                    dir: dir.into(),
                    install: install.into(),
                    restart_shell,
                })
                .collect();
            write_json(&file, &items)?;
            println!("Wrote the project list to {}", file.display());
            Ok(items)
        }
        Err(e) => Err(e).with_context(|| format!("reading {}", file.display())),
    }
}

fn git<'a>(dir: &'a str, args: &[&'a str]) -> Vec<&'a str> {
    [&["git", "-C", dir], args].concat()
}

fn git_line(r: &dyn Runner, dir: &str, args: &[&str]) -> Result<String> {
    let out = r.output(&git(dir, args), None)?;
    Ok(String::from_utf8_lossy(&out).trim().to_string())
}

/// Fast-forward the clone. `Ok(false)`: it was left alone, and `s` says why.
fn pull(r: &dyn Runner, name: &str, dir: &str, s: &mut Summary) -> Result<bool> {
    // No upstream (or a detached HEAD): build what is there.
    if r.run_quiet_env(&git(dir, &["rev-parse", "--abbrev-ref", "@{u}"]), &[])? != 0 {
        return Ok(true);
    }
    if !git_line(r, dir, &["status", "--porcelain", "--untracked-files=no"])?.is_empty() {
        s.skipped
            .push(format!("{name}: uncommitted changes in {dir}"));
        return Ok(false);
    }
    if r.status(&git(dir, &["fetch", "--quiet"]))? != 0 {
        bail!("git fetch failed");
    }
    if r.status(&git(dir, &["merge", "--ff-only", "--quiet", "@{u}"]))? != 0 {
        s.skipped
            .push(format!("{name}: cannot fast-forward {dir} (diverged?)"));
        return Ok(false);
    }
    Ok(true)
}

/// Run the item's command if its folder has a commit that was not built yet.
/// Returns whether it was built now.
fn build(
    r: &dyn Runner,
    item: &Item,
    dir: &str,
    yes: bool,
    built: &mut Built,
    s: &mut Summary,
) -> Result<bool> {
    let name = &item.name;
    let version = git_line(r, dir, &["log", "-1", "--format=%H", "--", "."])?;
    if version.is_empty() {
        s.skipped
            .push(format!("{name}: nothing committed in {dir}"));
        return Ok(false);
    }
    if built.map.get(name) == Some(&version) {
        return Ok(false);
    }
    println!(":: {name}");
    let noconfirm = if yes { "--noconfirm" } else { "" };
    let script = "noconfirm=$1; cd \"$2\" && eval \"$3\"";
    let code = r.status(&["sh", "-c", script, "sh", noconfirm, dir, &item.install])?;
    if code != 0 {
        bail!("its command exited with {code}");
    }
    built.map.insert(name.clone(), version);
    write_json(&built.file, &built.map)?;
    s.updated.push(name.clone());
    Ok(true)
}

fn restart_shell(r: &dyn Runner, s: &mut Summary) -> Result<()> {
    // Only restart a shell that is running: from a TTY there is nothing to start it in.
    if r.run_quiet_env(&["qs", "-c", "wernixshell", "kill"], &[])? != 0 {
        s.skipped.push("shell restart: it is not running".into());
    } else if r.status(&["qs", "-c", "wernixshell", "-n", "-d"])? != 0 {
        s.failed.push("shell restart: qs did not start it".into());
    }
    Ok(())
}

/// Update the installed linux-wernix kernel from the newest GitHub release.
fn kernel(r: &dyn Runner, p: &Paths, yes: bool, s: &mut Summary) -> Result<()> {
    let list = String::from_utf8_lossy(&r.output(&["pacman", "-Q"], None)?).into_owned();
    let installed: BTreeMap<&str, &str> = list.lines().filter_map(|l| l.split_once(' ')).collect();
    let flavours: Vec<_> = KERNELS
        .iter()
        .filter_map(|k| Some((*k, installed.get(k)?.trim())))
        .collect();
    if flavours.is_empty() {
        // The releases renamed the package; switching kernels is the user's call.
        if installed.contains_key("kernel-wernixOS") {
            s.skipped.push(format!(
                "kernel: the releases now ship linux-wernix-*, not kernel-wernixOS; \
                 to switch, install one from https://github.com/{KERNEL_REPO}/releases"
            ));
        }
        return Ok(());
    }
    let url = format!("https://api.github.com/repos/{KERNEL_REPO}/releases/latest");
    let json = r.output(&["curl", "--proto", "=https", "-fsSL", &url], None)?;
    let release: serde_json::Value =
        serde_json::from_slice(&json).context("bad release data from GitHub")?;
    let download = format!("https://github.com/{KERNEL_REPO}/releases/download/");
    for (flavour, have) in flavours {
        let mut files = Vec::new();
        for package in [flavour.to_string(), format!("{flavour}-headers")] {
            let (version, link) = release["assets"]
                .as_array()
                .into_iter()
                .flatten()
                .find_map(|a| {
                    let version = a["name"]
                        .as_str()?
                        .strip_prefix(&format!("{package}-"))?
                        .strip_suffix("-x86_64.pkg.tar.zst")?;
                    let ok =
                        version.starts_with(|c: char| c.is_ascii_digit()) && !version.contains('/');
                    ok.then(|| Some((version, a["browser_download_url"].as_str()?)))?
                })
                .with_context(|| format!("the latest release has no {package}"))?;
            if !link.starts_with(&download) {
                bail!("unexpected download address {link}");
            }
            let newer = r.output(&["vercmp", have, version], None)?;
            if String::from_utf8_lossy(&newer).trim() != "-1" {
                break;
            }
            let file = p
                .cache_dir
                .join(format!("{package}-{version}-x86_64.pkg.tar.zst"));
            files.push((file.display().to_string(), link.to_string()));
        }
        if files.is_empty() {
            continue;
        }
        println!(":: {flavour}");
        std::fs::create_dir_all(&p.cache_dir)?;
        for (file, link) in &files {
            let get = [
                "curl",
                "--proto",
                "=https",
                "--proto-redir",
                "=https",
                "-fL",
                "-o",
                file,
                link,
            ];
            if r.status(&get)? != 0 {
                bail!("download failed: {link}");
            }
        }
        let mut cmd = vec!["sudo", "pacman", "-U"];
        if yes {
            cmd.push("--noconfirm");
        }
        cmd.extend(files.iter().map(|f| f.0.as_str()));
        if r.status(&cmd)? != 0 {
            bail!("pacman -U failed");
        }
        s.updated.push(flavour.into());
    }
    Ok(())
}

/// Where the shell clone was before the last update that moved it.
#[derive(Serialize, Deserialize)]
struct Saved {
    dir: String,
    before: String,
    after: String,
}

fn head(r: &dyn Runner, dir: &str) -> Option<String> {
    git_line(r, dir, &["rev-parse", "HEAD"]).ok()
}

pub fn update(r: &dyn Runner, euid: u32, daemon: bool, p: &Paths, yes: bool) -> Result<i32> {
    pkg::refuse_root(euid)?;
    let items = load_items(p)?;
    let mut s = Summary::default();
    match pkg::run(r, euid, daemon, PkgOp::Update, &[], yes) {
        Ok(0) => {}
        Ok(code) => s.failed.push(format!("packages: yay exited with {code}")),
        Err(e) => s.failed.push(format!("packages: {e:#}")),
    }

    let shell = items
        .iter()
        .find(|i| i.restart_shell)
        .map(|i| expand(&i.dir, &p.home).display().to_string())
        .filter(|d| Path::new(d).is_dir())
        .and_then(|d| Some((head(r, &d)?, d)));
    // Saved only when HEAD moved, so a run with nothing new keeps the last one.
    let save = || -> Result<()> {
        if let Some((before, dir)) = &shell
            && let Some(after) = head(r, dir)
            && *before != after
        {
            let saved = Saved {
                dir: dir.clone(),
                before: before.clone(),
                after,
            };
            write_json(&p.state_dir.join("rollback.json"), &saved)?;
        }
        Ok(())
    };

    let mut built = Built::load(p);
    let mut restart = false;
    let mut item_step = |item: &Item, s: &mut Summary, restart: &mut bool| {
        let dir = expand(&item.dir, &p.home);
        let name = &item.name;
        if !dir.is_dir() {
            s.skipped
                .push(format!("{name}: {} is missing", dir.display()));
            return;
        }
        let dir = dir.display().to_string();
        let done = pull(r, name, &dir, s)
            .and_then(|ok| Ok(ok && build(r, item, &dir, yes, &mut built, s)?));
        match done {
            Ok(done) => *restart |= done && item.restart_shell,
            Err(e) => s.failed.push(format!("{name}: {e:#}")),
        }
    };
    // wrx goes last: everything else runs with the version that was started.
    let (own, others): (Vec<&Item>, Vec<&Item>) = items.iter().partition(|i| i.name == "wrx");
    for item in others {
        item_step(item, &mut s, &mut restart);
    }
    save()?;
    if let Err(e) = kernel(r, p, yes, &mut s) {
        s.failed.push(format!("kernel: {e:#}"));
    }
    if restart {
        restart_shell(r, &mut s)?;
    }
    for item in own {
        item_step(item, &mut s, &mut restart);
    }
    save()?;
    let code = s.finish();
    if s.updated.iter().any(|n| n == "wrx") {
        println!("wrx was updated; restart its daemon: sudo systemctl restart wrxd");
    }
    Ok(code)
}

/// Put the shell clone back on the commit it had before the last update.
pub fn rollback(r: &dyn Runner, euid: u32, p: &Paths) -> Result<i32> {
    pkg::refuse_root(euid)?;
    let file = p.state_dir.join("rollback.json");
    let bytes =
        std::fs::read(&file).context("nothing to roll back: no update has moved the shell")?;
    let saved: Saved =
        serde_json::from_slice(&bytes).with_context(|| format!("bad {}", file.display()))?;
    let items = load_items(p)?;
    let now = head(r, &saved.dir).with_context(|| format!("no git clone in {}", saved.dir))?;
    if now != saved.before {
        if now != saved.after {
            bail!(
                "{} has moved since the last update; to go back anyway: git -C {} reset --keep {}",
                saved.dir,
                saved.dir,
                saved.before
            );
        }
        if r.status(&git(&saved.dir, &["reset", "--keep", &saved.before]))? != 0 {
            bail!("git would lose uncommitted work, so nothing was changed");
        }
    }
    let mut s = Summary::default();
    let mut built = Built::load(p);
    let mut restart = false;
    let (own, others): (Vec<&Item>, Vec<&Item>) = items.iter().partition(|i| i.name == "wrx");
    for item in others.into_iter().chain(own) {
        let dir = expand(&item.dir, &p.home);
        if !dir.starts_with(&saved.dir) || !dir.is_dir() {
            continue;
        }
        match build(
            r,
            item,
            &dir.display().to_string(),
            false,
            &mut built,
            &mut s,
        ) {
            Ok(done) => restart |= done && item.restart_shell,
            Err(e) => s.failed.push(format!("{}: {e:#}", item.name)),
        }
    }
    if restart {
        restart_shell(r, &mut s)?;
    }
    println!(
        "Shell is back on {}",
        &saved.before[..saved.before.len().min(8)]
    );
    Ok(s.finish())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::runner::SystemRunner;
    use std::cell::RefCell;
    use std::path::{Path, PathBuf};
    use std::process::Command;

    /// git and sh are real (in temp dirs); everything else is recorded and faked.
    #[derive(Default)]
    struct TestRunner {
        calls: RefCell<Vec<String>>,
        installed: &'static str,
        release: &'static str,
    }

    impl TestRunner {
        fn fake(&self, cmd: &[&str]) -> bool {
            self.calls.borrow_mut().push(cmd.join(" "));
            !matches!(cmd[0], "git" | "sh")
        }
    }

    impl Runner for TestRunner {
        fn status(&self, cmd: &[&str]) -> Result<i32> {
            if self.fake(cmd) {
                return Ok(0);
            }
            SystemRunner.status(cmd)
        }
        fn output(&self, cmd: &[&str], stdin: Option<&[u8]>) -> Result<Vec<u8>> {
            if self.fake(cmd) {
                return Ok(match cmd[0] {
                    "pacman" => self.installed.into(),
                    "curl" => self.release.into(),
                    "vercmp" => b"-1\n".to_vec(),
                    _ => Vec::new(),
                });
            }
            SystemRunner.output(cmd, stdin)
        }
        fn run_quiet_env(&self, cmd: &[&str], env: &[(&str, &str)]) -> Result<i32> {
            if self.fake(cmd) {
                return Ok(0);
            }
            SystemRunner.run_quiet_env(cmd, env)
        }
    }

    fn git(dir: &Path, args: &[&str]) -> String {
        let out = Command::new("git")
            .arg("-C")
            .arg(dir)
            .args(["-c", "user.name=t", "-c", "user.email=t@t"])
            .args([
                "-c",
                "commit.gpgsign=false",
                "-c",
                "init.defaultBranch=main",
            ])
            .args(args)
            .output()
            .unwrap();
        assert!(out.status.success(), "git {args:?}: {out:?}");
        String::from_utf8_lossy(&out.stdout).trim().to_string()
    }

    fn commit(dir: &Path, file: &str, text: &str) -> String {
        std::fs::write(dir.join(file), text).unwrap();
        git(dir, &["add", file]);
        git(dir, &["commit", "-qm", text]);
        git(dir, &["rev-parse", "HEAD"])
    }

    struct World {
        tmp: tempfile::TempDir,
        paths: Paths,
    }

    impl World {
        fn new() -> World {
            let tmp = tempfile::tempdir().unwrap();
            let home = tmp.path().join("home");
            std::fs::create_dir(&home).unwrap();
            let paths = Paths::from_env(&|_| None, &home);
            World { tmp, paths }
        }
        fn at(&self, name: &str) -> PathBuf {
            self.tmp.path().join(name)
        }
        /// A clone `name` of a remote, plus a second clone to push new commits from.
        fn clone(&self, name: &str) -> (PathBuf, PathBuf) {
            let (bare, seed, dir) = (
                self.at(&format!("{name}.git")),
                self.at(&format!("{name}.seed")),
                self.at(name),
            );
            git(
                self.tmp.path(),
                &["init", "-q", "--bare", bare.to_str().unwrap()],
            );
            git(
                self.tmp.path(),
                &[
                    "clone",
                    "-q",
                    bare.to_str().unwrap(),
                    seed.to_str().unwrap(),
                ],
            );
            commit(&seed, "file", "one");
            git(&seed, &["push", "-q", "origin", "HEAD"]);
            git(
                self.tmp.path(),
                &["clone", "-q", bare.to_str().unwrap(), dir.to_str().unwrap()],
            );
            (dir, seed)
        }
        fn push(&self, seed: &Path, file: &str, text: &str) -> String {
            let c = commit(seed, file, text);
            git(seed, &["push", "-q", "origin", "HEAD"]);
            c
        }
        /// (name, dir, install command, restart_shell)
        fn items(&self, items: &[(&str, &Path, &str, bool)]) {
            let list: Vec<_> = items
                .iter()
                .map(|(n, d, i, s)| {
                    serde_json::json!({"name": n, "dir": d, "install": i, "restart_shell": s})
                })
                .collect();
            std::fs::create_dir_all(&self.paths.config_dir).unwrap();
            std::fs::write(
                self.paths.config_dir.join("items.json"),
                serde_json::to_string(&list).unwrap(),
            )
            .unwrap();
        }
        fn log(&self) -> String {
            std::fs::read_to_string(self.at("log")).unwrap_or_default()
        }
        /// An install command that appends `word` to the log.
        fn say(&self, word: &str) -> String {
            format!("echo {word} >> '{}'", self.at("log").display())
        }
        fn run(&self, r: &TestRunner) -> i32 {
            update(r, 1000, false, &self.paths, true).unwrap()
        }
    }

    fn head(dir: &Path) -> String {
        git(dir, &["rev-parse", "HEAD"])
    }

    #[test]
    fn pulls_builds_once_and_restarts_the_shell_with_wrx_last() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let (wrx, _) = w.clone("wrx");
        w.items(&[
            ("wrx", &wrx, &w.say("wrx"), false),
            ("shell", &dir, &w.say("shell"), true),
        ]);
        let new = w.push(&seed, "file", "two");
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        assert_eq!(head(&dir), new);
        assert_eq!(w.log(), "shell\nwrx\n");
        let calls = r.calls.borrow().clone();
        assert_eq!(calls[0], "yay -Syu --noconfirm");
        let restart = calls
            .iter()
            .position(|c| c == "qs -c wernixshell -n -d")
            .unwrap();
        assert!(restart < calls.iter().rposition(|c| c.starts_with("sh ")).unwrap());
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        assert_eq!(w.log(), "shell\nwrx\n");
        assert!(!r.calls.borrow().iter().any(|c| c.starts_with("qs ")));
    }

    #[test]
    fn diverged_clone_is_skipped() {
        let w = World::new();
        let (dir, seed) = w.clone("a");
        w.items(&[("a", &dir, &w.say("a"), false)]);
        let local = commit(&dir, "mine", "local");
        w.push(&seed, "file", "two");
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(head(&dir), local);
        assert_eq!(w.log(), "");
    }

    #[test]
    fn dirty_clone_is_not_touched() {
        let w = World::new();
        let (dir, seed) = w.clone("a");
        w.items(&[("a", &dir, &w.say("a"), false)]);
        let old = head(&dir);
        w.push(&seed, "file", "two");
        std::fs::write(dir.join("file"), "unsaved").unwrap();
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(head(&dir), old);
        assert_eq!(
            std::fs::read_to_string(dir.join("file")).unwrap(),
            "unsaved"
        );
        assert_eq!(w.log(), "");
    }

    #[test]
    fn failed_build_is_retried() {
        let w = World::new();
        let (dir, _) = w.clone("a");
        let flag = w.at("ok");
        let cmd = format!("{} && test -e '{}'", w.say("try"), flag.display());
        w.items(&[("a", &dir, &cmd, false)]);
        assert_eq!(w.run(&TestRunner::default()), 1);
        std::fs::write(flag, "").unwrap();
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(w.log(), "try\ntry\n");
    }

    #[test]
    fn one_failure_does_not_stop_the_rest() {
        let w = World::new();
        let (offline, _) = w.clone("offline");
        let (broken, _) = w.clone("broken");
        let (good, _) = w.clone("good");
        std::fs::remove_dir_all(w.at("offline.git")).unwrap();
        w.items(&[
            ("offline", &offline, &w.say("offline"), false),
            ("broken", &broken, "false", false),
            ("good", &good, &w.say("good"), false),
        ]);
        assert_eq!(w.run(&TestRunner::default()), 1);
        assert_eq!(w.log(), "good\n");
    }

    #[test]
    fn rollback_restores_previous_commit() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let cmd = format!("cat file >> '{}'", w.at("log").display());
        w.items(&[("shell", &dir, &cmd, true)]);
        w.run(&TestRunner::default());
        let old = head(&dir);
        w.push(&seed, "file", "two");
        w.run(&TestRunner::default());
        // A later update with nothing new must not forget where we came from.
        w.run(&TestRunner::default());
        let r = TestRunner::default();
        assert_eq!(rollback(&r, 1000, &w.paths).unwrap(), 0);
        assert_eq!(head(&dir), old);
        assert_eq!(w.log(), "onetwoone");
        assert!(
            r.calls
                .borrow()
                .iter()
                .any(|c| c == "qs -c wernixshell -n -d")
        );
    }

    #[test]
    fn rollback_keeps_uncommitted_work() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        w.items(&[("shell", &dir, "true", true)]);
        commit(&seed, "other", "base");
        git(&seed, &["push", "-q", "origin", "HEAD"]);
        w.run(&TestRunner::default());
        let new = w.push(&seed, "file", "two");
        w.run(&TestRunner::default());
        // A conflicting change: refused, nothing moves.
        std::fs::write(dir.join("file"), "unsaved").unwrap();
        assert!(rollback(&TestRunner::default(), 1000, &w.paths).is_err());
        assert_eq!(head(&dir), new);
        assert_eq!(
            std::fs::read_to_string(dir.join("file")).unwrap(),
            "unsaved"
        );
        // An unrelated change survives the rollback.
        git(&dir, &["checkout", "-q", "file"]);
        std::fs::write(dir.join("other"), "unsaved").unwrap();
        assert_eq!(rollback(&TestRunner::default(), 1000, &w.paths).unwrap(), 0);
        assert_ne!(head(&dir), new);
        assert_eq!(
            std::fs::read_to_string(dir.join("other")).unwrap(),
            "unsaved"
        );
    }

    #[test]
    fn rollback_refuses_after_new_commits() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        w.items(&[("shell", &dir, "true", true)]);
        w.run(&TestRunner::default());
        w.push(&seed, "file", "two");
        w.run(&TestRunner::default());
        let mine = commit(&dir, "mine", "local");
        assert!(rollback(&TestRunner::default(), 1000, &w.paths).is_err());
        assert_eq!(head(&dir), mine);
    }

    #[test]
    fn root_is_refused() {
        let w = World::new();
        let r = TestRunner::default();
        assert!(update(&r, 0, true, &w.paths, true).is_err());
        assert!(rollback(&r, 0, &w.paths).is_err());
        assert!(r.calls.borrow().is_empty());
        assert!(!w.paths.config_dir.exists());
    }

    #[test]
    fn default_items_cover_only_clones_that_exist() {
        let w = World::new();
        std::fs::create_dir_all(w.paths.home.join("code/wernixshell/monitor")).unwrap();
        let names: Vec<_> = load_items(&w.paths)
            .unwrap()
            .into_iter()
            .map(|i| i.name)
            .collect();
        assert_eq!(names, ["wernixshell", "monitor"]);
        assert!(w.paths.config_dir.join("items.json").is_file());
    }

    const RELEASE: &str = r#"{"assets":[
      {"name":"linux-wernix-v3-7.3.9.arch1-2-x86_64.pkg.tar.zst","browser_download_url":"https://github.com/Aion-Mythos/WernixOS-kernel/releases/download/t/k"},
      {"name":"linux-wernix-v3-headers-7.3.9.arch1-2-x86_64.pkg.tar.zst","browser_download_url":"https://github.com/Aion-Mythos/WernixOS-kernel/releases/download/t/h"},
      {"name":"linux-wernix-v4-7.3.9.arch1-2-x86_64.pkg.tar.zst","browser_download_url":"https://github.com/Aion-Mythos/WernixOS-kernel/releases/download/t/v4"}]}"#;

    #[test]
    fn kernel_downloads_the_installed_flavour() {
        let w = World::new();
        w.items(&[]);
        let r = TestRunner {
            installed: "linux-wernix-v3 7.3.8.arch1-1\n",
            release: RELEASE,
            ..Default::default()
        };
        assert_eq!(w.run(&r), 0);
        let calls = r.calls.borrow().join("\n");
        assert!(calls.contains("sudo pacman -U --noconfirm"), "{calls}");
        assert!(calls.contains("linux-wernix-v3-headers-7.3.9") && !calls.contains("v4"));
    }

    #[test]
    fn old_kernel_package_is_never_switched() {
        let w = World::new();
        w.items(&[]);
        let r = TestRunner {
            installed: "kernel-wernixOS 7.3.4-273\n",
            release: RELEASE,
            ..Default::default()
        };
        assert_eq!(w.run(&r), 0);
        assert!(
            !r.calls
                .borrow()
                .iter()
                .any(|c| c.starts_with("curl") || c.starts_with("sudo"))
        );
    }
}
