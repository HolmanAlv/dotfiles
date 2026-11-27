// node --test kde/tests/quickshell-logic.test.mjs  (checks the pure helpers of the KDE Quickshell config)
import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const path = new URL("../home/.config/quickshell-kde/akira/logic.js", import.meta.url);
const ctx = {};
vm.runInNewContext(readFileSync(path, "utf8").replace(/^\.pragma library.*$/m, ""), ctx);
const st = s => JSON.parse(JSON.stringify(ctx.netIcon(s)));

test("netIcon: every network state has its own look", () => {
  assert.deepEqual(st({ wifiOn: false }), { icon: "wifi-off", ghost: "", alert: false, off: true });
  assert.deepEqual(st({ wifiOn: true, connected: false }), { icon: "", ghost: "wifi-3", alert: false, off: true });
  assert.deepEqual(st({ wifiOn: true, connected: true, strength: 0.2 }), { icon: "wifi-1", ghost: "wifi-3", alert: false, off: false });
  assert.deepEqual(st({ wifiOn: true, connected: true, strength: 0.9, limited: true }), { icon: "wifi-3", ghost: "wifi-3", alert: true, off: false });
  assert.deepEqual(st({ wired: true, wifiOn: false, limited: true }), { icon: "ethernet", ghost: "", alert: true, off: false });
});
