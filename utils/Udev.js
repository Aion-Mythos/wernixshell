.pragma library
// Reads `udevadm monitor --udev --property`: what was plugged in or taken out. `text` is one event (its lines).
// Returns { sound, name, drive } or null for anything that is not worth a word: hubs, partitions, the built-in disks.
function event(text) {
    const p = {};
    for (const line of text.split("\n")) { const i = line.indexOf("="); if (i > 0) p[line.slice(0, i)] = line.slice(i + 1); }
    const name = (p.ID_FS_LABEL || p.ID_MODEL || "").replace(/_/g, " ").trim(), added = p.ACTION === "add", removed = p.ACTION === "remove";
    if (p.SUBSYSTEM === "usb" && p.DEVTYPE === "usb_device" && (added || removed)) {
        const kinds = p.ID_USB_INTERFACES ?? "";                       // ":080650:" and so on: 08 is a drive, 09 a hub
        if (/:(08|09)/.test(kinds)) return null;                       // a drive has its own event below
        return { sound: added ? "plug" : "unplug", name, drive: false };
    }
    if (p.SUBSYSTEM !== "block" || p.DEVTYPE !== "disk") return null;
    if (p.ID_BUS === "usb" && (added || removed)) return p.ID_DRIVE_FLASH_SD === "1" || p.ID_CDROM === "1" ? null : { sound: added ? "insert" : "eject", name, drive: true };
    // A card or disc in a reader that stays: the reader says that its media changed.
    if (p.ACTION === "change" && p.DISK_MEDIA_CHANGE === "1") return { sound: p.ID_CDROM_MEDIA === "1" || p.ID_PART_TABLE_TYPE || p.ID_FS_TYPE ? "insert" : "eject", name, drive: true };
    if (/^mmcblk\d+$/.test(p.DEVNAME?.split("/").pop() ?? "") && (added || removed)) return { sound: added ? "insert" : "eject", name: name || "Memory card", drive: true };
    return null;
}
const size = text => parseFloat(text) * Math.pow(1024, "BKMGTP".indexOf(text.slice(-1)));      // "57.3G"
const tree = d => (d.children ?? []).reduce((all, c) => [...all, ...tree(c)], [d]);              // with an encrypted disk's inner one
// `lsblk --json --tree` as the drives you can take out: { path, name, size, parts (what is mounted), main (the partition to
// open), folder (where that is mounted, or ""), free, used (0..1) }. shortcut: only the largest partition can be opened from here.
function drives(text) {
    const out = [];
    let devices;
    try { devices = JSON.parse(text).blockdevices ?? []; } catch (e) { return out; }      // lsblk failed half way
    for (const d of devices) {
        const all = tree(d), at = x => (x.mountpoints ?? []).filter(m => m);
        if (all.some(x => at(x).some(m => ["/", "/home", "/boot", "[SWAP]"].includes(m)))) continue;          // never the disk the system runs from
        if (d.type !== "disk" || !(d.hotplug || d.rm) || d.size === "0B") continue;
        const main = all.filter(x => x.fstype && x.fstype !== "crypto_LUKS").sort((a, b) => size(b.size) - size(a.size))[0];
        out.push({ path: d.path, name: main?.label || all.map(x => x.label).find(x => x) || (d.model ?? "").trim() || "Drive", size: d.size, parts: all.filter(x => at(x).length > 0).map(x => x.path),
                   main: main?.path ?? "", folder: main ? at(main)[0] ?? "" : "", free: main?.fsavail ?? "", used: parseFloat(main?.["fsuse%"] ?? "0") / 100 });
    }
    return out;
}
