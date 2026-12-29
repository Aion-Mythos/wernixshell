# wernix monitor

A system monitor and task manager for Linux, written in [Blood](https://github.com/anomalyco/blood) with `pkg/ui`.

## Build and run

Needs Blood 0.0.26 on `PATH`, Clang 19+, wgpu-native v29 (default `~/.local/wgpu`, else `WGPU_PREFIX=`),
a Vulkan driver and the Wayland, xkbcommon, FreeType, HarfBuzz and Fontconfig headers.

    ./build.sh            # builds ./wernix-monitor
    ./wernix-monitor
    ./build.sh check      # also: lint, test

`build.sh` is needed because Blood lets a downloaded package read headers only from system roots. It
puts a Clang wrapper in `.toolchain/` so that the wgpu headers count as one.

## Pages

The sidebar has a row per device with a one-minute graph and its current value, so all of them can be seen from
any page; a GPU and a
battery row appear when the machine has them; below those are Processes and History. The number keys switch
pages in sidebar order (`--page N` opens on one): with both, 5 is GPU, 6 Battery, 7 Processes, 8 History.

Device pages hold boxed graphs of the last minute, sampled twice a second, and a column of figures read
from `/proc` and `/sys`. A figure the machine does not give is left out.

1. **Processor**: the total and a graph per thread; speed, processes, threads, uptime, caches, temperature.
2. **Memory**: use and swap, and a bar of used, cached and free.
3. **Disk**: active time and transfer rate of the physical disks, and how full each mount is.
4. **Network**: received and sent, plus a graph per interface when there is more than one.
5. **GPU** (Intel with the i915 driver only): frequency, and busy time **estimated** from how long the GPU
   was not in its RC6 sleep state. No memory, temperature or per-process figures.
6. **Battery**: charge, state, power draw, time left at the present rate, health (full / design capacity),
   cycles. The first system battery only; read every 5 s. GPU and battery are live only, not in History.
7. **Processes**: grouped by executable name; click an app to open it. CPU % (share of the whole machine),
   resident memory and disk rate. The disk rate of another user's process cannot be read and shows as `-`.
   Sort by CPU, memory or disk rate, filter by name, app, user or PID; the first 200 rows are listed. An app's row has
   no kill button: **End** on a process sends SIGTERM to that PID, **Force kill** on the selected one sends
   SIGKILL. Each needs a second press on **Sure?** within 4 seconds. Escape cancels. The start time is
   checked first, so a recycled PID is never signalled.

   Picking a process opens a panel under the table with its full command line (read live, kept only in
   memory, never written to disk) and:
   - **Pause** (SIGSTOP, pressed again on **Sure?**) and **Resume** (SIGCONT). Paused processes are marked.
     The monitor, the programs it runs under, Hyprland, Xwayland, the shell (`qs`), pipewire, wireplumber, dbus and systemd are
     refused, since pausing them freezes the desktop.
   - **Lower** and **Raise** priority: nice +5 or -5 on every thread of that one process, through `renice`
     (util-linux). Without administrator rights the system refuses to raise it, including back to where it
     was, and the page says so.
8. **History**: 1 hour, 24 hours or 7 days of what the recorder saved. Breaks in a line were not recorded.
   Point at a graph, or click to hold, to mark that moment on every graph and list the apps that were
   busiest and biggest then, with the date and time. Names only, never command lines. An app is the
   recorded processes (top 8 by CPU and by memory) added up by name, so one with many small processes
   reads low. Search the start and exit events. Longer ranges fill in a day at a time, newest first, and
   the window keeps responding; only the 1 hour view refreshes by itself.

The window uses about 3% of one core and 100 MB of memory.

## Recording

    ./wernix-monitor --record     # no window; runs until stopped

Every 10 s it saves CPU (total and per thread), memory, swap, network, disk rates, temperature, the top 8
processes by CPU and by memory (PID, name, user, CPU %, memory) and the processes that started or exited.
Never command lines or arguments. **A process that starts and ends between two samples is missed.** Kernel
workers (`kworker/*`) are left out of the events.

Files are `~/.local/state/wernix-monitor/YYYY-MM-DD.jsonl` (UTC day; `WERNIX_MONITOR_DIR` overrides the
directory), directory mode 0700, files 0600, deleted after 7 days. A half-written last line is skipped.
Only one recorder can run at a time.

Cost on an 8-thread laptop with about 350 processes: about 0.1% of one core, 8 MB of memory, and about
1.4 KB per sample: roughly 12 MB a day, 85-100 MB for 7 days.

### Warnings

The recorder (only the recorder, so it must be running) warns through `notify-send` when:

| Condition | For | Says |
|---|---|---|
| CPU temperature at 90 °C or more | 30 s | the temperature |
| total processor use above 90% | 5 min | the busiest app |
| memory use above 90% | 1 min | the share used and the app holding the most |

A warning is not repeated until its condition has cleared and 10 minutes have passed. Time asleep (more than
30 s between samples) does not count towards the "For" column. The app named is the top one at the moment of
the warning. Without a temperature sensor there is no heat warning; without `notify-send` the failure is
printed to the recorder's log and recording goes on. The history files are unchanged.

To run it from login (nothing does this for you):

    cp wernix-monitor-record.service ~/.config/systemd/user/   # edit ExecStart if the binary is elsewhere
    systemctl --user daemon-reload
    systemctl --user enable --now wernix-monitor-record.service

## Look

Colours are the theme in `~/.config/wernixshell/shell.json`, read at start, on the shell's surface ladder
(`utils/Colours.js`). Theme files come from `~/.config/quickshell/wernixshell` (or `WERNIXSHELL_DIR`); for
the "dynamic" theme it runs `exts` on the wallpaper as the shell does. Anything unreadable falls back to
wernixos dark. Titles and figures are Oxanium, loaded from the shell's `assets/fonts`; text is Adwaita Sans.
