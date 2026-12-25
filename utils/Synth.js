.pragma library
// Every sound of the shell, made here from maths: no recordings. A sound is a list of notes; a note is one of four kinds:
//   hex     a tone with six overtones, the n-th one n*n times quieter and fading n times faster: soft, a little like glass
//   bell    a sine whose phase is pushed around by a second sine (FM): metal
//   air     noise through a narrow filter that slides from `f` to `to`: a swish, a slide, a breath
//   knock   a low sine that drops quickly, with a grain of noise at the start: a clunk
// Note: { kind, at, len (seconds), f, to (Hz, glides from one to the other), gain, attack, decay (higher fades faster) }.
// The tones come from one scale of simple ratios on D (1, 9/8, 5/4, 3/2, 5/3), so any two sounds go together.

const RATE = 44100, D = 293.66;
const n = (ratio, octave) => D * ratio * Math.pow(2, octave ?? 0);
const _1 = 1, _2 = 9 / 8, _3 = 5 / 4, _5 = 3 / 2, _6 = 5 / 3;
const hex = (at, f, len, more) => Object.assign({ kind: "hex", at, f, len, gain: 0.5 }, more);
const bell = (at, f, len, more) => Object.assign({ kind: "bell", at, f, len, gain: 0.4 }, more);
const air = (at, f, to, len, more) => Object.assign({ kind: "air", at, f, to, len, gain: 0.35, attack: len * 0.35, decay: 2 }, more);
const knock = (at, f, more) => Object.assign({ kind: "knock", at, f, to: f * 0.45, len: 0.11, gain: 0.8, decay: 6 }, more);

// How the tones sound. `stretch` makes them ring longer; `echo` is how much of the echoes is left. Noise and knocks stay the same.
const themes = {
    soft:  { label: "Soft", stretch: 1, echo: 1 },             // round: the overtones of `hex` above
    glass: { label: "Glass", stretch: 1.5, echo: 1.3 },        // the overtones of a struck bar, which are not whole multiples
    retro: { label: "Retro", stretch: 0.8, echo: 0 }           // a square wave, like an old games console
};

// name: { group (which switch in Settings turns it off), label, level (loudness, 0..1), notes }
const sounds = {
    // things you plug in
    // The classic "ba-dum": two round notes, up for in and down for out. Out is also an octave lower and ends in a thud, so
    // the two cannot be mixed up. A drive is the full sound, any other device a shorter one.
    insert:     { group: "devices", label: "Drive in",       level: 0.8, notes: [hex(0, n(_1, 1), 0.2, { decay: 3 }), hex(0.15, n(_5, 1), 0.75, { gain: 0.6 }), bell(0.15, n(_5, 1), 0.6, { gain: 0.12 })] },
    eject:      { group: "devices", label: "Drive out",      level: 0.8, notes: [hex(0, n(_5), 0.2, { decay: 3 }), hex(0.15, n(_1), 0.6, { gain: 0.6 }), knock(0.15, 110, { gain: 0.45, len: 0.18 })] },
    safe:       { group: "devices", label: "Safe to remove", level: 0.7, notes: [air(0, 1800, 500, 0.2), hex(0.1, n(_3, 1), 0.2, { decay: 3 }), hex(0.25, n(_1, 2), 0.7, { gain: 0.6 })] },
    plug:       { group: "devices", label: "Device in",      level: 0.65, notes: [hex(0, n(_1, 1), 0.12, { decay: 3 }), hex(0.1, n(_5, 1), 0.4, { gain: 0.6 })] },
    unplug:     { group: "devices", label: "Device out",     level: 0.65, notes: [hex(0, n(_5), 0.12, { decay: 3 }), hex(0.1, n(_1), 0.35, { gain: 0.6 })] },
    charge:     { group: "devices", label: "Charger in",     level: 0.8, notes: [knock(0, 130, { gain: 0.5 }), hex(0, n(_1), 0.24, { decay: 3 }), hex(0.18, n(_1, 1), 0.9, { gain: 0.6 })] },
    uncharge:   { group: "devices", label: "Charger out",    level: 0.7, notes: [hex(0, n(_1), 0.24, { decay: 3 }), hex(0.18, n(_1, -1), 0.6, { gain: 0.6 })] },
    connect:    { group: "devices", label: "Bluetooth on",   level: 0.6, notes: [hex(0, n(_3, 1), 0.12, { decay: 3 }), hex(0.09, n(_6, 1), 0.45, { gain: 0.6 })] },
    disconnect: { group: "devices", label: "Bluetooth off",  level: 0.6, notes: [hex(0, n(_6), 0.12, { decay: 3 }), hex(0.09, n(_3), 0.4, { gain: 0.6 })] },
    screen:     { group: "devices", label: "Monitor",        level: 0.7, notes: [air(0, 400, 1600, 0.3), hex(0.05, n(_1), 0.22, { decay: 3 }), hex(0.22, n(_5), 0.75, { gain: 0.6 })] },
    // windows
    open:       { group: "windows", label: "Window opens",   level: 0.34, notes: [air(0, 500, 2200, 0.13), hex(0.03, n(_1, 1), 0.2, { to: n(_3, 1), decay: 6 })] },
    close:      { group: "windows", label: "Window closes",  level: 0.34, notes: [air(0, 2000, 450, 0.14), hex(0, n(_3, 1), 0.18, { to: n(_5), decay: 6 })] },
    workspace:  { group: "windows", label: "Workspace",      level: 0.24, notes: [air(0, 700, 1300, 0.09), knock(0.03, 210, { gain: 0.45, len: 0.07 })] },
    fullscreen: { group: "windows", label: "Full screen",    level: 0.34, notes: [air(0, 300, 3000, 0.26), hex(0.08, n(_1), 0.35, { to: n(_5), decay: 5 })] },
    // the shell itself
    drawer:     { group: "shell", label: "Panel opens",      level: 0.26, notes: [air(0, 350, 1100, 0.16), knock(0.1, 150, { gain: 0.35 })] },
    drawerShut: { group: "shell", label: "Panel closes",     level: 0.24, notes: [air(0, 1000, 320, 0.15), knock(0.1, 120, { gain: 0.3 })] },
    on:         { group: "shell", label: "Switch on",        level: 0.4, notes: [knock(0, 320, { gain: 0.4, len: 0.05 }), hex(0.02, n(_5, 1), 0.16, { decay: 7 })] },
    off:        { group: "shell", label: "Switch off",       level: 0.4, notes: [knock(0, 240, { gain: 0.4, len: 0.05 }), hex(0.02, n(_1, 1), 0.16, { decay: 7 })] },
    tick:       { group: "shell", label: "Volume step",      level: 0.4, notes: [hex(0, n(_1, 2), 0.06, { decay: 7 }), knock(0, 420, { gain: 0.25, len: 0.03 })] },
    shutter:    { group: "shell", label: "Screenshot",       level: 0.6, notes: [air(0, 3800, 2400, 0.05, { gain: 0.8, attack: 0.002, decay: 6 }), knock(0.005, 500, { gain: 0.4, len: 0.04 }), air(0.09, 2600, 3600, 0.06, { gain: 0.7, attack: 0.002, decay: 6 }), knock(0.095, 380, { gain: 0.4, len: 0.05 })] },
    record:     { group: "shell", label: "Recording starts", level: 0.55, notes: [hex(0, n(_1, 1), 0.12), hex(0.16, n(_1, 1), 0.12), hex(0.32, n(_1, 2), 0.35)] },
    recorded:   { group: "shell", label: "Recording ends",   level: 0.55, notes: [hex(0, n(_1, 2), 0.12), hex(0.14, n(_1, 1), 0.4)] },
    lock:       { group: "shell", label: "Lock",             level: 0.6, notes: [knock(0, 240, { gain: 0.6 }), knock(0.09, 150), hex(0.1, n(_1), 0.4, { decay: 6 })] },
    unlock:     { group: "shell", label: "Unlock",           level: 0.6, notes: [knock(0, 190, { gain: 0.6 }), hex(0.07, n(_1, 1), 0.2), hex(0.14, n(_3, 1), 0.2), hex(0.21, n(_5, 1), 0.55)] },
    denied:     { group: "shell", label: "Wrong password",   level: 0.6, notes: [hex(0, n(_2, -1), 0.14, { gain: 0.7 }), hex(0.15, n(_1, -1), 0.3, { gain: 0.7 })] },
    welcome:    { group: "shell", label: "Shell starts",     level: 0.6, notes: [hex(0, n(_1), 1.3, { attack: 0.06, decay: 3 }), hex(0.12, n(_5), 1.2, { attack: 0.05, decay: 3 }), hex(0.24, n(_1, 1), 1.1, { decay: 3 }), bell(0.36, n(_3, 1), 1.1, { gain: 0.25 }), bell(0.48, n(_5, 1), 1.1, { gain: 0.2 }), bell(0.6, n(_1, 2), 1.2, { gain: 0.15 })] },
    // things that want your attention
    message:    { group: "alerts", label: "Notification",    level: 0.6, notes: [hex(0, n(_5, 1), 0.16, { decay: 3 }), hex(0.12, n(_1, 2), 0.65, { gain: 0.6 }), bell(0.12, n(_1, 2), 0.5, { gain: 0.1 })] },
    urgent:     { group: "alerts", label: "Urgent",          level: 0.85, notes: [bell(0, n(_1, 2), 0.25), bell(0.14, n(_6, 1), 0.25), bell(0.28, n(_1, 2), 0.25), bell(0.42, n(_6, 1), 0.6)] },
    warning:    { group: "alerts", label: "Warning",         level: 0.75, notes: [hex(0, n(_6), 0.22, { gain: 0.7 }), hex(0.2, n(_6), 0.22, { gain: 0.7 }), hex(0.4, n(_2), 0.6, { gain: 0.7 })] },
    timer:      { group: "alerts", label: "Timer",           level: 0.95, notes: [0, 0.75, 1.5].reduce((all, t) => [...all, bell(t, n(_1, 2), 0.3), bell(t + 0.12, n(_3, 2), 0.3), bell(t + 0.24, n(_5, 2), 0.7)], []) },
    done:       { group: "alerts", label: "Task done",       level: 0.5, notes: [hex(0, n(_3, 1), 0.14), hex(0.08, n(_5, 1), 0.14), bell(0.16, n(_1, 2), 0.6)] }
};
// Changes whenever a sound does, so files made by an older version are not used. Count MATHS up after a change to mix() or render().
const MATHS = 2;
function version(theme) { const s = MATHS + theme + JSON.stringify(sounds); let h = 7; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h.toString(36); }

// A sound takes a few hundred ms to work out. The functions with a * stop for a breath every PART samples (`yield`), so that
// services/Sounds.qml can do it bit by bit while the screen goes on; render() and wav() do it all at once.
const PART = 1024;
function finish(steps) { let step; do step = steps.next(); while (!step.done); return step.value; }
const render = (name, theme) => finish(renderSteps(name, theme));
const wav = (name, theme) => finish(wavSteps(name, theme));

// Adds one note to the samples in `out`.
function* mix(out, note, seed, theme) {
    const start = Math.round(note.at * RATE), count = Math.min(out.length - start, Math.round(note.len * RATE));
    const attack = Math.max(0.002, note.attack ?? 0.004), decay = note.decay ?? 5, ratio = (note.to ?? note.f) / note.f, TAU = 2 * Math.PI;
    let phase = 0, noise = seed, low = 0, band = 0;
    for (let i = 0; i < count; i++) {
        const t = i / RATE, x = i / count;                                                      // seconds, and how far along the note is
        const f = note.f * Math.pow(ratio, x);
        phase += TAU * f / RATE;
        const rise = t < attack ? 0.5 - 0.5 * Math.cos(Math.PI * t / attack) : 1;
        const env = rise * Math.exp(-decay * x) * Math.min(1, (1 - x) * 12);                    // the last bit goes to exactly nothing: no click
        let s = 0;
        if (theme === "retro" && (note.kind === "hex" || note.kind === "bell")) {
            for (let k = 1; k <= 9 && f * k < 16000; k += 2) s += Math.sin(phase * k) / k * 0.7;
        } else if (theme === "glass" && note.kind === "hex") {
            s = Math.sin(phase) + 0.4 * Math.sin(phase * 2.756) * Math.exp(-decay * x) + 0.2 * Math.sin(phase * 5.404) * Math.exp(-decay * 2.5 * x);
        } else if (note.kind === "hex") {
            for (let k = 1; k <= 6 && f * k < 16000; k++) s += Math.sin(phase * k) / (k * k) * Math.exp(-(k - 1) * decay * 0.6 * x);
        } else if (note.kind === "bell") {
            s = Math.sin(phase + Math.min(1.6, 700 / f) * Math.exp(-decay * 1.6 * x) * Math.sin(phase * 3.5));      // high bells get less, or they hiss
        } else {
            noise = noise * 16807 % 2147483647;                                 // plain pseudo-random numbers: the same sound every time
            const white = noise / 1073741823.5 - 1;
            if (note.kind === "air") {                                                          // a state variable filter: `band` is what passes around f
                const k = 2 * Math.sin(Math.PI * Math.min(f, RATE / 7) / RATE);
                low += k * band; band += k * (white - low - 0.5 * band);
                s = band;
            } else s = Math.sin(phase) + white * 0.5 * Math.exp(-t * 900);
        }
        out[start + i] += s * env * note.gain;
        if (i % PART === 0) yield;
    }
}
// A sound as samples between -1 and 1, with a few quiet echoes so it does not sound dry.
function* renderSteps(name, theme) {
    const sound = sounds[name], tail = 0.18, look = themes[theme] ?? themes.soft;
    const notes = sound.notes.map(v => v.kind === "hex" || v.kind === "bell" ? Object.assign({}, v, { len: v.len * look.stretch }) : v);
    const out = new Float32Array(Math.ceil((notes.reduce((end, v) => Math.max(end, v.at + v.len), 0) + tail) * RATE));
    for (let i = 0; i < notes.length; i++) yield* mix(out, notes[i], 1234567 + i * 7919, theme);
    for (const [delay, gain] of [[0.029, 0.16], [0.053, 0.1], [0.089, 0.06]]) {
        const d = Math.round(delay * RATE);
        for (let i = out.length - 1; i >= d; i--) { out[i] += out[i - d] * gain * look.echo; if (i % (PART * 8) === 0) yield; }
    }
    let peak = 0;
    for (let i = 0; i < out.length; i++) peak = Math.max(peak, Math.abs(out[i]));
    const fade = Math.round(0.02 * RATE);
    for (let i = 0; i < out.length; i++) out[i] *= sound.level / peak * Math.min(1, (out.length - 1 - i) / fade);
    return out;
}
// A sound as a WAV file: 16 bit, one channel.
function* wavSteps(name, theme) {
    const samples = yield* renderSteps(name, theme), bytes = new ArrayBuffer(44 + samples.length * 2), v = new DataView(bytes);
    const text = (at, s) => { for (let i = 0; i < s.length; i++) v.setUint8(at + i, s.charCodeAt(i)); };
    text(0, "RIFF"); v.setUint32(4, 36 + samples.length * 2, true); text(8, "WAVEfmt "); v.setUint32(16, 16, true);
    v.setUint16(20, 1, true); v.setUint16(22, 1, true); v.setUint32(24, RATE, true); v.setUint32(28, RATE * 2, true); v.setUint16(32, 2, true); v.setUint16(34, 16, true);
    text(36, "data"); v.setUint32(40, samples.length * 2, true);
    for (let i = 0; i < samples.length; i++) { v.setInt16(44 + i * 2, Math.round(samples[i] * 32767), true); if (i % (PART * 8) === 0) yield; }
    return bytes;
}
