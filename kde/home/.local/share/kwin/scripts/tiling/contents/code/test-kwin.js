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
    currentDesktop: desk, activeScreen: out, activeWindow: null, windowList: () => wins.slice(),
    clientArea: () => ({x: 0, y: 0, width: 1000, height: 600}),
    windowAdded: sig(), windowRemoved: sig(), windowActivated: sig(), currentDesktopChanged: sig(),
};
const KWin = {MaximizeArea: 2};
function QTimer() {
    this.timeout = sig();
    this.start = () => timers.push(this);
}
const registerShortcut = (name, text, keys, fn) => { shortcuts[name] = fn; };
const callDBus = () => {};
eval(src);

const flush = () => timers.splice(0).forEach(t => t.timeout.fire());
const act = w => { workspace.activeWindow = w; workspace.windowActivated.fire(w); };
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

// Meta+Shift+T: all windows tile; again: all go back to where they floated, with their title bars
B.frameGeometry = {x: 420, y: 120, width: 320, height: 240};   // moved by hand while floating
press("Tiling: toggle");
assert.ok([A, B, C].every(w => w.noBorder && g(w)[1] <= 301));
press("Tiling: toggle");
assert.deepStrictEqual([g(A), g(B), g(C)], [[10, 100, 300, 200], [420, 120, 320, 240], [800, 100, 300, 200]]);
assert.ok([A, B, C].every(w => !w.noBorder));
console.log("ok");
