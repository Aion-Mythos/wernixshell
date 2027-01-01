use std::process::Command;

#[test]
fn cheat_prints_sheet_and_exits_zero() {
    let out = Command::new(env!("CARGO_BIN_EXE_wrx"))
        .arg("cheat")
        .output()
        .unwrap();
    assert!(out.status.success());
    assert!(String::from_utf8_lossy(&out.stdout).contains("install"));
}

#[test]
fn daemon_does_not_need_home() {
    // As root this would start a real daemon; only the refusal can be tested.
    // SAFETY: geteuid has no preconditions.
    if unsafe { libc::geteuid() } == 0 {
        return;
    }
    let out = Command::new(env!("CARGO_BIN_EXE_wrx"))
        .arg("daemon")
        .env_remove("HOME")
        .output()
        .unwrap();
    // A normal user is refused for not being root, not for a missing HOME.
    assert!(String::from_utf8_lossy(&out.stderr).contains("must run as root"));
}
