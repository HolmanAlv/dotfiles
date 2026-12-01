// Runs main.js against a fake KWin: node test-kwin.js (next to main.js). Not loaded by KWin.
"use strict";
const assert = require("assert");
const src = require("fs").readFileSync(__dirname + "/main.js", "utf8").replace(/if \(typeof workspace[\s\S]*$/, "main();");

const sig = () => {
    const fns = [];
    return {connect: fn => fns.push(fn), fire: (...a) => fns.forEach(fn => fn(...a))};
};
const out = {name: "HDMI-A-1"}, desk = {id: "d1"};
let n = 0;
const mk = x => ({
    internalId: ++n, normalWindow: true, transient: false, skipTaskbar: false, minimized: false, fullScreen: false,
    onAllDesktops: false, moveable: true, resizeable: true, desktops: [desk], output: out, noBorder: false,
    frameGeometry: {x, y: 100, width: 300, height: 200},
    minimizedChanged: sig(), fullScreenChanged: sig(), desktopsChanged: sig(), outputChanged: sig(),
    maximizedChanged: sig(), interactiveMoveResizeFinished: sig(), setMaximize() {},
});
const A = mk(10), B = mk(400), C = mk(800);
const wins = [A, B, C], shortcuts = {}, timers = [];
const workspace = {
    currentDesktop: desk, activeScreen: out, windowList: () => wins.slice(),
    // Like KWin: activating a window raises it; raiseWindow puts it on top
    _active: null,
    get activeWindow() { return this._active; },
    set activeWindow(w) { this._active = w; if (w) this.raiseWindow(w); },
    raiseWindow(w) { wins.splice(wins.indexOf(w), 1); wins.push(w); },
    clientArea: () => ({x: 0, y: 0, width: 1000, height: 600}),
    windowAdded: sig(), windowRemoved: sig(), windowActivated: sig(), currentDesktopChanged: sig(),
    cursorPos: {x: 0, y: 0}, cursorPosChanged: sig(),
    get stackingOrder() { return wins.slice(); },  // bottom to top
};
const KWin = {MaximizeArea: 2};
function QTimer() {
    this.timeout = sig();
    this.start = () => timers.push(this);
}
const registerShortcut = (name, text, keys, fn) => { shortcuts[name] = fn; };
const bar = [];   // tiling state sent to the Quickshell bar
const callDBus = (...a) => { if (a[3] === "NameHasOwner") bar.push(a[4]); };
eval(src);

const flush = () => timers.splice(0).forEach(t => t.timeout.fire());
const act = w => { workspace._active = w; workspace.windowActivated.fire(w); };
const g = w => [w.frameGeometry.x, w.frameGeometry.y, w.frameGeometry.width, w.frameGeometry.height];
const press = name => { shortcuts[name](); flush(); };

// Meta+T, one window at a time: dwindle splits the last focused tiled window
act(A); press("Tiling: window");
assert.deepStrictEqual(g(A), [0, 0, 1000, 600]);
assert.strictEqual(A.noBorder, true);
act(B); press("Tiling: window");
assert.deepStrictEqual([g(A), g(B)], [[0, 0, 499, 600], [501, 0, 499, 600]]);
act(C); press("Tiling: window");
assert.deepStrictEqual([g(B), g(C)], [[501, 0, 499, 299], [501, 301, 499, 299]]);
act(A); press("Tiling: window");                      // A floats back, B and C take the screen
assert.deepStrictEqual(g(A), [10, 100, 300, 200]);
assert.strictEqual(A.noBorder, false);
act(B); press("Tiling: window");
act(C); press("Tiling: window");                      // everything floating again
assert.deepStrictEqual([g(B), g(C)], [[400, 100, 300, 200], [800, 100, 300, 200]]);

// Meta+Alt+T: all windows tile; again: all go back to where they floated, with their title bars
B.frameGeometry = {x: 420, y: 120, width: 320, height: 240};   // moved by hand while floating
press("Tiling: toggle");
assert.ok([A, B, C].every(w => w.noBorder && g(w)[1] <= 301));
assert.strictEqual(bar[bar.length - 1], "akira.tiling.on");
press("Tiling: toggle");
assert.strictEqual(bar[bar.length - 1], "akira.tiling.off");
assert.deepStrictEqual([g(A), g(B), g(C)], [[10, 100, 300, 200], [420, 120, 320, 240], [800, 100, 300, 200]]);
assert.ok([A, B, C].every(w => !w.noBorder));
// Focus follows the mouse over tiled windows only, never through a window on top
const hover = (x, y) => { workspace.cursorPos = {x, y}; workspace.cursorPosChanged.fire(); };
act(C); press("Tiling: window");
act(A); press("Tiling: window");                      // C | A, both tiled; B floats
assert.deepStrictEqual([g(C), g(A)], [[0, 0, 499, 600], [501, 0, 499, 600]]);
hover(100, 300);
assert.strictEqual(workspace.activeWindow, C);
B.frameGeometry = {x: 600, y: 100, width: 300, height: 200};
wins.splice(wins.indexOf(B), 1); wins.push(B);       // B floats on top of A
hover(700, 200);                                      // over B (floating, on top): no change
assert.strictEqual(workspace.activeWindow, C);
hover(700, 500);                                      // over A, outside B
assert.strictEqual(workspace.activeWindow, A);
assert.strictEqual(wins[wins.length - 1], B);         // floating B stays on top of the focused tiled A
act(B); hover(-50, -50);                              // nowhere: no change
assert.strictEqual(workspace.activeWindow, B);
act(C); press("Tiling: window"); act(A); press("Tiling: window");   // nothing tiled
act(B); hover(100, 300);
assert.strictEqual(workspace.activeWindow, B);        // floating windows still need a click
// Meta+Alt+T takes in a window the user maximized during the session, even when the client is slow to report its
// restored size (KWin signals maximizedChanged while the frame still fills the area)
B.frameGeometry = {x: 0, y: 0, width: 1000, height: 600};
B.maximizedChanged.fire(); flush();                   // the user maximized B: it stays out of tiling
B.setMaximize = function () { this.maximizedChanged.fire(); };   // unmaximize reported before the new size
press("Tiling: toggle");
assert.ok(B.noBorder && g(B)[2] < 1000, "maximized B joins tiling: " + g(B));
press("Tiling: toggle");
console.log("ok");
