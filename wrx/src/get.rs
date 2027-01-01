use crate::pkg::refuse_root;
use crate::runner::Runner;
use anyhow::{Result, bail};

pub const BUNDLES: &[(&str, &str, &[&str])] = &[
    ("plasma", "KDE Plasma desktop", &["plasma-meta", "sddm"]),
    (
        "dev",
        "Compilers, git and an editor",
        &["base-devel", "git", "neovim", "ripgrep"],
    ),
    (
        "media",
        "Play and record video and music",
        &["mpv", "vlc", "obs-studio"],
    ),
    (
        "creator",
        "Draw, edit photos, video and 3D",
        &["gimp", "inkscape", "kdenlive", "blender"],
    ),
    (
        "laptop",
        "Brightness and Bluetooth tools",
        &["brightnessctl", "bluez", "bluez-utils"],
    ),
];

pub fn run(r: &dyn Runner, euid: u32, daemon: bool, name: Option<&str>) -> Result<i32> {
    let Some(name) = name else {
        for (n, desc, _) in BUNDLES {
            println!("{n}  {desc}");
        }
        return Ok(0);
    };
    refuse_root(euid)?;
    let Some((_, _, pkgs)) = BUNDLES.iter().find(|(n, _, _)| *n == name) else {
        bail!("unknown bundle '{name}'; run 'wrx get' to list");
    };
    let mut cmd = crate::pkg::yay_cmd(daemon);
    cmd.push("-S");
    cmd.extend(pkgs.iter().copied());
    r.status(&cmd)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::runner::FakeRunner;

    #[test]
    fn get_runs_bundle_packages() {
        let f = FakeRunner::default();
        assert_eq!(run(&f, 1000, false, Some("plasma")).unwrap(), 0);
        assert_eq!(f.calls(), vec![vec!["yay", "-S", "plasma-meta", "sddm"]]);
    }

    #[test]
    fn every_bundle_is_installable_on_plain_arch() {
        // wernixshell is not in the Arch repositories or the AUR
        assert!(BUNDLES.iter().all(|b| !b.2.contains(&"wernixshell")));
    }

    #[test]
    fn get_unknown_errors() {
        let f = FakeRunner::default();
        let err = run(&f, 1000, false, Some("nope")).unwrap_err();
        assert_eq!(
            err.to_string(),
            "unknown bundle 'nope'; run 'wrx get' to list"
        );
        assert!(f.calls().is_empty());
    }

    #[test]
    fn get_list_needs_no_runner_or_root() {
        let f = FakeRunner::default();
        assert_eq!(run(&f, 0, false, None).unwrap(), 0);
        assert!(f.calls().is_empty());
        assert!(run(&f, 0, false, Some("plasma")).is_err());
    }
}
