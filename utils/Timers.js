.pragma library
// Text in and out of the timers (services/Timers.qml).

// "10m tea", "1h 30m", "90 s", "5 minutes pasta" or just "25" (minutes) as { seconds, label }, or null when it does not
// start with a length of time between a second and a day.
function parse(text) {
    let rest = String(text).trim(), seconds = 0, found = false;
    const part = /^(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)(?![a-z])\s*/i;
    for (let m = rest.match(part); m; m = rest.match(part)) {
        seconds += parseFloat(m[1].replace(",", ".")) * ({ h: 3600, m: 60, s: 1 })[m[2][0].toLowerCase()];
        rest = rest.slice(m[0].length);
        found = true;
    }
    if (!found) {
        const plain = rest.match(/^(\d+(?:[.,]\d+)?)(?:\s+|$)/);
        if (!plain) return null;
        seconds = parseFloat(plain[1].replace(",", ".")) * 60;
        rest = rest.slice(plain[0].length);
    }
    seconds = Math.round(seconds);
    return seconds >= 1 && seconds <= 86400 ? { seconds, label: rest.trim() } : null;
}

// What is typed in Quick: "timer 10m tea" gives { timer: { seconds, label } }, "todo buy milk" gives { task }. Without a
// length of time or a text yet { hint }, and null for anything else.
function command(text) {
    const m = String(text).trim().match(/^(timer|todo)(?:\s+(.*))?$/i);
    if (!m) return null;
    const rest = (m[2] ?? "").trim(), isTimer = m[1].toLowerCase() === "timer";
    const timer = isTimer ? parse(rest) : null;
    if (timer) return { timer };
    if (!isTimer && rest !== "") return { task: rest };
    return { hint: isTimer ? "Type how long: timer 10m tea" : "Type what to do: todo buy milk" };
}

// 5400 as "1 h 30 min", 90 as "1 min 30 s".
function length(seconds) {
    const h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60, s = seconds % 60;
    return [h && h + " h", m && m + " min", s && s + " s"].filter(x => x).join(" ") || "0 s";
}

// Seconds left on a timer { total, endsAt, left, done }: `left` counts while it is paused, `endsAt` (ms) while it runs.
function remaining(timer, now) {
    if (timer.done) return 0;
    return timer.endsAt === 0 ? timer.left : Math.max(0, Math.min(timer.total, Math.ceil((timer.endsAt - now) / 1000)));
}
