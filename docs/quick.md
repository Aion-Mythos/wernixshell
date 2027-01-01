# Quick

Quick is the search bar of Wernix Shell, in the spirit of KRunner. Press **Alt + Space** and a wide sheet with cut corners
slides out of the rail, a third of the way down the focused screen: just the search text, large. Start typing and the list
of results grows below it. Clear the text and the list goes away; Esc slides it back. When it is not summoned it is not on
screen at all.

It is not a second app launcher. **Apps are not a Quick source**: tap Super for the launcher. Quick is for everything else:
files and folders, settings, calculations, timers and tasks, the clipboard, open windows, commands, the web and emoji.

## Open it

```lua
hl.bind("ALT + Space", hl.dsp.global("wernixshell:quick"))
```

Or from a terminal or a script:

```bash
qs -c wernixshell ipc call quick toggle        # also: open, close, state
qs -c wernixshell ipc call quick query "5 km in mi"   # open it with this text typed
```

Opening Quick closes an open drawer (the launcher, the clipboard and so on) and the other way round.

## The sheet

* **Where**: out of the rail on the left, or on the right when the bar is on the right. With a top or bottom bar it comes
  from the left screen edge. With animations off in Settings > Animations it appears at once.
* **Rows**: an icon for the kind of result (file type, folder, settings, calculator, clipboard, window, terminal, web,
  emoji), the title with the matching letters picked out, and a dim one-line subtitle (the folder with `~` for your home,
  the Settings breadcrumb, "Calculator", ...). The best match is first and preselected; the selected row is a solid accent
  block with its action buttons at the right. About eight rows show, the rest scroll.
* **Right edge of the search line**: the active prefix ("Command", "Web", "Emoji") and, while file results are on screen,
  a small "0.9 ms - 1,234 files" from wernixd (turn it off in Settings > Quick).

## What it finds

One mixed list, best match first. There are no tabs, no groups and no preview pane.

| Source | You type | Enter does |
|---|---|---|
| Calculator | `12*7+3`, `20% of 150`, `sqrt(16)`, `2^10`, `pi*2`, `(3+4)*2` | copies the result |
| Unit conversion | `5 km in mi`, `70f to c`, `2.5 h to min`, `1 gb to mb` | copies the result (length, mass, volume, time, data, speed, area, angle, temperature; no network, so no currencies) |
| Timers | `timer 10m tea`, `timer 1h 30m`, `timer 25` (minutes) | starts the timer |
| Tasks | `todo buy milk`, `todo call Ali tomorrow 5pm`, or part of an open task | adds the task to Today, or marks the open one as done |
| Projects | part of the name of a git project | opens a terminal in it; the buttons open its folder or copy its path (folders: Settings > Timers & work) |
| Focus session | `focus` | starts one, or stops the one that runs |
| Files and folders | part of a name | opens it (needs `wernixd`, see below) |
| Settings | a page or an option: `wallpaper folder`, `dnd` | opens Settings on that page and flashes the row |
| Phone | `ring the phone`, `send files`, or its name, while a paired phone is in reach | rings it, sends files or the clipboard, or opens its files (needs `kdeconnect`) |
| Clipboard history | text you copied | copies it again (needs `cliphist`) |
| Open windows | part of a title or app name | switches to that window |
| Commands | `> htop`, `> sudo pacman -Syu` | runs it in a terminal |
| Web search | anything | opens the search in your browser; a web address opens directly |
| Emoji | `: fire`, `:heart` | copies the emoji |

### Prefixes

A prefix as the very first character narrows Quick to one source, and a chip in the search line says which.

| Prefix | Mode | |
|---|---|---|
| `>` | Command | runs what follows in your terminal (below). With nothing after it, lists the session actions (Lock, Sleep, ...; hold Enter or the pointer to run one) |
| `?` | Web | only "Search the web for ..." (and a direct link if you typed an address) |
| `:` | Emoji | only emoji; with nothing after it, the popular ones |

**The calculator needs no prefix.** Anything with an arithmetic operator (`+ - * / ^ %`), parentheses or "N% of M" that
evaluates cleanly shows its result as the top row, and so do unit conversions like `5 km in mi`.

### Commands

`>` followed by a command runs it in a terminal when you press Enter. A command that looks risky (`sudo`, `rm`, `dd`,
`pacman`, `systemctl`...) is drawn in red and needs Enter twice. The terminal is **Settings > Quick > Terminal for
commands**: `auto` takes `$TERMINAL` or the first of kitty, foot, ghostty, alacritty, wezterm, konsole, gnome-terminal,
xfce4-terminal, xterm that is installed; or write your own command (`kitty`, `foot`, `alacritty -e`). The terminal stays
open after the command ends until you press Enter.

## How results are ordered

Every source turns its matches into a **relevance between 0 and 1**, and then one fixed rule sorts all of them together
(`utils/QuickRank.js`, with tests in `tests/utils.test.mjs`).

**Relevance of a name** (`nameRelevance`, a name is a file name, a window title, a settings title...). The class decides
the range; inside a class a shorter name scores higher, because the query covers more of it (`r` is the share of the name
the query covers):

| Match | Relevance |
|---|---|
| the same text | 1.00 |
| the same name without its extension (`report` for `report.pdf`) | 0.96 |
| the name starts with the query | 0.80 + 0.15 r |
| a word of the name starts with it (`port` in `annual-report`) | 0.62 + 0.15 r |
| the name contains it | 0.42 + 0.15 r |
| it contains every word of a multi-word query | 0.40 + 0.10 r |
| the letters appear in order (`ffx` in `Firefox`) | 0.10 to 0.35, higher when they sit close together |
| anything else | 0, not shown |

**Per source**

* *Files* (`fileRelevance`): `nameRelevance * (0.8 + 0.2 * score / bestScore)`. `score` is wernixd's own score. It already
  includes the file's **frecency** (what you open, how often and how recently, half-life 14 days) and its age, but it is only
  comparable inside one answer, so it is divided by the best score of that answer. The best-scored file is worth exactly its
  name match; one that scored much lower loses at most a fifth. A file that matched only through its folder name gets
  `0.25 * score / bestScore`, so it stays weak.
* *Windows*: the better of the title and 0.9 x the app class.
* *Settings*: the title, with a floor of 0.28 for a hit in the description or keywords.
* *Clipboard*: the first line, with a floor of 0.3 for a hit further inside the text.
* *Emoji* (only after `:`): the name, with a floor of 0.25.

**Order**

1. **Pinned**: an exact calculator or conversion result goes first, and so do a typed timer, a new task and `focus` (and, after `>`, the
   command you typed).
2. **Ranked**: everything else by `relevance + source bonus`, highest first. The bonus is small: windows +0.04, files
   +0.03, settings +0.02. It is smaller than the gap between two match classes, so a strong match beats a weak one whatever
   the source, and only breaks near ties.
3. **Hints**: the "File search is off" row (when wernixd is not running) sits after the ranked results.
4. **Web search** is always the last row, as a fallback ("Search the web for ...").

Anything below relevance 0.14 is dropped, and at most 30 ranked rows are kept. Ties are broken the same way every time:
source order (calculator, timers and tasks, windows, files, settings, clipboard, commands, emoji), then the shorter title, then the title's
letters, then the result's key. The same input always gives the same list.

## Actions on a result

The selected row shows small icon buttons at its right edge (only that row):

| Result | Enter (default) | Buttons |
|---|---|---|
| File | open | open containing folder, copy path, open with... |
| Folder | open | open containing folder, copy path |
| Clipboard entry | copy it again | copy, delete |
| Window | switch to it | focus, close |
| Calculator or conversion | copy the result | copy result, copy expression |
| Settings, command, web, emoji | their one action | none |

"Open with..." turns the list into a picker of installed applications for that file (the only place Quick lists apps);
Esc takes you back to your search.

## Keys and mouse

| Key | |
|---|---|
| Up / Down, PgUp / PgDn | move through the results (this also clears the button focus) |
| Enter | the default action of the selected row |
| Tab, Shift + Tab | move focus through the selected row's buttons (the subtitle names the focused one); Enter then runs that button |
| Esc | leaves the button focus or "Open with", otherwise closes |
| Click a row | its default action |
| Click a button | that action |
| Click outside | closes |

Everything that is opened from a file result is reported to wernixd, so the files you use rise in the ranking.

## Files: the wernixd daemon

File and folder search is done by **wernixd** (source in [wernixd/](../wernixd/README.md), part of the `wernixshell` package), a small background program that indexes your files
and answers in about a millisecond. Quick only talks to it; if it is not running, Quick shows one quiet row
("File search is off — start wernixd", Enter tries `systemctl --user start wernixd`) and every other source keeps working.
**Settings > Quick** shows whether it runs, how many files and folders it has indexed and its version, and has a
**Reindex** button.

### Protocol

A Unix socket at `$XDG_RUNTIME_DIR/wernixd.sock`, one JSON object per line in each direction. Quick opens the connection
when it opens and closes it a moment after it closes (the Settings page keeps it while it is on screen).

```json
{"id":1,"cmd":"search","query":"report","limit":24,"kind":"any"}
{"id":1,"ok":true,"took_us":850,"results":[{"path":"/home/me/Documents/annual-report.pdf","name":"annual-report.pdf","kind":"file","score":71.5,"mtime":1764930000,"size":45312,"hl":[[7,13]]}]}
```

* `kind` is `file`, `dir` or `any`. `mtime` is Unix seconds, `size` bytes.
* `hl` are the matched character ranges of `name` as `[start, end)` pairs. Without it Quick works them out itself.
* Answers carry the `id` of the request. Quick debounces typing (about 45 ms) and drops an answer that is not for its newest request.
* `{"id":4,"cmd":"opened","path":"..."}` is sent when you open a result, so the daemon can rank what you use higher (it needs an `id` like every request; Quick ignores the answer).
* `{"id":2,"cmd":"status"}` gives `{"id":2,"ok":true,"files":1234,"dirs":200,"indexing":false,"watching":4,"version":"0.1.0"}`.
* `{"id":3,"cmd":"reindex"}` (optional) asks it to read everything again. A daemon without it answers `{"ok":false,"error":"unknown command"}` and Settings says so.
* Any failure is `{"id":N,"ok":false,"error":"..."}`.

## Settings

Everything is in `~/.config/wernixshell/shell.json` under `quick`, and in **Settings > Quick** (sources on or off, web
engine, terminal, the wernixd state with a Reindex button, the prefix cheat sheet and the shortcut):

| Key | Default | |
|---|---|---|
| `sources` | all nine (`calc`, `planner`, `windows`, `files`, `settings`, `clipboard`, `commands`, `web`, `emoji`) | the sources that are on; one missing from the list is off. The order does not matter. An old `apps` entry is ignored |
| `engine` | `duckduckgo` | `google`, `brave`, `startpage`, `bing`, `wikipedia` or `custom` |
| `customEngine` | a DuckDuckGo address | used with `custom`; `%s` is replaced by the text |
| `terminal` | `auto` | the terminal for `>` commands and terminal apps |
| `timing` | `true` | the tiny search time and file count at the right of the search line |

The `preview` key of the earlier version is gone (there is no preview pane any more).

## Emoji and fonts

The emoji list is built in (`utils/Emoji.js`, about 400 entries). Showing the emoji needs an emoji font on the system, for
example `noto-fonts-emoji`.
