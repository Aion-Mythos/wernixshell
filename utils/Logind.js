.pragma library
// What systemd-logind says, one line at a time, as `gdbus` prints it (modules/lock/SleepWatch.qml).

// GetSession answers "(objectpath '/org/freedesktop/login1/session/_32',)". "" for any other line.
function sessionPath(line) { return (line.match(/^\(objectpath '(\/org\/freedesktop\/login1\/session\/\w+)',\)$/) ?? ["", ""])[1]; }

// "sleep" (about to sleep), "wake" (awake, or the sleep was cancelled), "lock" (asked to lock the session at path `session`) or
// "". The answer to PreparingForSleep counts too: "(<true>,)" is a sleep that began before we listened. The whole line has
// to match, because other signals can carry text chosen by programs.
function event(line, session) {
    switch (line) {
    case "(<true>,)":
    case "/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)": return "sleep";
    case "(<false>,)":
    case "/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (false,)": return "wake";
    }
    return session !== "" && line === session + ": org.freedesktop.login1.Session.Lock ()" ? "lock" : "";
}
