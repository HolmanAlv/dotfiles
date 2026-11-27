pragma Singleton
import QtQuick

QtObject {
    readonly property color asphalt: "#07080c"
    readonly property color panel: "#0d0f15"
    readonly property color panelAlpha: "#ee0b0c11"
    readonly property color line: "#1d2130"
    readonly property color line2: "#2a2f3e"
    readonly property color fg: "#d9dce4"
    readonly property color dim: "#6b7080"
    readonly property color red: "#e0262b"
    readonly property color poster: "#5c0709"
    readonly property color cyan: "#3fd0d8"
    readonly property color neon: "#c24a9c"
    readonly property color amber: "#f0a040"
    readonly property color teal: "#5fa096"

    readonly property string display: "Chakra Petch"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property string jp: "Noto Sans CJK JP"

    readonly property int barHeight: 34
    readonly property int chamfer: 13

    function levelColor(level) {
        return level === "crit" ? red : level === "warn" ? amber : cyan;
    }
}
