.pragma library
// Dates in plain words ("call Ali tomorrow 5pm"), repeats and .ics calendar files, for services/Planner and Calendars.
// From Gnomon (services/day.js).
// A day is a whole number (days since 1970) or its key "2026-12-26"; wall time becomes milliseconds only through local Date constructors, so clock changes cost nothing.

function parts(n) { const d = new Date(n * 864e5); return { y: d.getUTCFullYear(), m: d.getUTCMonth(), d: d.getUTCDate() } }
function num(key) { return Math.round(Date.UTC(+key.slice(0, 4), key.slice(5, 7) - 1, +key.slice(8, 10)) / 864e5) }
function key(n) { return new Date(n * 864e5).toISOString().slice(0, 10) }
function numOf(date) { return Math.round(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 864e5) }
function dateOf(n, minutes) { const p = parts(n); return new Date(p.y, p.m, p.d, 0, minutes || 0) }
function dow(n) { return (n + 4) % 7 }                    // 0 is Sunday
function iso(n) { return (n + 3) % 7 }                    // 0 is Monday
function monthLength(y, m) { return new Date(Date.UTC(y, m + 1, 0)).getUTCDate() }
function pad(v) { return String(v).padStart(2, "0") }
function minutesOf(time) { return time.slice(0, 2) * 60 + +time.slice(3, 5) }
function timeOf(minutes) { return pad(Math.floor(minutes / 60)) + ":" + pad(minutes % 60) }

// ---- Plain words ----
const DAYS = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"], MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
const DAY = "(sunday|monday|tuesday|wednesday|thursday|friday|saturday)", SHORT = "(sun|mon|tues?|wed|thu(?:rs?)?|fri|sat)"
const MONTH = "(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)"
const REPEATS = { day: "daily", weekday: "weekdays", workday: "weekdays", week: "weekly", month: "monthly", year: "yearly" }

function clockMinutes(h, m, half) {
    h = +h; m = +(m || 0); half = (half || "").toLowerCase()
    if (m > 59 || (half ? h < 1 || h > 12 : h > 23)) return -1
    return (half ? h % 12 + (half === "pm" ? 12 : 0) : h) * 60 + m
}

// "Dentist tomorrow 15:30 for 45m every month" -> { title, date, time, minutes, repeat }. No time makes it a to-do.
// now: a Date. shown: the day meant when none is said. Words between double quotes are always title.
function parse(text, now, shown) {
    const today = numOf(now), nowMinutes = now.getHours() * 60 + now.getMinutes(), end = "(?=[\\s,])"
    const kept = []
    let t = " " + text.replace(/"[^"]+"/g, q => "\u0001" + (kept.push(q) - 1) + "\u0001") + " "
    const take = (pattern, use) => {
        const m = t.match(new RegExp("\\s" + pattern, "i"))
        if (!m || use(m) === false) return false
        t = t.slice(0, m.index) + " " + t.slice(m.index + m[0].length)
        return true
    }
    let day = null, time = null, minutes = null, repeat = null, weekday = null, next = false, evening = false
    const pastToday = () => time !== null && time <= nowMinutes

    take("every\\s+(day|weekday|workday|week|month|year)" + end, m => { repeat = REPEATS[m[1].toLowerCase()] })
        || take("every\\s+(?:" + DAY + "|" + SHORT + ")" + end, m => { repeat = "weekly"; weekday = DAYS.indexOf((m[1] || m[2]).slice(0, 3).toLowerCase()) })
        || take("(daily|weekdays|weekly|monthly|yearly)\\s*$", m => { repeat = m[1].toLowerCase() })

    const soon = take("in\\s+(\\d+|an?)\\s*(minutes?|mins?|m|hours?|hrs?|h)" + end, m => {
        const d = new Date(now.getTime() + (parseInt(m[1]) || 1) * (/^h/i.test(m[2]) ? 36e5 : 6e4))
        day = numOf(d); time = d.getHours() * 60 + d.getMinutes()
    })
    const real = (y, m, d) => m >= 0 && m < 12 && d >= 1 && d <= monthLength(y, m) ? num(y + "-" + pad(m + 1) + "-" + pad(d)) : -1
    const named = (d, name, year) => {
        const m = MONTHS.indexOf(name.slice(0, 3).toLowerCase())
        if (year) day = real(+year, m, +d)
        else for (let y = parts(today).y, i = 0; i < 9; i++) { day = real(y + i, m, +d); if (day >= today) break }
        if (day < 0) { day = null; return false }
    }
    if (!soon && weekday === null)
        take("(?:on\\s+)?(\\d{4})-(\\d{1,2})-(\\d{1,2})" + end, m => { const n = real(+m[1], m[2] - 1, +m[3]); if (n < 0) return false; day = n })
        || take("(?:the\\s+)?day after tomorrow" + end, () => { day = today + 2 })
        || take("(today|tonight|tomorrow|tmrw|tmr)" + end, m => { const w = m[1].toLowerCase(); evening = w === "tonight"; day = today + (w[2] === "d" || evening ? 0 : 1) })
        || take("in\\s+(\\d+|an?)\\s+(day|week|month)s?" + end, m => {
            const count = parseInt(m[1]) || 1, p = parts(today)
            if (m[2].toLowerCase() !== "month") day = today + count * (m[2].toLowerCase() === "week" ? 7 : 1)
            else { const first = parts(num(key(numOf(new Date(p.y, p.m + count, 1))))); day = real(first.y, first.m, Math.min(p.d, monthLength(first.y, first.m))) }
        })
        || take("(?:on\\s+)?(?:the\\s+)?(\\d{1,2})(?:st|nd|rd|th)?\\s+(?:of\\s+)?" + MONTH + "\\.?(?:\\s+(\\d{4}))?" + end, m => named(m[1], m[2], m[3]))
        || take("(?:on\\s+)?" + MONTH + "\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?(?:,?\\s+(\\d{4}))?" + end, m => named(m[2], m[1], m[3]))
        || take("on\\s+the\\s+(\\d{1,2})(?:st|nd|rd|th)" + end, m => {
            const p = parts(today)
            for (let i = 0, n; i < 12 && day === null; i++) { n = real(p.y + Math.floor((p.m + i) / 12), (p.m + i) % 12, +m[1]); if (n >= today) day = n }
            if (day === null) return false
        })
        || take("(?:on\\s+|this\\s+|(next)\\s+)?" + DAY + end, m => { next = !!m[1]; weekday = DAYS.indexOf(m[2].slice(0, 3).toLowerCase()) })
        // Short names are also words ("sun cream"), so they need a sign that a day is meant.
        || take("(?:on|this|(next))\\s+" + SHORT + end, m => { next = !!m[1]; weekday = DAYS.indexOf(m[2].slice(0, 3).toLowerCase()) })
        || take(SHORT + "(?=,?\\s*$|,?\\s+(?:at|from|for|every|noon|midnight|\\d))", m => { weekday = DAYS.indexOf(m[1].slice(0, 3).toLowerCase()) })

    if (time === null)
        take("(?:from\\s+|at\\s+)?(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)?\\s*(?:-|\u2013|to|until)\\s*(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)?" + end, m => {
            if (!m[2] && !m[3] && !m[5] && !m[6]) return false
            const to = clockMinutes(m[4], m[5], m[6]), half = m[3] || (m[6] && clockMinutes(m[1], m[2], m[6]) > to ? "am" : m[6]), from = clockMinutes(m[1], m[2], half)
            if (from < 0 || to < 0) return false
            time = from; minutes = (to - from + 1440) % 1440 || 1440
        })
        || take("(?:at\\s+|from\\s+)?(\\d{1,2}):(\\d{2})\\s*(am|pm)?" + end, m => { const v = clockMinutes(m[1], m[2], m[3]); if (v < 0) return false; time = v })
        || take("(?:at\\s+|from\\s+)?(\\d{1,2})\\s*(am|pm)" + end, m => { const v = clockMinutes(m[1], 0, m[2]); if (v < 0) return false; time = v })
        || take("(?:at\\s+)?(noon|midday|midnight)" + end, m => { time = m[1].toLowerCase() === "midnight" ? 0 : 720 })
        || take("at\\s+(\\d{1,2})" + end, m => { const v = clockMinutes(m[1]); if (v < 0) return false; time = v + (v >= 60 && v < 420 ? 720 : 0) })   // "at 4" is the afternoon
    if (time === null && evening) time = 1200

    if (time !== null && minutes === null) {
        take("for\\s+(half\\s+)?an\\s+hour" + end, m => { minutes = m[1] ? 30 : 60 })
            || take("for\\s+(\\d+(?:[.,]\\d+)?)\\s*(hours?|hrs?|h|minutes?|mins?|m)(?:\\s*(\\d{1,2})\\s*(?:minutes?|mins?|m)?)?" + end, m => {
                const v = Math.round(m[1].replace(",", ".") * (/^h/i.test(m[2]) ? 60 : 1)) + +(m[3] || 0)
                if (v < 1 || v > 10080) return false
                minutes = v
            })
        if (minutes === null) minutes = 60
    }
    if (weekday !== null) {
        const ahead = (weekday - dow(today) + 7) % 7
        day = next ? today - iso(today) + 7 + (weekday + 6) % 7 : today + (ahead === 0 && pastToday() ? 7 : ahead)
    }
    if (day === null && (time !== null || repeat || shown !== today)) {
        day = shown + (shown === today && pastToday() ? 1 : 0)
        while (repeat === "weekdays" && iso(day) > 4) day++
    }
    let title = t.replace(/\s+/g, " ").replace(/^[\s,]+|[\s,]+$/g, "")
    if (/^\u0001\d+\u0001$/.test(title)) title = kept[0].slice(1, -1).trim()
    else title = title.replace(/\u0001(\d+)\u0001/g, (m, i) => kept[i])
    return { title: title, date: day === null ? null : key(day), time: time === null ? null : timeOf(time), minutes: minutes, repeat: repeat }
}
// ---- Repeats ----
// item: { id, title, date, time, minutes, repeat, done: [keys], skip: [keys] }. From .ics also: until, every, days: [{ nth, day }], month, length (days), zone, file.
function onDay(days, n) {
    const p = parts(n), left = monthLength(p.y, p.m) - p.d
    return days.some(w => w.day === dow(n) && (!w.nth || (w.nth > 0 ? Math.ceil(p.d / 7) === w.nth : Math.floor(left / 7) + 1 === -w.nth)))
}
function begins(item, first, n) {
    if (n < first || (item.until && n > num(item.until)) || (item.skip && item.skip.includes(key(n)))) return false
    if (!item.repeat) return n === first
    const every = item.every || 1, p = parts(n), q = parts(first), length = monthLength(p.y, p.m)
    // The 31st of a short month: its last day for the user's own, none for calendars, as their standard says.
    const sameDate = () => item.days ? onDay(item.days, n) : p.d === q.d || (!item.file && p.d === length && q.d > length)
    switch (item.repeat) {
    case "daily": return (n - first) % every === 0 && (!item.days || onDay(item.days, n))
    case "weekdays": return iso(n) < 5
    case "weekly": return ((n - iso(n)) - (first - iso(first))) / 7 % every === 0 && (item.days ? onDay(item.days, n) : dow(n) === dow(first))
    case "monthly": return ((p.y - q.y) * 12 + p.m - q.m) % every === 0 && sameDate()
    case "yearly": return (p.y - q.y) % every === 0 && p.m === (item.month ?? q.m) && sameDate()
    }
    return false
}
// zone: undefined for this computer's, else [{ at, offset }] by its own wall clock, offsets in minutes.
function moment(zone, n, minutes) {
    if (!zone) return dateOf(n, minutes).getTime()
    const wall = n * 864e5 + minutes * 6e4
    let offset = zone[0].offset
    for (const z of zone) if (z.at <= wall) offset = z.offset
    return wall - offset * 6e4
}
// Every occurrence that touches the days from..to (to not included), untimed ones first.
function expand(items, from, to) {
    const lo = dateOf(from).getTime(), hi = dateOf(to).getTime(), out = []
    for (const item of items) {
        if (!item.date) continue
        const first = num(item.date), length = item.time ? Math.ceil(item.minutes / 1440) : item.length || 1
        const stop = Math.min(to + 1, item.repeat ? Infinity : first)
        for (let n = Math.max(first, from - length - 1); n <= stop; n++) {
            if (!begins(item, first, n)) continue
            const start = item.time ? moment(item.zone, n, minutesOf(item.time)) : dateOf(n).getTime()
            const end = item.time ? start + item.minutes * 6e4 : dateOf(n + length).getTime()
            if (start < hi && (end > lo || start >= lo)) out.push(occurrence(item, key(n), start, end))
        }
    }
    return out.sort((a, b) => !!a.time - !!b.time || a.start - b.start)
}
function occurrence(item, day, start, end) {
    return { id: item.id, title: item.title, day: day, start: start, end: end, time: item.time, todo: !item.time && !item.file, done: !!item.done && item.done.includes(day), repeat: item.repeat, file: item.file || "", late: false }
}
// ---- .ics ----
// shortcut: BYSETPOS, BYWEEKNO, BYYEARDAY, BYMONTHDAY lists and hourly rules show only the first date; extend begins() if a calendar needs them.
function ics(text, file) {
    const events = [], zones = {}
    let event = null, zone = null, rule = null, inner = 0
    const stamp = p => {
        const m = p.value.match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)\d*(Z)?)?/)
        return m && { n: num(m[1] + "-" + m[2] + "-" + m[3]), minutes: m[4] === undefined ? null : m[4] * 60 + +m[5], zone: m[6] ? [{ at: 0, offset: 0 }] : zones[p.tz] }
    }
    const rrule = value => { const r = {}; for (const part of value.split(";")) { const i = part.indexOf("="); r[part.slice(0, i).toUpperCase()] = part.slice(i + 1).toUpperCase() } return r }
    const repeats = (item, value) => {
        const r = rrule(value), days = r.BYDAY && r.BYDAY.split(",").map(d => ({ nth: parseInt(d) || 0, day: ["SU", "MO", "TU", "WE", "TH", "FR", "SA"].indexOf(d.slice(-2)) }))
        const simple = !r.BYSETPOS && !r.BYWEEKNO && !r.BYYEARDAY && !/,/.test(r.BYMONTH || "") && (!r.BYMONTHDAY || +r.BYMONTHDAY === parts(num(item.date)).d) && (r.FREQ === "YEARLY" || !r.BYMONTH)
        if (!simple || !["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].includes(r.FREQ)) return r
        item.repeat = r.FREQ.toLowerCase()
        if (r.INTERVAL > 1) item.every = +r.INTERVAL
        if (days) item.days = days
        if (r.BYMONTH) item.month = r.BYMONTH - 1
        return r
    }
    for (const line of text.replace(/\r?\n[ \t]/g, "").split(/\r?\n/)) {
        const m = line.match(/^([\w-]+)((?:;[\w-]+=(?:"[^"]*"|[^;:"]*))*):(.*)$/)
        if (!m) continue
        const name = m[1].toUpperCase(), tz = (m[2].match(/;TZID="?([^";]*)/i) || [])[1], p = { value: m[3].trim(), tz: tz }, kind = p.value.toUpperCase()
        if (name === "BEGIN") {
            if (kind === "VEVENT") event = { EXDATE: [] }
            else if (kind === "VTIMEZONE") zone = { rules: [] }
            else if (zone && (kind === "STANDARD" || kind === "DAYLIGHT")) zone.rules.push(rule = {})
            else if (event) inner++
        } else if (name === "END") {
            if (kind === "VEVENT") { events.push(event); event = null; inner = 0 }
            else if (kind === "VTIMEZONE") { zones[zone.id] = turns(zone.rules); zone = null }
            else if (zone) rule = null
            else if (event) inner--
        } else if (event) { if (!inner) { if (name === "EXDATE") for (const v of p.value.split(",")) event.EXDATE.push({ value: v, tz: tz }); else event[name] = p } }
        else if (rule) rule[name] = p
        else if (zone && name === "TZID") zone.id = p.value
    }
    // When a zone changes its offset, from its own rules.
    function turns(rules) {
        const out = [], last = numOf(new Date()) + 1500
        for (const r of rules) {
            const s = r.DTSTART && stamp(r.DTSTART), o = r.TZOFFSETTO && r.TZOFFSETTO.value.match(/([+-])(\d\d)(\d\d)/)
            if (!s || !o) continue
            const item = { date: key(s.n), repeat: null, file: "zone" }, offset = (o[1] === "-" ? -1 : 1) * (o[2] * 60 + +o[3]), until = r.RRULE && (repeats(item, r.RRULE.value).UNTIL || "")
            if (until) item.until = until.slice(0, 4) + "-" + until.slice(4, 6) + "-" + until.slice(6, 8)
            for (let n = s.n; n <= (item.repeat ? last : s.n); n++) if (begins(item, s.n, n)) out.push({ at: n * 864e5 + s.minutes * 6e4, offset: offset })
        }
        return out.length ? out.sort((a, b) => a.at - b.at) : undefined
    }
    const out = [], byUid = {}
    const at = s => moment(s.zone, s.n, s.minutes || 0)
    for (const e of events) {
        const s = e.DTSTART && stamp(e.DTSTART)
        if (!s) continue
        const item = { id: file + "/" + out.length, title: e.SUMMARY ? e.SUMMARY.value.replace(/\\n/gi, " ").replace(/\\(.)/g, "$1") : "Untitled", date: key(s.n), time: s.minutes === null ? null : timeOf(s.minutes), minutes: null, repeat: null, skip: [], file: file }
        if (s.zone) item.zone = s.zone
        const e2 = e.DTEND && stamp(e.DTEND), d = e.DURATION && e.DURATION.value.match(/P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?)?/)
        const lasts = e2 ? (s.minutes === null ? (e2.n - s.n) * 1440 : (at(e2) - at(s)) / 6e4) : d ? (d[1] || 0) * 10080 + (d[2] || 0) * 1440 + (d[3] || 0) * 60 + +(d[4] || 0) : 0
        if (item.time) item.minutes = Math.max(0, lasts)
        else item.length = Math.max(1, Math.round(lasts / 1440))
        // The day in the item's own zone on which it begins at this moment.
        const dayOf = x => { if (x.minutes === null) return x.n; const ms = at(x); let n = x.n + 1; while (moment(item.zone, n, s.minutes) > ms) n--; return n }
        const r = e.RRULE ? repeats(item, e.RRULE.value) : {}
        const until = r.UNTIL && stamp({ value: r.UNTIL, tz: e.DTSTART.tz })
        if (until) item.until = key(dayOf(until))
        else if (r.COUNT && item.repeat) {
            let n = s.n
            for (let left = +r.COUNT, i = 0; i < 40000; i++, n++) if (begins(item, s.n, n) && --left <= 0) break
            item.until = key(n)
        }
        for (const x of e.EXDATE) { const v = stamp(x); if (v) item.skip.push(key(dayOf(v))) }
        const entry = { item: item, dayOf: dayOf, moved: e["RECURRENCE-ID"] && stamp(e["RECURRENCE-ID"]), uid: e.UID ? e.UID.value : item.id, gone: !!e.STATUS && e.STATUS.value.toUpperCase() === "CANCELLED" }
        if (!entry.moved) byUid[entry.uid] = entry
        out.push(entry)
    }
    for (const o of out) if (o.moved && byUid[o.uid]) byUid[o.uid].item.skip.push(key(byUid[o.uid].dayOf(o.moved)))
    return out.filter(o => !o.gone).map(o => o.item)
}

// ---- For the planner ----
// What was typed as a task: { text, date, start, time, repeat }. date and time are null when none was said.
// shown: the day meant when none is said; without it, or on today, such a task has no day.
function task(typed, now, shown) {
    const p = parse(typed, now, shown || numOf(now))
    return p.title ? { text: p.title, date: p.date, start: p.date, time: p.time, repeat: p.repeat } : { text: typed.trim(), date: null, start: null, time: null, repeat: null }
}
// The moment (ms) a task is due: its time, or the end of its day; Infinity without a date.
function due(t) { return !t.date ? Infinity : t.time ? dateOf(num(t.date), minutesOf(t.time)).getTime() : dateOf(num(t.date) + 1).getTime() - 1 }
// The next day a repeating task falls on, after its own day and not before today. `start` is its first day: counted from
// there, "every month" on the 31st stays the 31st after a shorter month.
function following(t, today) {
    let n = Math.max(num(t.date) + 1, today)
    while (!begins(t, num(t.start), n)) n++
    return key(n)
}
// The tasks of one day. A repeating one is kept only with its next day, so the days after that are worked out ({ ahead: true }).
function tasksOn(tasks, n) {
    const out = []
    for (const t of tasks) {
        if (!t.date) continue
        if (num(t.date) === n) out.push(t)
        else if (t.repeat && !t.done && n > num(t.date) && begins(t, num(t.start), n)) out.push(Object.assign({}, t, { date: key(n), ahead: true }))
    }
    return out
}
// "Today", "Tomorrow", "Yesterday", a weekday in the coming week, else "28 Dec".
function dayName(n, today) {
    const names = { "-1": "Yesterday", 0: "Today", 1: "Tomorrow" }, p = parts(n)
    if (names[n - today]) return names[n - today]
    if (n > today && n < today + 7) return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][dow(n)]
    return p.d + " " + ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][p.m] + (p.y === parts(today).y ? "" : " " + p.y)
}
