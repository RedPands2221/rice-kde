import Quickshell
import Quickshell.Io
import QtQuick

// Desktop widget "Network speed": download and upload now, from /proc/net/dev (all real interfaces except lo and
// virtual ones). Reads once a second while shown; sleeps when hidden or covered. Empty state when no interface is up.
Item {
    id: ns
    property var pal: null
    property real bg: 1
    property bool running: true
    property real down: 0           // bytes per second
    property real up: 0
    property bool have: false       // at least one real interface was read
    property bool failed: false
    property real lastRx: -1
    property real lastTx: -1
    property real lastT: 0
    property var hist: []           // last 30 download readings
    readonly property bool live: running && !Look.covered && !Look.fullscreen
    readonly property color cFg: pal ? pal.fg : "#F6F5F4"
    readonly property color cFg3: pal ? pal.fg3 : "#8a8a8f"
    readonly property color cMain: pal ? pal.primary : "#9ec9bd"

    function fmt(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s"
        if (b >= 1024) return Math.round(b / 1024) + " KB/s"
        return Math.round(b) + " B/s"
    }

    FileView {
        id: nd
        path: "/proc/net/dev"
        printErrors: false
        onLoaded: {
            const lines = text().split("\n")
            let rx = 0, tx = 0, n = 0
            for (let i = 2; i < lines.length; i++) {
                const m = lines[i].trim().match(/^([^:]+):\s*(.*)$/)
                if (!m) continue
                const name = m[1]
                if (name === "lo" || /^(veth|docker|br-|virbr|tun|tap)/.test(name)) continue
                const f = m[2].split(/\s+/)
                rx += Number(f[0]) || 0
                tx += Number(f[8]) || 0
                n++
            }
            ns.failed = false
            ns.have = n > 0
            const now = Date.now()
            if (ns.lastRx >= 0 && now > ns.lastT) {
                const dt = (now - ns.lastT) / 1000
                ns.down = Math.max(0, (rx - ns.lastRx) / dt)
                ns.up = Math.max(0, (tx - ns.lastTx) / dt)
                ns.hist = ns.hist.concat([ns.down]).slice(-30)
            }
            ns.lastRx = rx; ns.lastTx = tx; ns.lastT = now
        }
        onLoadFailed: { ns.failed = true; ns.have = false }
    }
    Timer { interval: 1000; running: ns.live; repeat: true; triggeredOnStart: true; onTriggered: nd.reload() }
    onLiveChanged: if (!live) { lastRx = -1; down = 0; up = 0 }

    Card { anchors.fill: parent; k: ns.bg; pal: ns.pal }

    Column {
        anchors.fill: parent; anchors.margins: Look.spaceL
        spacing: Look.spaceS
        T { text: Tr.t("Network speed"); font.pixelSize: 12; color: ns.cFg3 }
        // empty and error states
        T { visible: !ns.have; text: ns.failed ? Tr.t("Cannot read network data") : Tr.t("No network connection")
            font.pixelSize: 14; color: ns.pal ? ns.pal.warn : "#e06c75" }
        Row {
            visible: ns.have; spacing: Look.spaceXl
            Column {
                T { text: Tr.t("Download"); font.pixelSize: 11; color: ns.cFg3 }
                T { kind: "number"; text: ns.fmt(ns.down); font.pixelSize: 20; font.bold: true; color: ns.cFg }
            }
            Column {
                T { text: Tr.t("Upload"); font.pixelSize: 11; color: ns.cFg3 }
                T { kind: "number"; text: ns.fmt(ns.up); font.pixelSize: 20; font.bold: true; color: ns.cFg }
            }
        }
        // a small bar graph of the last 30 seconds of download
        Item {
            visible: ns.have
            width: parent.width; height: parent.height - 92
            Row {
                anchors.fill: parent; spacing: 2
                Repeater {
                    model: ns.hist
                    delegate: Rectangle {
                        required property var modelData
                        readonly property real mx: Math.max.apply(null, ns.hist.concat([1024]))
                        anchors.bottom: parent.bottom
                        width: Math.max(1, (parent.width - 58) / 30); height: Math.max(2, parent.height * modelData / mx)
                        radius: Look.r(2)
                        color: ns.pal ? ns.pal.track : Qt.rgba(1, 1, 1, 0.2)
                    }
                }
            }
        }
    }
}
