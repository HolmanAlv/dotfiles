.pragma library

function cornerCuts(hasTab, brackets) {
    var tl = true, tr = true, br = true, bl = true;
    if (brackets === "main") { tl = false; br = false; }
    else if (brackets === "mirror") { tr = false; bl = false; }
    if (hasTab) tl = false;
    return { tl: tl, tr: tr, br: br, bl: bl };
}

function cutPolygon(w, h, c, cuts) {
    var p = [];
    if (cuts.tl) p.push([c, 0]); else p.push([0, 0]);
    if (cuts.tr) { p.push([w - c, 0]); p.push([w, c]); } else p.push([w, 0]);
    if (cuts.br) { p.push([w, h - c]); p.push([w - c, h]); } else p.push([w, h]);
    if (cuts.bl) { p.push([c, h]); p.push([0, h - c]); } else p.push([0, h]);
    if (cuts.tl) p.push([0, c]);
    return p;
}

function cpuPercent(prev, cur) {
    function parse(s) {
        var v = s.trim().split(/\s+/).slice(1, 9).map(Number); // guest/guest_nice are already in user/nice
        var idle = (v[3] || 0) + (v[4] || 0);
        var total = v.reduce(function (a, b) { return a + b; }, 0);
        return [idle, total];
    }
    var a = parse(prev), b = parse(cur);
    var dt = b[1] - a[1];
    if (dt <= 0) return 0;
    return 100 * (1 - (b[0] - a[0]) / dt);
}

function memInfo(text) {
    function kb(key) {
        var m = text.match(new RegExp("^" + key + ":\\s+(\\d+)", "m"));
        return m ? Number(m[1]) : 0;
    }
    var total = kb("MemTotal"), avail = kb("MemAvailable");
    var used = avail > 0 ? total - avail : 0;
    var gib = 1024 * 1024;
    return { usedGiB: used / gib, totalGiB: total / gib, ratio: total > 0 ? used / total : 0 };
}

function parseGpu(line) {
    var raw = String(line).trim().split(",").map(function (s) { return s.trim(); });
    var f = raw.map(Number);
    if (f.length !== 3 || raw.some(function (s) { return s === ""; })
        || f.some(function (n) { return !isFinite(n); })) return null;
    return { temp: f[0], vramUsedMiB: f[1], vramTotalMiB: f[2] };
}

function level(value, warn, crit) {
    return value > crit ? "crit" : value > warn ? "warn" : "normal";
}

function segments(ratio, n) {
    return ratio > 0 ? Math.round(Math.min(1, ratio) * n) : 0; // NaN and <= 0 give 0
}

function wsState(id, focusedId, occupied) {
    return id === focusedId ? "active" : occupied.indexOf(id) >= 0 ? "occupied" : "empty";
}

function hostTag(wsId) {
    return "NC//" + (wsId < 10 ? "0" : "") + wsId;
}

function wifiIcon(connected, strength) {
    if (!connected) return "wifi-off";
    return strength < 1 / 3 ? "wifi-1" : strength < 2 / 3 ? "wifi-2" : "wifi-3";
}

// Bar network cell: radio off (slash), on but not connected (dim outline), connected (signal bars over the
// dim outline), connected without full internet (alert mark). s = {wired, wifiOn, connected, strength, limited}
function netIcon(s) {
    if (s.wired) return { icon: "ethernet", ghost: "", alert: !!s.limited, off: false };
    if (!s.wifiOn) return { icon: "wifi-off", ghost: "", alert: false, off: true };
    if (!s.connected) return { icon: "", ghost: "wifi-3", alert: false, off: true };
    return { icon: wifiIcon(true, s.strength), ghost: "wifi-3", alert: !!s.limited, off: false };
}

function profileIcon(profile) {
    return ["saver", "balanced", "perf"][profile] || "balanced";
}

function dockShouldShow(covered, revealed, fullscreen) {
    return !fullscreen && (!covered || revealed);
}

function foldText(s) {
    return String(s).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
}

function rankApps(query, apps) {
    var q = foldText(query).trim();
    var byName = function (a, b) { return a.name.localeCompare(b.name); };
    if (q === "") return apps.slice().sort(byName).slice(0, 50);
    var out = [];
    apps.forEach(function (a) {
        var name = foldText(a.name), r = -1;
        if (name.split(/[\s\-_.]+/).some(function (w) { return w.indexOf(q) === 0; })) r = 0;
        else if (name.indexOf(q) >= 0) r = 1;
        else if ([a.genericName || "", a.id || ""].concat(a.keywords || []).some(function (t) { return foldText(t).indexOf(q) >= 0; })) r = 2;
        if (r >= 0) out.push({ r: r, a: a });
    });
    out.sort(function (x, y) { return x.r - y.r || byName(x.a, y.a); });
    return out.slice(0, 50).map(function (o) { return o.a; });
}

function maskCells(len, max) {
    max = max || 16;
    return { filled: Math.min(len, max), total: Math.max(12, Math.min(max, len)) };
}

function capsText(on) {
    return on ? "CAPS ON" : "CAPS OFF";
}

// hyprctl devices -j -> caps (any keyboard, to be safe) + active layout of the main keyboard, e.g. "US-INTL"
function kbInfo(json) {
    var kbs;
    try { kbs = JSON.parse(json).keyboards || []; } catch (e) { kbs = []; }
    var k = kbs.find(function (x) { return x.main; }) || kbs[0];
    if (!k) return { caps: false, layout: "?" };
    var i = k.active_layout_index || 0;
    var lay = String(k.layout).split(",")[i] || "", vari = String(k.variant || "").split(",")[i] || "";
    return { caps: kbs.some(function (x) { return x.capsLock; }), layout: (lay + (vari ? "-" + vari : "")).toUpperCase() };
}

// Window addresses ordered most recently focused first; ones never focused keep their input order at the end.
function mruOrder(addresses, focusHistory) {
    var seen = focusHistory.filter(function (a, i) {
        return addresses.indexOf(a) >= 0 && focusHistory.indexOf(a) === i;
    });
    return seen.concat(addresses.filter(function (a) { return seen.indexOf(a) < 0; }));
}

function nextIndex(i, n, step) {
    return n > 0 ? ((i + step) % n + n) % n : -1;
}

// `lsblk -J -l -b -o PATH,LABEL,SIZE,FSUSED,MOUNTPOINT,HOTPLUG,RM,TYPE,PKNAME,FSTYPE,MODEL` -> removable
// filesystems (USB sticks, SD cards, external disks), like KDE's Disks & Devices.
function removableDrives(json) {
    var all;
    try { all = JSON.parse(json).blockdevices || []; } catch (e) { return []; }
    var byPath = {};
    all.forEach(function (d) { byPath[d.path] = d; });
    return all.filter(function (d) {
        return (d.hotplug || d.rm) && d.fstype && d.fstype !== "swap" && (d.type === "part" || d.type === "disk");
    }).map(function (d) {
        var disk = d.pkname ? "/dev/" + d.pkname : d.path, parent = byPath[disk] || {};
        return { path: d.path, disk: disk, label: d.label || parent.model || d.model || d.path.split("/").pop(),
                 size: d.size || 0, used: d.fsused || 0, mount: d.mountpoint || "" };
    }).sort(function (a, b) { return a.path < b.path ? -1 : 1; });
}

function fmtBytes(n) {
    var u = ["B", "K", "M", "G", "T"], i = 0;
    while (n >= 1024 && i < u.length - 1) { n /= 1024; i++; }
    return (i > 0 && n < 100 ? n.toFixed(1) : Math.round(n)) + u[i];
}

function fmtDuration(sec) {
    if (!(sec > 0)) return "";
    var t = Math.round(sec / 60), h = Math.floor(t / 60), m = t % 60;   // round once, so 59.5 min carries into the hour
    return h > 0 ? h + "h " + (m < 10 ? "0" : "") + m + "m" : m + "m";
}

// month is 0-11
function monthShift(year, month, delta) {
    var t = year * 12 + month + delta;
    return { year: Math.floor(t / 12), month: ((t % 12) + 12) % 12 };
}

// UPowerDeviceState index -> label
function batteryText(state) {
    return ["UNKNOWN", "CHARGING", "DISCHARGING", "EMPTY", "FULLY CHARGED", "PLUGGED IN, NOT CHARGING", "DISCHARGING"][state] || "UNKNOWN";
}
