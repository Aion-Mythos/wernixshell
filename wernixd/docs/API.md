# wernixd socket API (v1)

This is the contract Quick (Wernix Shell) codes against.

* **Transport:** Unix stream socket at `$XDG_RUNTIME_DIR/wernixd.sock` (mode `0600`).
* **Framing:** newline-delimited JSON. One request per line, one response per line, UTF-8.
  A connection can carry many requests; responses come back in order.
  Requests longer than 64 KiB are rejected and the connection is closed.
* **Request:** a JSON object with an integer `"id"` (echoed back) and a `"cmd"`.
  Unknown extra fields are ignored (forward compatible).
* **Response:** a JSON object with the same `"id"` and `"ok": true|false`.
  On failure: `{"id":N,"ok":false,"error":"human readable message"}`.
  If the request could not be parsed far enough to find an id, `"id"` is `null`.

Paths are absolute UTF-8 strings. Files whose names are not valid UTF-8 are not indexed.

## `search`

```json
{"id":1,"cmd":"search","query":"rep sh","limit":20,"kind":"any"}
```

| field   | type    | default | meaning |
|---------|---------|---------|---------|
| `query` | string  | required | what the user typed |
| `limit` | integer | 20      | max results; clamped to `1..=max_results` (config, default 50) |
| `kind`  | string  | `"any"` | `"any"`, `"file"` or `"dir"` |
| `scope` | string  | `"name"`| reserved for v2 (`"content"`); anything but `"name"` is an error today |

Response:

```json
{"id":1,"ok":true,"took_us":850,"results":[
  {"path":"/home/u/code/wernixshell","name":"wernixshell","kind":"dir",
   "score":123.4,"mtime":1733380000,"size":0,"hl":[[6,8]]}
]}
```

| field    | meaning |
|----------|---------|
| `took_us`| server-side search time in microseconds |
| `path`   | absolute path |
| `name`   | basename |
| `kind`   | `"file"` or `"dir"` (symlinks are reported as `"file"`; they are never followed) |
| `score`  | ranking score, higher is better. Only comparable within one response. Results are already sorted. |
| `mtime`  | modification time, unix seconds (as of the last index update) |
| `size`   | bytes; `0` for directories |
| `hl`     | highlighted **character** ranges inside `name`, half-open `[start, end)`, sorted and non-overlapping. May be empty (e.g. when the match was in a parent directory). |

### Query semantics

The query is split on whitespace into *tokens*; every token must match.
At least one token must match the entry's own name; the others may match the name or the
name of any ancestor directory. Matching is case-insensitive.

* A token matches a name as a **substring**, or as an **anchored fuzzy** match: a subsequence
  whose first character is at the start of a word (name start, after a non-alphanumeric
  character, or a camelCase hump). So `rdme` finds `readme.md`, `shell` finds `wernixshell`,
  and a single letter `w` finds names with a word starting in `w`.
* `a/b` is shorthand for two tokens where `a` must match an ancestor directory name.
  `documents/res` finds `Documents/Resume.pdf`.
* Ranking combines match quality (prefix and exact-stem matches win), shallow depth, recent
  modification, not being hidden, and frecency (what the user opened often and recently).
  Name matches beat path-only matches.
* An **empty query** (`""`) returns the user's most frecent items (what they opened most),
  filtered by `kind`.

## `opened`

Tell the daemon the user opened something (bumps its frecency).

```json
{"id":2,"cmd":"opened","path":"/home/u/Documents/report.pdf"}
→ {"id":2,"ok":true}
```

`path` must be absolute. It does not need to be in the index.

## `status`

```json
{"id":3,"cmd":"status"}
→ {"id":3,"ok":true,"files":123456,"dirs":7890,"indexing":false,"watching":true,
   "last_scan":1733380000,"index_bytes":12345678,"version":"0.1.0","unwatched_dirs":0}
```

| field            | meaning |
|------------------|---------|
| `files`, `dirs`  | entries currently indexed |
| `indexing`       | `true` while a (re)scan runs or the cache is being loaded; searches still work |
| `watching`       | live change tracking (inotify) is active |
| `last_scan`      | unix seconds of the last completed full scan (0 = never) |
| `index_bytes`    | approximate heap size of the index |
| `version`        | daemon version |
| `unwatched_dirs` | directories that could not be watched (inotify limit); they are covered by periodic rescans |

## `reindex`

Request a full rescan. Returns immediately; poll `status` (or subscribe) for `indexing`.

```json
{"id":4,"cmd":"reindex"} → {"id":4,"ok":true}
```

## `subscribe` (optional)

```json
{"id":5,"cmd":"subscribe","topic":"status"}
→ {"id":5,"ok":true}
```

After the ack the daemon pushes status lines on that connection: one immediately, then on
every change (throttled to about 4 per second) and as a 5 s heartbeat. They look like a
`status` response without `id`/`ok`, plus an `"event"` key:

```json
{"files":123456,"dirs":7890,"indexing":false,"watching":true,"last_scan":1733380000,
 "index_bytes":12345678,"version":"0.1.0","unwatched_dirs":0,"event":"status"}
```

The connection stays usable for ordinary requests; their responses are interleaved with
event lines, so tell them apart by the presence of `"event"` (events) or `"id"` (responses).
Close the connection to unsubscribe.

## Errors you may see

`invalid JSON: ...`, `missing integer "id"`, `missing "cmd"`, `unknown cmd "x"`,
`search needs a string "query"`, `unknown kind "x" (any|file|dir)`, `path must be absolute`,
`request too long`, `too many connections` (limit: 64 concurrent connections).

## CLI

The same binary talks to the socket: `wernixd search [-n N] [--kind any|file|dir] [--json] <query...>`,
`wernixd status [--json]`, `wernixd reindex`.

Quick test from a shell: `echo '{"id":1,"cmd":"status"}' | socat - UNIX-CONNECT:$XDG_RUNTIME_DIR/wernixd.sock`
