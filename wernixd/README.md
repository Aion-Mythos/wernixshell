# Quick / wernixd

**wernixd** is the file-indexing daemon behind *Quick*, the search of [Wernix Shell](https://github.com/Aion-Mythos/wernixshell).
It keeps an index of the files in your home folder in memory and answers
"where is that file?" in about a millisecond, the way KRunner or Spotlight do.
Quick's UI (in Wernix Shell, QML/Quickshell) talks to it over a Unix socket.

* Indexes your **home folder** by file name and path (v1). File *contents* are a v2 item, see the roadmap.
* Fuzzy, multi-word queries: `rep sh` finds `~/repos/wernixshell`, `rdme` finds `readme.md`.
* Ranked by match quality, depth, recency, "not hidden", and **frecency** (what you open).
* Live: follows changes with inotify; periodic rescans catch anything missed.
* Starts instantly from an on-disk cache and reconciles in the background.
* One small Rust binary, runs as a **systemd user service**, refuses to run as root,
  socket is mode `0600`. GPL-3.0-or-later.

## Install

Part of [Wernix Shell](../README.md): the `wernixshell` package includes it. Turn it on once per user:

```sh
systemctl --user enable --now wernixd
```

From source (Rust stable, edition 2021), in this folder:

```sh
cargo install --locked --path . --root ~/.local
install -Dm644 packaging/wernixd.service ~/.config/systemd/user/wernixd.service
# edit ExecStart in the unit to %h/.local/bin/wernixd, then:
systemctl --user daemon-reload && systemctl --user enable --now wernixd
```

Or just try it: `wernixd --foreground` (debug logging on stderr), then in another terminal

```sh
wernixd status
wernixd search rep sh
```

## CLI

```
wernixd [--foreground]                  run the daemon
wernixd search [-n N] [--kind any|file|dir] [--json] <query...>
wernixd status [--json]
wernixd reindex
```

`WERNIXD_LOG=error|warn|info|debug|trace` sets the log level.

## Configuration

`~/.config/wernixd/config.toml` (all keys optional, **reloaded live** when the file changes;
a full example is in [`packaging/config.example.toml`](packaging/config.example.toml)):

| key | default | meaning |
|-----|---------|---------|
| `roots` | `["~"]` | directories to index |
| `ignore` | `[]` | extra gitignore-style patterns, relative to each root |
| `use_default_ignores` | `true` | built-in ignore list (below) |
| `include_hidden` | `true` | index dotfiles (ranked lower); `false` skips them entirely |
| `rescan_interval` | `"6h"` | full reconcile scan (`"90s"`, `"30m"`, `"6h"`, `"1d"` or integer seconds) |
| `unwatched_rescan_interval` | `"15m"` | rescan interval while some dirs could not be watched |
| `max_results` | `50` | upper bound for a client's `limit` |
| `watch` | `true` | use inotify; `false` = periodic rescans only |

Extra ignore rules can also go in `~/.config/wernixd/ignore`, one gitignore-style pattern per line
(`!` negation, `/anchored`, `dir/`, `*.o` all work; also reloaded live).

Built-in ignores: `.cache`, `.local/share/Trash`, `node_modules`, `target`, `__pycache__`, `.venv`, `.npm`,
`.cargo/registry`, `.rustup`, `.local/share/Steam`, `.var/app/*/cache`. The `.git` directory itself
is indexed, its contents are not.

Files: index cache `$XDG_CACHE_HOME/wernixd/index.bin`, frecency `$XDG_STATE_HOME/wernixd/frecency.db`,
socket `$XDG_RUNTIME_DIR/wernixd.sock`.

### inotify watch limit

wernixd puts one inotify watch on every non-ignored directory. If your home has more directories than
`fs.inotify.max_user_watches`, wernixd logs a clear error with the fix and keeps working: unwatched
directories are covered by periodic rescans (every `unwatched_rescan_interval`).
The status response reports `unwatched_dirs`. To raise the limit:

```sh
sudo sysctl fs.inotify.max_user_watches=524288      # now
echo 'fs.inotify.max_user_watches = 524288' | sudo tee /etc/sysctl.d/60-wernixd.conf   # persistent
```

## API

Newline-delimited JSON over the Unix socket. Full contract in [`docs/API.md`](docs/API.md):

```
{"id":1,"cmd":"search","query":"rep sh","limit":20,"kind":"any|file|dir"}
→ {"id":1,"ok":true,"took_us":850,"results":[{"path":"…","name":"…","kind":"dir","score":123.4,"mtime":1733380000,"size":0,"hl":[[6,8]]}]}
{"id":2,"cmd":"opened","path":"…"}      → {"id":2,"ok":true}        (frecency bump)
{"id":3,"cmd":"status"}                 → {"id":3,"ok":true,"files":…,"dirs":…,"indexing":false,"watching":true,"last_scan":…,"index_bytes":…,"version":"0.1.0"}
{"id":4,"cmd":"reindex"}                → {"id":4,"ok":true}
{"id":5,"cmd":"subscribe","topic":"status"}   → ack, then streamed status lines
```

How it works and why: [`docs/DESIGN.md`](docs/DESIGN.md).

## Benchmarks

`cargo run --release --example bench -- 1000000 --naive --fs` generates a synthetic tree of 1,000,000
paths (91.7% files, 8.3% dirs, depth up to 8, realistic names, in directory order like a real scan),
then measures. Numbers below are from the 2-core, 8 GB dev VM **while it was heavily loaded by other
processes** (load average ~4 on 2 cores, which is why p99 and max are noisy; `min` is the best
case). Take them as pessimistic.

| | 1M entries |
|---|---|
| index build (in-memory inserts) | 2.3 s |
| scan of a real tree (300k files on tmpfs, warm cache) | 1.1 s |
| index memory | ~140-185 MiB |
| `index.bin` size / save / load | 107 MiB / 0.5 s / 1.0 s (load runs in the background, searches work meanwhile) |

Query latency over 1M entries, 300 runs each, `limit` 20, including highlight computation
(ms; `results` = 20 means a full page):

| query | results | min | p50 | p99 |
|---|---|---|---|---|
| `readme` | 20 | 0.23 | 0.27 | 2.2 |
| `wernixshell` | 20 | 0.34 | 0.48 | 0.8 |
| `report final` | 2 | 0.58 | 0.65 | 4.7 |
| `IMG_0042` | 20 | 1.05 | 1.13 | 5.4 |
| `main` | 20 | 1.06 | 1.43 | 1.9 |
| `invoice 2024` (no match) | 0 | 0.53 | 0.59 | 4.3 |
| `a` (one letter, word starts) | 20 | 2.5 | 2.9 | 5.1 |
| `src/lib` | 20 | 1.9 | 2.3 | 7.3 |
| `rep sh` (name + parent directory) | 20 | 3.4 | 3.7 | 8.6 |
| `pdf` (matches ~6% of all files) | 20 | 3.2 | 3.7 | 9.0 |
| `tx` | 20 | 2.4 | 4.2 | 8.6 |
| `cfg` (an extremely common token in the synthetic names) | 20 | 3.1 | 5.9 | 30 |

The baseline for comparison, *nucleo on every entry's basename* with no prefiltering, takes **35-90 ms**
for the same queries. So the signature index is a 20-100x speed-up, and typical, specific queries
land around 1 ms. **Honest summary:** the p99 < 5 ms target is met for specific queries on a 1M-entry
index; very broad queries (a 2-3 character token that is a real substring of >5% of all names) cost
3-6 ms p50 on this loaded box and show p99 spikes above 5 ms. A typical home folder after ignores
is 100-500k entries, where everything above is proportionally faster.

Run `cargo run --release --example bench -- 500000` for a different size.

## Tests

```sh
cargo test                      # unit tests + end-to-end tests
cargo clippy --all-targets -- -D warnings
```

The end-to-end tests (`tests/daemon.rs`) build a temporary tree, run the real daemon on it, query the
socket, mutate files and check that changes show up (typically within 100 ms, the test allows 1.5 s),
and also cover ignore rules, frecency, subscriptions, config reload, cache warm start, security
properties and error handling. **The daemon refuses to run as root, so the end-to-end tests skip
themselves for uid 0** (and a root-only test checks the refusal). Run them as a normal user.

## Roadmap

* **v2: content search**, behind a setting (`[content] enabled = true`), using
  [tantivy](https://github.com/quickwit-oss/tantivy) in a separate on-disk index under
  `$XDG_CACHE_HOME/wernixd/content/`. The API already reserves `"scope":"content"` on `search`. See
  `docs/DESIGN.md` for the planned design (text-file detection, size caps, idle-priority extraction, snippets).
* Optional **fanotify helper** (privileged, separate unit) for whole-system indexing beyond `$HOME`.
* Publish partial results during the very first scan; per-directory incremental reconcile instead of a full rescan.
* Smarter ranking inputs (per-extension weights, project-root awareness).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
