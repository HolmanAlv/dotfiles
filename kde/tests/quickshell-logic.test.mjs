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

const j = x => JSON.parse(JSON.stringify(x));
test("removableDrives: hotplug partitions with a filesystem, named by label or the disk model", () => {
  const lsblk = JSON.stringify({ blockdevices: [
    { path: "/dev/sda", label: null, size: 256e9, fsused: null, mountpoint: null, hotplug: false, rm: false, type: "disk", pkname: null, fstype: null, model: "Micron" },
    { path: "/dev/sda6", label: "root", size: 200e9, fsused: 90e9, mountpoint: "/", hotplug: false, rm: false, type: "part", pkname: "sda", fstype: "btrfs", model: null },
    { path: "/dev/sdc", label: null, size: 16e9, fsused: null, mountpoint: null, hotplug: true, rm: true, type: "disk", pkname: null, fstype: null, model: "Cruzer Blade" },
    { path: "/dev/sdc1", label: null, size: 16e9, fsused: 4e9, mountpoint: "/run/media/h/X", hotplug: true, rm: true, type: "part", pkname: "sdc", fstype: "vfat", model: null },
    { path: "/dev/sdc2", label: "SWAP", size: 1e9, fsused: null, mountpoint: null, hotplug: true, rm: true, type: "part", pkname: "sdc", fstype: "swap", model: null },
    { path: "/dev/sdd", label: "BACKUP", size: 1e12, fsused: null, mountpoint: null, hotplug: true, rm: false, type: "disk", pkname: null, fstype: "ext4", model: "Elements" },
  ] });
  assert.deepEqual(j(ctx.removableDrives(lsblk)), [
    { path: "/dev/sdc1", disk: "/dev/sdc", label: "Cruzer Blade", size: 16e9, used: 4e9, mount: "/run/media/h/X" },
    { path: "/dev/sdd", disk: "/dev/sdd", label: "BACKUP", size: 1e12, used: 0, mount: "" },
  ]);
  assert.deepEqual(j(ctx.removableDrives("not json")), []);
});

test("fmtBytes, fmtDuration, monthShift, batteryText", () => {
  assert.equal(ctx.fmtBytes(15938355200), "14.8G");
  assert.equal(ctx.fmtBytes(1e12), "931G");
  assert.equal(ctx.fmtBytes(512), "512B");
  assert.equal(ctx.fmtDuration(0), "");
  assert.equal(ctx.fmtDuration(2700), "45m");
  assert.equal(ctx.fmtDuration(7500), "2h 05m");
  assert.equal(ctx.fmtDuration(7170), "2h 00m");  // 1h 59.5m rounds up into the hours
  assert.equal(ctx.fmtDuration(3590), "1h 00m");
  assert.deepEqual(j(ctx.monthShift(2026, 11, 1)), { year: 2027, month: 0 });
  assert.deepEqual(j(ctx.monthShift(2026, 0, -1)), { year: 2025, month: 11 });
  assert.equal(ctx.batteryText(1), "CHARGING");
  assert.equal(ctx.batteryText(4), "FULLY CHARGED");
  assert.equal(ctx.batteryText(5), "PLUGGED IN, NOT CHARGING");
});
