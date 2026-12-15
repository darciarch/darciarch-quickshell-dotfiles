pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Forecast from open-meteo.com. Only asks when the panel is opened and the last answer
// is older than half an hour. The place is the city of the system time zone until
// another one is chosen in the panel.
Singleton {
    id: root

    readonly property var place: Store.weatherPlace?.name ? Store.weatherPlace : zonePlace
    property var zonePlace: null
    property var now: null      // { temperature, code, isDay, wind, humidity, rain, feels }
    property var days: []       // the same for whole days, plus date and hours [{ hour, temperature, code, isDay }]
    property string problem: ""
    property real fetchedAt: 0

    readonly property var kinds: [
        { codes: [0],                              name: "Clear",         icon: "󰖙", night: "󰖔" },
        { codes: [1],                              name: "Mostly clear",  icon: "󰖙", night: "󰖔" },
        { codes: [2],                              name: "Partly cloudy", icon: "󰖕", night: "󰼱" },
        { codes: [3],                              name: "Overcast",      icon: "󰖐" },
        { codes: [45, 48],                         name: "Fog",           icon: "󰖑" },
        { codes: [51, 53, 55, 56, 57],             name: "Drizzle",       icon: "󰖗" },
        { codes: [61, 63, 66, 80, 81],             name: "Rain",          icon: "󰖗" },
        { codes: [65, 67, 82],                     name: "Heavy rain",    icon: "󰖖" },
        { codes: [71, 73, 75, 77, 85, 86],         name: "Snow",          icon: "󰖘" },
        { codes: [95, 96, 99],                     name: "Thunderstorm",  icon: "󰙾" }
    ]

    function kind(code: int): var {
        return kinds.find(k => k.codes.includes(code)) ?? kinds[3];
    }

    function icon(code: int, isDay: bool): string {
        const k = kind(code);
        return isDay ? k.icon : k.night ?? k.icon;
    }

    function refresh(): void {
        if (place && Date.now() - fetchedAt > 1800000)
            forecast.running = true;
    }

    // Looks up a city and keeps it
    function choose(city: string): void {
        if (!city.trim()) {
            Store.weatherPlace = {};
            return;
        }
        search.command = [...search.base, "--data-urlencode", `name=${city.trim()}`, "https://geocoding-api.open-meteo.com/v1/search"];
        search.running = true;
    }

    onPlaceChanged: {
        fetchedAt = 0;
        if (now)
            refresh();
    }

    Process {
        running: true
        command: ["sh", "-c", "awk -F'\\t' -v tz=\"$(timedatectl show -P Timezone)\" '$3 == tz { print $2, $3 }' \"${TZDIR:-/usr/share/zoneinfo}/zone.tab\""]
        stdout: StdioCollector {
            onStreamFinished: {
                // "+5230+01322 Europe/Berlin", degrees and minutes
                const match = text.match(/^([+-])(\d{2})(\d{2})\d*([+-])(\d{3})(\d{2})\d* .*\/(.+)/);
                if (!match)
                    return;
                const degrees = (sign, d, m) => (sign === "-" ? -1 : 1) * (Number(d) + Number(m) / 60);
                root.zonePlace = {
                    name: match[7].replace(/_/g, " "),
                    latitude: degrees(match[1], match[2], match[3]),
                    longitude: degrees(match[4], match[5], match[6])
                };
            }
        }
    }

    Process {
        id: search
        readonly property var base: ["curl", "-fsSG", "--max-time", "10", "-d", "count=1&language=en"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const found = JSON.parse(text).results?.[0];
                    if (found)
                        Store.weatherPlace = { name: found.name, latitude: found.latitude, longitude: found.longitude };
                    root.problem = found ? "" : "No such place";
                } catch (e) {
                    root.problem = "Offline";
                }
            }
        }
    }

    Process {
        id: forecast
        command: ["curl", "-fsSG", "--max-time", "10", "-d", [
            `latitude=${root.place?.latitude.toFixed(2)}`, `longitude=${root.place?.longitude.toFixed(2)}`,
            "timezone=auto", "forecast_days=7", "wind_speed_unit=ms",
            "current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day",
            "hourly=temperature_2m,weather_code,is_day",
            "daily=weather_code,temperature_2m_max,apparent_temperature_max,precipitation_probability_max,wind_speed_10m_max,relative_humidity_2m_mean"
        ].join("&"), "https://api.open-meteo.com/v1/forecast"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.read(JSON.parse(text));
                    root.problem = "";
                    root.fetchedAt = Date.now();
                } catch (e) {
                    root.problem = "No forecast";
                }
            }
        }
    }

    function read(answer: var): void {
        const { current, hourly, daily } = answer;
        days = daily.time.map((date, d) => ({
            date,
            temperature: daily.temperature_2m_max[d],
            code: daily.weather_code[d],
            isDay: true,
            wind: daily.wind_speed_10m_max[d],
            humidity: daily.relative_humidity_2m_mean[d],
            rain: daily.precipitation_probability_max[d],
            feels: daily.apparent_temperature_max[d],
            hours: hourly.time.map((t, i) => ({ t, i })).filter(h => h.t.startsWith(date)).map(h => ({
                hour: Number(h.t.slice(11, 13)),
                temperature: hourly.temperature_2m[h.i],
                code: hourly.weather_code[h.i],
                isDay: hourly.is_day[h.i] === 1
            }))
        }));
        now = {
            temperature: current.temperature_2m,
            code: current.weather_code,
            isDay: current.is_day === 1,
            wind: current.wind_speed_10m,
            humidity: current.relative_humidity_2m,
            rain: daily.precipitation_probability_max[0],
            feels: current.apparent_temperature
        };
    }
}
