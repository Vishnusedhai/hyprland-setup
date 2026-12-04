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

console.log(fails ? `\n${fails} unit test(s) FAILED` : "\nall unit tests passed");
process.exit(fails ? 1 : 0);
