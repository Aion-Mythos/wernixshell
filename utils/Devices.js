.pragma library
// Wi-Fi networks and Bluetooth devices, as the control panel and Settings show them.

// The icon for a signal strength (0..1).
function signalIcon(s) { return s > 0.75 ? "wifi" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar"; }

// The icon for the kind of device BlueZ names ("audio-headset", "input-mouse").
function deviceIcon(kind) {
    return kind.includes("headphone") || kind.includes("headset") ? "headphones"
         : kind.includes("keyboard") ? "keyboard" : kind.includes("mouse") ? "mouse"
         : kind.includes("phone") ? "smartphone" : kind.includes("audio") ? "speaker" : "bluetooth";
}

// Connected first, then saved ones, then the strongest signal.
function sortNetworks(list) {
    return list.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));
}

// Connected first, then paired ones, then by name. Strangers without a name are left out.
function sortDevices(list) {
    return list.filter(d => d.name !== "" || d.paired).sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name));
}
