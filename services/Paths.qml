// Where the shell keeps its files. A singleton: one shared instance, used as `Paths.config`.
pragma Singleton
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string config: home + "/.config/wernixshell"
    readonly property string state: home + "/.local/state/wernixshell"
    readonly property string cache: home + "/.cache/wernixshell"
}
