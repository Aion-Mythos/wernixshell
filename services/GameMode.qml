// Game mode: turn off animations, blur, shadows and gaps in Hyprland for the best frame rate. Turning it off reloads
// the Hyprland config, which puts your own settings back (SystemTheme then re-applies the theme colours).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool on: false

    function set(value) {
        on = value;
        if (value)
            Quickshell.execDetached(["hyprctl", "eval",
                "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } }, general = { gaps_in = 0, gaps_out = 0 } })"]);
        else
            Quickshell.execDetached(["hyprctl", "reload"]);
    }
    function toggle() { set(!on); }
}
