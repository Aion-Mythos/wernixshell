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

/// Everything that is installed by pacman comes from one package, built from the shell's clone.
/// Build folders and the package go to `dist/` there; `$noconfirm` answers pacman under `-y`.
const PACKAGE: (&str, &str, &str, bool) = (
    "package",
    "~/code/wernixshell",
    "bash packaging/build-package.sh && sudo pacman -U $noconfirm \"$(ls -t dist/wernixshell-*.pkg.tar.zst | head -1)\"",
    false,
);

/// Only a commit with this file builds the single package. An older one builds the shell alone, and installing that
/// would remove wrx and pbd.
const PACKAGE_MARK: &str = "packaging/wernixshell.install";

/// name, folder, install command, restart the shell
const DEFAULTS: [(&str, &str, &str, bool); 4] = [
    ("wernixshell", "~/code/wernixshell", "true", true),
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
    PACKAGE,
];

/// The commands earlier versions wrote for what is now inside the package. An item that still has one is dropped and
/// `package` takes its place; a command the user changed is theirs and stays.
const OLD_DEFAULTS: [(&str, &str); 5] = [
    (
        "wernixd",
        "cargo install --locked --force --path . --root ~/.local && systemctl --user try-restart wernixd",
    ),
    (
        "pbd",
        "bash ../packaging/build-package.sh && sudo pacman -U $noconfirm \"$(ls -t ../dist/pbd-[0-9]*.pkg.tar.zst | head -1)\"",
    ),
    (
        "monitor",
        "PATH=\"$HOME/.local/blood:$PATH\" ./build.sh && systemctl --user try-restart wernix-monitor-record",
    ),
    (
        "exts",
        "cargo install --locked --force --path . --root ~/.local",
    ),
    (
        "wrx",
        "cd packaging && c=~/.cache/wrx/makepkg && BUILDDIR=$c PKGDEST=$c SRCDEST=$c makepkg -sfi $noconfirm",
    ),
];

fn item(&(name, dir, install, restart_shell): &(&str, &str, &str, bool)) -> Item {
    Item {
        name: name.into(),
        dir: dir.into(),
        install: install.into(),
        restart_shell,
    }
}

/// What the old items built into `~/.local/bin`. It comes before `/usr/bin` in PATH, so it would hide the package's.
fn stale_copies(home: &Path) -> Vec<&'static str> {
    ["exts", "wernixd", "wernix-monitor"]
        .into_iter()
        .filter(|name| home.join(".local/bin").join(name).exists())
        .collect()
}

/// Replace the old separate items by `package`. True if the list changed.
fn migrate(items: &mut Vec<Item>) -> bool {
    let is_old = |i: &Item| OLD_DEFAULTS.contains(&(i.name.as_str(), i.install.as_str()));
    // The old items sat one folder below the clone, wherever the user keeps it.
    let Some(clone) = items.iter().filter(|i| is_old(i)).find_map(|i| {
        let (clone, _) = i.dir.trim_end_matches('/').rsplit_once('/')?;
        Some(clone.to_string())
    }) else {
        return false;
    };
    items.retain(|i| !is_old(i));
    if !items.iter().any(|i| i.name == PACKAGE.0) {
        items.push(Item {
            dir: clone,
            ..item(&PACKAGE)
        });
    }
    println!(
        "wrx, pbd and the other projects are now one package, wernixshell. It takes the place of the separate \
         ones: say yes when pacman asks, so run this first update without -y."
    );
    true
}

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
        Ok(b) => {
            let mut items: Vec<Item> =
                serde_json::from_slice(&b).with_context(|| format!("bad {}", file.display()))?;
            if migrate(&mut items) {
                let old = stale_copies(&p.home);
                if !old.is_empty() {
                    println!(
                        "Old copies in ~/.local/bin hide the packaged programs. Remove them with: rm {}",
                        old.iter()
                            .map(|n| format!("~/.local/bin/{n}"))
                            .collect::<Vec<_>>()
                            .join(" ")
                    );
                }
                if let Err(e) = write_json(&file, &items) {
                    eprintln!("warning: {e:#}");
                }
            }
            Ok(items)
        }
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => {
            let items: Vec<Item> = DEFAULTS
                .iter()
                .filter(|d| expand(d.1, &p.home).is_dir())
                .map(item)
                .collect();
            match write_json(&file, &items) {
                Ok(()) => println!("Wrote the project list to {}", file.display()),
                Err(e) => eprintln!("warning: {e:#}"),
            }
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

/// What happened to a clone this run; every item in it shares the answer.
#[derive(Clone)]
enum Pulled {
    Ready,
    Skipped(String),
    Failed(String),
}

/// Fast-forward the clone. An error is a git check that could not be made.
fn pull(r: &dyn Runner, dir: &str) -> Result<Pulled> {
    // Fails on a detached HEAD, which is also what a rebase in progress looks like.
    let Ok(branch) = git_line(r, dir, &["symbolic-ref", "-q", "HEAD"]) else {
        return Ok(Pulled::Skipped(format!(
            "{dir} is not on a branch (detached HEAD or rebase?)"
        )));
    };
    // No upstream: build what is there.
    if git_line(r, dir, &["for-each-ref", "--format=%(upstream)", &branch])?.is_empty() {
        return Ok(Pulled::Ready);
    }
    if r.status(&git(dir, &["fetch", "--quiet"]))? != 0 {
        return Ok(Pulled::Failed("git fetch failed".into()));
    }
    // git itself refuses when the clone diverged or local changes would be overwritten.
    let merge = ["merge", "--ff-only", "--no-autostash", "--quiet", "@{u}"];
    if r.status(&git(dir, &merge))? != 0 {
        return Ok(Pulled::Skipped(format!(
            "cannot fast-forward {dir} (diverged, or local changes in the way)"
        )));
    }
    Ok(Pulled::Ready)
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
    let mut log = vec!["log", "-1", "--format=%H", "--", "."];
    // The package is the whole clone; words alone are no reason to compile it all again.
    if *name == PACKAGE.0 {
        log.extend([":(exclude)docs", ":(exclude,glob)**/*.md"]);
    }
    let version = git_line(r, dir, &log)?;
    if version.is_empty() {
        s.skipped
            .push(format!("{name}: nothing committed in {dir}"));
        return Ok(false);
    }
    if built.map.get(name) == Some(&version) {
        return Ok(false);
    }
    println!(":: {name}");
    // Forgotten until it succeeds: a half-done install must be redone, even after a rollback.
    if built.map.remove(name).is_some() {
        write_json(&built.file, &built.map)?;
    }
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

/// Exists from the moment the shell's files change until it has been restarted.
fn restart_marker(p: &Paths) -> PathBuf {
    p.state_dir.join("restart-pending")
}

fn shell_running(r: &dyn Runner) -> Result<bool> {
    // `qs list` exits 0 either way; only a running instance gives a JSON list.
    let out = r.output(&["qs", "-c", "wernixshell", "list", "-j"], None)?;
    Ok(out.trim_ascii_start().starts_with(b"[{"))
}

/// Poll for up to five seconds.
fn wait_shell(r: &dyn Runner, running: bool) -> Result<bool> {
    for _ in 0..50 {
        if shell_running(r)? == running {
            return Ok(true);
        }
        if !cfg!(test) {
            std::thread::sleep(std::time::Duration::from_millis(100));
        }
    }
    Ok(false)
}

/// `Ok(true)`: nothing is left to restart.
fn try_restart(r: &dyn Runner, s: &mut Summary) -> Result<bool> {
    // Killing the shell that holds the lock strands the screen. Unknown counts as locked.
    let locked = r
        .output(&["hyprctl", "-j", "locked"], None)
        .ok()
        .and_then(|out| serde_json::from_slice::<serde_json::Value>(&out).ok())
        .and_then(|v| v["locked"].as_bool());
    if locked != Some(false) {
        s.skipped.push(
            "shell restart: the screen is locked, or Hyprland did not say; the next update does it"
                .into(),
        );
        return Ok(false);
    }
    // From a TTY or with the shell closed there is nothing to restart.
    if !shell_running(r)? {
        s.skipped.push("shell restart: it is not running".into());
        return Ok(true);
    }
    r.run_quiet_env(&["qs", "-c", "wernixshell", "kill"], &[])?;
    if !wait_shell(r, false)? {
        bail!("the old shell did not stop");
    }
    // From Hyprland, not from this terminal: a shell that inherits "no new privileges" cannot unlock.
    let start = r#"hl.dsp.exec_cmd("qs -c wernixshell -n -d")"#;
    if r.status(&["hyprctl", "dispatch", start])? != 0 || !wait_shell(r, true)? {
        bail!(
            "it did not start; run: hyprctl dispatch 'hl.dsp.exec_cmd(\"qs -c wernixshell -n -d\")'"
        );
    }
    Ok(true)
}

fn restart_shell(r: &dyn Runner, p: &Paths, s: &mut Summary) {
    match try_restart(r, s) {
        Ok(true) => {
            let _ = std::fs::remove_file(restart_marker(p));
        }
        Ok(false) => {}
        Err(e) => s.failed.push(format!("shell restart: {e:#}")),
    }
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

/// Remember where the shell was, if it is somewhere new, and that it needs a restart.
fn mark_moved(r: &dyn Runner, p: &Paths, dir: &str, before: &str) -> Result<()> {
    let after = head(r, dir).context("cannot read the shell's commit")?;
    // The second test: a subfolder or merge can give a last-built commit that is not HEAD.
    if before == after || git_line(r, dir, &["log", "-1", "--format=%H", "--", "."])? == before {
        return Ok(());
    }
    let saved = Saved {
        dir: dir.into(),
        before: before.into(),
        after,
    };
    write_json(&p.state_dir.join("rollback.json"), &saved)?;
    write_json(&restart_marker(p), &true)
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

    let mut built = Built::load(p);
    // The shell's clone and the commit a rollback would return to, read before anything changes.
    let shell = items.iter().find(|i| i.restart_shell).and_then(|i| {
        let dir = expand(&i.dir, &p.home).display().to_string();
        let top = git_line(r, &dir, &["rev-parse", "--show-toplevel"]).ok()?;
        let before = match built.map.get(&i.name) {
            Some(commit) => commit.clone(),
            None => head(r, &dir)?,
        };
        Some((top, dir, before))
    });
    let mut pulled: BTreeMap<String, Pulled> = BTreeMap::new();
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
        let top = match git_line(r, &dir, &["rev-parse", "--show-toplevel"]) {
            Ok(top) => top,
            Err(e) => {
                s.skipped
                    .push(format!("{name}: no git clone in {dir} ({e:#})"));
                return;
            }
        };
        let state = match pulled.get(&top) {
            Some(state) => state.clone(),
            None => {
                let state = pull(r, &dir).unwrap_or_else(|e| {
                    Pulled::Skipped(format!("git check failed in {dir}: {e:#}"))
                });
                // Saved now: a run killed during a build must still be able to go back.
                if let Some((shell_top, shell_dir, before)) = &shell
                    && *shell_top == top
                    && matches!(state, Pulled::Ready)
                    && let Err(e) = mark_moved(r, p, shell_dir, before)
                {
                    s.failed.push(format!("rollback point: {e:#}"));
                }
                pulled.insert(top, state.clone());
                state
            }
        };
        match state {
            Pulled::Skipped(why) => s.skipped.push(format!("{name}: {why}")),
            Pulled::Failed(why) => s.failed.push(format!("{name}: {why}")),
            Pulled::Ready => match build(r, item, &dir, yes, &mut built, s) {
                Ok(true) if item.restart_shell => {
                    *restart = true;
                    if let Err(e) = write_json(&restart_marker(p), &true) {
                        s.failed.push(format!("{name}: {e:#}"));
                    }
                }
                Ok(_) => {}
                Err(e) => s.failed.push(format!("{name}: {e:#}")),
            },
        }
    };
    // The package goes last: it holds wrx, and everything else runs with the version that was started.
    let (own, others): (Vec<&Item>, Vec<&Item>) = items.iter().partition(|i| i.name == PACKAGE.0);
    for item in others {
        item_step(item, &mut s, &mut restart);
    }
    if let Err(e) = kernel(r, p, yes, &mut s) {
        s.failed.push(format!("kernel: {e:#}"));
    }
    for item in own {
        item_step(item, &mut s, &mut restart);
    }
    // After the package: a packaged shell runs the files it installs.
    if restart || restart_marker(p).exists() {
        restart_shell(r, p, &mut s);
    }
    let code = s.finish();
    if s.updated.iter().any(|n| n == PACKAGE.0) {
        println!(
            "the package was updated; restart its daemons: sudo systemctl restart wrxd && \
             systemctl --user try-restart wernixd wernix-monitor-record"
        );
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
        println!("Left {}", saved.after);
        if let Err(e) = write_json(&restart_marker(p), &true) {
            eprintln!("warning: {e:#}");
        }
    }
    let mut s = Summary::default();
    let mut built = Built::load(p);
    let mut restart = false;
    let (own, others): (Vec<&Item>, Vec<&Item>) = items.iter().partition(|i| i.name == PACKAGE.0);
    let mark = format!("{}:{PACKAGE_MARK}", saved.before);
    let has_package = r
        .output(&git(&saved.dir, &["cat-file", "-t", &mark]), None)
        .is_ok();
    for item in others.into_iter().chain(own) {
        let dir = expand(&item.dir, &p.home);
        if !dir.starts_with(&saved.dir) || !dir.is_dir() {
            continue;
        }
        if item.name == PACKAGE.0 && !has_package {
            s.skipped.push(
                "package: that commit is from before the single package, so what is installed stays"
                    .into(),
            );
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
    if restart || restart_marker(p).exists() {
        restart_shell(r, p, &mut s);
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
        locked: bool,
        /// No shell is running.
        down: std::cell::Cell<bool>,
        /// The shell does not come back after being started.
        no_start: bool,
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
                if cmd.starts_with(&["hyprctl", "dispatch"]) {
                    self.down.set(self.no_start);
                }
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
                    "hyprctl" => format!("{{\"locked\": {}}}", self.locked).into(),
                    "qs" if !self.down.get() => b"[{}]".to_vec(),
                    _ => Vec::new(),
                });
            }
            SystemRunner.output(cmd, stdin)
        }
        fn run_quiet_env(&self, cmd: &[&str], env: &[(&str, &str)]) -> Result<i32> {
            if self.fake(cmd) {
                if cmd.ends_with(&["kill"]) {
                    self.down.set(true);
                }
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

    const START: &str = r#"hyprctl dispatch hl.dsp.exec_cmd("qs -c wernixshell -n -d")"#;

    fn restarted(r: &TestRunner) -> bool {
        r.calls.borrow().iter().any(|c| c == START)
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
    fn pulls_builds_once_the_package_last_and_then_restarts_the_shell() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let (wrx, _) = w.clone("wrx");
        w.items(&[
            ("package", &wrx, &w.say("package"), false),
            ("shell", &dir, &w.say("shell"), true),
        ]);
        let new = w.push(&seed, "file", "two");
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        assert_eq!(head(&dir), new);
        assert_eq!(w.log(), "shell\npackage\n");
        let calls = r.calls.borrow().clone();
        assert_eq!(calls[0], "yay -Syu --noconfirm");
        let restart = calls.iter().position(|c| c == START).unwrap();
        // the package holds the shell's files too, so the shell starts again after it
        assert!(restart > calls.iter().rposition(|c| c.starts_with("sh ")).unwrap());
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        assert_eq!(w.log(), "shell\npackage\n");
        assert!(!restarted(&r));
    }

    fn names(w: &World) -> Vec<String> {
        load_items(&w.paths)
            .unwrap()
            .into_iter()
            .map(|i| i.name)
            .collect()
    }

    #[test]
    fn old_separate_package_items_become_one() {
        let w = World::new();
        let p = Path::new("~/x");
        let old: Vec<(&str, &Path, &str, bool)> = OLD_DEFAULTS
            .iter()
            .map(|&(name, install)| (name, p, install, false))
            .chain([("oyster", p, "mine", false)])
            .collect();
        assert_eq!(
            old.len(),
            6,
            "wernixd, pbd, monitor, exts, wrx and the user's own"
        );
        w.items(&old);
        assert_eq!(names(&w), ["oyster", "package"]);
        // saved, so the next run reads the same list
        let saved = std::fs::read_to_string(w.paths.config_dir.join("items.json")).unwrap();
        assert!(
            saved.contains("\"package\"") && !saved.contains("\"pbd\""),
            "{saved}"
        );
    }

    #[test]
    fn the_old_wrx_command_still_has_something_to_build() {
        // An installed wrx runs `cd packaging && makepkg` in this folder; that is how the new one reaches it.
        assert!(
            Path::new(env!("CARGO_MANIFEST_DIR"))
                .join("packaging/PKGBUILD")
                .is_file()
        );
    }

    #[test]
    fn the_package_is_built_where_the_old_items_were() {
        let w = World::new();
        let wrx = OLD_DEFAULTS.iter().find(|d| d.0 == "wrx").unwrap();
        w.items(&[(
            wrx.0,
            Path::new("~/.config/quickshell/wernixshell/wrx"),
            wrx.1,
            false,
        )]);
        assert_eq!(
            load_items(&w.paths).unwrap()[0].dir,
            "~/.config/quickshell/wernixshell"
        );
    }

    #[test]
    fn rollback_leaves_the_package_alone_before_there_was_one() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let say = w.say("package");
        w.items(&[
            ("package", &dir, &say, false),
            ("shell", &dir, "true", true),
        ]);
        w.run(&TestRunner::default());
        // the update that brings the single package
        std::fs::create_dir_all(seed.join("packaging")).unwrap();
        w.push(&seed, PACKAGE_MARK, "hooks");
        w.run(&TestRunner::default());
        let built = w.log();
        assert_eq!(rollback(&TestRunner::default(), 1000, &w.paths).unwrap(), 0);
        assert_eq!(w.log(), built, "building there would remove wrx and pbd");
    }

    #[test]
    fn a_docs_only_commit_does_not_rebuild_the_package() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        w.items(&[("package", &dir, &w.say("package"), false)]);
        w.run(&TestRunner::default());
        w.push(&seed, "README.md", "words");
        std::fs::create_dir_all(seed.join("docs")).unwrap();
        w.push(&seed, "docs/a", "more words");
        w.run(&TestRunner::default());
        assert_eq!(w.log(), "package\n");
        w.push(&seed, "file", "code");
        w.run(&TestRunner::default());
        assert_eq!(w.log(), "package\npackage\n");
    }

    #[test]
    fn old_copies_that_would_hide_the_packaged_ones_are_named() {
        let w = World::new();
        assert!(stale_copies(&w.paths.home).is_empty());
        let bin = w.paths.home.join(".local/bin");
        std::fs::create_dir_all(&bin).unwrap();
        std::fs::write(bin.join("exts"), "").unwrap();
        std::fs::write(bin.join("oyster"), "").unwrap();
        assert_eq!(stale_copies(&w.paths.home), ["exts"]);
    }

    #[test]
    fn an_edited_command_is_kept() {
        let w = World::new();
        w.items(&[("pbd", Path::new("~/x"), "my own build", false)]);
        assert_eq!(names(&w), ["pbd"]);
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
    fn unrelated_edit_is_updated_and_kept() {
        let w = World::new();
        let (dir, seed) = w.clone("a");
        w.items(&[("a", &dir, &w.say("a"), false)]);
        let new = w.push(&seed, "other", "two");
        std::fs::write(dir.join("file"), "unsaved").unwrap();
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(head(&dir), new);
        assert_eq!(
            std::fs::read_to_string(dir.join("file")).unwrap(),
            "unsaved"
        );
        assert_eq!(w.log(), "a\n");
    }

    #[test]
    fn detached_head_is_skipped() {
        let w = World::new();
        let (dir, _) = w.clone("a");
        w.items(&[("a", &dir, &w.say("a"), false)]);
        git(&dir, &["checkout", "-q", "--detach"]);
        assert_eq!(w.run(&TestRunner::default()), 0);
        assert_eq!(w.log(), "");
    }

    #[test]
    fn each_clone_is_fetched_once() {
        let w = World::new();
        let (dir, _) = w.clone("a");
        std::fs::create_dir(dir.join("sub")).unwrap();
        commit(&dir, "sub/x", "x");
        w.items(&[
            ("a", &dir, "true", false),
            ("b", &dir.join("sub"), "true", false),
            ("wrx", &dir, "true", false),
        ]);
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        let calls = r.calls.borrow();
        assert_eq!(calls.iter().filter(|c| c.contains(" fetch ")).count(), 1);
    }

    #[test]
    fn rollback_works_after_local_commits() {
        let w = World::new();
        let (dir, _) = w.clone("shell");
        w.items(&[("shell", &dir, "true", true)]);
        w.run(&TestRunner::default());
        let old = head(&dir);
        commit(&dir, "mine", "local");
        w.run(&TestRunner::default());
        assert_eq!(rollback(&TestRunner::default(), 1000, &w.paths).unwrap(), 0);
        assert_eq!(head(&dir), old);
    }

    #[test]
    fn rollback_point_and_restart_are_saved_before_any_build() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        std::fs::create_dir(seed.join("sub")).unwrap();
        w.push(&seed, "sub/x", "x");
        let sub = dir.join("sub");
        let state = w.paths.state_dir.display().to_string();
        // "slow" runs before the shell item, so a run killed in it never reaches the shell.
        let check = format!("test -e '{state}/rollback.json' && test -e '{state}/restart-pending'");
        w.items(&[("shell", &dir, "true", true)]);
        w.run(&TestRunner::default());
        w.items(&[("slow", &sub, &check, false), ("shell", &dir, "true", true)]);
        w.push(&seed, "sub/x", "y");
        assert_eq!(w.run(&TestRunner::default()), 0);
    }

    #[test]
    fn half_failed_install_is_rebuilt_on_rollback() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let cmd = format!(
            "cat file >> '{}' && ! grep -q two file",
            w.at("log").display()
        );
        w.items(&[("shell", &dir, &cmd, true)]);
        assert_eq!(w.run(&TestRunner::default()), 0);
        w.push(&seed, "file", "two");
        assert_eq!(w.run(&TestRunner::default()), 1);
        assert_eq!(rollback(&TestRunner::default(), 1000, &w.paths).unwrap(), 0);
        assert_eq!(w.log(), "onetwoone");
    }

    #[test]
    fn locked_screen_is_not_restarted_until_a_later_run() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        w.items(&[("shell", &dir, "true", true)]);
        w.push(&seed, "file", "two");
        let r = TestRunner {
            locked: true,
            ..Default::default()
        };
        assert_eq!(w.run(&r), 0);
        assert!(!restarted(&r));
        assert!(!r.calls.borrow().iter().any(|c| c.ends_with("kill")));
        let r = TestRunner::default();
        assert_eq!(w.run(&r), 0);
        assert!(restarted(&r));
        let r = TestRunner::default();
        w.run(&r);
        assert!(!restarted(&r));
    }

    #[test]
    fn shell_that_does_not_come_back_is_a_failure() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        w.items(&[("shell", &dir, "true", true)]);
        w.push(&seed, "file", "two");
        let r = TestRunner {
            no_start: true,
            ..Default::default()
        };
        assert_eq!(w.run(&r), 1);
    }

    #[test]
    fn save_error_does_not_stop_the_rest() {
        let w = World::new();
        let (dir, seed) = w.clone("shell");
        let (other, _) = w.clone("other");
        w.items(&[
            ("shell", &dir, "true", true),
            ("other", &other, &w.say("other"), false),
        ]);
        w.push(&seed, "file", "two");
        std::fs::create_dir_all(w.paths.state_dir.join("rollback.json")).unwrap();
        assert_eq!(w.run(&TestRunner::default()), 1);
        assert_eq!(w.log(), "other\n");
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
        assert!(r.calls.borrow().iter().any(|c| c == START));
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
        std::fs::create_dir_all(w.paths.home.join("code/wernixshell")).unwrap();
        assert_eq!(names(&w), ["wernixshell", "package"]);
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
