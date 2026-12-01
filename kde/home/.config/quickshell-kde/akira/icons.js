.pragma library

// Corte icons: 16x16 viewBox, straight segments only. Entry: {d, fill?, w?}
var SLASH = { d: "M2 14L14 2" };
var WIFI_DOT = { d: "M6.8 11.3h2.4v2.4h-2.4z", fill: true };
var WIFI_INNER = { d: "M4 9.5l4-3 4 3" };
var WIFI_OUTER = { d: "M1.5 7L8 2l6.5 5" };
var BT = { d: "M4.5 5l6.5 5.5-3 3V2.5l3 3-6.5 5.5" };
var SPEAKER = { d: "M1.5 6h3l4-3.5v11l-4-3.5h-3z" };
var MIC = [{ d: "M6 2h4v6.5l-1 1H7l-1-1z" },
           { d: "M3.5 7v2.5l2.5 2.5h4l2.5-2.5V7M8 12v2.5M5.5 14.5h5" }];
var BELL = [{ d: "M8 2l-4 3v5l-1.5 2h11L12 10V5z" }, { d: "M6.5 14.5h3" }];

var ICONS = {
    "cpu": [{ d: "M4 4h8v8h-8z" }, { d: "M6.5 6.5h3v3h-3z", fill: true },
            { d: "M6 1.5v2.5M10 1.5v2.5M6 12v2.5M10 12v2.5M1.5 6h2.5M1.5 10h2.5M12 6h2.5M12 10h2.5" }],
    "ram": [{ d: "M1.5 4.5h13v6h-13z" }, { d: "M4 7h2M7 7h2M10 7h2", w: 2 },
            { d: "M3.5 10.5v2.5M6.5 10.5v2.5M9.5 10.5v2.5M12.5 10.5v2.5" }],
    "gpu": [{ d: "M1.5 3v11M1.5 4.5h13v7h-13" }, { d: "M6 6l4 4M10 6l-4 4" }, { d: "M3.5 11.5v2h5v-2" }],
    "down": [{ d: "M8 1.5v10M4 7.5l4 4 4-4M2.5 14.5h11" }],
    "wifi-3": [WIFI_OUTER, WIFI_INNER, WIFI_DOT],
    "wifi-2": [WIFI_INNER, WIFI_DOT],
    "wifi-1": [WIFI_DOT],
    "wifi-off": [WIFI_OUTER, WIFI_INNER, WIFI_DOT, SLASH],
    "ethernet": [{ d: "M3 3h10v7h-2v3H5v-3H3z" }, { d: "M6 6v2M8 6v2M10 6v2" }],
    "alert": [{ d: "M14.5 9v3.5" }, { d: "M13.75 14h1.5v1.5h-1.5z", fill: true }],
    "play": [{ d: "M4 2.5l9 5.5-9 5.5z", fill: true }],
    "pause": [{ d: "M4 2.5h3v11h-3zM9 2.5h3v11h-3z", fill: true }],
    "prev": [{ d: "M13.5 2.5L5.5 8l8 5.5z", fill: true }, { d: "M3 2.5v11", w: 2 }],
    "next": [{ d: "M2.5 2.5l8 5.5-8 5.5z", fill: true }, { d: "M13 2.5v11", w: 2 }],
    "shuffle": [{ d: "M1.5 4.5h3l7 7h3M1.5 11.5h3l7-7h3" }, { d: "M12.5 2.5l2 2-2 2M12.5 9.5l2 2-2 2" }],
    "repeat": [{ d: "M2 7.5V4.5h11M11 2.5l2 2-2 2" }, { d: "M14 8.5v3H3M5 13.5l-2-2 2-2" }],
    "drive": [{ d: "M1.5 9h13v4.5h-13z" }, { d: "M3 9l2-6.5h6L13 9" }, { d: "M10.5 11.25h2", w: 1.5 }],
    "bell": [{ d: "M4 11.5V7a4 4 0 0 1 8 0v4.5l1.5 1h-11z" }, { d: "M6.5 14.5h3" }],
    "clip": [{ d: "M3.5 3h9v11.5h-9z" }, { d: "M6 1.5h4v3H6z" }, { d: "M6 8h4M6 11h4" }],
    "eject": [{ d: "M8 2.5L13.5 9h-11z", fill: true }, { d: "M2.5 12.5h11" }],
    "bulb": [{ d: "M5 2h6v6l-1.5 2.5h-3L5 8z" }, { d: "M6.5 12.5h3M7 14.5h2" }],
    "sun": [{ d: "M5.5 5.5h5v5h-5z" }, { d: "M8 1v2M8 13v2M1 8h2M13 8h2M3 3l1.5 1.5M11.5 11.5L13 13M13 3l-1.5 1.5M4.5 11.5L3 13" }],
    "media": [{ d: "M2 3l6.5 5L2 13z", fill: true }, { d: "M11 3v10M14 3v10" }],
    "bt": [BT],
    "bt-off": [BT, SLASH],
    "vol": [SPEAKER, { d: "M11 5.5l1.5 2.5-1.5 2.5M13 3.5l2 4.5-2 4.5" }],
    "vol-mute": [SPEAKER, { d: "M11 6l4 4M15 6l-4 4" }],
    "mic": MIC,
    "mic-mute": MIC.concat([SLASH]),
    "saver": [{ d: "M3 13V8l5-5h5v5l-5 5z" }, { d: "M3 13l6-6" }],
    "balanced": [{ d: "M2 13V10l3-4h6l3 4v3z" }, { d: "M8 11l3-3" }],
    "perf": [{ d: "M9.5 1.5L3.5 9h4.5l-1.5 5.5L13 6.5H8.5z" }],
    "bell": BELL,
    "bell-dnd": BELL.concat([SLASH]),
    "chev": [{ d: "M4 6l4 4 4-4" }],
    "search": [{ d: "M4.5 1.5h4l3 3v4l-3 3h-4l-3-3v-4z" }, { d: "M10.5 10.5l4 4" }],
    "lock": [{ d: "M3.5 7.5h9v6.5h-9z" }, { d: "M5.5 7.5V5L8 2.5 10.5 5v2.5" }, { d: "M8 10v2" }],
    "logout": [{ d: "M6.5 2.5h-4v11h4" }, { d: "M6 8h8.5M11 4.5l3.5 3.5-3.5 3.5" }],
    "suspend": [{ d: "M9.5 2.5h-3l-3 3v5l3 3h3l3-3" }, { d: "M12.5 10.5l-3-3v-2l3-3" }],
    "reboot": [{ d: "M7.5 2.5H5.5l-3 3v5l3 3h5l3-3v-5l-3-3H9.5" }, { d: "M11.5 .5L9.5 2.5l2 2" }],
    "shutdown": [{ d: "M5.5 3.5l-3 3v3l3 3h5l3-3v-3l-3-3" }, { d: "M8 1.5v6.5" }],
    "tile": [{ d: "M2 2h12v12h-12z" }, { d: "M8 2v12M8 8h6" }]
};
