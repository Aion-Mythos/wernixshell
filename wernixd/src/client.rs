//! The CLI side: talk to a running daemon over its socket.

use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

pub fn request(req: &Value) -> Result<Value, String> {
    let path = crate::paths::socket_path();
    let mut s = UnixStream::connect(&path).map_err(|e| {
        format!(
            "cannot reach wernixd at {} ({e}). Is it running? Try: systemctl --user enable --now wernixd",
            path.display()
        )
    })?;
    s.set_read_timeout(Some(Duration::from_secs(10))).ok();
    let mut line = req.to_string();
    line.push('\n');
    s.write_all(line.as_bytes()).map_err(|e| e.to_string())?;
    let mut resp = String::new();
    BufReader::new(s)
        .read_line(&mut resp)
        .map_err(|e| e.to_string())?;
    serde_json::from_str(&resp).map_err(|e| format!("bad response: {e}"))
}

fn check(v: Value) -> Result<Value, String> {
    if v["ok"].as_bool() == Some(true) {
        Ok(v)
    } else {
        Err(v["error"].as_str().unwrap_or("unknown error").to_string())
    }
}

pub fn run(cmd: &str, args: &[String]) -> Result<(), String> {
    match cmd {
        "search" => {
            let (mut limit, mut kind, mut raw) = (20u64, "any".to_string(), false);
            let mut words = Vec::new();
            let mut it = args.iter();
            while let Some(a) = it.next() {
                match a.as_str() {
                    "-n" | "--limit" => {
                        limit = it
                            .next()
                            .and_then(|v| v.parse().ok())
                            .ok_or("-n needs a number")?
                    }
                    "--kind" => kind = it.next().ok_or("--kind needs a value")?.clone(),
                    "--json" => raw = true,
                    _ => words.push(a.as_str()),
                }
            }
            let resp = request(
                &json!({"id":1,"cmd":"search","query":words.join(" "),"limit":limit,"kind":kind}),
            )?;
            if raw {
                println!("{resp}");
                return Ok(());
            }
            let resp = check(resp)?;
            for r in resp["results"].as_array().into_iter().flatten() {
                let slash = if r["kind"] == "dir" { "/" } else { "" };
                println!("{}{slash}", r["path"].as_str().unwrap_or(""));
            }
            Ok(())
        }
        "status" => {
            let resp = request(&json!({"id":1,"cmd":"status"}))?;
            if args.iter().any(|a| a == "--json") {
                println!("{resp}");
                return Ok(());
            }
            let resp = check(resp)?;
            for k in [
                "version",
                "files",
                "dirs",
                "indexing",
                "watching",
                "last_scan",
                "index_bytes",
                "unwatched_dirs",
            ] {
                println!("{k}: {}", resp[k]);
            }
            Ok(())
        }
        "reindex" => {
            check(request(&json!({"id":1,"cmd":"reindex"}))?)?;
            println!("reindex requested");
            Ok(())
        }
        _ => Err(format!("unknown command {cmd}")),
    }
}
