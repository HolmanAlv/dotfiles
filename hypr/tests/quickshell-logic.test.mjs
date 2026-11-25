import test from "node:test";
import assert, { equal } from "node:assert/strict";
// results come from another vm realm: normalise prototypes before deepEqual
const deepEqual = (a, b) => assert.deepEqual(JSON.parse(JSON.stringify(a)), b);
import { readFileSync } from "node:fs";
import vm from "node:vm";

const path = new URL("../home/.config/quickshell/akira/logic.js", import.meta.url);
const src = readFileSync(path, "utf8").replace(/^\.pragma library.*$/m, "");
const ctx = {};
vm.runInNewContext(src, ctx);
const { cornerCuts, cutPolygon, cpuPercent, memInfo, parseGpu, level, segments,
  wsState, hostTag, wifiIcon, profileIcon, dockShouldShow, foldText, rankApps, maskCells, capsText, kbInfo,
  mruOrder, nextIndex } = ctx;

test("cornerCuts", () => {
  deepEqual(cornerCuts(false, ""), { tl: true, tr: true, br: true, bl: true });
  deepEqual(cornerCuts(true, ""), { tl: false, tr: true, br: true, bl: true });
  deepEqual(cornerCuts(false, "main"), { tl: false, tr: true, br: false, bl: true });
  deepEqual(cornerCuts(false, "mirror"), { tl: true, tr: false, br: true, bl: false });
});

test("cutPolygon", () => {
  deepEqual(cutPolygon(100, 50, 10, { tl: true, tr: false, br: false, bl: false }),
    [[10, 0], [100, 0], [100, 50], [0, 50], [0, 10]]);
  equal(cutPolygon(100, 50, 10, cornerCuts(false, "")).length, 8);
});

test("cpuPercent", () => {
  equal(cpuPercent("cpu  100 0 100 800 0 0 0 0", "cpu  150 0 150 900 0 0 0 0"), 50);
  equal(cpuPercent("cpu  1 0 1 1 0 0 0 0", "cpu  1 0 1 1 0 0 0 0"), 0);
});

test("memInfo", () => {
  const m = memInfo("MemTotal: 16000000 kB\nMemFree: 1 kB\nMemAvailable: 4000000 kB\n");
  equal(m.ratio, 0.75);
});

test("parseGpu", () => {
  deepEqual(parseGpu("54, 1200, 4096"), { temp: 54, vramUsedMiB: 1200, vramTotalMiB: 4096 });
  equal(parseGpu("[N/A], [N/A], [N/A]"), null);
  equal(parseGpu(""), null);
});

test("level", () => {
  equal(level(75, 75, 90), "normal");
  equal(level(76, 75, 90), "warn");
  equal(level(91, 75, 90), "crit");
});

test("segments", () => {
  equal(segments(0.5, 5), 3);
  equal(segments(1.7, 5), 5);
  equal(segments(-1, 5), 0);
});

test("misc", () => {
  equal(wsState(2, 2, [1, 2]), "active");
  equal(wsState(1, 2, [1, 2]), "occupied");
  equal(wsState(3, 2, [1, 2]), "empty");
  equal(hostTag(1), "NC//01");
  equal(hostTag(12), "NC//12");
  equal(wifiIcon(false, 1), "wifi-off");
  equal(wifiIcon(true, 0.2), "wifi-1");
  equal(wifiIcon(true, 0.5), "wifi-2");
  equal(wifiIcon(true, 0.9), "wifi-3");
  equal(profileIcon(0), "saver");
  equal(profileIcon(2), "perf");
  equal(dockShouldShow(true, true, true), false);
  equal(dockShouldShow(false, false, false), true);
  equal(dockShouldShow(true, false, false), false);
});

const iconsSrc = readFileSync(new URL("../home/.config/quickshell/akira/icons.js", import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "");
const ictx = {};
vm.runInNewContext(iconsSrc + "\nthis.ICONS = ICONS;", ictx);
const ICONS = ictx.ICONS;
const NAMES = ["cpu", "ram", "gpu", "down", "wifi-1", "wifi-2", "wifi-3", "wifi-off", "ethernet", "bt",
  "bt-off", "vol", "vol-mute", "mic", "mic-mute", "saver", "balanced", "perf", "bell", "bell-dnd", "chev", "search",
  "lock", "logout", "suspend", "reboot", "shutdown"];

test("icons: all names exist", () => {
  for (const n of NAMES) assert.ok(Array.isArray(ICONS[n]) && ICONS[n].length > 0, n);
});

test("icons: at most 4 paths per icon (R4-1)", () => {
  for (const [n, list] of Object.entries(ICONS)) assert.ok(list.length <= 4, `${n} has ${list.length} paths`);
});

test("icons: straight segments only, inside 0..16", () => {
  for (const n of NAMES) for (const e of ICONS[n]) {
    assert.match(e.d, /^[MmLlHhVvZz0-9 .,-]+$/, n);
    // absolute coords only matter for bounds; relative ones are checked by walking the path
    let x = 0, y = 0, sx = 0, sy = 0;
    const toks = e.d.match(/[A-Za-z]|-?\d*\.?\d+/g);
    let i = 0, cmd = "";
    const num = () => Number(toks[i++]);
    const chk = (v) => assert.ok(v >= -1e-9 && v <= 16 + 1e-9, `${n}: ${v} in ${e.d}`);
    while (i < toks.length) {
      if (/[A-Za-z]/.test(toks[i])) cmd = toks[i++];
      if (/[Zz]/.test(cmd)) { x = sx; y = sy; continue; }
      if (cmd === "M" || cmd === "L") { x = num(); y = num(); }
      else if (cmd === "m" || cmd === "l") { x += num(); y += num(); }
      else if (cmd === "H") x = num(); else if (cmd === "h") x += num();
      else if (cmd === "V") y = num(); else if (cmd === "v") y += num();
      if (cmd === "M" || cmd === "m") { sx = x; sy = y; cmd = cmd === "M" ? "L" : "l"; }
      chk(x); chk(y);
    }
  }
});

test("hardening", () => {
  // guest/guest_nice (fields 9-10) are already inside user/nice: ignore them
  equal(cpuPercent("cpu  100 0 100 800 0 0 0 0 0 0", "cpu  150 0 150 900 0 0 0 0 500 500"), 50);
  equal(parseGpu("54,,4096"), null);
  equal(memInfo("MemTotal: 100 kB\n").ratio, 0);
  equal(profileIcon(7), "balanced");
  equal(profileIcon(-1), "balanced");
  equal(segments(NaN, 5), 0);
});

test("foldText", () => {
  equal(foldText("Música"), "musica");
  equal(foldText("DOLPH"), "dolph");
});

const fx = [
  { id: "org.kde.dolphin", name: "Dolphin", genericName: "File Manager", keywords: [] },
  { id: "discord", name: "Discord", genericName: "", keywords: [] },
  { id: "steam", name: "Steam", genericName: "", keywords: [] },
  { id: "mousepad", name: "Mousepad", genericName: "Text Editor", keywords: [] },
];

test("rankApps", () => {
  deepEqual(rankApps("", fx).map(a => a.name), ["Discord", "Dolphin", "Mousepad", "Steam"]);
  const d = rankApps("d", fx);
  equal(d[0].name, "Discord");
  equal(d[1].name, "Dolphin");
  equal(rankApps("DOLPH", fx).length, 1);
  equal(rankApps("editor", fx)[0].name, "Mousepad");
  deepEqual(rankApps("zzz", fx), []);
  equal(rankApps("pad", fx)[0].name, "Mousepad"); // substring of name
  equal(rankApps("kde", fx)[0].name, "Dolphin"); // id match
  equal(rankApps("", Array.from({ length: 80 }, (_, i) => ({ id: "a" + i, name: "A" + i, genericName: "", keywords: [] }))).length, 50);
});

test("maskCells", () => {
  deepEqual(maskCells(0), { filled: 0, total: 12 });
  deepEqual(maskCells(5), { filled: 5, total: 12 });
  deepEqual(maskCells(14), { filled: 14, total: 14 });
  deepEqual(maskCells(20), { filled: 16, total: 16 });
});

test("capsText", () => {
  equal(capsText(true), "CAPS ON");
  equal(capsText(false), "CAPS OFF");
});

test("kbInfo", () => {
  const kb = (o) => ({ layout: "us", variant: "intl", active_layout_index: 0, capsLock: false, main: false, ...o });
  deepEqual(kbInfo(JSON.stringify({ keyboards: [kb({}), kb({ main: true })] })), { caps: false, layout: "US-INTL" });
  equal(kbInfo(JSON.stringify({ keyboards: [kb({ capsLock: true }), kb({ main: true })] })).caps, true); // any keyboard
  equal(kbInfo(JSON.stringify({ keyboards: [kb({ main: true, layout: "us,es", variant: ",", active_layout_index: 1 })] })).layout, "ES");
  deepEqual(kbInfo("not json"), { caps: false, layout: "?" });
});

test("mruOrder", () => {
  deepEqual(mruOrder(["a", "b", "c"], ["c", "a"]), ["c", "a", "b"]);
  deepEqual(mruOrder(["a", "b"], ["x", "b", "b"]), ["b", "a"]); // closed and duplicate history entries ignored
  deepEqual(mruOrder([], ["a"]), []);
});

test("nextIndex", () => {
  equal(nextIndex(2, 3, 1), 0);
  equal(nextIndex(0, 3, -1), 2);
  equal(nextIndex(0, 0, 1), -1);
  equal(nextIndex(0, 1, 1), 0);
});
