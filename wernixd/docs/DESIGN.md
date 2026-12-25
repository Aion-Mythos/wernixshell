# wernixd design notes

## Goals

Answer "find me this file" while the user types: ~1 ms for specific queries on 1M paths, startup
in well under a second, low idle cost, no surprises (nothing leaves the machine; socket is private).

## Index (`src/index.rs`)

A struct-of-arrays over one **path arena** (all full paths concatenated). Per entry: offset/length,
basename offset, flags (dir, hidden, dead), depth, parent id, mtime (u32), size, plus bit-sliced
signatures (below). Paths -> id via a hash-only map (`u64 FNV-1a -> id`, verified against the arena
on lookup), so paths are stored once. Deletion marks a tombstone; `compact()` squeezes them out
when more than 20% of the slots are dead. Non-UTF-8 names and paths over 64 KiB are skipped.
Costs ~140-185 MiB per 1M entries.

Entries are inserted in **depth-first preorder** (the scanner emits a directory followed by its
whole subtree), so a directory's descendants are a contiguous id range. That turns "everything below
a directory called `rep`" into a range fill. Entries added later by the watcher live in an
unordered tail that is handled by following parent pointers; a rescan restores the order.

### Persistence

`$XDG_CACHE_HOME/wernixd/index.bin`: magic, format version, roots, last scan time, entries (live only),
FNV-64 checksum. Written to a temp file in the same directory and renamed (atomic), mode 0600.
On start the scanner thread loads it (signatures are rebuilt, ~1 s for 1M entries) and then runs
a reconcile scan. A different `roots` setting, a version change or a bad checksum just means
"no cache".

## Search (`src/search.rs`) and why it is not "nucleo over everything"

The first prototype ran `nucleo-matcher` on every basename. It is excellent (fzf-like scoring)
but ~50 ns per name x 1M names = 35-90 ms per keystroke. The benchmark pushed the design to:

1. **Bit-sliced signatures** (as in BitFunnel). For each entry the index sets bits in 208 bitmaps
   (one bit per entry per bitmap): 40 "letter present", 40 "a word starts with this letter",
   128 bloom bits of adjacent byte pairs of the basename (about 26 MB at 1M entries).
   A token's candidate set is the AND of a handful of bitmaps (~0.2 ms at 1M entries), which
   touches no entry data at all.
2. **Tiers.** Tier 1 = substring candidates (all bigrams present). Tier 2 = *anchored fuzzy*
   candidates (word-initial first letter, remaining letters present), only evaluated if tier 1 produced
   fewer than `3 x limit` hits. Substring matches score above fuzzy ones anyway, so this loses
   essentially nothing and skips the biggest candidate sets for common queries.
3. **Verify** candidates with a cheap byte-level matcher, prefetching entry data a few candidates
   ahead (verification is memory-latency bound). Large candidate lists are split over up to 4 threads.
4. **Re-score** the best `max(8 x limit, 160)` with `nucleo-matcher` (fzf v2 scoring, bonuses for word
   boundaries and camelCase), then add boosts and cut to `limit`. nucleo also produces the
   highlight indices.

Tokens: every token must match; at least one must match the basename; others may match an ancestor
directory name (substring; computed from the directory list and the preorder ranges). `a/b` is sugar
for an ancestor token plus a name token.

Boosts (added to the match score): exact-stem / prefix match, `-2 x depth` (capped), `-30` for hidden,
recency `12 x exp(-age/30d)`, frecency. Unicode: tokens with non-ASCII characters skip the byte
shortcuts and go through nucleo (candidates are still prefiltered by the ASCII letters they contain).

Known approximations: the tier-2 skip, and the re-scoring pool (a candidate that is far down the
cheap ranking is never re-scored by nucleo). Both only matter for queries with hundreds of equally
plausible hits.

## Frecency (`src/frecency.rs`)

`(score, last_opened)` per path, 14-day half-life; opening decays the stored score and adds 1.
Bonus = `min(60, 18 x ln(1 + value))`, kept in a small `id -> bonus` map inside the index (refreshed
when ids change and every 10 minutes). The table is a checksummed binary file
(`$XDG_STATE_HOME/wernixd/frecency.db`), capped at 5000 paths, saved every 30 s when dirty and on exit.
An empty query returns the top frecent paths.

## Watching (`src/engine.rs`)

`notify` (inotify backend), one **non-recursive** watch per directory, installed by the scanner
*before* a directory is listed (no gap between listing and watching), so ignored directories are never
watched. Events are coalesced: after the first event the engine waits until 80 ms of quiet (max 400 ms),
dedups paths, then re-`lstat`s each one and applies upserts/removals in one write-lock. Event
kinds are deliberately ignored, which makes handling idempotent and makes renames, moves and
overflow-ish bursts all the same code path. A new directory is walked (and watched) immediately;
a removed directory removes its subtree. Over 20,000 distinct paths in one burst schedules a full rescan.

**Limits:** `ENOSPC` / `MaxFilesWatch` is detected, logged once with the `fs.inotify.max_user_watches`
hint, and the directory is recorded as unwatched; a rescan every `unwatched_rescan_interval` (15 min) covers
those, on top of the 6 h full rescan. Directories renamed *within* the watched tree keep their
watch (inotify follows the inode).

## Scanning

A full scan builds a **fresh index** off to the side (the old one keeps serving), swaps it in under
a brief write lock, and replays events that arrived during the scan. The scanner thread lowers its IO
priority to the idle class; the service unit also sets `Nice=10` and `IOSchedulingClass=idle`.
Symlinks are indexed but not followed. Mounts under `$HOME` are indexed like any directory (add them
to the ignore list if you do not want that). wernixd's own cache and state directories are always excluded.

## Config and ignore (`src/config.rs`, `src/ignore.rs`)

TOML via `serde`/`toml`. Ignore rules use the `ignore` crate's gitignore matcher, built per root from
built-in patterns + `ignore = [...]` + `~/.config/wernixd/ignore`. A 2 s mtime/size poll on
`config.toml` and the ignore file triggers a reload; a change to roots/ignore/hidden/watch schedules a
rescan, other changes (limits, intervals) apply without one. A broken config logs a warning and keeps
the previous settings.

## Security

* Refuses to run with euid 0.
* `umask 077`; socket explicitly `chmod 0600`; cache/state files are 0600.
* One connection = one thread, max 64 connections, requests capped at 64 KiB, write timeout 5 s.
* A second daemon detects a live socket and exits; a stale socket from a crash is removed.
* The unit file adds `NoNewPrivileges`, `MemoryDenyWriteExecute`, `RestrictAddressFamilies=AF_UNIX`.
* Nothing is read from file contents in v1.

## v2: content search (designed, not built)

* New module `content` behind `[content] enabled = false` (default off), own `tantivy` index in
  `$XDG_CACHE_HOME/wernixd/content/`, fed by a low-priority extractor thread that runs *after* the name index
  is complete.
* What gets indexed: text-like files only (extension allow-list + NUL-byte/UTF-8 sniff of the first 8 KiB),
  default size cap 2 MiB, same ignore rules; later: PDF/ODT/DOCX text via optional extractors.
* Incremental: reuse the watcher's change set (path + mtime + size as the change key); the reconcile scan
  compares against the stored key, so a restart only re-reads changed files.
* API: `search` with `"scope":"content"` returns the same result objects plus `"snippet"` and
  `"snippet_hl"`; `status` gains `content_docs` and `content_indexing`. Unknown fields are already
  ignored by clients, and the daemon rejects unknown scopes today with a clear error.
* Memory: tantivy keeps postings on disk (mmap); the name index stays in RAM and is unaffected.
