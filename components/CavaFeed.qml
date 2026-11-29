// Live audio levels from cava (a terminal audio visualiser). While `active`, it runs cava and keeps `values` up to
// date: `bars` numbers between 0 and 1, about 24 times a second. Stop it (active: false) and cava stops too.
import QtQuick
import Quickshell.Io
import qs.services

Item {
    id: feed
    property bool active: false
    property int bars: 48
    property var values: []
    visible: false

    Process {
        running: feed.active
        // The settings go in a small file in the cache folder; cava prints one line of numbers per frame.
        command: ["sh", "-c",
            'mkdir -p "$1" && printf "[general]\\nbars = %s\\nframerate = 24\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_value = 100\\nbar_delimiter = 59\\nframe_delimiter = 10\\n[smoothing]\\nnoise_reduction = 55\\n" "$2" > "$1/cava.conf" && exec cava -p "$1/cava.conf"',
            "sh", Paths.cache, String(feed.bars)]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";").filter(p => p !== "");
                if (parts.length) feed.values = parts.map(p => Math.min(1, (parseInt(p) || 0) / 100));
            }
        }
        onRunningChanged: if (!running) feed.values = []
    }
}
