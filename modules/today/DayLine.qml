// The day from top to bottom: the hours with their weather, the night darker, calendar events as blocks as tall as they last,
// tasks with a time as hexagons, and a solid mark that comes out of the rail at the present time. Things that overlap stand
// side by side.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/Agenda.js" as Agenda
import "../../utils/DayLine.js" as Line
import "../../utils/Sun.js" as Sun

Item {
    id: line
    property int day                         // a day number, see utils/Agenda.js
    property date now
    property var events: []                  // the events with a time of that day
    property var tasks: []                   // the tasks with a time of that day
    readonly property bool today: day === Agenda.numOf(now)
    readonly property int nowAt: today ? now.getHours() * 60 + now.getMinutes() : -1
    readonly property real dayStart: Agenda.dateOf(day).getTime()
    readonly property int gutter: 112          // where the things begin, right of the hours
    readonly property int pad: 12

    readonly property var spans: events.map(e => ({ id: e.id, event: true, title: e.title, item: e, from: Math.max(0, (e.start - dayStart) / 6e4), to: Math.min(1440, (e.end - dayStart) / 6e4) }))
        .concat(tasks.map(t => { const at = Agenda.minutesOf(t.time); return { id: t.id, event: false, title: t.text, from: at, to: at, done: t.done, late: Planner.late(t) }; }))
    readonly property var hours: Line.hours(spans, nowAt)
    readonly property real hourHeight: (height - pad) / (hours.to - hours.from)
    function at(minutes) { return pad + (minutes / 60 - hours.from) * hourHeight; }

    // Each thing with its place. A short event is still tall enough for its name; a task stands with its hexagon on its time.
    readonly property var placed: {
        const list = spans.map(s => {
            const tall = s.event ? Math.max(24, at(s.to) - at(s.from) - 2) : 24;
            const top = Math.max(0, Math.min(height - tall, at(s.from) - (s.event ? 0 : 12)));
            return Object.assign({ top, tall, bottom: top + tall }, s);
        }).sort((a, b) => a.top - b.top || b.tall - a.tall || (a.title < b.title ? -1 : 1));
        const places = Line.columns(list, 3);
        return list.map((s, i) => Object.assign(s, places[i]));
    }
    readonly property int hidden: placed.filter(s => s.column < 0).length          // no room for these

    // Sunrise and sunset in minutes: today's from the weather, another day's worked out for the same place.
    readonly property var sun: {
        if (today && Weather.ready) return { rise: Line.minutes(Weather.sunrise), set: Line.minutes(Weather.sunset) };
        const place = Settings.weather.mode === "manual" ? Settings.weather : Settings.theme;
        const t = place.latitude === null ? null : Sun.times(Agenda.dateOf(day, 720), place.latitude, place.longitude);
        return t ? { rise: t.sunrise.getHours() * 60 + t.sunrise.getMinutes(), set: t.sunset.getHours() * 60 + t.sunset.getMinutes() } : null;
    }
    // The hours the forecast covers, up to midnight.
    readonly property var forecast: {
        const list = today ? Weather.hours.map(h => Object.assign({ at: Line.minutes(h.label) }, h)) : [];
        const end = list.findIndex((h, i) => i > 0 && h.at < list[i - 1].at);
        return end < 0 ? list : list.slice(0, end);
    }

    // The night, before sunrise and after sunset.
    Repeater {
        model: line.sun ? [[line.hours.from * 60, line.sun.rise], [line.sun.set, line.hours.to * 60]] : []
        Rectangle {
            required property var modelData
            readonly property real start: Math.max(line.pad, line.at(modelData[0]))
            x: line.gutter; y: start; width: line.width - x; height: Math.max(0, line.at(modelData[1]) - start)
            color: Qt.darker(Theme.surface, Theme.themeMode === "light" ? 1.07 : 1.35)
        }
    }

    Repeater {
        model: line.hours.to - line.hours.from
        Item {
            id: hour
            required property int index
            readonly property int number: line.hours.from + index
            readonly property var sky: line.forecast.find(f => f.at === number * 60) ?? null
            y: line.at(number * 60); width: line.width; height: 20
            visible: !line.today || Math.abs(y + 9 - line.at(line.nowAt)) > 30        // the present time covers it
            opacity: line.today && (number + 1) * 60 <= line.nowAt ? 0.5 : 1
            Rectangle { x: line.gutter; width: parent.width - x; height: 1; color: Theme.outline; opacity: 0.6 }
            Label { height: parent.height; color: Theme.textDim; font.pixelSize: 12
                    text: Qt.formatTime(new Date(2000, 0, 1, hour.number), Settings.region.clock === "12" ? "h AP" : "HH:mm") }
            Icon { x: 50; height: parent.height; text: hour.sky?.icon ?? ""; size: 16; color: Theme.textDim }
            Label { x: 70; height: parent.height; text: hour.sky ? Weather.fmt(hour.sky.temp) : ""; font.pixelSize: 12 }
        }
    }

    Rectangle { visible: line.today; x: line.gutter; y: line.at(line.nowAt) - 1; width: line.width - x; height: 2; color: Theme.accent }

    Repeater {
        model: line.placed.filter(s => s.column >= 0)
        Item {
            id: thing
            required property var modelData
            readonly property bool event: modelData.event
            readonly property bool going: event && modelData.from <= line.nowAt && modelData.to > line.nowAt
            readonly property bool over: event && line.today && modelData.to <= line.nowAt
            readonly property color ink: modelData.late ? Theme.error : going ? Theme.textOnAccent : modelData.done ? Theme.textDim : Theme.text
            readonly property real share: (line.width - line.gutter - 12) / modelData.of
            x: line.gutter + modelData.column * share; y: modelData.top; width: share - 3; height: modelData.tall
            opacity: over ? 0.55 : 1
            CutShape {
                visible: thing.event
                anchors.fill: parent
                topRight: Math.min(12, height / 2)
                fill: thing.going ? Theme.accent : Theme.secondaryContainer
            }
            Hex { visible: !thing.event; x: 2; anchors.verticalCenter: parent.verticalCenter; size: 16; lineWidth: 2; line: thing.ink; fill: thing.modelData.done ? thing.ink : Theme.surface }
            Label {      // on as many lines as the block has room for
                id: words
                readonly property bool lines: thing.event && !times.visible && thing.height >= 44
                x: thing.event ? 9 : 24; y: lines ? 4 : 0; width: parent.width - x - (thing.event ? 6 : 0); height: lines ? thing.height - 8 : 24
                verticalAlignment: lines ? Text.AlignTop : Text.AlignVCenter; elide: Text.ElideRight; textFormat: Text.PlainText
                wrapMode: lines ? Text.Wrap : Text.NoWrap
                text: thing.modelData.title; color: thing.ink; font.weight: thing.event ? Font.DemiBold : Font.Normal; font.strikeout: thing.modelData.done === true
            }
            Label { id: times; visible: thing.event && thing.height >= 42 && thing.width > 160; x: 9; y: 22; width: words.width; height: 16; elide: Text.ElideRight; font.pixelSize: 12; color: thing.ink
                    text: thing.event ? Qt.formatTime(new Date(thing.modelData.item.start), Settings.timeFormat) + " to " + Qt.formatTime(new Date(thing.modelData.item.end), Settings.timeFormat) : "" }
        }
    }

    CutShape {      // now: comes out of the rail and points at the day
        visible: line.today
        x: -32; y: line.at(line.nowAt) - height / 2; width: line.gutter + 32; height: 36
        topRight: 18; bottomRight: 18
        fill: Theme.accent
        Label { x: 32; height: parent.height; text: Qt.formatTime(line.now, Settings.timeFormat); font.family: Theme.fontTitle; font.pixelSize: 18; color: Theme.textOnAccent }
    }

    Label { x: line.gutter + 12; y: line.today && line.at(line.nowAt) < 120 ? line.at(line.nowAt) + 20 : 20; width: line.width - x - 12; wrapMode: Text.Wrap; visible: line.spans.length === 0; color: Theme.textDim
            text: "Nothing with a time. Add “call Ali 5pm” to put it here." }
}
