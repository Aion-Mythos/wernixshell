// Where the shell keeps its files. A singleton: one shared instance, used as `Paths.config`.
pragma Singleton
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string config: home + "/.config/wernixshell"
    readonly property string state: home + "/.local/state/wernixshell"
    readonly property string cache: home + "/.cache/wernixshell"
    // A path as a file:// address: "#", "?" and "%" in a name would otherwise be read as part of the address.
    function url(path) { return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F"); }
}
