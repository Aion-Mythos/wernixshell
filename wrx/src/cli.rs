use clap::{Parser, Subcommand};

#[derive(Debug, Parser)]
#[command(
    name = "wrx",
    version,
    disable_version_flag = true,
    about = "System manager that comes with Wernix Shell",
    arg_required_else_help = true
)]
pub struct Cli {
    /// print the current version
    #[arg(short = 'v', long = "version", action = clap::ArgAction::Version)]
    version: Option<bool>,

    #[command(subcommand)]
    pub command: Commands,
}

#[derive(Debug, Subcommand)]
pub enum Commands {
    /// install packages
    Install {
        #[arg(required = true)]
        pkgs: Vec<String>,
        /// do not ask for confirmation
        #[arg(short, long)]
        yes: bool,
    },
    /// remove packages
    Remove {
        #[arg(required = true)]
        pkgs: Vec<String>,
        /// do not ask for confirmation
        #[arg(short, long)]
        yes: bool,
    },
    /// search for packages
    Search { term: String },
    /// show what needs a package
    Why { pkg: String },
    /// details from the repositories or the AUR
    Info { pkg: String },
    /// which package a file or command belongs to
    Owns { what: String },
    /// the largest packages
    Big,
    /// recent package changes
    Log,
    /// reverse the last install or removal
    Undo,
    /// remove unused packages and old files
    Clean,
    /// install a package until you exit a shell
    Try { pkg: String },
    /// leave a package out of wrx update
    Hold { pkg: String },
    /// update a held package again
    Unhold { pkg: String },
    /// restart, stop or read the log of Wernix Shell
    Shell { op: crate::cmd::tools::ShellOp },
    /// whether the Wernix daemons are running
    Services,
    /// slow and failed services from the last start
    Boot,
    /// update packages, Wernix Shell and its projects
    Update {
        /// only list what is waiting
        #[arg(long)]
        check: bool,
        /// do not ask for confirmation
        #[arg(short, long)]
        yes: bool,
    },
    /// put the shell back as it was before the last update
    Rollback,
    /// install a bundle, or list the bundles
    Get { thing: Option<String> },
    /// list the wrx commands
    Cheat,
    /// take a named snapshot of the system (wrx snap x3)
    Snap { name: String },
    /// list the named snapshots
    Snaps {
        /// show the space each one takes
        #[arg(long)]
        size: bool,
    },
    /// delete a snapshot
    Unsnap { name: String },
    /// packages changed since a snapshot
    Diff { name: String },
    /// bring one file back from a snapshot
    Restore { name: String, file: String },
    /// boot into a named snapshot at the next reboot (wrx fallback x3)
    Fallback { name: String },
    /// gaming setup: probe the hardware, snapshot, install only what fits
    Letmeripp {
        /// also install NVIDIA drivers (sadly nvidia); write it as -sn
        #[arg(long = "sn")]
        nvidia: bool,
        /// do not ask for confirmation
        #[arg(short, long)]
        yes: bool,
    },
    /// run the root daemon (started by systemd)
    #[command(hide = true)]
    Daemon,
}

#[cfg(test)]
mod tests {
    use super::*;
    use clap::{CommandFactory, Parser};

    #[test]
    fn version_string() {
        let v = Cli::command().render_version();
        assert_eq!(v.trim(), concat!("wrx ", env!("CARGO_PKG_VERSION")));
        let e = Cli::try_parse_from(["wrx", "-v"]).unwrap_err();
        assert_eq!(e.kind(), clap::error::ErrorKind::DisplayVersion);
        assert_eq!(
            e.to_string().trim(),
            concat!("wrx ", env!("CARGO_PKG_VERSION"))
        );
    }

    #[test]
    fn package_commands() {
        let cli = Cli::try_parse_from(["wrx", "install", "-y", "a", "b"]).unwrap();
        let Commands::Install { pkgs, yes } = cli.command else {
            panic!()
        };
        assert_eq!(pkgs, vec!["a", "b"]);
        assert!(yes);
        let cli = Cli::try_parse_from(["wrx", "search", "foo"]).unwrap();
        assert!(matches!(cli.command, Commands::Search { term } if term == "foo"));
        assert!(Cli::try_parse_from(["wrx", "install"]).is_err());
    }

    #[test]
    fn only_the_system_commands_exist() {
        let names: Vec<_> = Cli::command()
            .get_subcommands()
            .filter(|c| !c.is_hide_set())
            .map(|c| c.get_name().to_string())
            .collect();
        assert_eq!(
            names,
            [
                "install",
                "remove",
                "search",
                "why",
                "info",
                "owns",
                "big",
                "log",
                "undo",
                "clean",
                "try",
                "hold",
                "unhold",
                "shell",
                "services",
                "boot",
                "update",
                "rollback",
                "get",
                "cheat",
                "snap",
                "snaps",
                "unsnap",
                "diff",
                "restore",
                "fallback",
                "letmeripp"
            ]
        );
    }
}
