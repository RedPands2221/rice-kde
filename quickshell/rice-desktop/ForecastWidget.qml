import Quickshell
import Quickshell.Io
import QtQuick

// Desktop widget "Forecast": where you are, the temperature now in big numbers, the sky in your shape, how it
// feels, today's high and low, and the next hours in small chips (rice-weather json, wttr.in, every half hour).
// The accent marks only the current hour; the sky turns only when decorations are allowed (Look.decorate).
Item {
    id: fw
    property var pal: null
    property real bg: 1
    property bool running: true
    property var w: null
    property bool failed: false
    readonly property bool live: running && !Look.covered
    readonly property color fg: pal ? pal.fg : "#F6F5F4"
    readonly property color fg2: pal ? pal.fg2 : "#c8c8cc"
    readonly property color fg3: pal ? pal.fg3 : "#8a8a8f"
    readonly property color acc: pal ? pal.primary : "#9ec9bd"
    readonly property bool night: { const h = new Date().getHours(); return h < 6 || h >= 19 }

    Process {
        id: fetch
        command: [Quickshell.env("HOME") + "/.local/bin/rice-weather", "json"]
        stdout: StdioCollector { onStreamFinished: {
            try { const j = JSON.parse(text.trim().split("\n").pop()); if (j && j.temp !== undefined) { fw.w = j; fw.failed = false } else fw.failed = fw.w === null }
            catch (e) { fw.failed = fw.w === null } } }
        onExited: function(code) { if (code !== 0 && fw.w === null) fw.failed = true }
    }
    Timer { interval: 1800000; running: fw.live; repeat: true; triggeredOnStart: true; onTriggered: if (!fetch.running) fetch.running = true }

    Card { anchors.fill: parent; k: fw.bg; pal: fw.pal }

    // where
    Row {
        x: Look.spaceL + Look.spaceXs; y: Look.spaceL; spacing: Look.spaceXs
        MIcon { anchors.verticalCenter: parent.verticalCenter; size: 15; name: "location_on"; glyph: String.fromCodePoint(0xF034E); color: fw.fg3 }
        T { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; font.weight: Font.Medium
            text: fw.w ? fw.w.place : (fw.failed ? Tr.t("Weather unavailable") : Tr.t("Looking outside..."))
            color: fw.failed && !fw.w ? (fw.pal ? fw.pal.warn : "#e06c75") : fw.fg2
            width: Math.min(implicitWidth, fw.width - 140); elide: Text.ElideRight }
    }
    // now
    Row {
        x: Look.spaceL + Look.spaceXs; y: 38; spacing: 2
        T { kind: "number"; text: fw.w ? String(fw.w.temp) : "--"; font.pixelSize: 58; font.weight: Font.Medium; color: fw.fg }
        T { kind: "number"; text: "°" + (fw.w ? fw.w.unit : ""); font.pixelSize: 22; color: fw.fg2; y: 10 }
    }
    Column {
        x: Look.spaceL + Look.spaceXs; y: 110; width: fw.width - 140; spacing: 1
        T { width: parent.width; elide: Text.ElideRight; text: fw.w ? fw.w.cond : ""; font.pixelSize: 13; font.weight: Font.DemiBold; color: fw.fg }
        T { width: parent.width; elide: Text.ElideRight; font.pixelSize: 11; color: fw.fg3
            text: fw.w ? Tr.t("Feels") + " " + fw.w.feels + "° · ↑" + fw.w.hi + "° ↓" + fw.w.lo + "°" : "" }
    }
    // the sky, in your shape, turning slowly
    Item {
        width: 92; height: 92
        x: fw.width - width - Look.spaceL; y: Look.spaceXl
        Blob { anchors.fill: parent; kind: Look.shape; color: fw.pal ? fw.pal.chip : Qt.rgba(1, 1, 1, 0.08)
            SlowSpin { turn: 360; period: 46000; running: fw.live && Look.decorate } }
        WxIcon { anchors.centerIn: parent; size: 44; cond: fw.w ? fw.w.cond : ""; night: fw.night; color: fw.fg }
    }
    // the next hours
    Row {
        id: hrs
        x: Look.spaceM; y: fw.height - height - Look.spaceM
        spacing: Look.spaceS
        readonly property var list: fw.w && fw.w.hours ? fw.w.hours : []
        readonly property real cw: list.length ? (fw.width - 2 * Look.spaceM - spacing * (list.length - 1)) / list.length : 0
        Repeater {
            model: hrs.list
            delegate: Rectangle {
                width: hrs.cw; height: 70; radius: Look.r(18)
                color: index === 0 ? Qt.rgba(fw.acc.r, fw.acc.g, fw.acc.b, 0.22) : (fw.pal ? fw.pal.chip : Qt.rgba(1, 1, 1, 0.08))
                border.width: Look.highContrast ? Look.lineW : 0
                border.color: Qt.rgba(fw.fg.r, fw.fg.g, fw.fg.b, Look.lineAlpha)
                Column {
                    anchors.centerIn: parent; spacing: 2
                    T { anchors.horizontalCenter: parent.horizontalCenter; text: (modelData.h < 10 ? "0" : "") + modelData.h + ":00"; font.pixelSize: 10; color: index === 0 ? fw.fg2 : fw.fg3 }
                    WxIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 20; cond: modelData.c; night: modelData.h < 6 || modelData.h >= 19; color: index === 0 ? fw.acc : fw.fg2 }
                    T { anchors.horizontalCenter: parent.horizontalCenter; kind: "number"; text: modelData.t + "°"; font.pixelSize: 13; font.weight: Font.DemiBold; color: fw.fg }
                }
            }
        }
    }
}
