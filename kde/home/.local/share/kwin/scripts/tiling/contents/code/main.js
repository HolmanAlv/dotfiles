// tiling: Hyprland-style dwindle tiling for KWin. Every desktop floats; Meta+T tiles one window, Meta+Alt+T all.
// The shortcuts are listed in kde/README.md. Self-check without KWin: node main.js
"use strict";

const GAP = 2;      // px between windows
const STEP = 40;    // px per key press when resizing

// Tree node: a leaf {win: id} or a split {a, b, ratio} where ratio is a's share.
const leaves = n => !n ? [] : n.win !== undefined ? [n.win] : leaves(n.a).concat(leaves(n.b));

// Hyprland dwindle: the new window splits leaf `at` (else the last leaf) and goes right or below.
function insert(tree, at, wid) {
    if (!tree) return {win: wid};
    const ids = leaves(tree);
    const target = ids.includes(at) ? at : ids[ids.length - 1];
    const go = n => {
        if (n.win !== undefined) return n.win === target ? {a: n, b: {win: wid}, ratio: 0.5} : n;
        n.a = go(n.a);
        n.b = go(n.b);
        return n;
    };
    return go(tree);
}

// The removed window's sibling takes the parent's place.
function remove(tree, wid) {
    if (!tree) return null;
    if (tree.win !== undefined) return tree.win === wid ? null : tree;
    const a = remove(tree.a, wid), b = remove(tree.b, wid);
    if (!a) return b;
    if (!b) return a;
    tree.a = a;
    tree.b = b;
    return tree;
}

// Each split cuts its box along the longer side, recomputed every time (Hyprland preserve_split = false).
function dwindle(tree, x, y, w, h) {
    const rects = new Map(), cuts = [];
    (function walk(n, x, y, w, h) {
        if (!n) return;
        if (n.win !== undefined) {
            rects.set(n.win, [x, y, w, h]);
            return;
        }
        const vertical = w > h;  // the cut line is vertical: side by side
        const size = vertical ? w : h, a = Math.trunc(size * n.ratio);
        if (vertical) {
            cuts.push({node: n, vertical, pos: x + a, lo: y, hi: y + h, size});
            walk(n.a, x, y, a, h);
            walk(n.b, x + a, y, w - a, h);
        } else {
            cuts.push({node: n, vertical, pos: y + a, lo: x, hi: x + w, size});
            walk(n.a, x, y, w, a);
            walk(n.b, x, y + a, w, h - a);
        }
    })(tree, x, y, w, h);
    return {rects, cuts};
}

// Moves the cut on that edge of a window by delta px; false if the edge is the screen's.
function shift(cuts, vertical, edge, span, delta) {
    for (const c of cuts) {
        if (c.vertical === vertical && Math.abs(c.pos - edge) <= GAP && c.lo < span[1] && span[0] < c.hi) {
            c.node.ratio = Math.min(0.9, Math.max(0.1, c.node.ratio + delta / c.size));
            return true;
        }
    }
    return false;
}

// Per-window choice (Meta+T) wins over the desktop's default (Meta+Alt+T = all).
const wants = (pick, all, wid) => pick.has(wid) ? pick.get(wid) : all;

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
    const desks = new Map();  // desktop id -> {output, tree, cuts, all, focus}
    const pick = new Map();   // window -> true (Meta+T tiled it) / false (Meta+T floated it)
    const free = new Map();   // window -> its floating rect, put back when it leaves the tree
    const bare = new Set();   // windows whose title bar was removed here
    const maxed = new Set();  // maximized by the user: out of the tree until restored
    const check = new Set();  // their maximize state changed: read it when placing
    // Unmaximized by this script, with the time: that change is not the user's. Only for 1 s, because a window that
    // merely filled the area sends no signal at all, and a stale mark would swallow the user's next maximize.
    const own = new Map();
    function unmax(w) {
        maxed.delete(id(w));
        own.set(id(w), Date.now());
        w.setMaximize(false, false);
    }
    const base = new Map();   // window -> rect it was placed in; what differs was changed by the mouse

    const id = w => w.internalId.toString();
    const geo = w => ({x: w.frameGeometry.x, y: w.frameGeometry.y, width: w.frameGeometry.width, height: w.frameGeometry.height});
    const state = () => desks.get(workspace.currentDesktop.id);
    const same = (a, b) => a.x === b.x && a.y === b.y && a.width === b.width && a.height === b.height;
    const areaOf = w => workspace.clientArea(KWin.MaximizeArea, w.output, workspace.currentDesktop);
    const osd = text => callDBus("org.kde.plasmashell", "/org/kde/osdService", "org.kde.osdService", "showText", "view-grid-symbolic", text);
    const inTree = (s, k) => !!s && leaves(s.tree).includes(k);
    // The Quickshell bar lights its tiling button from this: a no-op bus call it reads with dbus-monitor
    let shown = null;
    function report() {
        const on = !!(state() && state().all);
        if (on === shown) return;
        shown = on;
        callDBus("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameHasOwner", "akira.tiling." + (on ? "on" : "off"));
    }

    const timer = new QTimer();
    timer.singleShot = true;
    timer.interval = 80;  // groups bursts of events
    timer.timeout.connect(retile);
    const queue = () => timer.start();

    function tileable(w, s) {
        return w.normalWindow && !w.transient && !w.skipTaskbar && !w.minimized && !w.fullScreen && !w.onAllDesktops
            && w.moveable && w.resizeable && w.desktops.length === 1 && w.desktops[0].id === workspace.currentDesktop.id
            && (!s || (w.output.name === s.output.name && wants(pick, s.all, id(w)))) && !maxed.has(id(w));
    }

    function retile() {
        report();
        const all = workspace.windowList();
        for (const w of all) {
            if (check.delete(id(w))) {
                // Only here, after KWin reported a change: a single tiled window also fills the area
                if (same(geo(w), areaOf(w))) maxed.add(id(w));
                else maxed.delete(id(w));
            }
        }
        const s = state();
        if (s) {
            const wins = all.filter(w => tileable(w, s));
            const here = new Set(wins.map(id));
            for (const k of leaves(s.tree)) if (!here.has(k)) s.tree = remove(s.tree, k);
            for (const w of wins) {
                if (inTree(s, id(w))) continue;
                if (!free.has(id(w))) free.set(id(w), geo(w));
                s.tree = insert(s.tree, s.focus, id(w));
                if (workspace.activeWindow && id(workspace.activeWindow) === id(w)) s.focus = id(w);
            }
        }
        for (const w of all) {
            const d = w.desktops.length === 1 ? desks.get(w.desktops[0].id) : null;
            if (bare.has(id(w)) && !inTree(d, id(w))) {
                w.noBorder = false;
                bare.delete(id(w));
            }
        }
        if (!s || !s.tree) return;
        const byId = new Map(all.map(w => [id(w), w]));
        const a = workspace.clientArea(KWin.MaximizeArea, s.output, workspace.currentDesktop);
        const g = GAP / 2;
        const {rects, cuts} = dwindle(s.tree, a.x - g, a.y - g, a.width + GAP, a.height + GAP);
        s.cuts = cuts;
        for (const [k, rc] of rects) {
            const w = byId.get(k);
            if (!w) continue;
            if (!w.noBorder) {
                w.noBorder = true;
                bare.add(k);
            }
            const r = {x: rc[0] + g, y: rc[1] + g, width: rc[2] - GAP, height: rc[3] - GAP};
            base.set(k, r);
            w.frameGeometry = r;
        }
    }

    function exchange(s, x, y) {
        const ids = leaves(s.tree);
        if (!ids.includes(x) || !ids.includes(y)) return;
        (function walk(n) {
            if (n.win === undefined) {
                walk(n.a);
                walk(n.b);
            } else if (n.win === x) n.win = y;
            else if (n.win === y) n.win = x;
        })(s.tree);
        queue();
    }

    // Forget the per-window choices on this desktop, so Meta+Alt+T starts clean.
    function clearPicks(desk) {
        for (const w of workspace.windowList()) {
            if (w.desktops.some(d => d.id === desk.id)) pick.delete(id(w));
        }
    }

    function toggle() {
        const desk = workspace.currentDesktop, s = desks.get(desk.id);
        clearPicks(desk);
        if (s && s.all) {
            // Every window goes back to where it floated, title bar first so the frame size is right
            for (const w of workspace.windowList()) {
                const k = id(w);
                if (!inTree(s, k)) continue;
                if (bare.delete(k)) w.noBorder = false;
                if (free.has(k)) w.frameGeometry = free.get(k);
                free.delete(k);
            }
            desks.delete(desk.id);
            osd("Tiling off");
        } else {
            if (s) s.all = true;
            else desks.set(desk.id, {output: workspace.activeScreen, tree: null, cuts: [], all: true, focus: null});
            // Maximized windows join when tiling starts; maximizing one later takes it out
            for (const w of workspace.windowList()) {
                const k = id(w), was = maxed.delete(k);
                if (tileable(w) && (was || same(geo(w), areaOf(w)))) unmax(w);
                else if (was) maxed.add(k);
            }
            osd("Tiling on");
        }
        queue();
    }

    function tileWindow() {
        const w = workspace.activeWindow, desk = workspace.currentDesktop;
        if (!w || !w.normalWindow) return;
        const k = id(w);
        let s = desks.get(desk.id);
        if (inTree(s, k)) {
            pick.set(k, false);
            s.tree = remove(s.tree, k);
            if (bare.delete(k)) w.noBorder = false;
            const r = free.get(k);
            if (r) w.frameGeometry = r;
            free.delete(k);
            osd("Floating");
        } else {
            if (!s) {
                s = {output: w.output, tree: null, cuts: [], all: false, focus: null};
                desks.set(desk.id, s);
            }
            if (maxed.has(k)) unmax(w);
            pick.set(k, true);
            osd("Tiled");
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
        if (s && b) exchange(s, id(workspace.activeWindow), id(b));
    }

    // Hyprland's "main": the active window changes places with the first one.
    function makeMain() {
        const s = state(), a = workspace.activeWindow;
        if (s && a && inTree(s, id(a))) exchange(s, id(a), leaves(s.tree)[0]);
    }

    function resize(d) {
        const s = state(), a = workspace.activeWindow;
        if (!a) return;
        const r = base.get(id(a));
        if (s && r && inTree(s, id(a))) {
            const vertical = d === "left" || d === "right";
            const delta = d === "right" || d === "down" ? STEP : -STEP;
            // The right or bottom edge first; if that is the screen's, the other one
            const edges = vertical ? [r.x + r.width, r.x] : [r.y + r.height, r.y];
            const span = vertical ? [r.y, r.y + r.height] : [r.x, r.x + r.width];
            if (edges.some(e => shift(s.cuts, vertical, e, span, delta))) queue();
        } else if (d === "up") {
            const maximized = same(geo(a), areaOf(a));
            a.setMaximize(!maximized, !maximized);
        }
    }

    function dropped(w) {
        const s = state(), b = base.get(id(w));
        if (!s || !b || !inTree(s, id(w))) return;
        const g = geo(w);
        if (g.width === b.width && g.height === b.height) {
            // Moved: dropped on another window they change places; otherwise it goes back to its slot
            const cx = g.x + g.width / 2, cy = g.y + g.height / 2;
            const o = leaves(s.tree).find(k => {
                const r = base.get(k);
                return k !== id(w) && r && r.x <= cx && cx < r.x + r.width && r.y <= cy && cy < r.y + r.height;
            });
            if (o) exchange(s, id(w), o);
        } else {
            // Resized: the neighbors follow
            const across = [b.y, b.y + b.height], along = [b.x, b.x + b.width];
            if (g.x !== b.x) shift(s.cuts, true, b.x, across, g.x - b.x);
            if (g.x + g.width !== b.x + b.width) shift(s.cuts, true, b.x + b.width, across, g.x + g.width - b.x - b.width);
            if (g.y !== b.y) shift(s.cuts, false, b.y, along, g.y - b.y);
            if (g.y + g.height !== b.y + b.height) shift(s.cuts, false, b.y + b.height, along, g.y + g.height - b.y - b.height);
        }
        queue();
    }

    function watch(w) {
        w.minimizedChanged.connect(queue);
        w.fullScreenChanged.connect(queue);
        w.desktopsChanged.connect(queue);
        w.outputChanged.connect(queue);
        w.maximizedChanged.connect(() => {
            const t = own.get(id(w));
            own.delete(id(w));
            if (t && Date.now() - t < 1000) return;   // the script's own unmaximize, possibly before the new size arrives
            check.add(id(w));
            queue();
        });
        w.interactiveMoveResizeFinished.connect(() => dropped(w));
    }

    workspace.windowList().forEach(watch);
    // The Quickshell bar covers a small Plasma panel (notifications, clipboard) in the same layer: a panel
    // mapped later (login, plasmashell restart) would end up above it, so the bar is raised again.
    const barOnTop = () => workspace.stackingOrder.filter(o => o.resourceClass === "quickshell").forEach(o => workspace.raiseWindow(o));
    workspace.windowAdded.connect(w => {
        watch(w);
        if (w.dock) barOnTop();
        queue();
    });
    workspace.windowRemoved.connect(w => {
        for (const set of [bare, maxed, check]) set.delete(id(w));
        for (const map of [base, pick, free, own]) map.delete(id(w));
        queue();
    });
    // New windows split the last focused tiled window, as in Hyprland
    workspace.windowActivated.connect(w => {
        const s = state();
        if (w && inTree(s, id(w))) s.focus = id(w);
    });
    workspace.currentDesktopChanged.connect(queue);
    // Focus follows the mouse over tiled windows (Hyprland follow_mouse), never through a window on top
    workspace.cursorPosChanged.connect(() => {
        const s = state(), a = workspace.activeWindow;
        if (!s || !s.tree || (a && (a.move || a.resize))) return;
        const p = workspace.cursorPos, desk = workspace.currentDesktop.id;
        const stack = workspace.stackingOrder || workspace.windowList();  // bottom to top
        for (let i = stack.length - 1; i >= 0; i--) {
            const w = stack[i], r = w.frameGeometry;
            if (w.minimized || w.hidden || !(w.onAllDesktops || w.desktops.some(d => d.id === desk))) continue;
            if (p.x < r.x || p.x >= r.x + r.width || p.y < r.y || p.y >= r.y + r.height) continue;
            if (!inTree(s, id(w)) || (a && id(a) === id(w))) return;
            // Activating raises it; floating windows that were above go back on top, in their order (Hyprland keeps them above)
            const above = stack.slice(i + 1).filter(o => !o.minimized && !o.specialWindow && !inTree(s, id(o))
                && (o.onAllDesktops || o.desktops.some(d => d.id === desk)));
            workspace.activeWindow = w;
            above.forEach(o => workspace.raiseWindow(o));
            return;
        }
    });

    registerShortcut("Tiling: window", "Tiling: tile or float the active window", "Meta+T", tileWindow);
    registerShortcut("Tiling: toggle", "Tiling: all windows of this desktop on or off", "Meta+Alt+T", toggle);
    registerShortcut("Tiling: make main", "Tiling: the active window changes places with the first one", "Meta+Ctrl+Return", makeMain);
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
    let t = insert(null, null, "a");
    assert.deepStrictEqual([...dwindle(t, 0, 0, 1000, 600).rects], [["a", [0, 0, 1000, 600]]]);
    t = insert(t, "a", "b");                       // wide box: side by side
    assert.deepStrictEqual([...dwindle(t, 0, 0, 1000, 600).rects], [["a", [0, 0, 500, 600]], ["b", [500, 0, 500, 600]]]);
    t = insert(t, "b", "c");                       // b is 500x600, taller: stacked
    assert.deepStrictEqual(dwindle(t, 0, 0, 1000, 600).rects.get("c"), [500, 300, 500, 300]);
    const {rects, cuts} = dwindle(t, 0, 0, 1000, 600);
    assert.strictEqual([...rects.values()].reduce((s, r) => s + r[2] * r[3], 0), 1000 * 600);  // no gaps, no overlaps
    assert.ok(shift(cuts, true, 500, [0, 600], 100));   // move the a|b edge right
    assert.deepStrictEqual(dwindle(t, 0, 0, 1000, 600).rects.get("a"), [0, 0, 600, 600]);
    assert.ok(!shift(cuts, true, 1000, [0, 600], 100)); // the screen's edge
    t = remove(t, "b");                            // c takes b's place
    assert.deepStrictEqual(dwindle(t, 0, 0, 1000, 600).rects.get("c"), [600, 0, 400, 600]);
    assert.strictEqual(remove(insert(null, null, "a"), "a"), null);
    const pick = new Map([["a", true], ["b", false]]);
    assert.strictEqual(wants(pick, false, "a"), true);   // picked on a floating desktop
    assert.strictEqual(wants(pick, false, "c"), false);  // default floating
    assert.strictEqual(wants(pick, true, "b"), false);   // floated out of an all-tiled desktop
    assert.strictEqual(wants(pick, true, "c"), true);    // all-tiled desktop default

    const rect = (x, y) => ({x, y, width: 100, height: 100});
    const around = [rect(-200, 0), rect(200, 0), rect(0, -200), rect(0, 200)];
    assert.deepStrictEqual(["h", "l", "k", "j"].map(d => neighbor(rect(0, 0), around, d)), [0, 1, 2, 3]);
    assert.strictEqual(neighbor(rect(0, 0), [rect(-200, 0)], "l"), -1);
    console.log("ok");
}
