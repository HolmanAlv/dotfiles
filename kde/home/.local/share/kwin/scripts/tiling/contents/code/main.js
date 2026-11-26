// tiling: golden spiral tiling for KWin, ported from home/.local/bin/tiling. Off at login.
// The shortcuts are listed in kde/README.md. Self-check without KWin: node main.js
"use strict";

const GAP = 2;      // px between windows
const PHI = 0.618;  // each window takes this share of the free space; the next one gets the rest
const STEP = 40;    // px per key press when resizing

// Right, down, left, up: each window cuts rs[i] of the free space and leaves the rest to the next ones.
function spiral(n, x, y, w, h, rs) {
    const rects = [], cuts = [];
    for (let i = 0; i < n - 1; i++) {
        if (i % 2 === 0) {
            const a = Math.trunc(w * rs[i]);
            const first = i % 4 === 0;
            rects.push(first ? [x, y, a, h] : [x + w - a, y, a, h]);
            cuts.push({i, vertical: true, pos: first ? x + a : x + w - a, lo: y, hi: y + h, size: w, sign: first ? 1 : -1});
            if (first) x += a;
            w -= a;
        } else {
            const a = Math.trunc(h * rs[i]);
            const first = i % 4 === 1;
            rects.push(first ? [x, y, w, a] : [x, y + h - a, w, a]);
            cuts.push({i, vertical: false, pos: first ? y + a : y + h - a, lo: x, hi: x + w, size: h, sign: first ? 1 : -1});
            if (first) y += a;
            h -= a;
        }
    }
    rects.push([x, y, w, h]);
    return {rects, cuts};
}

// Moves the cut on that edge of a window by delta px; false if the edge is the screen's.
function shift(cuts, ratios, vertical, edge, span, delta) {
    for (const c of cuts) {
        if (c.vertical === vertical && Math.abs(c.pos - edge) <= GAP && c.lo < span[1] && span[0] < c.hi) {
            ratios[c.i] = Math.min(0.9, Math.max(0.1, ratios[c.i] + c.sign * delta / c.size));
            return true;
        }
    }
    return false;
}

// The index of the rect closest to a in direction d (h, j, k, l), or -1.
function neighbor(a, rects, d) {
    let best = -1, score = Infinity;
    rects.forEach((r, i) => {
        const dx = r.x + r.width / 2 - (a.x + a.width / 2), dy = r.y + r.height / 2 - (a.y + a.height / 2);
        const [main, side] = {h: [-dx, dy], l: [dx, dy], k: [-dy, dx], j: [dy, dx]}[d];
        if (main > 0 && main + 2 * Math.abs(side) < score) {
            best = i;
            score = main + 2 * Math.abs(side);
        }
    });
    return best;
}

function main() {
    const desks = new Map();  // desktop id -> {output, order, ratios, cuts}
    const bare = new Set();   // windows whose title bar was removed here
    const maxed = new Set();  // maximized by the user: out of the spiral until restored
    const check = new Set();  // their maximize state changed: read it when placing
    const base = new Map();   // window -> rect it was placed in; what differs was changed by the mouse

    const id = w => w.internalId.toString();
    const geo = w => ({x: w.frameGeometry.x, y: w.frameGeometry.y, width: w.frameGeometry.width, height: w.frameGeometry.height});
    const state = () => desks.get(workspace.currentDesktop.id);
    const same = (a, b) => a.x === b.x && a.y === b.y && a.width === b.width && a.height === b.height;
    const areaOf = w => workspace.clientArea(KWin.MaximizeArea, w.output, workspace.currentDesktop);
    const osd = text => callDBus("org.kde.plasmashell", "/org/kde/osdService", "org.kde.osdService", "showText", "view-grid-symbolic", text);

    const timer = new QTimer();
    timer.singleShot = true;
    timer.interval = 80;  // groups bursts of events
    timer.timeout.connect(retile);
    const queue = () => timer.start();

    function tileable(w, s) {
        return w.normalWindow && !w.transient && !w.skipTaskbar && !w.minimized && !w.fullScreen && !w.onAllDesktops
            && w.moveable && w.resizeable && w.desktops.length === 1 && w.desktops[0].id === workspace.currentDesktop.id
            && (!s || w.output.name === s.output.name) && !maxed.has(id(w));
    }

    function retile() {
        const all = workspace.windowList();
        for (const w of all) {
            if (bare.has(id(w)) && !(w.desktops.length === 1 && desks.has(w.desktops[0].id))) {
                w.noBorder = false;
                bare.delete(id(w));
            }
            if (check.delete(id(w))) {
                // Only here, after KWin reported a change: a single tiled window also fills the area
                if (same(geo(w), areaOf(w))) maxed.add(id(w));
                else maxed.delete(id(w));
            }
        }
        const s = state();
        if (!s) return;
        const wins = all.filter(w => tileable(w, s));
        const here = new Set(wins.map(id));
        const known = new Set(s.order.map(id));
        s.order = s.order.filter(w => here.has(id(w))).concat(wins.filter(w => !known.has(id(w))));
        for (const w of s.order) {
            if (!w.noBorder) {
                w.noBorder = true;
                bare.add(id(w));
            }
        }
        while (s.ratios.length < s.order.length - 1) s.ratios.push(PHI);
        const a = workspace.clientArea(KWin.MaximizeArea, s.output, workspace.currentDesktop);
        const g = GAP / 2;
        const {rects, cuts} = spiral(s.order.length, a.x - g, a.y - g, a.width + GAP, a.height + GAP, s.ratios);
        s.cuts = cuts;
        s.order.forEach((w, i) => {
            const r = {x: rects[i][0] + g, y: rects[i][1] + g, width: rects[i][2] - GAP, height: rects[i][3] - GAP};
            base.set(id(w), r);
            w.frameGeometry = r;
        });
    }

    function exchange(s, a, b) {
        const i = s.order.findIndex(w => id(w) === id(a)), j = s.order.findIndex(w => id(w) === id(b));
        if (i < 0 || j < 0) return;
        const t = s.order[i];
        s.order[i] = s.order[j];
        s.order[j] = t;
        queue();
    }

    function toggle() {
        const desk = workspace.currentDesktop;
        if (desks.delete(desk.id)) {
            osd("Tiling off");
        } else {
            desks.set(desk.id, {output: workspace.activeScreen, order: [], ratios: [], cuts: []});
            // Maximized windows join when tiling starts; maximizing one later takes it out
            for (const w of workspace.windowList()) {
                if (tileable(w) && same(geo(w), areaOf(w))) w.setMaximize(false, false);
            }
            osd("Tiling on");
        }
        queue();
    }

    function adjacent(d) {
        const a = workspace.activeWindow;
        if (!a) return null;
        const others = workspace.windowList().filter(w => id(w) !== id(a) && tileable(w, state()));
        return others[neighbor(geo(a), others.map(geo), d)] || null;
    }

    function focus(d) {
        const b = adjacent(d);
        if (b) workspace.activeWindow = b;
    }

    function move(d) {
        const s = state(), b = adjacent(d);
        if (s && b) exchange(s, workspace.activeWindow, b);
    }

    function makeMain() {
        const s = state(), a = workspace.activeWindow;
        const i = s && a ? s.order.findIndex(w => id(w) === id(a)) : -1;
        if (i < 0) return;
        s.order.unshift(s.order.splice(i, 1)[0]);
        queue();
    }

    function resize(d) {
        const s = state(), a = workspace.activeWindow;
        if (!a) return;
        const r = base.get(id(a));
        if (s && r) {
            const vertical = d === "left" || d === "right";
            const delta = d === "right" || d === "down" ? STEP : -STEP;
            // The right or bottom edge first; if that is the screen's, the other one
            const edges = vertical ? [r.x + r.width, r.x] : [r.y + r.height, r.y];
            const span = vertical ? [r.y, r.y + r.height] : [r.x, r.x + r.width];
            if (edges.some(e => shift(s.cuts, s.ratios, vertical, e, span, delta))) queue();
        } else if (d === "up") {
            const maximized = same(geo(a), areaOf(a));
            a.setMaximize(!maximized, !maximized);
        }
    }

    function dropped(w) {
        const s = state(), b = base.get(id(w));
        if (!s || !b || !s.order.some(o => id(o) === id(w))) return;
        const g = geo(w);
        if (g.width === b.width && g.height === b.height) {
            // Moved: dropped on another window they change places; otherwise it goes back to its slot
            const cx = g.x + g.width / 2, cy = g.y + g.height / 2;
            const o = s.order.find(o => {
                const r = base.get(id(o));
                return id(o) !== id(w) && r.x <= cx && cx < r.x + r.width && r.y <= cy && cy < r.y + r.height;
            });
            if (o) exchange(s, w, o);
        } else {
            // Resized: the neighbors follow
            const across = [b.y, b.y + b.height], along = [b.x, b.x + b.width];
            if (g.x !== b.x) shift(s.cuts, s.ratios, true, b.x, across, g.x - b.x);
            if (g.x + g.width !== b.x + b.width) shift(s.cuts, s.ratios, true, b.x + b.width, across, g.x + g.width - b.x - b.width);
            if (g.y !== b.y) shift(s.cuts, s.ratios, false, b.y, along, g.y - b.y);
            if (g.y + g.height !== b.y + b.height) shift(s.cuts, s.ratios, false, b.y + b.height, along, g.y + g.height - b.y - b.height);
        }
        queue();
    }

    function watch(w) {
        w.minimizedChanged.connect(queue);
        w.fullScreenChanged.connect(queue);
        w.desktopsChanged.connect(queue);
        w.outputChanged.connect(queue);
        w.maximizedChanged.connect(() => {
            check.add(id(w));
            queue();
        });
        w.interactiveMoveResizeFinished.connect(() => dropped(w));
    }

    workspace.windowList().forEach(watch);
    workspace.windowAdded.connect(w => {
        watch(w);
        queue();
    });
    workspace.windowRemoved.connect(w => {
        for (const set of [bare, maxed, check]) set.delete(id(w));
        base.delete(id(w));
        queue();
    });
    workspace.currentDesktopChanged.connect(queue);

    registerShortcut("Tiling: toggle", "Tiling: toggle on this desktop", "Meta+Shift+T", toggle);
    registerShortcut("Tiling: make main", "Tiling: make the active window the main one", "Meta+Ctrl+Return", makeMain);
    for (const [key, d, name] of [["H", "h", "left"], ["J", "j", "down"], ["K", "k", "up"], ["L", "l", "right"]]) {
        registerShortcut("Tiling: focus " + name, "Tiling: focus the window " + name, "Meta+Ctrl+" + key, () => focus(d));
        registerShortcut("Tiling: swap " + name, "Tiling: swap with the window " + name, "Meta+Ctrl+Shift+" + key, () => move(d));
    }
    for (const [key, d] of [["Left", "left"], ["Right", "right"], ["Up", "up"], ["Down", "down"]]) {
        registerShortcut("Tiling: edge " + d, "Tiling: move the window's edge " + d + " (outside tiling, up maximizes)", "Meta+Ctrl+Alt+" + key, () => resize(d));
    }
}

if (typeof workspace !== "undefined") {
    main();
} else {
    const assert = require("assert");
    const R = [PHI, PHI, PHI];

    assert.deepStrictEqual(spiral(1, 0, 0, 1000, 600, R).rects, [[0, 0, 1000, 600]]);
    assert.deepStrictEqual(spiral(3, 0, 0, 1000, 600, R).rects, [[0, 0, 618, 600], [618, 0, 382, 370], [618, 370, 382, 230]]);
    const four = spiral(4, 0, 0, 1000, 600, R);
    assert.deepStrictEqual(four.rects[2], [764, 370, 236, 230]);
    assert.deepStrictEqual(four.rects[3], [618, 370, 146, 230]);
    assert.strictEqual(four.rects.reduce((sum, r) => sum + r[2] * r[3], 0), 1000 * 600);  // no gaps, no overlaps

    const ratios = [PHI];
    const {cuts} = spiral(2, 0, 0, 1000, 600, ratios);
    assert.ok(shift(cuts, ratios, true, 618, [0, 600], 100));
    assert.strictEqual(ratios[0], PHI + 0.1);
    assert.ok(!shift(cuts, ratios, true, 1000, [0, 600], 100));  // the screen's edge

    const rect = (x, y) => ({x, y, width: 100, height: 100});
    const around = [rect(-200, 0), rect(200, 0), rect(0, -200), rect(0, 200)];
    assert.deepStrictEqual(["h", "l", "k", "j"].map(d => neighbor(rect(0, 0), around, d)), [0, 1, 2, 3]);
    assert.strictEqual(neighbor(rect(0, 0), [rect(-200, 0)], "l"), -1);
    console.log("ok");
}
