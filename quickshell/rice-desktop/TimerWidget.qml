import QtQuick

// Desktop widget "Timer and stopwatch": a stopwatch and a countdown (5 / 10 / 25 min presets). Time comes from
// Date.now(), so it stays right when frames are skipped. The tick Timer runs only while something is running and
// the widget is visible, so an idle widget costs nothing.
Item {
    id: tm
    property var pal: null
    property real bg: 1
    property bool running: true
    property string mode: "stopwatch"       // "stopwatch" | "countdown"
    property bool going: false
    property real baseMs: 0                 // accumulated ms (stopwatch) or remaining ms (countdown)
    property real startedAt: 0
    property real now: Date.now()
    property real preset: 5 * 60000
    readonly property bool live: running && !Look.covered && !Look.fullscreen
    readonly property real shown: mode === "stopwatch"
        ? baseMs + (going ? now - startedAt : 0)
        : Math.max(0, baseMs - (going ? now - startedAt : 0))
    readonly property bool done: mode === "countdown" && !going && baseMs <= 0
    readonly property color cFg: pal ? pal.fg : "#F6F5F4"
    readonly property color cFg3: pal ? pal.fg3 : "#8a8a8f"

    function two(n) { return (n < 10 ? "0" : "") + n }
    function fmt(ms) {
        const s = Math.floor(ms / 1000)
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
        return (h > 0 ? h + ":" + two(m) : two(m)) + ":" + two(s % 60)
    }
    function start() { if (going) return; if (mode === "countdown" && baseMs <= 0) baseMs = preset; startedAt = Date.now(); now = startedAt; going = true }
    function pause() { if (!going) return; baseMs = mode === "stopwatch" ? baseMs + (Date.now() - startedAt) : Math.max(0, baseMs - (Date.now() - startedAt)); going = false }
    function reset() { going = false; baseMs = mode === "countdown" ? preset : 0 }
    function setMode(m) { going = false; mode = m; baseMs = m === "countdown" ? preset : 0 }
    function setPreset(ms) { preset = ms; if (mode === "countdown" && !going) baseMs = ms }
    Component.onCompleted: baseMs = 0

    // the countdown ended: stop and tell the user
    onShownChanged: if (mode === "countdown" && going && shown <= 0) { baseMs = 0; going = false; finished() }
    signal finished()
    Timer { interval: 200; repeat: true; running: tm.going && tm.live; onTriggered: tm.now = Date.now() }

    Card { anchors.fill: parent; k: tm.bg; pal: tm.pal }

    Column {
        anchors.fill: parent; anchors.margins: Look.spaceL
        spacing: Look.spaceS
        Row {
            spacing: Look.spaceS
            Repeater {
                model: [{ k: "stopwatch", n: Tr.t("Stopwatch") }, { k: "countdown", n: Tr.t("Timer") }]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool sel: tm.mode === modelData.k
                    width: lbl.implicitWidth + 2 * Look.spaceM; height: 26; radius: Look.r(13)
                    color: sel ? (tm.pal ? tm.pal.primary : "#9ec9bd") : (tm.pal ? tm.pal.chip : Qt.rgba(1, 1, 1, 0.08))
                    T { id: lbl; anchors.centerIn: parent; text: modelData.n; font.pixelSize: 12
                        color: sel ? (tm.pal ? tm.pal.inkOn : "#10201c") : tm.cFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tm.setMode(modelData.k) }
                }
            }
        }
        T { kind: "number"; text: tm.fmt(tm.shown); font.pixelSize: 40; font.bold: true
            color: tm.done && tm.pal ? tm.pal.warn : tm.cFg }
        Row {
            visible: tm.mode === "countdown" && !tm.going; spacing: Look.spaceS
            Repeater {
                model: [5, 10, 25]
                delegate: Rectangle {
                    required property int modelData
                    readonly property bool sel: tm.preset === modelData * 60000
                    width: 44; height: 24; radius: Look.r(12)
                    color: sel ? (tm.pal ? tm.pal.chipHover : Qt.rgba(1, 1, 1, 0.16)) : (tm.pal ? tm.pal.chip : Qt.rgba(1, 1, 1, 0.08))
                    T { anchors.centerIn: parent; text: modelData + " " + Tr.t("min"); font.pixelSize: 11; color: tm.cFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tm.setPreset(modelData * 60000) }
                }
            }
        }
        Row {
            spacing: Look.spaceS
            Rectangle {
                width: 84; height: 30; radius: Look.r(15)
                color: tm.going ? (tm.pal ? tm.pal.chip : Qt.rgba(1, 1, 1, 0.08)) : (tm.pal ? tm.pal.primary : "#9ec9bd")
                T { anchors.centerIn: parent; text: tm.going ? Tr.t("Pause") : Tr.t("Start"); font.pixelSize: 13
                    color: tm.going ? tm.cFg : (tm.pal ? tm.pal.inkOn : "#10201c") }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tm.going ? tm.pause() : tm.start() }
            }
            Rectangle {
                width: 84; height: 30; radius: Look.r(15)
                color: tm.pal ? tm.pal.chip : Qt.rgba(1, 1, 1, 0.08)
                T { anchors.centerIn: parent; text: Tr.t("Reset"); font.pixelSize: 13; color: tm.cFg }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tm.reset() }
            }
        }
    }
}
