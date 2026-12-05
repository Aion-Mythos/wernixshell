# Quick

Quick is the search popup of Wernix Shell. Press **Alt + Space** and a small pill appears at the top of the screen; as you
type it grows into a panel of results, and it shrinks back when you clear the text or press Esc. It is not the app launcher
(that is a tap on Super); Quick is for finding anything.

## Open it

```lua
hl.bind("ALT + Space", hl.dsp.global("wernixshell:quick"))
```

Or from a terminal or a script:

```bash
qs -c wernixshell ipc call quick toggle        # also: open, close, state
qs -c wernixshell ipc call quick query "5 km in mi"   # open it with this text typed
```

## What it finds

Results come in groups, in the order you choose in **Settings > Quick > Sources**. A group that holds an exact or
prefix match jumps ahead of groups that only matched loosely; the calculator is always first and the web fallback last.

| Source | You type | Enter does |
|---|---|---|
| Calculator | `12*7`, `20% of 150`, `sqrt(16)`, `2^10`, `pi*2` | copies the result |
| Conversions | `5 km in mi`, `70f to c`, `2.5 h to min`, `1 gb to mb` | copies the result (length, mass, volume, time, data, speed, area, angle, temperature; no network, so no currencies) |
| Apps | part of a name, generic name, keyword | launches it |
| Open windows | part of a title or app name | switches to that window |
| Files and folders | part of a name | opens it (needs `wernixd`, see below) |
| Settings | a page or an option: `wallpaper folder`, `dnd` | opens Settings on that page and flashes the row |
| Clipboard history | text you copied | copies it again (needs `cliphist`) |
| Commands | `> htop`, `> sudo pacman -Syu` | runs it in a terminal (see below) |
| Web search | anything | opens the search in your browser; a web address opens directly |
| Emoji | `:fire`, `:heart` | copies the emoji |

Matched letters are picked out in the accent colour. The **Tab** key cycles the filters (All, Apps, Windows, Files,
Settings, Clipboard, Emoji); with a filter on and nothing typed, Apps shows your favourites and recent apps, Windows lists
every window and Clipboard your latest copies.

### Commands

`>` followed by a command runs it in a terminal, after you confirm with Enter. A command that looks risky (`sudo`, `rm`,
`dd`, `pacman`, `systemctl`...) is drawn in red and needs Enter twice. The terminal is **Settings > Quick > Terminal for
commands**: `auto` takes `$TERMINAL` or the first of kitty, foot, ghostty, alacritty, wezterm, konsole, gnome-terminal,
xfce4-terminal, xterm that is installed; or write your own command (`kitty`, `foot`, `alacritty -e`). The terminal stays
open after the command ends until you press Enter. `Ctrl + Enter` runs it in the background without a terminal. Typing
`>` and a word also lists the session actions (Lock, Sleep, and with "Dangerous actions" on, Log out, Reboot, Shut down).

## Keys

| Key | |
|---|---|
| Up / Down, PgUp / PgDn | move through the results |
| Enter | the default action (shown at the bottom left) |
| Ctrl + Enter, Alt + Enter | the second and third action of that result |
| Right arrow (at the end of the text) or a right click | the action menu: Open, Open containing folder, Copy path, Open with... for files |
| Tab, Shift + Tab | next and previous filter |
| Esc | closes the menu, then leaves "Open with", clears the text, resets the filter, and finally closes |

The panel gets a preview pane on the right when the screen is at least 1280 px wide (turn it off in Settings): a thumbnail
for pictures, the first lines of text files, details for folders, apps and windows, and the answer of the calculator in big
type. The time a file search took is shown subtly at the bottom ("0.9 ms").

## Files: the wernixd daemon

File and folder search is done by **wernixd** (repository `quick`), a small background program that indexes your files
and answers in about a millisecond. Quick only talks to it; if it is not running, Quick shows one quiet row
("File search is off — start wernixd", Enter tries `systemctl --user start wernixd`) and every other source keeps working.
**Settings > Quick** shows whether it runs, how many files and folders it has indexed and its version, and has a
**Reindex** button.

### Protocol

A Unix socket at `$XDG_RUNTIME_DIR/wernixd.sock`, one JSON object per line in each direction. Quick opens the connection
when it opens and closes it when it closes (the Settings page keeps it while it is on screen).

```json
{"id":1,"cmd":"search","query":"report","limit":24,"kind":"any"}
{"id":1,"ok":true,"took_us":850,"results":[{"path":"/home/me/Documents/annual-report.pdf","name":"annual-report.pdf","kind":"file","score":71.5,"mtime":1764930000,"size":45312,"hl":[[7,13]]}]}
```

* `kind` is `file`, `dir` or `any`. `mtime` is Unix seconds, `size` bytes.
* `hl` are the matched character ranges of `name` as `[start, end)` pairs. Without it Quick works them out itself.
* Answers carry the `id` of the request. Quick debounces typing (about 45 ms) and drops an answer that is not for its newest request.
* `{"cmd":"opened","path":"..."}` is sent when you open a result, so the daemon can rank what you use higher. No answer is needed.
* `{"id":2,"cmd":"status"}` gives `{"id":2,"ok":true,"files":1234,"dirs":200,"indexing":false,"watching":4,"version":"0.1.0"}`.
* `{"id":3,"cmd":"reindex"}` (optional) asks it to read everything again. A daemon without it answers `{"ok":false,"error":"unknown command"}` and Settings says so.
* Any failure is `{"id":N,"ok":false,"error":"..."}`.

## Settings

Everything is in `~/.config/wernixshell/shell.json` under `quick`, and in **Settings > Quick**:

| Key | Default | |
|---|---|---|
| `sources` | all nine, see above | the sources that are on, in order; one missing from the list is off |
| `engine` | `duckduckgo` | `google`, `brave`, `startpage`, `bing`, `wikipedia` or `custom` |
| `customEngine` | a DuckDuckGo address | used with `custom`; `%s` is replaced by the text |
| `terminal` | `auto` | the terminal for `>` commands |
| `preview` | `true` | the preview pane |
| `timing` | `true` | the search time of the file search |

## Emoji and fonts

The emoji list is built in (`utils/Emoji.js`, about 400 entries). Showing the emoji needs an emoji font on the system, for
example `noto-fonts-emoji`.
