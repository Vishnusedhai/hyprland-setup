// Run the pure-JS logic of a few QML files against real data / edge cases.
const fs = require("fs");
const R = require("path").join(__dirname, "..", "config", "quickshell", "island") + "/";
function fnFrom(file, name) {
  const s = fs.readFileSync(R + file, "utf8");
  const i = s.indexOf("function " + name + "(");
  let j = s.indexOf("{", i), d = 0, k = j;
  for (; k < s.length; k++) { if (s[k] === "{") d++; else if (s[k] === "}") { d--; if (!d) break; } }
  return s.slice(i, k + 1).replace(/\((\w+): \w+\)/g, "($1)").replace(/\): \w+ \{/, ") {");
}
function load(file, name, ctx) {
  return new Function("ctx", "with (ctx) { " + fnFrom(file, name) + "; return " + name + "; }")(ctx);
}
let fails = 0;
function ok(cond, msg) { console.log((cond ? "  ok   " : "  FAIL ") + msg); if (!cond) fails++; }

// ── Sys.parse with real /proc data ──
const { execSync } = require("child_process");
const sys = { cpu: 0, mem: 0, memUsedGb: 0, memTotalGb: 0, uptime: "", lastCpu: null };
const parse = load("services/Sys.qml", "parse", sys);
const snap = () => execSync("head -n1 /proc/stat; echo ---; cat /proc/meminfo; echo ---; cat /proc/uptime").toString();
parse(snap()); execSync("sleep 0.5"); parse(snap());
ok(sys.cpu >= 0 && sys.cpu <= 1, `Sys.parse cpu = ${(sys.cpu * 100).toFixed(1)}%`);
ok(sys.mem > 0 && sys.mem < 1 && sys.memTotalGb > 0.1, `Sys.parse mem = ${(sys.mem * 100).toFixed(1)}% of ${sys.memTotalGb.toFixed(1)} GB`);
ok(/\d+m$/.test(sys.uptime), `Sys.parse uptime = "${sys.uptime}"`);
parse("garbage"); ok(true, "Sys.parse ignores garbage input");

// ── Theme icon helpers ──
const ic = {};
const tsrc = fs.readFileSync(R + "services/Theme.qml", "utf8");
const icMap = /readonly property var ic: \(\{([\s\S]*?)\}\)/.exec(tsrc)[1];
Object.assign(ic, new Function("return {" + icMap + "}")());
const T = { ic };
const batteryIcon = load("services/Theme.qml", "batteryIcon", T);
const wifiIcon = load("services/Theme.qml", "wifiIcon", T);
const volumeIcon = load("services/Theme.qml", "volumeIcon", T);
ok(batteryIcon(0, false) === ic.bat10 && batteryIcon(1, false) === ic.batFull && batteryIcon(0.55, false) === ic.bat60 && batteryIcon(0.3, true) === ic.batCharging, "batteryIcon covers 0%, 55%, 100%, charging");
ok(wifiIcon(0.1) === ic.wifi1 && wifiIcon(0.9) === ic.wifi4, "wifiIcon weak/strong");
ok(volumeIcon(0.5, true) === ic.volOff && volumeIcon(0.2, false) === ic.volLow && volumeIcon(0.9, false) === ic.volHigh, "volumeIcon muted/low/high");
ok(Object.values(ic).every(v => Number.isInteger(v) && v > 0xE000), `all ${Object.keys(ic).length} icon code points are private-use glyphs`);

// ── Notifs.ago ──
const N = { times: { 1: Date.now() - 5 * 60000, 2: Date.now() - 3 * 3600000, 3: Date.now() }, now: Date.now() };
const ago = load("services/Notifs.qml", "ago", N);
ok(ago({ id: 1 }) === "5m" && ago({ id: 2 }) === "3h" && ago({ id: 3 }) === "now" && ago(null) === "", "Notifs.ago: now / 5m / 3h");

// ── Calendar grid (copy of CalendarView's binding) ──
const csrc = fs.readFileSync(R + "island/CalendarView.qml", "utf8");
const body = /readonly property var cells: \{([\s\S]*?)\n    \}/.exec(csrc)[1];
const cells = new Function("shown", body)(new Date(2026, 11, 1));
ok(cells.length % 7 === 0 && cells.indexOf(1) === 1 && cells.filter(x => x > 0).length === 31, "Calendar: Dec 2026 starts on Tuesday, 31 days, full weeks");

// ── Net sort comparator ──
const nsrc = fs.readFileSync(R + "services/Net.qml", "utf8");
const cmp = new Function("return " + /\.sort\((\(a, b\) => \{[\s\S]*?\n    \})\)/.exec(nsrc)[1])();
const nets = [{ name: "B", connected: false, known: false, signalStrength: 0.9 }, { name: "A", connected: true, known: true, signalStrength: 0.2 }, { name: "C", connected: false, known: true, signalStrength: 0.1 }];
ok(nets.sort(cmp).map(n => n.name).join("") === "ACB", "Wi-Fi list order: connected, saved, then strongest");


// ── every Theme.ic.<name> used anywhere exists in the icon map ──
{
  const icNames = new Set([...tsrc.matchAll(/(\w+): 0x[0-9A-Fa-f]+/g)].map(m => m[1]));
  const used = new Set();
  (function walk(d) {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      if (e.isDirectory()) walk(d + "/" + e.name);
      else if (e.name.endsWith(".qml")) for (const m of fs.readFileSync(d + "/" + e.name, "utf8").matchAll(/Theme\.ic\.(\w+)/g)) used.add(m[1]);
    }
  })(R.slice(0, -1));
  const missing = [...used].filter(n => !icNames.has(n));
  ok(missing.length === 0, `every Theme.ic.* used in the shell exists (${used.size} used)` + (missing.length ? ": missing " + missing : ""));
}

// ── JS libraries (.pragma library files) ──
function lib(file) {
  const m = { exports: {} };
  new Function("module", fs.readFileSync(R + file, "utf8").replace(/^\.pragma.*$/m, ""))(m);
  return m.exports;
}

// search.js (launcher)
{
  const S = lib("launcher/search.js");
  const apps = [
    { id: "firefox", name: "Firefox", genericName: "Web Browser", keywords: ["internet"], comment: "" },
    { id: "kitty", name: "kitty", genericName: "Terminal", keywords: ["shell", "prompt"], comment: "" },
    { id: "thunar", name: "Thunar", genericName: "File Manager", keywords: ["folder"], comment: "" },
    { id: "obs", name: "OBS Studio", genericName: "Streaming", keywords: ["record"], comment: "" },
  ];
  ok(S.rankApps("fire", apps, {}, 5)[0].app.id === "firefox", "search: 'fire' → Firefox first");
  ok(S.rankApps("term", apps, {}, 5)[0].app.id === "kitty", "search: generic name matches ('term' → kitty)");
  ok(S.rankApps("fldr", apps, {}, 5).length >= 0 && S.rankApps("folder", apps, {}, 5)[0].app.id === "thunar", "search: keywords match ('folder' → Thunar)");
  ok(S.rankApps("", apps, { obs: 9 }, 5)[0].app.id === "obs", "search: empty query → most used first");
  const p = q => { const r = S.parsePrefix(q); return r.mode + ":" + r.query; };
  ok(p("=2+2") === "calc:2+2" && p("/notes") === "files:notes" && p(";") === "clipboard:" && p(":fire") === "emoji:fire"
     && p("?how") === "web:how" && p(">lock") === "commands:lock" && p("#") === "colors:" && p("firefox") === "all:firefox", "search: prefixes = / ; : ? > #");
  ok(S.isMathy("12% of 4500") && S.isMathy("5 km to miles") && !S.isMathy("firefox") && !S.isMathy("2024"), "search: spots maths, not plain numbers or names");
  const img = S.parseCliphist("42\t[[ binary data 1.2 MiB png 1920x1080 ]]");
  ok(img && img.id === "42" && img.image && img.image.w === 1920 && img.image.format === "png", "clipboard: image entries parsed (size, format, 1920×1080)");
  const txt = S.parseCliphist("7\thello world");
  ok(txt && txt.id === "7" && !txt.image && txt.preview === "hello world", "clipboard: text entries parsed");
  ok(S.webUrl("duckduckgo", "a&b c") === "https://duckduckgo.com/?q=a%26b%20c", "web: query is URL-encoded");
  ok(S.looksLikeUrl("archlinux.org") && S.looksLikeUrl("https://x.y/z") && !S.looksLikeUrl("hello world"), "web: spots addresses");
  const cf = S.colorFormats("#ff0000");
  ok(cf && cf.hex === "#FF0000" && /255, 0, 0/.test(cf.rgb) && /0, 100%, 50%/.test(cf.hsl), "colors: hex → rgb + hsl");
}

// timefmt.js (timers)
{
  const T = lib("services/timefmt.js");
  const cases = [["10m", 600], ["1h30m", 5400], ["90s", 90], ["1:30", 90], ["25", 1500], ["1.5h", 5400], ["1:02:03", 3723], ["10 min", 600], ["2 hours", 7200], ["abc", 0], ["10mx", 0], ["", 0]];
  ok(cases.every(([i, o]) => T.parseDuration(i) === o), "timers: durations (10m, 1h30m, 90s, 1:30, 25, 1.5h …; junk → 0)");
  ok(T.clock(245) === "4:05" && T.clock(3723) === "1:02:03" && T.clock(-5) === "0:00", "timers: clock text");
  ok(T.human(5400) === "1 h 30 min" && T.human(45) === "45 s" && T.human(1500) === "25 min", "timers: human text");
}

// sun.js (light/dark by the sun)
{
  const S = lib("services/sun.js");
  const f = x => new Date(x).toISOString().slice(11, 16);
  // Kathmandu, 21 Jun 2026: sunrise 05:08, sunset 19:02 local (UTC+5:45) → 23:23 / 13:17 UTC
  const k = S.sunTimes(27.7172, 85.324, new Date(2026, 5, 21, 12));
  const near = (a, b) => Math.abs((+a.slice(0, 2) * 60 + +a.slice(3)) - (+b.slice(0, 2) * 60 + +b.slice(3))) <= 4;
  ok(near(f(k.sunrise), "23:23") && near(f(k.sunset), "13:17"), `sun: Kathmandu midsummer ${f(k.sunrise)}/${f(k.sunset)} UTC (±4 min)`);
  ok(S.sunTimes(78, 15, new Date(2026, 11, 21)).polar === "night" && S.sunTimes(78, 15, new Date(2026, 5, 21)).polar === "day", "sun: polar night / midnight sun");
  const day = new Date(2026, 11, 5, 12, 0).getTime(), night = new Date(2026, 11, 5, 22, 0).getTime();
  const a = S.schedule({ lightAt: "07:00", darkAt: "19:00" }, day), b = S.schedule({ lightAt: "07:00", darkAt: "19:00" }, night);
  ok(a.mode === "light" && new Date(a.next).getHours() === 19 && b.mode === "dark" && new Date(b.next).getHours() === 7 && b.next > night, "sun: custom 07:00/19:00 schedule and next change");
}

// overview/layout.js
{
  const L = lib("overview/layout.js");
  const g = L.grid(4, 2300, 1100, 16 / 9, 5, 24);
  ok(g.cols * g.tileW + (g.cols - 1) * 24 <= 2300.5 && g.rows * g.tileH + (g.rows - 1) * 24 <= 1100.5, "overview: grid fits the screen");
  const r = L.windowRect([2570, 50], [1270, 700], { x: 2560, y: 0, w: 2560, h: 1440 }, 400);
  ok(Math.abs(r.x - 1.5625) < 1e-6 && Math.abs(r.w - 198.4375) < 1e-6, "overview: window placed relative to its monitor (second monitor)");
  ok(L.workspaceIds([1, 2, 5], 5).join() === "1,2,3,5" && L.workspaceIds([-98, 1], 1).join() === "1,2", "overview: shows a 'new workspace' slot, hides special ones");
  ok(L.mruSort([{ a: "x" }, { a: "y" }, { a: "z" }], ["z", "x"], w => w.a).map(w => w.a).join("") === "zxy", "alt-tab: most recently used first");
  ok(L.mruPush(["a", "b", "c"], "c", ["a", "c"]).join() === "c,a", "alt-tab: MRU drops closed windows");
}

// Settings.parse (settings.env reader in QML)
{
  const parseS = load("services/Settings.qml", "parse", {});
  const v = parseS('# c\nA="x y"\nB=1\n  C=\'q\'\nbad line\nD=\n');
  ok(v.A === "x y" && v.B === "1" && v.C === "q" && v.D === "" && Object.keys(v).length === 4, "Settings.parse: quotes, comments, blanks");
}

// Weather.info (WMO codes → label + icon)
{
  const W = { ic: {}, };
  for (const k of ["wSunny", "wNight", "wPartly", "wCloudy", "wFog", "wRain", "wPour", "wSnow", "wStorm"]) W.ic[k] = k;
  const info = load("services/Weather.qml", "info", { Theme: W });
  ok(info(0, true).label === "Clear" && info(0, false).icon === "wNight" && info(95, true).icon === "wStorm" && info(63, true).label === "Rain" && info(71, true).icon === "wSnow", "Weather.info: WMO codes (clear/night/storm/rain/snow)");
}

// Notifs: phone + call detection
{
  const N = {};
  N.hint = load("services/Notifs.qml", "hint", N);
  N.fromPhone = load("services/Notifs.qml", "fromPhone", N);
  N.displayApp = load("services/Notifs.qml", "displayApp", N);
  const isCall = load("services/Notifs.qml", "isCall", N);
  const ph = { appName: "KDE Connect", hints: { "x-kdeconnect-source-device": "Pixel", "x-kde-display-appname": "WhatsApp" }, actions: [] };
  ok(N.fromPhone(ph) && N.displayApp(ph) === "WhatsApp" && !N.fromPhone({ appName: "Firefox", hints: {} }), "Notifs: phone notifications show the phone app's name");
  ok(isCall({ appName: "KDE Connect", actions: [{ text: "Mute Call", identifier: "1" }] }) && !isCall({ appName: "Firefox", actions: [{ text: "Mute tab" }] }), "Notifs: KDE Connect calls detected, others not");
}

console.log(fails ? `\n${fails} unit test(s) FAILED` : "\nall unit tests passed");
process.exit(fails ? 1 : 0);
