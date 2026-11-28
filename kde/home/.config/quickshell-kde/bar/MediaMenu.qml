import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import "../akira"

// Media popup like KDE's Media Player: art, track, seek bar, transport, shuffle/loop, player switch.
StatusMenu {
    id: menu
    readonly property var players: Mpris.players.values
    property var chosen: null
    readonly property var p: players.indexOf(chosen) >= 0 ? chosen
        : players.find(x => x.isPlaying) || players[0] || null

    tab: "MEDIA // 再生"
    tabRight: p ? p.identity.toUpperCase() : "NO PLAYER"
    implicitWidth: 380
    bodyHeight: 214 + 32   // room for the player switcher always: a second player appearing must not resize it while shown

    // Mpris position is not pushed while playing: re-read it every second while visible.
    Timer { running: menu.visible && !!menu.p && menu.p.isPlaying; interval: 1000; repeat: true
            onTriggered: menu.p.positionChanged() }

    function mmss(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }

    component Btn: Item {
        id: b
        property string icon
        property int size: 16
        property bool on: false
        property bool usable: true
        signal clicked
        width: size + 18; height: size + 14
        opacity: usable ? 1 : 0.3
        Icon { anchors.centerIn: parent; name: b.icon; size: b.size
               color: b.on || ma.containsMouse ? Theme.red : Theme.fg }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: b.usable; onClicked: b.clicked() }
    }

    Column {
        x: 16; y: 32; width: parent.width - 32; spacing: 10

        Row {
            visible: menu.players.length > 1
            spacing: 6
            Repeater {
                model: menu.players
                delegate: MenuBtn { required property var modelData; label: modelData.identity.toUpperCase()
                                    on: modelData === menu.p; onClicked: menu.chosen = modelData }
            }
        }

        Row {
            spacing: 14
            Rectangle {
                width: 112; height: 112; color: "#14161f"; border { width: 1; color: Theme.line2 }
                Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "media"; size: 28; color: Theme.dim }
                Image { id: art; anchors { fill: parent; margins: 1 } fillMode: Image.PreserveAspectCrop
                        source: menu.p ? menu.p.trackArtUrl : ""; sourceSize: Qt.size(224, 224); asynchronous: true }
            }
            Column {
                width: parent.parent.width - 112 - 14; spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Text { width: parent.width; text: menu.p ? menu.p.trackTitle || "—" : "NOTHING PLAYING"
                       wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                       color: Theme.fg; font.family: Theme.display; font.pixelSize: 16; font.bold: true }
                Text { width: parent.width; text: menu.p ? menu.p.trackArtist : ""; elide: Text.ElideRight
                       color: "#c9ccd5"; font.family: Theme.display; font.pixelSize: 13 }
                Text { width: parent.width; text: menu.p ? menu.p.trackAlbum : ""; elide: Text.ElideRight
                       color: Theme.dim; font.family: Theme.display; font.pixelSize: 11 }
            }
        }

        // Seek bar: elapsed | track | remaining
        Item {
            width: parent.width; height: 16
            readonly property real ratio: menu.p && menu.p.length > 0 ? Math.min(1, menu.p.position / menu.p.length) : 0
            Text { id: el; anchors.verticalCenter: parent.verticalCenter; width: 40
                   text: menu.p ? menu.mmss(menu.p.position) : "0:00"
                   color: Theme.dim; font.family: Theme.mono; font.pixelSize: 11 }
            Rectangle {
                id: track
                anchors { left: el.right; right: rem.left; leftMargin: 6; rightMargin: 6; verticalCenter: parent.verticalCenter }
                height: 4; color: Theme.line2
                Rectangle { width: parent.width * parent.parent.ratio; height: parent.height; color: Theme.red }
                Rectangle { x: parent.width * parent.parent.ratio - 3; y: -4; width: 6; height: 12; color: Theme.fg
                            visible: !!menu.p && menu.p.canSeek }
                MouseArea {
                    anchors { fill: parent; margins: -6 }
                    enabled: !!menu.p && menu.p.canSeek && menu.p.length > 0
                    function seek(mx) { menu.p.position = Math.max(0, Math.min(1, (mx - 6) / track.width)) * menu.p.length }
                    onPressed: m => seek(m.x)
                    onPositionChanged: m => { if (pressed) seek(m.x) }
                }
            }
            Text { id: rem; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 40
                   horizontalAlignment: Text.AlignRight
                   text: menu.p && menu.p.length > 0 ? "-" + menu.mmss(menu.p.length - menu.p.position) : ""
                   color: Theme.dim; font.family: Theme.mono; font.pixelSize: 11 }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Btn { icon: "shuffle"; usable: !!menu.p && menu.p.shuffleSupported; on: !!menu.p && menu.p.shuffle
                  onClicked: menu.p.shuffle = !menu.p.shuffle }
            Btn { icon: "prev"; size: 18; usable: !!menu.p && menu.p.canGoPrevious; onClicked: menu.p.previous() }
            Btn { icon: menu.p && menu.p.isPlaying ? "pause" : "play"; size: 22; usable: !!menu.p && menu.p.canTogglePlaying
                  onClicked: menu.p.togglePlaying() }
            Btn { icon: "next"; size: 18; usable: !!menu.p && menu.p.canGoNext; onClicked: menu.p.next() }
            Btn {
                icon: "repeat"; usable: !!menu.p && menu.p.loopSupported
                on: !!menu.p && menu.p.loopState !== MprisLoopState.None
                // None -> Playlist -> Track -> None, like KDE
                onClicked: menu.p.loopState = menu.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                    : menu.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                Text { visible: !!menu.p && menu.p.loopState === MprisLoopState.Track; text: "1"
                       anchors { right: parent.right; top: parent.top; rightMargin: 4; topMargin: 2 }
                       color: Theme.red; font.family: Theme.mono; font.pixelSize: 9; font.bold: true }
            }
        }
    }
}
