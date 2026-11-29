// Weather helpers. Open-Meteo reports the sky as a WMO code; this turns it into a Material icon and a few words.
.pragma library

// code -> [icon, description]
const table = [
    [[0], "sunny", "Clear"], [[1], "partly_cloudy_day", "Mostly clear"], [[2], "partly_cloudy_day", "Partly cloudy"],
    [[3], "cloud", "Overcast"], [[45, 48], "foggy", "Fog"], [[51, 53, 55, 56, 57], "rainy", "Drizzle"],
    [[61, 63, 65, 66, 67, 80, 81, 82], "rainy", "Rain"], [[71, 73, 75, 77, 85, 86], "weather_snowy", "Snow"],
    [[95, 96, 99], "thunderstorm", "Thunderstorm"]
];
function describe(code) {
    for (const [codes, icon, text] of table) if (codes.includes(code)) return { icon, text };
    return { icon: "cloud", text: "Unknown" };
}

// Fahrenheit for the "imperial" setting. Values come from the API in Celsius.
function temp(c, units) {
    const v = units === "imperial" ? c * 9 / 5 + 32 : c;
    return Math.round(v) + "°";
}
