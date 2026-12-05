.pragma library
// Small time helpers shared by Timers.qml and the launcher (tested by tests/unit.js).

// "10m", "1h30m", "90s", "1:30", "25" (minutes), "1.5h" → seconds; 0 when it can't parse
function parseDuration(s) {
    s = String(s || "").trim().toLowerCase().replace(/\s+/g, "");
    if (!s) return 0;
    let m = /^(\d+):(\d{1,2})(?::(\d{1,2}))?$/.exec(s);
    if (m) return m[3] !== undefined ? (+m[1]) * 3600 + (+m[2]) * 60 + (+m[3]) : (+m[1]) * 60 + (+m[2]);
    if (/^\d+(\.\d+)?$/.test(s)) return Math.round(parseFloat(s) * 60);
    const re = /(\d+(?:\.\d+)?)(hours?|hrs|hr|h|minutes?|mins|min|m|seconds?|secs|sec|s)/g;
    let total = 0, used = 0;
    while ((m = re.exec(s)) !== null) {
        const v = parseFloat(m[1]), u = m[2][0];
        total += u === "h" ? v * 3600 : u === "m" ? v * 60 : v;
        used += m[0].length;
    }
    return used === s.length ? Math.round(total) : 0;
}

// seconds → "4:05", "1:02:03"
function clock(sec) {
    sec = Math.max(0, Math.round(sec));
    const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), x = sec % 60;
    const mm = h > 0 && m < 10 ? "0" + m : String(m);
    return (h > 0 ? h + ":" : "") + mm + ":" + (x < 10 ? "0" : "") + x;
}

// seconds → "25 min", "1 h 30 min", "45 s"
function human(sec) {
    sec = Math.round(sec);
    if (sec < 60) return sec + " s";
    const h = Math.floor(sec / 3600), m = Math.round(sec % 3600 / 60);
    return h > 0 ? (m ? h + " h " + m + " min" : h + " h") : m + " min";
}

if (typeof module !== "undefined") module.exports = { parseDuration, clock, human };
