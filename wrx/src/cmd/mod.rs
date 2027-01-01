pub mod letmeripp;
pub mod tools;

use crate::cli::Commands;
use crate::daemon::{self, Request};
use crate::paths::Paths;
use crate::pkg::{self, PkgOp};
use crate::runner::Runner;
use crate::{cheat, get, update};
use anyhow::Result;

/// Everything a command needs; built once in `main`.
pub struct Ctx<'a> {
    pub runner: &'a dyn Runner,
    pub euid: u32,
    /// The root daemon is running (its socket exists).
    pub daemon: bool,
}

/// Dispatch a parsed command; returns the process exit code.
pub fn run(ctx: &Ctx, cmd: Commands) -> Result<i32> {
    // yay talks to the AUR; its IPv6 path resets connections on this network.
    if ctx.daemon
        && ctx.euid != 0
        && matches!(
            cmd,
            Commands::Install { .. }
                | Commands::Search { .. }
                | Commands::Update { .. }
                | Commands::Get { thing: Some(_) }
                | Commands::Letmeripp { .. }
        )
    {
        let _ = daemon::call_quiet(&Request::AurIpv4);
    }
    let pkg =
        |op, items: &[String], yes| pkg::run(ctx.runner, ctx.euid, ctx.daemon, op, items, yes);
    match cmd {
        Commands::Install { pkgs, yes } => pkg(PkgOp::Install, &pkgs, yes),
        Commands::Remove { pkgs, yes } => pkg(PkgOp::Remove, &pkgs, yes),
        Commands::Search { term } => pkg(PkgOp::Search, &[term], false),
        Commands::Shell { op } => tools::shell(ctx.runner, op),
        Commands::Services => tools::services(ctx.runner),
        Commands::Boot => tools::boot(ctx.runner),
        Commands::Why { pkg } => tools::why(ctx.runner, &pkg),
        Commands::Info { pkg } => tools::info(ctx.runner, &pkg),
        Commands::Owns { what } => tools::owns(ctx.runner, &what),
        Commands::Big => tools::big(ctx.runner),
        Commands::Log => tools::log(),
        Commands::Undo => tools::undo(ctx.runner, ctx.euid, ctx.daemon),
        Commands::Clean => tools::clean(
            ctx.runner,
            ctx.euid,
            ctx.daemon,
            &Paths::from_system()?.home,
        ),
        Commands::Try { pkg } => tools::try_out(ctx.runner, ctx.euid, ctx.daemon, &pkg),
        Commands::Hold { pkg } => {
            tools::set_held(&Paths::from_system()?.config_dir.join("held"), &pkg, true)?;
            println!(
                "{pkg} is held: wrx update skips it. Arch does not support partial upgrades, so unhold it soon."
            );
            Ok(0)
        }
        Commands::Unhold { pkg } => {
            tools::set_held(&Paths::from_system()?.config_dir.join("held"), &pkg, false)?;
            Ok(0)
        }
        Commands::Update { check: true, .. } => tools::check_updates(ctx.runner),
        Commands::Update { yes, .. } => {
            pkg::refuse_root(ctx.euid)?;
            tools::warnings_before(ctx.runner);
            let since = tools::log_length();
            // A way back first. Without one (no btrfs, no password) the update still runs.
            if ctx.daemon && !matches!(daemon::call(&Request::AutoSnap), Ok(0)) {
                eprintln!("warning: no snapshot was taken before this update");
            }
            let paths = Paths::from_system()?;
            let code = update::update(ctx.runner, ctx.euid, ctx.daemon, &paths, yes)?;
            tools::notes_after(since);
            Ok(code)
        }
        Commands::Rollback => update::rollback(ctx.runner, ctx.euid, &Paths::from_system()?),
        Commands::Get { thing } => get::run(ctx.runner, ctx.euid, ctx.daemon, thing.as_deref()),
        Commands::Cheat => {
            print!("{}", cheat::text());
            Ok(0)
        }
        Commands::Snap { name } => daemon::call(&Request::Snap { name }),
        Commands::Snaps { size: false } => daemon::call(&Request::Snaps),
        Commands::Snaps { size: true } => daemon::call(&Request::Sizes),
        Commands::Unsnap { name } => daemon::call(&Request::Unsnap { name }),
        Commands::Diff { name } => daemon::call(&Request::Diff { name }),
        Commands::Restore { name, file } => {
            // the daemon has another working directory
            let file = std::path::absolute(file)?.display().to_string();
            daemon::call(&Request::Restore { name, file })
        }
        Commands::Fallback { name } => daemon::call(&Request::Fallback { name }),
        Commands::Letmeripp { nvidia, yes } => {
            letmeripp::run(ctx.runner, ctx.euid, ctx.daemon, nvidia, yes)
        }
        Commands::Daemon => daemon::run_daemon().map(|()| 0),
    }
}
