// Current weather and a three-day outlook from Open-Meteo (no account needed).
// Where you are comes from your internet address (ipwho.is) unless you set a place by hand in Settings > Language & region.
// Only your approximate coordinates are sent to Open-Meteo; nothing else.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Weather.js" as WeatherJs

Singleton {
    id: root
    property bool ready: false
    property string error: ""
    property string place: ""
    property real temperature: 0
    property real feelsLike: 0
    property int code: 0
    property real wind: 0                       // km/h
    property var days: []                       // next three days: [{ label, icon, hi, lo }]
    property var week: []                       // today and the next six days, same shape
    property var hours: []                      // next 8 hours: [{ label, icon, temp }]
    property int humidity: 0
    property string sunrise: ""
    property string sunset: ""
    property int rainChance: 0
    readonly property var sky: WeatherJs.describe(code)
    readonly property string units: Settings.weather.units
    function fmt(c) { return WeatherJs.temp(c, units); }

    // 1. Find the coordinates. 2. Ask for the forecast. Called at start, every 30 minutes, and when settings change.
    function refresh() {
        error = "";
        if (Settings.weather.mode === "manual") {
            if (Settings.weather.latitude !== null && Settings.weather.longitude !== null) forecast(Settings.weather.latitude, Settings.weather.longitude, Settings.weather.city);
            else error = "Set a city in Settings > Language & region.";
        } else locate.running = true;
    }
    function forecast(lat, lon, name) {
        place = name;
        fetch.command = ["curl", "-sf", "--max-time", "10",
            "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon +
            "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,relative_humidity_2m" +
            "&hourly=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max&forecast_days=7&timezone=auto"];
        fetch.running = true;
    }
    // Look a city name up (manual mode). Stores the coordinates in settings.
    function findCity(name) {
        if (name.trim() === "") return;
        geocode.command = ["curl", "-sf", "--max-time", "10", "-G", "https://geocoding-api.open-meteo.com/v1/search",
                           "--data-urlencode", "name=" + name.trim(), "-d", "count=1"];
        geocode.running = true;
    }

    Process {
        id: locate
        command: ["curl", "-sf", "--max-time", "8", "https://ipwho.is/"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    if (j.success === false || typeof j.latitude !== "number") throw new Error("no position");
                    // Remember where we are: the theme's sunrise/sunset mode can use it too.
                    if (Settings.theme.latitude === null) Settings.setMany("theme", { latitude: j.latitude, longitude: j.longitude });
                    root.forecast(j.latitude, j.longitude, j.city ?? "");
                } catch (e) { root.error = "Could not find your location. Check the internet connection, or set a city by hand."; }
            }
        }
    }
    Process {
        id: geocode
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text).results?.[0];
                    if (!r) { root.error = "City not found."; return; }
                    Settings.setMany("weather", { latitude: r.latitude, longitude: r.longitude, city: r.name });
                } catch (e) { root.error = "City search failed."; }
            }
        }
    }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    root.temperature = j.current.temperature_2m;
                    root.feelsLike = j.current.apparent_temperature;
                    root.code = j.current.weather_code;
                    root.wind = j.current.wind_speed_10m;
                    root.humidity = j.current.relative_humidity_2m;
                    const day = (t, i) => ({
                        label: Qt.formatDate(new Date(t + "T12:00:00"), "ddd"),
                        icon: WeatherJs.describe(j.daily.weather_code[i]).icon,
                        hi: j.daily.temperature_2m_max[i], lo: j.daily.temperature_2m_min[i]
                    });
                    root.week = j.daily.time.map(day);
                    root.days = root.week.slice(1, 4);
                    root.sunrise = Qt.formatTime(new Date(j.daily.sunrise[0]), Settings.timeFormat);
                    root.sunset = Qt.formatTime(new Date(j.daily.sunset[0]), Settings.timeFormat);
                    root.rainChance = j.daily.precipitation_probability_max[0] ?? 0;
                    const now = new Date(j.current.time).getTime();
                    const start = j.hourly.time.findIndex(t => new Date(t).getTime() >= now);
                    root.hours = j.hourly.time.slice(start, start + 8).map((t, k) => ({
                        label: Qt.formatTime(new Date(t), Settings.timeFormat),
                        icon: WeatherJs.describe(j.hourly.weather_code[start + k]).icon,
                        temp: j.hourly.temperature_2m[start + k]
                    }));
                    root.ready = true; root.error = "";
                } catch (e) { root.error = "Weather is not available right now."; }
            }
        }
    }

    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Connections {
        target: Settings.weather
        function onModeChanged() { root.refresh(); }
        function onLatitudeChanged() { Qt.callLater(root.refresh); }
    }
}
