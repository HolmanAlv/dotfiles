import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick
import "akira"

// Popup stack, top-right under the bar. Layer-shell overlay, never takes keyboard focus.
PanelWindow {
    id: win
    required property var center
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") ?? Quickshell.screens[0]
    visible: center.popups.length > 0
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 8; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top   // like mako: under fullscreen windows (no popups over games)
    WlrLayershell.namespace: "akira-notifications"
    implicitWidth: 420
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"

    Column {
        id: stack
        width: parent.width
        spacing: 8
        Repeater {
            model: ScriptModel { values: win.center.popups.slice(0, 4) }  // diffed: delegates survive changes
            delegate: CutPanel {
                id: card
                required property var modelData
                readonly property var n: modelData
                readonly property var acts: (n.actions || []).filter(a => a.identifier !== "default")
                readonly property string img: n.image !== "" ? n.image
                    : n.appIcon === "" ? ""
                    : n.appIcon.startsWith("/") ? "file://" + n.appIcon : Quickshell.iconPath(n.appIcon, true)
                width: 420
                height: 40 + Math.max(col.implicitHeight, 32) + (acts.length ? 36 : 0)
                tab: "NOTIF // " + n.appName.toUpperCase()
                tabRight: "通知"
                tabRightColor: Theme.cyan
                borderColor: n.urgency === NotificationUrgency.Critical ? Theme.red : Theme.line2

                HoverHandler { onHoveredChanged: win.center.setHover(card.n, hovered) }
                Component.onDestruction: win.center.setHover(card.n, false)

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        const d = (card.n.actions || []).find(a => a.identifier === "default")
                        if (d) d.invoke()
                        card.n.dismiss()
                    }
                }
                Item {
                    anchors { fill: parent; topMargin: 28; leftMargin: 14; rightMargin: 14; bottomMargin: 12 }
                    Image {
                        id: ico
                        visible: card.img !== ""
                        width: visible ? 32 : 0; height: 32
                        source: card.img
                        sourceSize: Qt.size(32, 32)
                        fillMode: Image.PreserveAspectFit
                    }
                    Column {
                        id: col
                        anchors { left: ico.right; leftMargin: ico.visible ? 10 : 0; right: parent.right }
                        spacing: 3
                        Text {
                            width: parent.width
                            text: card.n.summary
                            color: Theme.fg
                            elide: Text.ElideRight
                            font.family: Theme.display; font.pixelSize: 15; font.bold: true
                        }
                        Text {
                            visible: text !== ""
                            width: parent.width
                            text: card.n.body
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: 6
                            elide: Text.ElideRight
                            color: "#c9ccd5"
                            font.pixelSize: 13
                        }
                    }
                    Row {
                        anchors { left: parent.left; bottom: parent.bottom }
                        spacing: 8
                        Repeater {
                            model: card.acts
                            delegate: Rectangle {
                                id: btn
                                required property var modelData
                                height: 26; width: lbl.implicitWidth + 24
                                color: bm.containsMouse ? "#22e0262b" : "transparent"
                                border { width: 1; color: Theme.red }
                                Text {
                                    id: lbl
                                    anchors.centerIn: parent
                                    text: btn.modelData.text.toUpperCase()
                                    color: Theme.red
                                    font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 1
                                }
                                MouseArea {
                                    id: bm
                                    anchors.fill: parent; hoverEnabled: true
                                    onClicked: { btn.modelData.invoke(); card.n.dismiss() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
