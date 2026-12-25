// Clipboard entries: what kind each one is and the plain facts shown about it in the clipboard panel.
.pragma library

// "text", "link", "colour" (a #rgb or #rrggbb code) or "picture".
function kind(text, isImage) {
    if (isImage) return "picture";
    const t = text.trim();
    if (/^#([0-9a-f]{3}|[0-9a-f]{6})$/i.test(t)) return "colour";
    if (/^(https?:\/\/|www\.)\S+$/i.test(t)) return "link";
    return "text";
}

// "7 characters, 2 lines" for text; a picture keeps the size cliphist gives ("12 KiB png 1920x1080").
function facts(text, isImage) {
    if (isImage) return text.replace(/^Picture: /, "");
    const chars = text.length, lines = text.split("\n").length;
    return (chars === 1 ? "1 character" : chars + " characters") + (lines > 1 ? ", " + lines + " lines" : "");
}

// The start of an entry on one line: runs of spaces and new lines become one space.
function oneLine(text) { return text.replace(/\s+/g, " ").trim(); }
