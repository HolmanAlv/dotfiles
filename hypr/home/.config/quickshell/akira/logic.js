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

function profileIcon(profile) {
    return ["saver", "balanced", "perf"][profile] || "balanced";
}

function dockShouldShow(covered, revealed, fullscreen) {
    return !fullscreen && (!covered || revealed);
}
