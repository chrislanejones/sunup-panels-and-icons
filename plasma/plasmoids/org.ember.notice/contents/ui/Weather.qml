// Three days of weather for up to four towns, from open-meteo.com (free, no
// account). Nothing is sent until you add a town, and then only the towns are.
import QtQuick
import org.kde.plasma.plasmoid

Item {
    id: weather
    readonly property int most: 4
    readonly property var cities: {
        try { return JSON.parse(Plasmoid.configuration.cities || "[]") } catch (e) { return [] }
    }
    readonly property bool on: cities.length > 0
    readonly property bool fahrenheit: Plasmoid.configuration.unit ? Plasmoid.configuration.unit === "f" : Qt.locale().measurementSystem === Locale.ImperialUSSystem
    property var forecasts: ({})  // by town: { temp, code, days: [ { date, code, high, low } ] }
    property var matches: []      // towns to choose from
    property string problem
    signal arrived()

    function get(url, done) {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return
            let data = null
            try { if (x.status === 200) data = JSON.parse(x.responseText) } catch (e) {}
            weather.problem = data ? "" : i18n("Could not reach the weather service")
            if (data) done(data)
        }
        x.open("GET", url)
        x.send()
    }
    function find(town) {
        const name = town.split(",")[0].trim()
        if (name.length < 2) return
        get("https://geocoding-api.open-meteo.com/v1/search?count=5&language=en&name=" + encodeURIComponent(name), data => {
            weather.matches = (data.results || []).map(r => ({ name: r.name, where: [r.admin1, r.country].filter(x => x).join(", "), lat: r.latitude, lon: r.longitude }))
            if (!weather.matches.length) weather.problem = i18n("No town by that name")
        })
    }
    function key(c) { return c.lat + "," + c.lon }
    function save(list) { Plasmoid.configuration.cities = list.length ? JSON.stringify(list) : "" }
    function choose(town) {
        matches = []
        if (cities.length >= most || cities.some(c => key(c) === key(town))) return
        save(cities.concat([{ name: town.name, where: town.where, lat: town.lat, lon: town.lon }]))
        refresh()
    }
    function remove(i) {
        const left = cities.filter((c, n) => n !== i)
        save(left)
        if (!left.length) { Plasmoid.configuration.announce = false; problem = "" }
    }
    function useUnit(u) { Plasmoid.configuration.unit = u; forecasts = ({}); refresh() }
    function refresh() {
        for (const city of cities) {
            const unit = fahrenheit
            get("https://api.open-meteo.com/v1/forecast?latitude=" + city.lat + "&longitude=" + city.lon
                + "&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,wind_gusts_10m_max&forecast_days=7&timezone=auto"
                + (unit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""), data => {
                if (unit !== weather.fahrenheit) return   // switched while waiting
                const all = Object.assign({}, weather.forecasts)
                all[key(city)] = { temp: Math.round(data.current.temperature_2m), code: data.current.weather_code,
                    days: data.daily.time.map((t, i) => ({ date: new Date(t + "T12:00"), code: data.daily.weather_code[i], high: Math.round(data.daily.temperature_2m_max[i]), low: Math.round(data.daily.temperature_2m_min[i]), gust: Math.round(data.daily.wind_gusts_10m_max[i]) })) }
                weather.forecasts = all
                weather.arrived()
            })
        }
    }
    // the one town from before there could be four
    Component.onCompleted: if (!cities.length && Plasmoid.configuration.weather && Plasmoid.configuration.place) {
        const p = Plasmoid.configuration.place.split(", ")
        save([{ name: p[0], where: p.slice(1).join(", "), lat: Plasmoid.configuration.lat, lon: Plasmoid.configuration.lon }])
        Plasmoid.configuration.weather = false
        Plasmoid.configuration.place = ""
        refresh()
    }
    // What is worth saying out loud, from the forecast: rough weather in the next
    // three days anywhere, and on Thursday and Friday the weekend where you are
    // first on the list. These are not official weather warnings.
    function headsUps(today) {
        const said = []
        const day = d => d.date.toDateString() === today.toDateString() ? i18n("today") : Qt.locale().toString(d.date, "dddd")
        for (const city of cities) {
            const sky = forecasts[key(city)]
            if (!sky) continue
            for (const d of sky.days.slice(0, 3)) {
                const hot = d.high >= (fahrenheit ? 100 : 38), cold = d.low <= (fahrenheit ? 10 : -12), windy = d.gust >= (fahrenheit ? 45 : 72)
                const what = d.code >= 95 ? i18n("Thunderstorms") : d.code === 66 || d.code === 67 ? i18n("Freezing rain") : d.code === 75 || d.code === 86 ? i18n("Heavy snow")
                           : d.code === 65 || d.code === 82 ? i18n("Heavy rain") : windy ? i18n("Strong wind") : hot ? i18n("Extreme heat") : cold ? i18n("Bitter cold") : ""
                if (what) said.push({ key: key(city) + " " + d.date.toDateString() + " " + what, title: i18n("%1 %2 in %3", what, day(d), city.name),
                    body: i18n("High %1°, low %2°, gusts %3 %4", d.high, d.low, d.gust, fahrenheit ? "mph" : "km/h") })
            }
        }
        const first = cities[0], sky = first ? forecasts[key(first)] : null
        if (sky && (today.getDay() === 4 || today.getDay() === 5)) {
            const ends = sky.days.filter(d => d.date.getDay() === 6 || d.date.getDay() === 0).slice(0, 2)
            if (ends.length === 2) said.push({ key: "weekend " + ends[0].date.toDateString(), title: i18n("This weekend in %1", first.name),
                body: ends.map(d => Qt.locale().toString(d.date, "ddd") + " " + d.high + "° " + words(d.code)).join(" · ") })
        }
        return said
    }
    // WMO weather codes
    function words(c) {
        return c === 0 ? i18n("Clear") : c <= 2 ? i18n("Partly cloudy") : c === 3 ? i18n("Cloudy") : c <= 48 ? i18n("Fog")
             : c <= 57 ? i18n("Drizzle") : c <= 67 ? i18n("Rain") : c <= 77 ? i18n("Snow") : c <= 82 ? i18n("Showers") : c <= 86 ? i18n("Snow showers") : i18n("Thunderstorms")
    }
    // our own one-color drawing of it, for tinting to the text color
    function drawing(c) {
        const kind = c === 0 ? "clear" : c <= 2 ? "partly" : c === 3 ? "cloud" : c <= 48 ? "fog" : c <= 67 ? "rain" : c <= 77 ? "snow" : c <= 82 ? "rain" : c <= 86 ? "snow" : "storm"
        return Qt.resolvedUrl("wx-" + kind + ".svg")
    }
    function icon(c) {
        return c === 0 ? "weather-clear" : c <= 2 ? "weather-few-clouds" : c === 3 ? "weather-many-clouds" : c <= 48 ? "weather-fog"
             : c <= 57 ? "weather-showers-scattered" : c <= 67 ? "weather-showers" : c <= 77 ? "weather-snow" : c <= 82 ? "weather-showers" : c <= 86 ? "weather-snow" : "weather-storm"
    }
    Timer { running: weather.on; interval: 3600000; repeat: true; triggeredOnStart: true; onTriggered: weather.refresh() }
}
