import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// The power menu: a full-screen layer with a dimmed (and on Hyprland blurred) desktop and big tiles.
// Arrows move, Enter or Space picks, Esc closes. Log out asks for a second press; Restart and Shut down
// count down from 5 with a Cancel button (Esc cancels too), so nothing happens by accident.
PanelWindow {
    screen: Mon.screen
    id: pw
    NPal { id: sqPal; theme: "shell"; alpha: 0.94 }
    property bool open: false
    property real t: 0
    Behavior on t { NumberAnimation { duration: pw.open ? Look.dur(420) : Look.dur(200); easing.type: Easing.Linear } }
    readonly property real et: 1 - Math.pow(1 - t, 4)
    onOpenChanged: { t = open ? 1 : 0; if (open) stage.forceActiveFocus() }

    readonly property color fg: "#F6F5F4"
    readonly property color dim: Qt.rgba(0.965, 0.961, 0.957, 0.6)
    readonly property color danger: "#ff8a8a"
    readonly property color tileBg: Look.sq ? sqPal.minSurface : Qt.rgba(1, 1, 1, Look.flat ? 0.10 : 0.07)

    property string armed: ""          // Log out waits for its second press
    property int hover: 0              // the selected tile (mouse or keyboard)
    property bool keyNav: false
    // the countdown before Restart or Shut down
    property var pending: null
    property int left: 0
    readonly property bool counting: pending !== null

    readonly property var items: [
        { key: "lock", label: Tr.t("Lock"), icon: "lock", glyph: 0xF033E, cmd: "\"$HOME/.local/bin/rice-power\" lock", mode: "now" },
        { key: "suspend", label: Tr.t("Sleep"), icon: "bedtime", glyph: 0xF0904, cmd: "\"$HOME/.local/bin/rice-power\" lock; sleep 0.6; \"$HOME/.local/bin/rice-sys\" suspend", mode: "now" },
        { key: "logout", label: Tr.t("Log out"), icon: "logout", glyph: 0xF0343, cmd: "\"$HOME/.local/bin/logout\"", mode: "ask" },
        { key: "reboot", label: Tr.t("Restart"), icon: "restart_alt", glyph: 0xF0709, cmd: "\"$HOME/.local/bin/rice-sys\" reboot", mode: "count" },
        { key: "poweroff", label: Tr.t("Shut down"), icon: "power_settings_new", glyph: 0xF0425, cmd: "\"$HOME/.local/bin/rice-sys\" poweroff", mode: "count" }
    ]
    function move(d) { if (counting) return; keyNav = true; armed = ""; hover = (hover + d + items.length) % items.length }
    function exec(it) {
        Sfx.play("select")
        hide()
        Quickshell.execDetached(["bash", "-c", "sleep 0.15; " + it.cmd])
    }
    function run(it) {
        if (counting) return
        if (it.mode === "ask" && armed !== it.key) { armed = it.key; Sfx.play("click"); disarm.restart(); return }
        if (it.mode === "count") { pending = it; left = 5; tick.restart(); Sfx.play("click"); return }
        exec(it)
    }
    function cancel() { tick.stop(); pending = null; left = 0 }
    Timer { id: disarm; interval: 3000; onTriggered: pw.armed = "" }
    Timer {
        id: tick
        interval: 1000; repeat: true
        onTriggered: {
            pw.left -= 1
            if (pw.left <= 0) { const it = pw.pending; pw.cancel(); if (it) pw.exec(it) }
        }
    }

    function show() { armed = ""; hover = 0; keyNav = false; cancel(); open = true }
    function hide() { cancel(); open = false; armed = "" }
    Trigger {
        name: "power-open"; fresh: true
        onFired: function(o) { if (pw.open) pw.hide(); else pw.show() }
    }

    visible: open || (t > 0.01 && !closeT.done)
    Timer { id: closeT; property bool done: false; interval: 600; running: !open; onRunningChanged: if (running) done = false; onTriggered: done = true }
    NiriBlur { win: pw; items: [shade]; radius: 0; on: pw.open && pw.et > 0.94 && !Look.saver }
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-power"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // the dimmed desktop: a click on it closes the menu (or cancels a countdown)
    Rectangle {
        id: shade
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, (Look.flat || Look.saver ? 0.78 : 0.55) * pw.et)
        MouseArea { anchors.fill: parent; onClicked: pw.counting ? pw.cancel() : pw.hide() }
    }

    Item {
        id: stage
        anchors.fill: parent
        focus: true
        opacity: Math.min(1, pw.et * 1.4)
        scale: 0.94 + 0.06 * pw.et
        Keys.onEscapePressed: pw.counting ? pw.cancel() : pw.hide()
        Keys.onLeftPressed: pw.move(-1)
        Keys.onRightPressed: pw.move(1)
        Keys.onUpPressed: pw.move(-1)
        Keys.onDownPressed: pw.move(1)
        Keys.onTabPressed: pw.move(1)
        Keys.onBacktabPressed: pw.move(-1)
        Keys.onPressed: function(e) {
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                if (pw.counting) { const it = pw.pending; pw.cancel(); pw.exec(it) }
                else pw.run(pw.items[pw.hover])
                e.accepted = true
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Look.spaceXl * 1.5

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Fonts.main; font.pixelSize: 15
                color: pw.dim
                text: pw.counting ? "" : (pw.armed !== "" ? Tr.t("Press again to confirm") : Tr.t("Arrows to choose, Enter to confirm, Esc to close"))
                height: 20
            }

            Row {
                id: tiles
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Look.spaceL
                Repeater {
                    model: pw.items
                    delegate: Rectangle {
                        id: tile
                        readonly property bool sel: pw.hover === index
                        readonly property bool hot: pw.armed === modelData.key || (pw.counting && pw.pending.key === modelData.key)
                        readonly property bool red: modelData.key === "poweroff"
                        width: Math.min(150, (pw.width - 120) / 5); height: width * 1.08
                        radius: Look.r(28)
                        color: hot ? (red || modelData.mode !== "now" ? Qt.rgba(1, 0.42, 0.42, 0.24) : Qt.rgba(1, 1, 1, 0.18))
                             : sel ? Qt.rgba(1, 1, 1, 0.14) : pw.tileBg
                        border.width: sel && pw.keyNav ? 2 : Look.lineW
                        border.color: sel && pw.keyNav ? Look.accentHi : Qt.rgba(1, 1, 1, Look.lineAlpha)
                        opacity: pw.counting && !hot ? 0.35 : 1
                        scale: tm.pressed ? 0.96 : (sel && !Look.reduceMotion ? 1.04 : 1)
                        Behavior on color { ColorAnimation { duration: Look.durFast } }
                        Behavior on scale { NumberAnimation { duration: Look.dur(160); easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: Look.durFast } }

                        MIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.24
                            size: 38; name: modelData.icon; glyph: String.fromCodePoint(modelData.glyph)
                            color: tile.red || (tile.hot && modelData.mode !== "now") ? pw.danger : pw.fg
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.66
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            font.family: Fonts.main; font.pixelSize: 15; font.weight: Font.DemiBold
                            text: modelData.label
                            color: tile.red ? pw.danger : pw.fg
                        }
                        MouseArea {
                            id: tm
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: pw.run(modelData)
                            onContainsMouseChanged: if (containsMouse && !pw.counting) { pw.keyNav = false; pw.hover = index }
                        }
                    }
                }
            }

            // the countdown: what happens, in how many seconds, and Cancel
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: tiles.width; height: 64
                Row {
                    anchors.centerIn: parent
                    spacing: Look.spaceL
                    visible: pw.counting
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Fonts.main; font.pixelSize: 17
                        color: pw.fg
                        text: pw.counting ? (pw.pending.key === "poweroff" ? Tr.t("Shutting down in") : Tr.t("Restarting in")) + " " + pw.left + " s" : ""
                    }
                    Rectangle {
                        width: cancelTxt.implicitWidth + 40; height: 44
                        radius: Look.r(22)
                        color: cm.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.12)
                        border.width: Look.lineW; border.color: Qt.rgba(1, 1, 1, Look.lineAlpha)
                        Text { id: cancelTxt; anchors.centerIn: parent; font.family: Fonts.main; font.pixelSize: 15; font.weight: Font.DemiBold; color: pw.fg; text: Tr.t("Cancel") }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pw.cancel() }
                    }
                    Rectangle {
                        width: nowTxt.implicitWidth + 40; height: 44
                        radius: Look.r(22)
                        color: nm.containsMouse ? Qt.rgba(1, 0.42, 0.42, 0.34) : Qt.rgba(1, 0.42, 0.42, 0.22)
                        Text { id: nowTxt; anchors.centerIn: parent; font.family: Fonts.main; font.pixelSize: 15; font.weight: Font.DemiBold; color: pw.danger; text: Tr.t("Now") }
                        MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { const it = pw.pending; pw.cancel(); if (it) pw.exec(it) } }
                    }
                }
            }
        }
    }
}
