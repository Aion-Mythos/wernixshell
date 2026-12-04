// Language & region: where the weather comes from, temperature and data units, and the clock format.
// (There is no UI language choice yet: the shell is English only.)
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Language & region"

    SectionHeader { text: "Weather" }
    RowGroup {
        SelectRow {
            settingPath: "weather.mode"
            settingId: "reg.weather"
            label: "Location"; subtext: "Automatic guesses from your IP."
            options: [{ value: "auto", label: "Automatic" }, { value: "manual", label: "A city I choose" }]
            current: Settings.weather.mode
            onPicked: v => Settings.set("weather", "mode", v)
        }
        TextFieldRow {
            settingId: "reg.city"
            visible: Settings.weather.mode === "manual"
            label: "City"
            subtext: Weather.error !== "" ? Weather.error : Settings.weather.city !== "" ? "Showing " + Settings.weather.city + ". Type another, then Enter." : "Type a city, then Enter."
            text: Settings.weather.city
            onAccepted: t => Weather.findCity(t)
        }
        InfoRow {
            visible: Settings.weather.mode === "auto" && Weather.place !== ""
            label: "Found"; subtext: Weather.place
        }
    }

    SectionHeader { text: "Units" }
    RowGroup {
        SelectRow {
            settingPath: "weather.units"
            settingId: "reg.temp"
            label: "Temperature"; subtext: "For weather."
            options: [{ value: "metric", label: "°C" }, { value: "imperial", label: "°F" }]
            current: Settings.weather.units
            onPicked: v => Settings.set("weather", "units", v)
        }
        SelectRow {
            settingPath: "region.dataUnits"
            settingId: "reg.data"
            label: "Data sizes"; subtext: "For network speeds."
            options: [{ value: "binary", label: "Binary (KiB, MiB)" }, { value: "decimal", label: "Decimal (KB, MB)" }]
            current: Settings.region.dataUnits
            onPicked: v => Settings.set("region", "dataUnits", v)
        }
    }

    SectionHeader { text: "Time" }
    RowGroup {
        SelectRow {
            settingPath: "region.clock"
            settingId: "reg.clock"
            label: "Clock format"
            options: [{ value: "24", label: "24-hour" }, { value: "12", label: "12-hour" }]
            current: Settings.region.clock
            onPicked: v => Settings.set("region", "clock", v)
        }
    }
}
