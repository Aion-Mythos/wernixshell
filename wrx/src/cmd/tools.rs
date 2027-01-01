//! Package questions and chores that need no daemon of their own.

use crate::pkg::{self, PkgOp};
use crate::runner::Runner;
use anyhow::{Context, Result, bail};
use std::path::{Path, PathBuf};

const PACMAN_LOG: &str = "/var/log/pacman.log";

fn text(r: &dyn Runner, cmd: &[&str]) -> Result<String> {
    // LC_ALL so the field names are the English ones that are read here.
    let cmd = [&["env", "LC_ALL=C"], cmd].concat();
    Ok(String::from_utf8_lossy(&r.output(&cmd, None)?).into_owned())
}

/// A field of `pacman -Qi`, with its continuation lines.
fn field(qi: &str, name: &str) -> String {
    let mut lines = qi.lines().skip_while(|l| !l.starts_with(name));
    let first = lines
        .next()
        .and_then(|l| l.split_once(':'))
        .map_or("", |v| v.1);
    let rest = lines.take_while(|l| l.starts_with(' '));
    std::iter::once(first)
        .chain(rest)
        .flat_map(str::split_whitespace)
        .collect::<Vec<_>>()
        .join(" ")
}

pub fn why(r: &dyn Runner, pkg: &str) -> Result<i32> {
    let qi = text(r, &["pacman", "-Qi", "--", pkg])?;
    println!("Installed because: {}", field(&qi, "Install Reason"));
    println!("Needed by:         {}", field(&qi, "Required By"));
    println!("Optional for:      {}", field(&qi, "Optional For"));
    Ok(0)
}

pub fn info(r: &dyn Runner, pkg: &str) -> Result<i32> {
    let code = r.status(&["yay", "-Si", "--", pkg])?;
    match text(r, &["pacman", "-Q", "--", pkg]) {
        Ok(v) => println!("Installed: {}", v.trim()),
        Err(_) => println!("Installed: no"),
    }
    Ok(code)
}

fn find_on_path(name: &str, path: &str) -> Option<PathBuf> {
    std::env::split_paths(path)
        .map(|d| d.join(name))
        .find(|p| p.is_file())
}

pub fn owns(r: &dyn Runner, what: &str) -> Result<i32> {
    let file = if what.contains('/') {
        PathBuf::from(what)
    } else {
        find_on_path(what, &std::env::var("PATH").unwrap_or_default())
            .with_context(|| format!("no command '{what}' on your PATH"))?
    };
    r.status(&["pacman", "-Qo", "--", &file.display().to_string()])
}

/// (bytes, name) of the `n` largest packages.
fn biggest(qi: &str, n: usize) -> Vec<(u64, String)> {
    let mut all = Vec::new();
    let mut name = String::new();
    for line in qi.lines() {
        let Some((key, value)) = line.split_once(':') else {
            continue;
        };
        match key.trim() {
            "Name" => name = value.trim().to_string(),
            "Installed Size" => {
                let mut v = value.split_whitespace();
                let size: f64 = v.next().and_then(|x| x.parse().ok()).unwrap_or(0.0);
                let unit = match v.next() {
                    Some("KiB") => 1u64 << 10,
                    Some("MiB") => 1 << 20,
                    Some("GiB") => 1 << 30,
                    _ => 1,
                };
                all.push(((size * unit as f64) as u64, name.clone()));
            }
            _ => {}
        }
    }
    all.sort_by(|a, b| b.cmp(a));
    all.truncate(n);
    all
}

pub fn big(r: &dyn Runner) -> Result<i32> {
    for (bytes, name) in biggest(&text(r, &["pacman", "-Qi"])?, 20) {
        println!("{:>9.1} MiB  {name}", bytes as f64 / f64::from(1 << 20));
    }
    Ok(0)
}

/// `(time, "installed x (1-1)")` for each package change in pacman's log.
fn alpm(log: &str) -> impl Iterator<Item = (&str, &str)> {
    log.lines().filter_map(|l| {
        let (time, rest) = l.strip_prefix('[')?.split_once("] [ALPM] ")?;
        Some((time, rest))
    })
}

fn is_change(what: &str) -> bool {
    ["installed ", "removed ", "upgraded ", "downgraded "]
        .iter()
        .any(|k| what.starts_with(k))
}

fn history(log: &str, n: usize) -> Vec<String> {
    let all: Vec<_> = alpm(log)
        .filter(|(_, w)| is_change(w))
        .map(|(t, w)| format!("{}  {w}", t.get(..16).unwrap_or(t).replace('T', " ")))
        .collect();
    all[all.len().saturating_sub(n)..].to_vec()
}

fn read_log() -> Result<String> {
    std::fs::read_to_string(PACMAN_LOG).with_context(|| format!("reading {PACMAN_LOG}"))
}

pub fn log() -> Result<i32> {
    for line in history(&read_log()?, 40) {
        println!("{line}");
    }
    Ok(0)
}

#[derive(Debug, PartialEq)]
enum Undo {
    /// The last change installed these.
    Remove(Vec<String>),
    /// The last change removed these.
    Install(Vec<String>),
}

fn last_change(log: &str) -> Option<Undo> {
    let (mut last, mut added, mut gone) = (None, Vec::new(), Vec::new());
    for (_, what) in alpm(log) {
        let mut w = what.split_whitespace();
        match (w.next(), w.next()) {
            (Some("transaction"), Some("started")) => {
                added.clear();
                gone.clear();
            }
            (Some("transaction"), Some("completed")) => {
                if !added.is_empty() {
                    last = Some(Undo::Remove(added.clone()));
                } else if !gone.is_empty() {
                    last = Some(Undo::Install(gone.clone()));
                }
            }
            (Some("installed"), Some(p)) => added.push(p.to_string()),
            (Some("removed"), Some(p)) => gone.push(p.to_string()),
            _ => {}
        }
    }
    last
}

pub fn undo(r: &dyn Runner, euid: u32, daemon: bool) -> Result<i32> {
    let (op, pkgs, verb) = match last_change(&read_log()?) {
        Some(Undo::Remove(p)) => (PkgOp::Remove, p, "remove"),
        Some(Undo::Install(p)) => (PkgOp::Install, p, "install again"),
        None => bail!("no install or removal to undo"),
    };
    // pacman or yay shows the list and asks
    println!("This will {verb}: {}", pkgs.join(" "));
    pkg::run(r, euid, daemon, op, &pkgs, false)
}

fn confirm(question: &str) -> Result<bool> {
    print!("{question} [y/N] ");
    std::io::Write::flush(&mut std::io::stdout())?;
    let mut answer = String::new();
    std::io::stdin().read_line(&mut answer)?;
    Ok(answer.trim().eq_ignore_ascii_case("y"))
}

pub fn clean(r: &dyn Runner, euid: u32, daemon: bool, home: &Path) -> Result<i32> {
    pkg::refuse_root(euid)?;
    // pacman -Qdtq fails when there are no orphans
    let orphans: Vec<String> = text(r, &["pacman", "-Qdtq"])
        .unwrap_or_default()
        .split_whitespace()
        .map(String::from)
        .collect();
    if orphans.is_empty() {
        println!("No unused packages.");
    } else {
        pkg::run(r, euid, daemon, PkgOp::Remove, &orphans, false)?;
    }
    // Old package files. The daemon does not take -Sc, so this one asks sudo.
    r.status(&["sudo", "pacman", "-Sc"])?;
    let build = home.join(".cache/yay");
    if build.is_dir()
        && confirm(&format!(
            "Delete the AUR build files in {}?",
            build.display()
        ))?
    {
        std::fs::remove_dir_all(&build)?;
    }
    Ok(0)
}

/// Install, open a shell, and remove again when that shell exits.
pub fn try_out(r: &dyn Runner, euid: u32, daemon: bool, name: &str) -> Result<i32> {
    pkg::refuse_root(euid)?;
    if r.status(&["pacman", "-Qq", "--", name])? == 0 {
        bail!("{name} is already installed, so it would not be removed again");
    }
    let items = [name.to_string()];
    let code = pkg::run(r, euid, daemon, PkgOp::Install, &items, false)?;
    if code != 0 {
        return Ok(code);
    }
    println!("{name} is installed. Try it in this shell; type 'exit' to remove it.");
    r.status(&[&std::env::var("SHELL").unwrap_or_else(|_| "sh".into())])?;
    pkg::run(r, euid, daemon, PkgOp::Remove, &items, false)
}

/// The packages `wrx update` leaves alone, one per line.
pub fn held(file: &Path) -> Vec<String> {
    std::fs::read_to_string(file)
        .unwrap_or_default()
        .split_whitespace()
        .map(String::from)
        .collect()
}

pub fn set_held(file: &Path, name: &str, hold: bool) -> Result<()> {
    let ok = |b: u8| b.is_ascii_alphanumeric() || b"@._+-".contains(&b);
    if name.is_empty() || name.starts_with('-') || !name.bytes().all(ok) {
        bail!("'{name}' is not a package name");
    }
    let mut all = held(file);
    all.retain(|p| p != name);
    if hold {
        all.push(name.to_string());
    }
    if let Some(dir) = file.parent() {
        std::fs::create_dir_all(dir)?;
    }
    std::fs::write(file, all.join("\n"))?;
    Ok(())
}

/// Config files pacman set aside instead of overwriting yours.
pub fn pacnew(log: &str) -> Vec<String> {
    alpm(log)
        .filter_map(|(_, w)| w.split_once(" installed as "))
        .map(|(_, f)| f.trim().to_string())
        .filter(|f| f.ends_with(".pacnew"))
        .collect()
}

/// Things worth knowing before an update: space and battery.
pub fn warnings_before(r: &dyn Runner) {
    if let Ok(df) = text(r, &["df", "-Pk", "/"])
        && let Some(free) = df.lines().nth(1).and_then(|l| l.split_whitespace().nth(3))
        && free.parse::<u64>().is_ok_and(|k| k < 5 << 20)
    {
        eprintln!("warning: less than 5 GiB free on /");
    }
    let Ok(supplies) = std::fs::read_dir("/sys/class/power_supply") else {
        return;
    };
    for s in supplies.flatten() {
        let read = |f: &str| std::fs::read_to_string(s.path().join(f)).unwrap_or_default();
        if read("status").trim() == "Discharging"
            && read("capacity").trim().parse::<u8>().is_ok_and(|c| c < 25)
        {
            eprintln!("warning: the battery is low; plug in before updating");
        }
    }
}

/// What is left to do after an update. `since` is the log's length before it.
pub fn notes_after(since: usize) {
    let log = read_log().unwrap_or_default();
    for f in pacnew(log.get(since..).unwrap_or_default()) {
        println!("New config file to merge: {f}");
    }
    let running = std::fs::read_to_string("/proc/sys/kernel/osrelease").unwrap_or_default();
    let modules = Path::new("/usr/lib/modules");
    if modules.is_dir() && !running.is_empty() && !modules.join(running.trim()).is_dir() {
        println!("The kernel was updated: restart the computer.");
    }
}

pub fn log_length() -> usize {
    read_log().map_or(0, |l| l.len())
}

#[derive(Debug, Clone, Copy, clap::ValueEnum)]
pub enum ShellOp {
    Restart,
    Stop,
    Log,
}

pub fn shell(r: &dyn Runner, op: ShellOp) -> Result<i32> {
    if matches!(op, ShellOp::Log) {
        return r.status(&["qs", "-c", "wernixshell", "log"]);
    }
    // Killing the shell that holds the lock strands the screen. Unknown counts as locked.
    let locked = r
        .output(&["hyprctl", "-j", "locked"], None)
        .ok()
        .and_then(|out| serde_json::from_slice::<serde_json::Value>(&out).ok())
        .and_then(|v| v["locked"].as_bool());
    if locked != Some(false) {
        bail!("the screen is locked, or Hyprland did not say; the shell is left running");
    }
    let code = r.status(&["qs", "-c", "wernixshell", "kill"])?;
    if matches!(op, ShellOp::Stop) {
        return Ok(code);
    }
    // From Hyprland, so the new shell does not inherit this terminal.
    r.status(&[
        "hyprctl",
        "dispatch",
        r#"hl.dsp.exec_cmd("qs -c wernixshell -n -d")"#,
    ])
}

/// Whether each of Wernix's daemons is running.
pub fn services(r: &dyn Runner) -> Result<i32> {
    for (scope, unit) in [
        ("--system", "wrxd"),
        ("--system", "pbd"),
        ("--user", "pbd-agent"),
        ("--user", "wernixd"),
        ("--user", "wernix-monitor-record"),
    ] {
        print!("{unit:<24}");
        std::io::Write::flush(&mut std::io::stdout())?;
        // is-active prints the state and fails for anything but "active"
        r.status(&["systemctl", scope, "is-active", unit])?;
    }
    Ok(0)
}

/// What made the last start slow, and what failed.
pub fn boot(r: &dyn Runner) -> Result<i32> {
    println!("Slowest at start:");
    let blame = text(r, &["systemd-analyze", "blame", "--no-pager"])?;
    for line in blame.lines().take(10) {
        println!("{line}");
    }
    println!("\nFailed:");
    r.status(&["systemctl", "--failed", "--no-pager"])
}

/// List waiting updates and change nothing.
pub fn check_updates(r: &dyn Runner) -> Result<i32> {
    // checkupdates (pacman-contrib) looks at fresh lists without touching yours.
    if text(r, &["checkupdates", "--version"]).is_ok() {
        r.status(&["checkupdates"])?;
    } else {
        println!("Without pacman-contrib this list is from the last sync.");
        r.status(&["pacman", "-Qu"])?;
    }
    r.status(&["yay", "-Qua"])?;
    Ok(0)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::runner::FakeRunner;

    const LOG: &str = "\
[2027-01-01T10:00:00+0000] [PACMAN] Running 'pacman -S a'
[2027-01-01T10:00:01+0000] [ALPM] transaction started
[2027-01-01T10:00:02+0000] [ALPM] installed a (1.0-1)
[2027-01-01T10:00:02+0000] [ALPM] installed liba (2-1)
[2027-01-01T10:00:03+0000] [ALPM] transaction completed
[2027-01-01T11:00:01+0000] [ALPM] transaction started
[2027-01-01T11:00:02+0000] [ALPM] upgraded b (1-1 -> 2-1)
[2027-01-01T11:00:02+0000] [ALPM] warning: /etc/b.conf installed as /etc/b.conf.pacnew
[2027-01-01T11:00:03+0000] [ALPM] transaction completed
";

    #[test]
    fn the_biggest_packages_come_first() {
        let qi = "Name            : small\nInstalled Size  : 12.00 KiB\n\nName            : huge\nInstalled Size  : 1.50 GiB\n\nName            : mid\nInstalled Size  : 30.00 MiB\n";
        let names: Vec<_> = biggest(qi, 2).into_iter().map(|p| p.1).collect();
        assert_eq!(names, ["huge", "mid"]);
    }

    #[test]
    fn the_log_lists_changes_only() {
        let lines = history(LOG, 10);
        assert_eq!(lines.len(), 3);
        assert_eq!(lines[0], "2027-01-01 10:00  installed a (1.0-1)");
    }

    #[test]
    fn undo_reverses_the_last_install_or_remove_not_an_upgrade() {
        assert_eq!(
            last_change(LOG),
            Some(Undo::Remove(vec!["a".into(), "liba".into()]))
        );
        let removed = format!(
            "{LOG}[x] [ALPM] transaction started\n[x] [ALPM] removed c (1-1)\n[x] [ALPM] transaction completed\n"
        );
        assert_eq!(last_change(&removed), Some(Undo::Install(vec!["c".into()])));
        // a transaction that never finished is not undone
        let cut = format!("{LOG}[x] [ALPM] transaction started\n[x] [ALPM] removed c (1-1)\n");
        assert_eq!(last_change(&cut), last_change(LOG));
        assert_eq!(last_change(""), None);
    }

    #[test]
    fn new_config_files_are_named() {
        assert_eq!(pacnew(LOG), ["/etc/b.conf.pacnew"]);
    }

    #[test]
    fn why_says_what_needs_a_package() {
        assert_eq!(
            field(
                "Name : x\nRequired By     : a  b\n                  c\nOptional For : None\n",
                "Required By"
            ),
            "a b c"
        );
    }

    #[test]
    fn a_command_is_found_on_the_path() {
        let t = tempfile::tempdir().unwrap();
        std::fs::write(t.path().join("tool"), "").unwrap();
        let path = t.path().display().to_string();
        assert_eq!(find_on_path("tool", &path), Some(t.path().join("tool")));
        assert_eq!(find_on_path("nope", &path), None);
    }

    #[test]
    fn a_package_that_was_already_there_is_not_removed_after_trying_it() {
        let r = FakeRunner::default();
        r.push_status(0); // pacman -Qq: it is installed
        assert!(try_out(&r, 1000, false, "x").is_err());
        assert_eq!(r.calls().len(), 1);
    }

    #[test]
    fn the_shell_is_not_stopped_under_a_locked_screen() {
        let r = FakeRunner::default();
        r.push_output(br#"{"locked":true}"#.to_vec());
        assert!(shell(&r, ShellOp::Stop).is_err());
        assert_eq!(r.calls().len(), 1);
    }

    #[test]
    fn held_packages_are_remembered() {
        let t = tempfile::tempdir().unwrap();
        let f = t.path().join("held");
        assert!(held(&f).is_empty());
        set_held(&f, "linux", true).unwrap();
        set_held(&f, "linux", true).unwrap();
        set_held(&f, "mesa", true).unwrap();
        set_held(&f, "linux", false).unwrap();
        assert_eq!(held(&f), ["mesa"]);
        assert!(set_held(&f, "a,b", true).is_err());
    }
}
