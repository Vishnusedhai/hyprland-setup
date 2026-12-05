.pragma library
// Pure search helpers for the launcher (no Qt types here, so tests/unit.js can run them under node).

// ── fuzzy score ──────────────────────────────────────────────
// Subsequence match, fzy-style: bonuses for an exact match, a prefix, the start of a word and runs of
// consecutive letters; small penalty for gaps. Returns -1 when the letters don't all appear in order.
function score(query, text) {
    if (!query) return 0;
    const q = query.toLowerCase(), t = String(text || "").toLowerCase();
    if (!t) return -1;
    if (t === q) return 1000;
    if (t.startsWith(q)) return 800 - Math.min(100, t.length - q.length);
    const word = t.indexOf(" " + q);
    if (word >= 0) return 650 - Math.min(100, word);
    const inside = t.indexOf(q);
    if (inside >= 0) return 500 - Math.min(150, inside * 3);
    let s = 0, ti = 0, run = 0, first = -1;
    for (let qi = 0; qi < q.length; qi++) {
        const c = q[qi];
        let found = -1;
        for (let j = ti; j < t.length; j++) if (t[j] === c) { found = j; break; }
        if (found < 0) return -1;
        if (first < 0) first = found;
        const atWord = found === 0 || " -_./".indexOf(t[found - 1]) >= 0;
        run = found === ti ? run + 1 : 1;
        s += 10 + (atWord ? 25 : 0) + (run > 1 ? 15 * run : 0) - Math.min(10, found - ti);
        ti = found + 1;
    }
    return Math.max(1, Math.min(399, s - first * 2));
}

// ── apps ─────────────────────────────────────────────────────
// apps: [{ id, name, genericName, keywords: [], comment }]; usage: { id: launches }
// Field weights: name 1, genericName 0.7, keywords 0.6, id 0.5, comment 0.3.
// Usage nudges close matches (up to +80) but never lets a weak hit beat a strong one.
function rankApps(query, apps, usage, limit) {
    const out = [];
    const u = usage || {};
    for (const a of apps) {
        let best = -1;
        if (!query) best = 1;
        else {
            const fields = [[a.name, 1], [a.genericName, 0.7], [(a.keywords || []).join(" "), 0.6], [a.id, 0.5], [a.comment, 0.3]];
            for (const [text, w] of fields) {
                if (!text) continue;
                const s = score(query, text);
                if (s >= 0) best = Math.max(best, s * w);
            }
        }
        if (best < 0) continue;
        const uses = u[a.id] || 0;
        const boost = Math.min(query ? 80 : 400, Math.log2(1 + uses) * (query ? 20 : 100));
        out.push({ app: a, score: best + boost });
    }
    out.sort((x, y) => y.score - x.score || String(x.app.name).localeCompare(String(y.app.name)));
    return limit ? out.slice(0, limit) : out;
}

// ── generic ranking for commands, emoji, colors ──────────────
function rank(query, items, fieldsOf, limit) {
    const out = [];
    for (const it of items) {
        let best = query ? -1 : 1;
        if (query) for (const [text, w] of fieldsOf(it)) {
            const s = score(query, text);
            if (s >= 0) best = Math.max(best, s * w);
        }
        if (best >= 0) out.push({ item: it, score: best });
    }
    out.sort((a, b) => b.score - a.score);
    return (limit ? out.slice(0, limit) : out).map(r => r.item);
}

// ── modes ────────────────────────────────────────────────────
// "=2+2" calc · "/notes" files · ";" clipboard · ":smile" emoji · "?query" web · ">lock" commands · "#" colors
const PREFIXES = { "=": "calc", "/": "files", ";": "clipboard", ":": "emoji", "?": "web", ">": "commands", "#": "colors" };
function parsePrefix(text) {
    const s = String(text || "");
    const p = s.charAt(0);
    if (PREFIXES[p]) return { mode: PREFIXES[p], query: s.slice(1).trim() };
    return { mode: "all", query: s.trim() };
}

// Worth sending to the calculator? Digits plus an operator, a function, or a unit conversion.
function isMathy(q) {
    const s = String(q || "").trim();
    if (!/\d/.test(s)) return false;
    return /[-+*/^%()]|\b(sqrt|sin|cos|tan|log|ln|pi|to|in|mod)\b/i.test(s) && !/^\d+$/.test(s);
}

// ── clipboard ────────────────────────────────────────────────
// cliphist list → "id<TAB>preview"; images look like "[[ binary data 1.2 MiB png 1920x1080 ]]"
function parseCliphist(line) {
    const tab = line.indexOf("\t");
    if (tab < 0) return null;
    const id = line.slice(0, tab), preview = line.slice(tab + 1);
    if (!/^\d+$/.test(id)) return null;
    const m = /^\[\[ binary data (.+?) (png|jpeg|jpg|gif|webp|bmp) (\d+)x(\d+) \]\]$/.exec(preview);
    if (m) return { id: id, preview: preview, image: { size: m[1], format: m[2] === "jpg" ? "jpeg" : m[2], w: +m[3], h: +m[4] } };
    return { id: id, preview: preview, image: null };
}

// ── web ──────────────────────────────────────────────────────
// engine: a name from SEARCH_ENGINE, or your own URL with %s where the words go
const ENGINES = {
    duckduckgo: "https://duckduckgo.com/?q=%s", google: "https://www.google.com/search?q=%s",
    brave: "https://search.brave.com/search?q=%s", startpage: "https://www.startpage.com/do/search?q=%s",
    bing: "https://www.bing.com/search?q=%s", kagi: "https://kagi.com/search?q=%s",
    youtube: "https://www.youtube.com/results?search_query=%s", archwiki: "https://wiki.archlinux.org/index.php?search=%s"
};
function webUrl(engine, q) {
    const e = String(engine || "duckduckgo").trim();
    let base = ENGINES[e.toLowerCase()] || (/^https?:\/\//.test(e) ? e : ENGINES.duckduckgo);
    if (base.indexOf("%s") < 0) base += "%s";
    return base.replace("%s", encodeURIComponent(String(q || "")));
}
function looksLikeUrl(q) {
    return /^(https?:\/\/)?[\w-]+(\.[\w-]+)+(\/\S*)?$/i.test(String(q || "").trim()) && !/\s/.test(q);
}

// ── colors ───────────────────────────────────────────────────
function hexToRgb(hex) {
    const h = String(hex).replace("#", "");
    if (!/^[0-9a-fA-F]{6}$/.test(h)) return null;
    return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
}
function rgbToHsl(r, g, b) {
    r /= 255; g /= 255; b /= 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b);
    let h = 0, s = 0;
    const l = (max + min) / 2;
    if (max !== min) {
        const d = max - min;
        s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
        if (max === r) h = (g - b) / d + (g < b ? 6 : 0);
        else if (max === g) h = (b - r) / d + 2;
        else h = (r - g) / d + 4;
        h *= 60;
    }
    return [Math.round(h), Math.round(s * 100), Math.round(l * 100)];
}
function colorFormats(hex) {
    const rgb = hexToRgb(hex);
    if (!rgb) return null;
    const hsl = rgbToHsl(rgb[0], rgb[1], rgb[2]);
    const h = String(hex).replace("#", "").toLowerCase();
    return {
        hex: "#" + h.toUpperCase(),
        rgb: "rgb(" + rgb.join(", ") + ")",
        hsl: "hsl(" + hsl[0] + ", " + hsl[1] + "%, " + hsl[2] + "%)",
        hypr: "rgb(" + h + ")"
    };
}

// node (tests) can require this file after the .pragma line is stripped
if (typeof module !== "undefined") module.exports = { score, rankApps, rank, parsePrefix, isMathy, parseCliphist, webUrl, looksLikeUrl, hexToRgb, rgbToHsl, colorFormats };
