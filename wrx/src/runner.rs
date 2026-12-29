use anyhow::{Context, Result, anyhow, bail};
use std::io::{ErrorKind, Write};
use std::os::unix::process::ExitStatusExt;
use std::process::{Command, Stdio};

pub trait Runner {
    /// Run with inherited stdio, returning the exit code.
    fn status(&self, cmd: &[&str]) -> Result<i32>;
    /// Run capturing stdout; error on nonzero exit.
    fn output(&self, cmd: &[&str], stdin: Option<&[u8]>) -> Result<Vec<u8>>;
    /// Run with extra environment variables, stdout/stderr discarded; returns
    /// the exit code (callers that ignore failures, like hooks, may drop it).
    fn run_quiet_env(&self, cmd: &[&str], env: &[(&str, &str)]) -> Result<i32>;
}

pub struct SystemRunner;

fn build(cmd: &[&str]) -> Result<Command> {
    let (prog, args) = cmd.split_first().ok_or_else(|| anyhow!("empty command"))?;
    let mut c = Command::new(prog);
    c.args(args);
    Ok(c)
}

fn spawn_err(prog: &str, e: std::io::Error) -> anyhow::Error {
    if e.kind() == ErrorKind::NotFound {
        anyhow!("{prog} not found; install {prog}")
    } else {
        anyhow::Error::new(e).context(format!("failed to run {prog}"))
    }
}

impl Runner for SystemRunner {
    fn status(&self, cmd: &[&str]) -> Result<i32> {
        let st = build(cmd)?.status().map_err(|e| spawn_err(cmd[0], e))?;
        Ok(st.code().unwrap_or_else(|| 128 + st.signal().unwrap_or(0)))
    }

    fn output(&self, cmd: &[&str], stdin: Option<&[u8]>) -> Result<Vec<u8>> {
        let mut c = build(cmd)?;
        c.stdin(if stdin.is_some() {
            Stdio::piped()
        } else {
            Stdio::null()
        })
        .stdout(Stdio::piped())
        .stderr(Stdio::inherit());
        let mut child = c.spawn().map_err(|e| spawn_err(cmd[0], e))?;
        let writer = stdin.map(|data| {
            let mut pipe = child.stdin.take().expect("piped stdin");
            let data = data.to_vec();
            std::thread::spawn(move || {
                // A child that exits without reading closes the pipe; ignore that.
                let _ = pipe.write_all(&data);
            })
        });
        let out = child.wait_with_output().context("waiting for command")?;
        if let Some(w) = writer {
            let _ = w.join();
        }
        if !out.status.success() {
            bail!("{} failed ({})", cmd[0], out.status);
        }
        Ok(out.stdout)
    }

    fn run_quiet_env(&self, cmd: &[&str], env: &[(&str, &str)]) -> Result<i32> {
        let st = build(cmd)?
            .envs(env.iter().copied())
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .map_err(|e| spawn_err(cmd[0], e))?;
        Ok(st.code().unwrap_or_else(|| 128 + st.signal().unwrap_or(0)))
    }
}

#[cfg(test)]
#[derive(Default)]
pub struct FakeRunner {
    calls: std::cell::RefCell<Vec<Vec<String>>>,
    outputs: std::cell::RefCell<std::collections::VecDeque<Vec<u8>>>,
    statuses: std::cell::RefCell<std::collections::VecDeque<i32>>,
}

#[cfg(test)]
impl FakeRunner {
    pub fn push_output(&self, out: Vec<u8>) {
        self.outputs.borrow_mut().push_back(out);
    }
    pub fn push_status(&self, code: i32) {
        self.statuses.borrow_mut().push_back(code);
    }
    pub fn calls(&self) -> Vec<Vec<String>> {
        self.calls.borrow().clone()
    }
    fn record(&self, cmd: &[&str]) {
        self.calls
            .borrow_mut()
            .push(cmd.iter().map(|s| s.to_string()).collect());
    }
}

#[cfg(test)]
impl Runner for FakeRunner {
    fn status(&self, cmd: &[&str]) -> Result<i32> {
        self.record(cmd);
        Ok(self.statuses.borrow_mut().pop_front().unwrap_or(0))
    }
    fn output(&self, cmd: &[&str], _stdin: Option<&[u8]>) -> Result<Vec<u8>> {
        self.record(cmd);
        Ok(self.outputs.borrow_mut().pop_front().unwrap_or_default())
    }
    fn run_quiet_env(&self, cmd: &[&str], _env: &[(&str, &str)]) -> Result<i32> {
        self.record(cmd);
        Ok(self.statuses.borrow_mut().pop_front().unwrap_or(0))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn missing_program_error() {
        let err = SystemRunner
            .status(&["definitely-not-a-prog-xyz"])
            .unwrap_err();
        assert!(
            err.to_string()
                .contains("definitely-not-a-prog-xyz not found"),
            "{err}"
        );
    }

    #[test]
    fn output_captures_and_errors_on_nonzero() {
        assert_eq!(SystemRunner.output(&["echo", "hi"], None).unwrap(), b"hi\n");
        assert_eq!(SystemRunner.output(&["cat"], Some(b"abc")).unwrap(), b"abc");
        assert!(SystemRunner.output(&["false"], None).is_err());
        assert_eq!(SystemRunner.status(&["sh", "-c", "exit 3"]).unwrap(), 3);
    }

    #[test]
    fn run_quiet_env_passes_env_and_returns_code() {
        let code = SystemRunner
            .run_quiet_env(&["sh", "-c", "exit $N"], &[("N", "5")])
            .unwrap();
        assert_eq!(code, 5);
    }

    #[test]
    fn fake_runner_records_calls() {
        let f = FakeRunner::default();
        f.push_output(b"out".to_vec());
        assert_eq!(f.output(&["a", "b"], Some(b"in")).unwrap(), b"out");
        assert_eq!(f.status(&["c"]).unwrap(), 0);
        assert_eq!(f.calls(), vec![vec!["a", "b"], vec!["c"]]);
    }
}
