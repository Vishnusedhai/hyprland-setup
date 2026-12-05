.pragma library
// Sunrise / sunset offline (NOAA general solar position formulas, ±1–2 min).
// sunTimes(lat, lon, date) → { sunrise: ms, sunset: ms, polar: null | "day" | "night" }
// The times are absolute (epoch ms) for the calendar day of `date` in local time.

function sunTimes(lat, lon, date) {
    const d = new Date(date.getFullYear(), date.getMonth(), date.getDate());
    const start = new Date(d.getFullYear(), 0, 1);
    const doy = Math.round((d - start) / 86400000) + 1;
    const g = 2 * Math.PI / 365 * (doy - 1);
    const eot = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g)
                          - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
    const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g)
               + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
    const rad = Math.PI / 180, latR = lat * rad;
    const arg = Math.cos(90.833 * rad) / (Math.cos(latR) * Math.cos(decl)) - Math.tan(latR) * Math.tan(decl);
    if (arg > 1) return { sunrise: null, sunset: null, polar: "night" };
    if (arg < -1) return { sunrise: null, sunset: null, polar: "day" };
    const ha = Math.acos(arg) / rad;
    const noonUtcMin = 720 - 4 * lon - eot;
    const utcMidnight = Date.UTC(d.getFullYear(), d.getMonth(), d.getDate());
    return {
        sunrise: utcMidnight + (noonUtcMin - 4 * ha) * 60000,
        sunset: utcMidnight + (noonUtcMin + 4 * ha) * 60000,
        polar: null
    };
}

// "HH:MM" today → epoch ms (custom schedule)
function atClock(hhmm, date) {
    const m = /^(\d{1,2}):(\d{2})$/.exec(String(hhmm || "").trim());
    if (!m) return null;
    const d = new Date(date.getFullYear(), date.getMonth(), date.getDate(), +m[1], +m[2]);
    return d.getTime();
}

// Which mode should be on at `now`, and when does that next change?
// opts: { lat, lon, lightAt, darkAt } (lat/lon win when both are set)
function schedule(opts, now) {
    const today = new Date(now), tomorrow = new Date(now + 86400000);
    let rise, set, riseT, setT;
    if (opts.lat !== undefined && opts.lat !== null && !isNaN(opts.lat) && !isNaN(opts.lon)) {
        const a = sunTimes(opts.lat, opts.lon, today), b = sunTimes(opts.lat, opts.lon, tomorrow);
        if (a.polar) return { mode: a.polar === "day" ? "light" : "dark", next: now + 3600000 };
        rise = a.sunrise; set = a.sunset; riseT = b.sunrise; setT = b.sunset;
    } else {
        rise = atClock(opts.lightAt || "07:00", today); set = atClock(opts.darkAt || "19:00", today);
        riseT = atClock(opts.lightAt || "07:00", tomorrow); setT = atClock(opts.darkAt || "19:00", tomorrow);
        if (rise === null || set === null) return { mode: "dark", next: now + 3600000 };
    }
    if (now < rise) return { mode: "dark", next: rise };
    if (now < set) return { mode: "light", next: set };
    return { mode: "dark", next: riseT || now + 3600000 };
}

if (typeof module !== "undefined") module.exports = { sunTimes, atClock, schedule };
