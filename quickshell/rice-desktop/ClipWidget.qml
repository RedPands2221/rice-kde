import Quickshell
import Quickshell.Io
import QtQuick

// Desktop widget "Clipboard": the newest things you copied (rice-clip list, cliphist underneath). A click puts an
// entry back on the clipboard; the button opens the full panel (SUPER + V). Reads every 5 s only while shown.
// Empty state when nothing was copied, error state when cliphist is missing or rice-clip fails.
Item {
    id: cw
    property var pal: null
    property real bg: 1
    property bool running: true
    property var items: []
    property bool ok: true
    property bool loaded: false
    readonly property bool live: running && !Look.covered && !Look.fullscreen
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/rice-clip"
    readonly property color cFg: pal ? pal.fg : "#F6F5F4"
    readonly property color cFg3: pal ? pal.fg3 : "#8a8a8f"

    Process {
        id: fetch
        command: [cw.bin, "list", "4"]
        stdout: StdioCollector { onStreamFinished: {
            try { const j = JSON.parse(text); cw.items = (j.items || []).slice(0, 4); cw.ok = j.ok !== false }
            catch (e) { cw.items = []; cw.ok = false }
            cw.loaded = true } }
        onExited: function(code) { if (code !== 0) { cw.ok = false; cw.loaded = true } }
    }
    Timer { interval: 5000; running: cw.live; repeat: true; triggeredOnStart: true; onTriggered: if (!fetch.running) fetch.running = true }

    Card { anchors.fill: parent; k: cw.bg; pal: cw.pal }

    Item {
        id: head
        x: Look.spaceL; y: Look.spaceM
        width: parent.width - 2 * Look.spaceL; height: 30
        T { anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Clipboard"); font.pixelSize: 15; font.bold: true; color: cw.cFg }
        Rectangle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: Look.r(15)
            color: om.containsMouse ? (cw.pal ? cw.pal.chipHover : Qt.rgba(1, 1, 1, 0.14)) : (cw.pal ? cw.pal.chip : Qt.rgba(1, 1, 1, 0.07))
            Behavior on color { ColorAnimation { duration: Look.durFast } }
            T { anchors.centerIn: parent; text: "↗"; font.pixelSize: 14; color: cw.cFg }
            MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached([cw.bin, "open"]) }
        }
    }

    // empty, loading and error states
    T {
        visible: cw.items.length === 0
        x: Look.spaceL; y: head.y + head.height + Look.spaceM
        width: parent.width - 2 * Look.spaceL; wrapMode: Text.WordWrap
        font.pixelSize: 13
        text: !cw.loaded ? Tr.t("Loading...") : (!cw.ok ? Tr.t("Clipboard history unavailable (cliphist missing)") : Tr.t("Copy something, it shows up here"))
        color: cw.loaded && !cw.ok ? (cw.pal ? cw.pal.warn : "#e06c75") : cw.cFg3
    }

    Column {
        visible: cw.items.length > 0
        x: Look.spaceM; y: head.y + head.height + Look.spaceS
        width: parent.width - 2 * Look.spaceM
        spacing: Look.spaceXs
        Repeater {
            model: cw.items
            delegate: Rectangle {
                required property var modelData
                width: parent.width; height: 34
                radius: Look.r(Look.radiusS)
                color: rm.containsMouse ? (cw.pal ? cw.pal.chipHover : Qt.rgba(1, 1, 1, 0.12)) : (cw.pal ? cw.pal.chip : Qt.rgba(1, 1, 1, 0.06))
                border.width: Look.highContrast ? Look.lineW : 0
                border.color: Qt.rgba(cw.cFg.r, cw.cFg.g, cw.cFg.b, Look.lineAlpha)
                Behavior on color { ColorAnimation { duration: Look.durFast } }
                T {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Look.spaceS; width: parent.width - 2 * Look.spaceS
                    elide: Text.ElideRight; maximumLineCount: 1
                    font.pixelSize: 12; color: modelData.kind === "image" ? cw.cFg3 : cw.cFg
                    text: modelData.kind === "image" ? Tr.t("Picture") + " · " + modelData.text : String(modelData.text).replace(/\s+/g, " ")
                }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([cw.bin, "copy", String(modelData.id)]) }
            }
        }
    }
}
