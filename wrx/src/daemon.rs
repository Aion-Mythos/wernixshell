//! `wrx daemon`: the root half of wrx, plus the client side.
//!
//! The daemon listens on a unix socket (group `wheel` only) and does the few
//! things that need root: pacman, btrfs snapshots, enabling multilib. yay and
//! makepkg refuse root, so yay runs as the user with `--sudo wrx-root`;
//! that shim forwards each `pacman ...` call here. Everything that changes the
//! system goes through polkit (`pkcheck`, see `action_for`), which prompts
//! through the desktop's polkit agent.

use crate::runner::{Runner, SystemRunner};
use crate::snap;
use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};
use std::io::{BufRead, Read, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::Path;
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex};

pub const SOCKET: &str = "/run/wrx.sock";
const TRAILER: &str = "\u{1}wrx-exit:";
const PACMAN_CONF: &str = "/etc/pacman.conf";

#[derive(Serialize, Deserialize, Debug, PartialEq)]
#[serde(tag = "op", rename_all = "lowercase")]
pub enum Request {
    Pacman {
        args: Vec<String>,
    },
    Snap {
        name: String,
    },
    Snaps,
    Fallback {
        name: String,
    },
    Multilib,
    Unsnap {
        name: String,
    },
    AutoSnap,
    Sizes,
    Diff {
        name: String,
    },
    Restore {
        name: String,
        file: String,
    },
    /// Make yay use IPv4 for the AUR (its IPv6 path resets connections here).
    AurIpv4,
}

// ---------- pacman argument checking (daemon side) ----------

/// Accept only the pacman invocations yay makes; anything else is refused.
/// Long options are an allowlist (no `--root`, `--config`, `--overwrite`, ...),
/// `-U` takes only absolute package-file paths (no URLs). Returns the polkit
/// action the call needs; no pacman call that gets through here is free.
pub fn check_pacman(args: &[String]) -> Result<&'static str, String> {
    let mut ops = String::new();
    let mut pkgs: Vec<&str> = Vec::new();
    let mut it = args.iter().map(String::as_str);
    while let Some(a) = it.next() {
        match a {
            // yay adds `--config /etc/pacman.conf` and `--` to every call.
            "--" => {
                pkgs.extend(it.by_ref());
                break;
            }
            "--config" => {
                if it.next() != Some("/etc/pacman.conf") {
                    return Err("only --config /etc/pacman.conf is allowed".into());
                }
            }
            "--needed" | "--noconfirm" | "--asdeps" | "--asexplicit" | "--noprogressbar" => {}
            // held packages (`wrx hold`): names only, comma separated
            "--ignore" => {
                let ok = |b: u8| b.is_ascii_alphanumeric() || b"@._+-,".contains(&b);
                if !it.next().is_some_and(|v| v.bytes().all(ok)) {
                    return Err("bad --ignore".into());
                }
            }
            "--sysupgrade" => ops.push('u'),
            "--refresh" => ops.push('y'),
            "--color" => {
                if !matches!(it.next(), Some("auto" | "always" | "never")) {
                    return Err("bad --color".into());
                }
            }
            "--ask" => {
                if !it
                    .next()
                    .is_some_and(|n| n.bytes().all(|b| b.is_ascii_digit()))
                {
                    return Err("bad --ask".into());
                }
            }
            _ if a.starts_with("--") => return Err(format!("option {a} is not allowed")),
            _ if a.starts_with('-') && a.len() > 1 => {
                for c in a[1..].chars() {
                    if !"SURDnsuyw".contains(c) {
                        return Err(format!("option -{c} is not allowed"));
                    }
                    ops.push(c);
                }
            }
            _ => pkgs.push(a),
        }
    }
    let main: Vec<char> = ops.chars().filter(|c| "SURD".contains(*c)).collect();
    let [op] = main.as_slice() else {
        return Err("exactly one of -S -U -R -D is required".into());
    };
    for p in &pkgs {
        let ok = if *op == 'U' {
            p.starts_with('/') && !p.contains("..") && p.contains(".pkg.tar")
        } else {
            !p.is_empty()
                && p.bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b"@._+-/".contains(&b))
        };
        if !ok {
            return Err(format!("argument '{p}' is not allowed"));
        }
    }
    Ok(match op {
        'R' => "org.wrx.remove",
        'U' => "org.wrx.install-file",
        'S' if ops.contains(['u', 'y']) => "org.wrx.update",
        _ => "org.wrx.install",
    })
}

/// The polkit action a request needs, or None when anyone on the socket may make
/// it: listing snapshot names, and the AUR IPv4 route (one fixed host).
pub fn action_for(req: &Request) -> Result<Option<&'static str>, String> {
    Ok(match req {
        Request::Pacman { args } => Some(check_pacman(args)?),
        Request::Snap { name } if name.starts_with(snap::AUTO) => {
            return Err(format!(
                "names starting with '{}' are for automatic snapshots",
                snap::AUTO
            ));
        }
        Request::Snap { .. } | Request::AutoSnap => Some("org.wrx.snapshot"),
        Request::Unsnap { .. } => Some("org.wrx.unsnap"),
        Request::Restore { .. } => Some("org.wrx.restore"),
        Request::Fallback { .. } => Some("org.wrx.fallback"),
        Request::Multilib => Some("org.wrx.multilib"),
        Request::Snaps | Request::Sizes | Request::Diff { .. } | Request::AurIpv4 => None,
    })
}

// ---------- AUR over IPv4 ----------

const AUR_HOST: &str = "aur.archlinux.org";

/// `ip` commands that blackhole the IPv6 addresses in `addrs`: a connect to a
/// blackholed address fails at once, so Go (yay) falls straight back to IPv4.
fn aur_routes(addrs: &[std::net::SocketAddr]) -> Vec<Vec<String>> {
    let mut seen = Vec::new();
    for a in addrs {
        if let std::net::IpAddr::V6(v6) = a.ip()
            && !seen.contains(&v6)
        {
            seen.push(v6);
        }
    }
    seen.iter()
        .map(|a| {
            ["ip", "-6", "route", "replace", "blackhole"]
                .iter()
                .map(|s| s.to_string())
                .chain([format!("{a}/128")])
                .collect()
        })
        .collect()
}

fn route_aur_ipv4(r: &dyn Runner) -> Result<String> {
    use std::net::ToSocketAddrs;
    let addrs: Vec<_> = (AUR_HOST, 443)
        .to_socket_addrs()
        .with_context(|| format!("resolving {AUR_HOST}"))?
        .collect();
    let cmds = aur_routes(&addrs);
    for c in &cmds {
        r.output(&c.iter().map(String::as_str).collect::<Vec<_>>(), None)?;
    }
    Ok(format!(
        "{AUR_HOST}: {} IPv6 address(es) routed away, IPv4 is used",
        cmds.len()
    ))
}

// ---------- multilib ----------

pub fn multilib_enabled(conf: &str) -> bool {
    conf.lines().any(|l| l.trim() == "[multilib]")
}

/// `conf` with [multilib] switched on; None when it already is.
pub fn with_multilib(conf: &str) -> Option<String> {
    if multilib_enabled(conf) {
        return None;
    }
    let mut out = Vec::new();
    let (mut found, mut pending) = (false, false);
    for l in conf.lines() {
        let t = l.trim();
        if t == "#[multilib]" {
            (found, pending) = (true, true);
            out.push("[multilib]".to_string());
        } else if pending && t.starts_with("#Include") {
            pending = false;
            out.push(t.trim_start_matches('#').to_string());
        } else {
            out.push(l.to_string());
        }
    }
    if !found {
        out.push("\n[multilib]\nInclude = /etc/pacman.d/mirrorlist".into());
    }
    Some(out.join("\n") + "\n")
}

fn enable_multilib(conf: &Path) -> Result<String> {
    let text = std::fs::read_to_string(conf)?;
    let Some(new) = with_multilib(&text) else {
        return Ok("multilib is already enabled".into());
    };
    let bak = conf.with_extension("conf.wrx.bak");
    if !bak.exists() {
        std::fs::copy(conf, &bak)?;
    }
    let tmp = conf.with_extension("conf.wrx-tmp");
    std::fs::write(&tmp, new)?;
    std::fs::rename(&tmp, conf)?;
    Ok(format!("multilib enabled (backup: {})", bak.display()))
}

// ---------- server ----------

struct Peer {
    pid: i32,
    uid: u32,
}

fn peer(s: &UnixStream) -> Result<Peer> {
    use std::os::fd::AsRawFd;
    let mut cred: libc::ucred = unsafe { std::mem::zeroed() };
    let mut len = std::mem::size_of::<libc::ucred>() as libc::socklen_t;
    // SAFETY: valid fd, and `cred`/`len` point to correctly sized storage.
    let rc = unsafe {
        libc::getsockopt(
            s.as_raw_fd(),
            libc::SOL_SOCKET,
            libc::SO_PEERCRED,
            (&raw mut cred).cast(),
            &mut len,
        )
    };
    if rc != 0 {
        bail!("SO_PEERCRED: {}", std::io::Error::last_os_error());
    }
    Ok(Peer {
        pid: cred.pid,
        uid: cred.uid,
    })
}

/// Field 22 (starttime) of /proc/<pid>/stat; polkit uses it to pin the process.
fn start_time(stat: &str) -> Option<&str> {
    // The command name can contain spaces; the fields after it cannot.
    stat.rsplit_once(')')?.1.split_whitespace().nth(19)
}

fn pkcheck_args(action: &str, p: &Peer, start: &str) -> Vec<String> {
    [
        "--action-id",
        action,
        "--process",
        &format!("{},{start},{}", p.pid, p.uid),
        "--allow-user-interaction",
    ]
    .map(String::from)
    .to_vec()
}

fn authorize(action: &str, p: &Peer) -> Result<()> {
    let stat = std::fs::read_to_string(format!("/proc/{}/stat", p.pid))?;
    let start = start_time(&stat).context("cannot read the caller's start time")?;
    let args = pkcheck_args(action, p, start);
    let mut cmd = vec!["pkcheck"];
    cmd.extend(args.iter().map(String::as_str));
    if SystemRunner.run_quiet_env(&cmd, &[])? != 0 {
        bail!("not authorized for {action} (is a polkit agent running?)");
    }
    Ok(())
}

/// The daemon has no terminal to ask on (yay or `wrx remove` already did),
/// so pacman always gets --noconfirm. It goes first: after `--` it'd be a package.
fn pacman_argv(args: &[String]) -> Vec<String> {
    let mut v = vec!["--noconfirm".to_string()];
    v.extend(args.iter().cloned());
    v
}

fn run_pacman(args: &[String], out: &UnixStream) -> Result<i32> {
    let mut c = Command::new("pacman");
    c.args(pacman_argv(args));
    let status = c
        .stdin(Stdio::null())
        .stdout(Stdio::from(std::os::fd::OwnedFd::from(out.try_clone()?)))
        .stderr(Stdio::from(std::os::fd::OwnedFd::from(out.try_clone()?)))
        .status()
        .context("running pacman")?;
    Ok(status.code().unwrap_or(1))
}

fn handle(mut s: UnixStream, lock: &Mutex<()>) {
    let code = match dispatch(&mut s, lock) {
        Ok(c) => c,
        Err(e) => {
            let _ = writeln!(s, "error: {e:#}");
            1
        }
    };
    let _ = writeln!(s, "{TRAILER}{code}");
}

fn dispatch(s: &mut UnixStream, lock: &Mutex<()>) -> Result<i32> {
    let p = peer(s)?;
    let mut line = String::new();
    std::io::BufReader::new(s.try_clone()?.take(64 * 1024)).read_line(&mut line)?;
    let req: Request = serde_json::from_str(&line).context("bad request")?;
    if let Some(action) = action_for(&req).map_err(anyhow::Error::msg)? {
        authorize(action, &p)?;
    }
    let _g = lock.lock().unwrap_or_else(|e| e.into_inner());
    let r = SystemRunner;
    let l = snap::Layout {
        boot: Path::new("/boot"),
        mnt: Path::new("/run/wrx/top"),
        live_root: Path::new("/"),
    };
    let msg = match &req {
        Request::Pacman { args } => return run_pacman(args, s),
        Request::Snap { name } => snap::create(&r, &l, name)?,
        Request::Snaps => snap::list(&r, &l)?,
        Request::Fallback { name } => {
            snap::fallback(&r, &l, name, &crate::timefmt::now("%Y%m%d%H%M%S"))?
        }
        Request::Unsnap { name } => snap::delete(&r, &l, name)?,
        Request::AutoSnap => snap::auto(&r, &l, &crate::timefmt::now("%Y%m%d-%H%M%S"))?,
        Request::Sizes => snap::sizes(&r, &l)?,
        Request::Diff { name } => snap::diff(&r, &l, name)?,
        Request::Restore { name, file } => {
            snap::restore(&r, &l, name, file, &crate::timefmt::now("%Y%m%d%H%M%S"))?
        }
        Request::Multilib => enable_multilib(Path::new(PACMAN_CONF))?,
        Request::AurIpv4 => route_aur_ipv4(&r)?,
    };
    writeln!(s, "{msg}")?;
    Ok(0)
}

pub fn run_daemon() -> Result<()> {
    // SAFETY: geteuid has no preconditions.
    if unsafe { libc::geteuid() } != 0 {
        bail!("the daemon must run as root (systemctl enable --now wrxd)");
    }
    let wheel = wheel_gid()?;
    let _ = std::fs::remove_file(SOCKET);
    let l = UnixListener::bind(SOCKET).with_context(|| format!("binding {SOCKET}"))?;
    secure_socket(wheel)?;
    eprintln!("wrxd listening on {SOCKET}");
    let lock = Arc::new(Mutex::new(()));
    for conn in l.incoming() {
        let Ok(conn) = conn else { continue };
        let lock = Arc::clone(&lock);
        std::thread::spawn(move || handle(conn, &lock));
    }
    Ok(())
}

fn wheel_gid() -> Result<libc::gid_t> {
    // SAFETY: getgrnam gets a valid C string; the result is read at once, single-threaded here.
    unsafe {
        let g = libc::getgrnam(c"wheel".as_ptr());
        if g.is_null() {
            bail!("group 'wheel' not found");
        }
        Ok((*g).gr_gid)
    }
}

/// root:wheel 0660 so only wheel members can talk to the daemon.
fn secure_socket(gid: libc::gid_t) -> Result<()> {
    use std::os::unix::fs::PermissionsExt;
    std::os::unix::fs::chown(SOCKET, Some(0), Some(gid))?;
    std::fs::set_permissions(SOCKET, std::fs::Permissions::from_mode(0o660))?;
    Ok(())
}

// ---------- client ----------

pub fn available() -> bool {
    Path::new(SOCKET).exists()
}

/// Copy `from` to `out` until EOF, holding back the end so the exit trailer
/// never reaches `out`; returns the exit code the daemon reported.
pub fn pump(mut from: impl Read, out: &mut impl Write) -> Result<i32> {
    const HOLD: usize = 32;
    let (mut buf, mut chunk) = (Vec::new(), [0u8; 8192]);
    loop {
        let n = from.read(&mut chunk)?;
        if n == 0 {
            break;
        }
        buf.extend_from_slice(&chunk[..n]);
        if buf.len() > HOLD {
            let keep = buf.len() - HOLD;
            out.write_all(&buf[..keep])?;
            out.flush()?;
            buf.drain(..keep);
        }
    }
    let text = String::from_utf8_lossy(&buf);
    let Some(i) = text.rfind(TRAILER) else {
        out.write_all(&buf)?;
        bail!("the daemon closed the connection without a result");
    };
    out.write_all(text[..i].as_bytes())?;
    text[i + TRAILER.len()..]
        .trim()
        .parse()
        .context("bad exit code from the daemon")
}

fn send(req: &Request, out: &mut impl Write) -> Result<i32> {
    let mut s = UnixStream::connect(SOCKET).with_context(|| {
        format!("cannot reach the wrx daemon at {SOCKET}; run: sudo systemctl enable --now wrxd")
    })?;
    writeln!(s, "{}", serde_json::to_string(req)?)?;
    pump(s, out)
}

pub fn call(req: &Request) -> Result<i32> {
    send(req, &mut std::io::stdout())
}

/// Like `call`, but prints nothing.
pub fn call_quiet(req: &Request) -> Result<i32> {
    send(req, &mut std::io::sink())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn a(v: &[&str]) -> Vec<String> {
        v.iter().map(|x| x.to_string()).collect()
    }

    #[test]
    fn every_package_change_needs_authorization() {
        for (args, action) in [
            (
                &["-S", "--needed", "steam", "extra/foo"][..],
                "org.wrx.install",
            ),
            (&["-S", "--ask", "4", "lib32-mesa"], "org.wrx.install"),
            (&["-D", "--asdeps", "lib32-mesa"], "org.wrx.install"),
            (
                &["-U", "/home/u/.cache/yay/x/x-1-1-x86_64.pkg.tar.zst"],
                "org.wrx.install-file",
            ),
            (&["-Rns", "foo"], "org.wrx.remove"),
            (&["-Syu"], "org.wrx.update"),
            (&["-S", "-y"], "org.wrx.update"),
            (
                &["--sysupgrade", "-S", "--color", "always"],
                "org.wrx.update",
            ),
        ] {
            assert_eq!(check_pacman(&a(args)), Ok(action), "{args:?}");
        }
    }

    #[test]
    fn only_reading_and_the_aur_route_need_no_authorization() {
        let name = || "x".to_string();
        for (req, action) in [
            (Request::Snaps, None),
            (Request::AurIpv4, None),
            (Request::Snap { name: name() }, Some("org.wrx.snapshot")),
            (Request::Fallback { name: name() }, Some("org.wrx.fallback")),
            (Request::Multilib, Some("org.wrx.multilib")),
            (
                Request::Pacman {
                    args: a(&["-S", "x"]),
                },
                Some("org.wrx.install"),
            ),
        ] {
            assert_eq!(action_for(&req), Ok(action), "{req:?}");
        }
        assert!(action_for(&Request::Pacman { args: a(&["-Q"]) }).is_err());
    }

    #[test]
    fn every_action_is_in_the_polkit_policy() {
        let policy = include_str!("../packaging/org.wrx.policy");
        for id in [
            "install",
            "install-file",
            "remove",
            "update",
            "snapshot",
            "fallback",
            "multilib",
            "unsnap",
            "restore",
        ] {
            assert!(
                policy.contains(&format!("<action id=\"org.wrx.{id}\">")),
                "{id}"
            );
        }
    }

    #[test]
    fn polkit_is_told_the_callers_user_too() {
        // pid and start time alone can name a different process after a pid is reused
        let args = pkcheck_args("org.wrx.install", &Peer { pid: 42, uid: 1000 }, "999");
        assert_eq!(
            args[..4],
            ["--action-id", "org.wrx.install", "--process", "42,999,1000"]
        );
    }

    #[test]
    fn noconfirm_comes_before_the_separator() {
        let argv = pacman_argv(&a(&[
            "-S",
            "-y",
            "--config",
            "/etc/pacman.conf",
            "--",
            "foo",
        ]));
        assert_eq!(argv[0], "--noconfirm");
        assert_eq!(argv.iter().position(|x| x == "--noconfirm"), Some(0));
        assert!(argv.iter().position(|x| x == "--").unwrap() > 0);
    }

    #[test]
    fn yays_real_invocations() {
        // Captured from yay 13 with `--sudo echo`.
        assert_eq!(
            check_pacman(&a(&[
                "-S",
                "-y",
                "--noconfirm",
                "--config",
                "/etc/pacman.conf",
                "--"
            ])),
            Ok("org.wrx.update")
        );
        assert_eq!(
            check_pacman(&a(&[
                "-S",
                "--noconfirm",
                "--needed",
                "--config",
                "/etc/pacman.conf",
                "--",
                "steam",
                "lib32-mesa"
            ])),
            Ok("org.wrx.install")
        );
        assert_eq!(
            check_pacman(&a(&[
                "-R",
                "-s",
                "-n",
                "--noconfirm",
                "--config",
                "/etc/pacman.conf",
                "--",
                "lib32-mesa"
            ])),
            Ok("org.wrx.remove")
        );
        // Anything after `--` is still checked as a package argument.
        assert!(check_pacman(&a(&["-S", "--", "a;b"])).is_err());
        assert!(check_pacman(&a(&["-U", "--", "https://x/y.pkg.tar.zst"])).is_err());
        assert!(check_pacman(&a(&["-S", "--config", "/tmp/evil.conf", "--", "foo"])).is_err());
    }

    #[test]
    fn dangerous_invocations_are_refused() {
        for bad in [
            &["-S", "--root", "/mnt", "foo"][..],
            &["-S", "--config", "/tmp/evil.conf", "foo"],
            &["-S", "--overwrite", "*", "foo"],
            &["-U", "https://evil.example/x.pkg.tar.zst"],
            &["-U", "/tmp/../etc/x.pkg.tar.zst"],
            &["-U", "relative.pkg.tar.zst"],
            &["-S", "foo;rm"],
            &["-Sc"],
            &["-Q"],
            &["foo"],
            &["-S", "-R", "foo"],
            &["-S", "--color", "rm"],
        ] {
            assert!(check_pacman(&a(bad)).is_err(), "{bad:?}");
        }
    }

    #[test]
    fn only_ipv6_addresses_get_blackholed() {
        let addrs: Vec<std::net::SocketAddr> = vec![
            "209.126.35.78:443".parse().unwrap(),
            "[2604:cac0:a104:d::2]:443".parse().unwrap(),
            "[2604:cac0:a104:d::2]:80".parse().unwrap(), // same address, other port
        ];
        assert_eq!(
            aur_routes(&addrs),
            [[
                "ip",
                "-6",
                "route",
                "replace",
                "blackhole",
                "2604:cac0:a104:d::2/128"
            ]]
        );
        assert!(aur_routes(&addrs[..1]).is_empty());
    }

    #[test]
    fn multilib_edit() {
        let conf = "[extra]\nInclude = x\n\n#[multilib]\n#Include = /etc/pacman.d/mirrorlist\n";
        let new = with_multilib(conf).unwrap();
        assert!(
            new.contains("\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n"),
            "{new}"
        );
        assert!(with_multilib(&new).is_none() && multilib_enabled(&new));
        // No commented block at all: one is appended.
        let appended = with_multilib("[core]\nInclude = x\n").unwrap();
        assert!(appended.ends_with("[multilib]\nInclude = /etc/pacman.d/mirrorlist\n"));
    }

    #[test]
    fn multilib_file_backup_and_noop() {
        let t = tempfile::tempdir().unwrap();
        let f = t.path().join("pacman.conf");
        std::fs::write(&f, "#[multilib]\n#Include = /etc/pacman.d/mirrorlist\n").unwrap();
        assert!(enable_multilib(&f).unwrap().starts_with("multilib enabled"));
        assert!(t.path().join("pacman.conf.wrx.bak").is_file());
        assert_eq!(enable_multilib(&f).unwrap(), "multilib is already enabled");
    }

    #[test]
    fn start_time_skips_odd_command_names() {
        let stat = "123 (my) cmd) S 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 9999 20";
        assert_eq!(start_time(stat), Some("9999"));
    }

    #[test]
    fn pump_strips_trailer_and_returns_code() {
        let mut data = b"progress \r50%\nall done\n".to_vec();
        data.extend_from_slice(format!("{TRAILER}7\n").as_bytes());
        let mut out = Vec::new();
        assert_eq!(pump(&data[..], &mut out).unwrap(), 7);
        assert_eq!(out, b"progress \r50%\nall done\n");
        // Long output (more than the held-back tail) is passed through whole.
        let mut big = vec![b'x'; 100_000];
        big.extend_from_slice(format!("{TRAILER}0\n").as_bytes());
        let mut out = Vec::new();
        assert_eq!(pump(&big[..], &mut out).unwrap(), 0);
        assert_eq!(out.len(), 100_000);
        // No trailer: an error, but the output is still shown.
        let mut out = Vec::new();
        assert!(pump(&b"cut off"[..], &mut out).is_err());
        assert_eq!(out, b"cut off");
    }

    #[test]
    fn refused_request_over_a_real_socket() {
        let t = tempfile::tempdir().unwrap();
        let sock = t.path().join("s.sock");
        let l = UnixListener::bind(&sock).unwrap();
        let srv = std::thread::spawn(move || {
            let (conn, _) = l.accept().unwrap();
            handle(conn, &Mutex::new(()));
        });
        let mut c = UnixStream::connect(&sock).unwrap();
        writeln!(c, r#"{{"op":"pacman","args":["-S","--root","/x","foo"]}}"#).unwrap();
        let mut out = Vec::new();
        assert_eq!(pump(c, &mut out).unwrap(), 1);
        assert!(String::from_utf8_lossy(&out).contains("--root is not allowed"));
        srv.join().unwrap();
    }

    #[test]
    fn request_roundtrips() {
        let r = Request::Pacman {
            args: a(&["-S", "x"]),
        };
        let j = serde_json::to_string(&r).unwrap();
        assert_eq!(j, r#"{"op":"pacman","args":["-S","x"]}"#);
        assert_eq!(serde_json::from_str::<Request>(&j).unwrap(), r);
        assert_eq!(
            serde_json::from_str::<Request>(r#"{"op":"snaps"}"#).unwrap(),
            Request::Snaps
        );
    }
}
