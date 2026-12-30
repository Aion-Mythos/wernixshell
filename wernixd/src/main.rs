use std::sync::atomic::{AtomicBool, Ordering};
use wernixd::{client, config::Config, engine::Engine, logger, paths, server};

static STOP: AtomicBool = AtomicBool::new(false);

extern "C" fn on_signal(_: libc::c_int) {
    STOP.store(true, Ordering::SeqCst);
}

const HELP: &str = "wernixd - file-indexing daemon behind Quick (Wernix Shell)

USAGE:
    wernixd [--foreground]        run the daemon (as a systemd user service, or by hand)
    wernixd search [-n N] [--kind any|file|dir] [--json] <query...>
    wernixd status [--json]
    wernixd reindex
    wernixd --version | --help

The CLI commands talk to the running daemon over $XDG_RUNTIME_DIR/wernixd.sock.
Set WERNIXD_LOG=error|warn|info|debug|trace to change the log level.";

fn daemon(foreground: bool) -> i32 {
    // SAFETY: geteuid has no preconditions.
    if unsafe { libc::geteuid() } == 0 {
        eprintln!("wernixd: refusing to run as root; run it as your own user (systemctl --user)");
        return 1;
    }
    logger::init(if foreground {
        log::LevelFilter::Debug
    } else {
        log::LevelFilter::Info
    });
    // SAFETY: umask only changes this process' file-creation mask. Everything we create is private.
    unsafe { libc::umask(0o077) };
    let cfg = match Config::load(&paths::config_file()) {
        Ok(c) => c,
        Err(e) => {
            log::warn!("{}: {e}; using defaults", paths::config_file().display());
            Config::default()
        }
    };
    let sock = paths::socket_path();
    let listener = match server::bind(&sock) {
        Ok(l) => l,
        Err(e) => {
            eprintln!("wernixd: cannot bind {}: {e}", sock.display());
            return 1;
        }
    };
    // SAFETY: the handler only stores to an atomic. No SA_RESTART needed: poll() returns EINTR anyway.
    unsafe {
        libc::signal(libc::SIGTERM, on_signal as *const () as libc::sighandler_t);
        libc::signal(libc::SIGINT, on_signal as *const () as libc::sighandler_t);
        libc::signal(libc::SIGPIPE, libc::SIG_IGN);
    }
    log::info!(
        "wernixd {} listening on {}",
        wernixd::engine::VERSION,
        sock.display()
    );
    let engine = Engine::start(cfg);
    server::serve(engine.clone(), listener, &|| STOP.load(Ordering::SeqCst));
    log::info!("shutting down");
    engine.stop();
    let _ = std::fs::remove_file(&sock);
    0
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let code = match args.first().map(String::as_str) {
        None | Some("--foreground") | Some("-f") | Some("daemon") => {
            daemon(args.first().is_some_and(|a| a != "daemon"))
        }
        Some("--help") | Some("-h") | Some("help") => {
            println!("{HELP}");
            0
        }
        Some("--version") | Some("-V") => {
            println!("wernixd {}", wernixd::engine::VERSION);
            0
        }
        Some(c @ ("search" | "status" | "reindex")) => match client::run(c, &args[1..]) {
            Ok(()) => 0,
            Err(e) => {
                eprintln!("wernixd: {e}");
                1
            }
        },
        Some(other) => {
            eprintln!("wernixd: unknown argument {other:?}\n\n{HELP}");
            2
        }
    };
    std::process::exit(code);
}
