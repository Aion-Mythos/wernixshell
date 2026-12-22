// The Weather tab: the weather now and its details on top, then the next hours and the week as rows between thin lines.
import QtQuick
import qs.components
import qs.services

Item {
    implicitWidth: 780; implicitHeight: 480
    Label { visible: !Weather.ready; anchors.centerIn: parent; color: Theme.textDim
            text: Weather.error !== "" ? Weather.error : "Finding the weather…" }
    Item {
        visible: Weather.ready
        anchors.fill: parent
        Item {
            x: 12; y: 16; width: 400; height: 218
            Label { text: Weather.place !== "" ? Weather.place : "Weather"; color: Theme.textDim; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 22 }
            Row { y: 34; spacing: 20
                Icon { anchors.verticalCenter: parent.verticalCenter; text: Weather.sky.icon; size: 100; color: Theme.accent }
                Column { anchors.verticalCenter: parent.verticalCenter
                    Label { text: Weather.fmt(Weather.temperature); font.family: Theme.fontDisplay; font.pixelSize: 96; font.weight: Font.Light }
                    Label { text: Weather.sky.text; font.family: Theme.fontSerif; font.italic: true; font.pixelSize: 30 } } }
        }
        Item {
            x: 440; y: 0; width: 328; height: 238
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 11
                Repeater {
                    model: [["thermostat", "Feels like", Weather.fmt(Weather.feelsLike)], ["water_drop", "Humidity", Weather.humidity + "%"],
                            ["air", "Wind", Weather.wind.toFixed(1) + " km/h"], ["umbrella", "Rain today", Weather.rainChance + "%"],
                            ["wb_twilight", "Sunrise", Weather.sunrise], ["bedtime", "Sunset", Weather.sunset]]
                    Row { required property var modelData; spacing: 12
                        Icon { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; size: 22; color: Theme.accent2 }
                        Label { anchors.verticalCenter: parent.verticalCenter; width: 120; text: modelData[1]; font.family: Theme.fontLight; font.weight: Font.Light; color: Theme.textDim; font.pixelSize: 17 }
                        Label { anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; font.family: Theme.fontMono; font.pixelSize: 16 } }
                }
            }
        }
        Rectangle { y: 250; width: parent.width; height: 1; color: Theme.outline }
        Item {
            x: 0; y: 262; width: 780; height: 80
            Row { anchors.fill: parent
                Repeater {
                    model: Weather.hours
                    Column { required property var modelData; width: parent.width / 8; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 11 }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; size: 26; color: Theme.accent3 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.fmt(modelData.temp); font.family: Theme.fontLight; font.pixelSize: 15 } }
                }
            }
        }
        Rectangle { y: 354; width: parent.width; height: 1; color: Theme.outline }
        Row {
            x: 0; y: 366
            Repeater {
                model: Weather.week
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    readonly property color ink: index === 0 ? Theme.accent : Theme.text      // today stands out
                    width: 780 / 7; height: 114
                    Column { anchors.centerIn: parent; spacing: 3
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Today" : modelData.label; color: day.ink; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 13 }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; size: 28; color: day.ink }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.fmt(modelData.hi); color: day.ink; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 17 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.fmt(modelData.lo); color: Qt.alpha(day.ink, 0.7); font.family: Theme.fontLight; font.pixelSize: 13 } }
                }
            }
        }
    }
}
