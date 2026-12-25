//! Unix-socket server: newline-delimited JSON, one request per line.

use crate::engine::Engine;
use crate::search::Kind;
use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Read, Write};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::Path;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

const MAX_LINE: u64 = 64 * 1024;
const MAX_CONNECTIONS: usize = 64;

/// Bind the socket (mode 0600). Refuses if another daemon is already listening there.
pub fn bind(path: &Path) -> std::io::Result<UnixListener> {
    if path.exists() {
        if UnixStream::connect(path).is_ok() {
            return Err(std::io::Error::new(
                std::io::ErrorKind::AddrInUse,
                format!("another wernixd is already listening on {}", path.display()),
            ));
        }
        std::fs::remove_file(path)?; // stale socket from a crash
    }
    let l = UnixListener::bind(path)?;
    std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o600))?;
    Ok(l)
}

/// Accept loop. Returns when `stop()` reports true.
pub fn serve(engine: Arc<Engine>, listener: UnixListener, stop: &dyn Fn() -> bool) {
    use std::os::unix::io::AsRawFd;
    let active = Arc::new(AtomicUsize::new(0));
    let _ = listener.set_nonblocking(true);
    while !stop() {
        let mut pfd = libc::pollfd {
            fd: listener.as_raw_fd(),
            events: libc::POLLIN,
            revents: 0,
        };
        // SAFETY: pfd is a valid pollfd for the duration of the call.
        unsafe { libc::poll(&mut pfd, 1, 1000) };
        loop {
            match listener.accept() {
                Ok((stream, _)) => {
                    let _ = stream.set_nonblocking(false);
                    if active.load(Ordering::Relaxed) >= MAX_CONNECTIONS {
                        let mut s = stream;
                        let _ = s.write_all(
                            b"{\"id\":null,\"ok\":false,\"error\":\"too many connections\"}\n",
                        );
                        continue;
                    }
                    active.fetch_add(1, Ordering::Relaxed);
                    let (eng, act) = (engine.clone(), active.clone());
                    let spawned =
                        std::thread::Builder::new()
                            .name("conn".into())
                            .spawn(move || {
                                handle(&eng, stream);
                                act.fetch_sub(1, Ordering::Relaxed);
                            });
                    if spawned.is_err() {
                        active.fetch_sub(1, Ordering::Relaxed);
                    }
                }
                Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
                Err(e) if e.kind() == std::io::ErrorKind::Interrupted => break,
                Err(e) => {
                    log::warn!("accept: {e}");
                    break;
                }
            }
        }
    }
}

fn err(id: Value, msg: impl std::fmt::Display) -> Value {
    json!({"id": id, "ok": false, "error": msg.to_string()})
}

fn send(w: &Mutex<UnixStream>, v: &Value) -> bool {
    let mut line = v.to_string();
    line.push('\n');
    let mut s = w.lock().unwrap();
    s.write_all(line.as_bytes()).and_then(|_| s.flush()).is_ok()
}

fn handle(engine: &Arc<Engine>, stream: UnixStream) {
    let _ = stream.set_write_timeout(Some(Duration::from_secs(5)));
    let Ok(rd) = stream.try_clone() else { return };
    let writer = Arc::new(Mutex::new(stream));
    let mut reader = BufReader::new(rd);
    let mut subscribed = false;
    let mut buf = Vec::new();
    loop {
        buf.clear();
        match reader
            .by_ref()
            .take(MAX_LINE + 1)
            .read_until(b'\n', &mut buf)
        {
            Ok(0) | Err(_) => return,
            Ok(_) => {}
        }
        if buf.len() as u64 > MAX_LINE {
            send(&writer, &err(Value::Null, "request too long"));
            return;
        }
        let line = String::from_utf8_lossy(&buf);
        let line = line.trim();
        if line.is_empty() {
            continue;
        }
        let mut want_sub = false;
        let resp = dispatch(engine, line, &mut want_sub);
        if !send(&writer, &resp) {
            return;
        }
        if want_sub && !subscribed {
            subscribed = true;
            spawn_subscription(engine, &writer);
        }
    }
}

/// Parse and execute one request line, producing the response value.
pub fn dispatch(engine: &Arc<Engine>, line: &str, want_sub: &mut bool) -> Value {
    let v: Value = match serde_json::from_str(line) {
        Ok(v) => v,
        Err(e) => return err(Value::Null, format!("invalid JSON: {e}")),
    };
    let Some(id) = v.get("id").and_then(Value::as_i64) else {
        return err(Value::Null, "missing integer \"id\"");
    };
    let Some(cmd) = v.get("cmd").and_then(Value::as_str) else {
        return err(json!(id), "missing \"cmd\"");
    };
    match cmd {
        "search" => {
            let Some(query) = v.get("query").and_then(Value::as_str) else {
                return err(json!(id), "search needs a string \"query\"");
            };
            let limit = match v.get("limit") {
                None | Some(Value::Null) => None,
                Some(l) => match l.as_u64() {
                    Some(n) => Some(n as usize),
                    None => return err(json!(id), "\"limit\" must be a non-negative integer"),
                },
            };
            match v.get("scope").and_then(Value::as_str) {
                None | Some("name") => {}
                Some(o) => {
                    return err(
                        json!(id),
                        format!("scope {o:?} is not supported in this version (only \"name\")"),
                    )
                }
            }
            let kind = match v.get("kind").and_then(Value::as_str) {
                None | Some("any") => Kind::Any,
                Some("file") => Kind::File,
                Some("dir") => Kind::Dir,
                Some(o) => return err(json!(id), format!("unknown kind {o:?} (any|file|dir)")),
            };
            let t = Instant::now();
            let results = engine.search(query, limit, kind);
            json!({"id": id, "ok": true, "took_us": t.elapsed().as_micros() as u64, "results": results})
        }
        "opened" => match v.get("path").and_then(Value::as_str) {
            Some(p) => match engine.opened(p) {
                Ok(()) => json!({"id": id, "ok": true}),
                Err(e) => err(json!(id), e),
            },
            None => err(json!(id), "opened needs a string \"path\""),
        },
        "status" => status_value(engine, Some(id)),
        "reindex" => {
            engine.reindex();
            json!({"id": id, "ok": true})
        }
        "subscribe" => {
            if v.get("topic").and_then(Value::as_str) != Some("status") {
                return err(json!(id), "unknown topic (only \"status\")");
            }
            *want_sub = true;
            json!({"id": id, "ok": true})
        }
        other => err(json!(id), format!("unknown cmd {other:?}")),
    }
}

/// Stream status lines: one immediately, then on every change (throttled to 4/s) and as a
/// 5 s heartbeat. Ends when the client goes away.
fn spawn_subscription(engine: &Arc<Engine>, writer: &Arc<Mutex<UnixStream>>) {
    let rx = engine.subscribe();
    let (eng, w) = (engine.clone(), writer.clone());
    let _ = std::thread::Builder::new()
        .name("sub".into())
        .spawn(move || {
            let mut first = true;
            loop {
                if !first {
                    match rx.recv_timeout(Duration::from_secs(5)) {
                        Ok(()) => {
                            std::thread::sleep(Duration::from_millis(250));
                            while rx.try_recv().is_ok() {}
                        }
                        Err(std::sync::mpsc::RecvTimeoutError::Timeout) => {}
                        Err(_) => return,
                    }
                }
                first = false;
                let mut s = status_value(&eng, None);
                s["event"] = json!("status");
                if !send(&w, &s) {
                    return;
                }
            }
        });
}

fn status_value(engine: &Engine, id: Option<i64>) -> Value {
    let mut s = serde_json::to_value(engine.status()).unwrap_or(Value::Null);
    if let Some(id) = id {
        s["id"] = json!(id);
        s["ok"] = json!(true);
    }
    s
}
