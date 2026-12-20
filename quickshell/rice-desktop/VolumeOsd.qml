import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick

// How loud it is: a small card near the bottom of the screen for a moment whenever the volume or mute changes
// (volume keys, headphone buttons, the bar, the sound menu). The microphone shows when you mute or unmute it.
// Colors from NPal roles, sizes from Look tokens; no accent here (a level is not an on or chosen state).
PanelWindow {
    screen: Mon.screen
    id: osd
    NPal { id: pal; theme: "shell"; alpha: 0.94 }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [osd.sink, osd.source] }
    readonly property real vol: Vol.of(sink)
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false

    property bool ready: false          // nothing shows while the shell starts
    Timer { running: true; interval: 2500; onTriggered: osd.ready = true }
    property bool mic: false            // showing the microphone instead of the speakers
    property bool shown: false
    property real t: 0
    Behavior on t { NumberAnimation { duration: osd.shown ? Look.durFast : Look.dur(110); easing.type: Easing.BezierSpline; easing.bezierCurve: osd.shown ? Look.panelEnter : Look.panelExit } }
    onShownChanged: t = shown ? 1 : 0
    property bool islandTakes: false    // the Dynamic bar's island shows it instead
    function pop(isMic) { if (!ready || islandTakes) return; mic = isMic; shown = true; hideTimer.restart() }
    Timer { id: hideTimer; interval: 1400; onTriggered: osd.shown = false }
    onVolChanged: pop(false)
    onMutedChanged: pop(false)
    onMicMutedChanged: pop(true)
    onSinkChanged: { ready = false; settle.restart() }
    Timer { id: settle; interval: 600; onTriggered: osd.ready = true }

    readonly property string iconName: mic ? (micMuted ? "mic_off" : "mic") : (muted ? "volume_off" : (vol < 0.34 ? "volume_mute" : (vol < 0.67 ? "volume_down" : "volume_up")))
    readonly property int iconCode: mic ? (micMuted ? 0xF036D : 0xF036C) : (muted ? 0xF0581 : (vol < 0.34 ? 0xF057F : (vol < 0.67 ? 0xF0580 : 0xF057E)))
    readonly property bool off: mic ? micMuted : muted

    visible: shown || t > 0.01
    // niri: blur behind it (Hyprland blurs this layer with its own rule)
    NiriBlur { win: osd; items: [osdBg]; radius: osdBg.radius; on: osd.t > 0.98 && !Look.saver }
    color: "transparent"
    anchors { bottom: true }
    margins { bottom: 110 }
    implicitWidth: 300
    implicitHeight: 64 + 2 * Look.spaceXs
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { }

    Rectangle {
        id: osdBg
        Frame { }      // V4.98 Minimal mode
        anchors.fill: parent
        anchors.margins: Look.spaceXs
        radius: Look.r(height / 2)
        color: pal.surface
        border.width: Look.lineW
        border.color: Qt.rgba(pal.fg.r, pal.fg.g, pal.fg.b, Look.lineAlpha)
        opacity: osd.t
        scale: Look.reduceMotion ? 1 : 0.92 + 0.08 * osd.t
        transform: Translate { y: Look.reduceMotion ? 0 : (1 - osd.t) * Look.spaceM }

        // the icon in a round chip; a muted one gets the plain card color and a dim icon
        Rectangle {
            id: chip
            x: Look.spaceM; anchors.verticalCenter: parent.verticalCenter
            width: 40; height: 40; radius: Look.r(20)
            color: osd.off ? "transparent" : pal.cardHi
            border.width: osd.off ? Look.lineW : 0
            border.color: pal.track
            MIcon { anchors.centerIn: parent; size: 22; color: osd.off ? pal.dim : pal.fg; name: osd.iconName; glyph: String.fromCodePoint(osd.iconCode) }
        }
        Column {
            anchors.left: chip.right; anchors.leftMargin: Look.spaceM
            anchors.right: parent.right; anchors.rightMargin: Look.spaceL
            anchors.verticalCenter: parent.verticalCenter
            spacing: Look.spaceXs + 2
            Item {
                width: parent.width; height: label.implicitHeight
                Text {
                    id: label
                    text: osd.mic ? Tr.t("Microphone") : Tr.t("Sound")
                    color: pal.dim; font.family: Fonts.main; font.pixelSize: 12; font.weight: Font.Medium
                }
                Text {
                    anchors.right: parent.right
                    text: osd.mic ? (osd.micMuted ? Tr.t("Off") : Tr.t("On")) : (osd.muted ? Tr.t("Muted") : Math.round(osd.vol * 100) + "%")
                    color: osd.off ? pal.dim : pal.fg; font.family: Fonts.numbers; font.pixelSize: 13; font.weight: Font.DemiBold
                }
            }
            // speakers: the level; microphone: a full or empty line for on / off
            Rectangle {
                width: parent.width; height: 6; radius: Look.r(3); color: pal.track
                Rectangle {
                    height: parent.height; radius: parent.radius
                    width: osd.mic ? (osd.micMuted ? 0 : parent.width) : Math.max(osd.muted ? 0 : height, parent.width * Math.min(1, osd.vol))
                    color: osd.off ? pal.dim : pal.fg
                    Behavior on width { NumberAnimation { duration: Look.dur(110); easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
