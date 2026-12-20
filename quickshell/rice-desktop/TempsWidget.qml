import QtQuick

// Desktop widget "Temperatures": CPU and GPU temperature from the shared rice-stats (hwmon, sysfs or nvidia-smi).
// A sensor that tells nothing (0) shows the empty state instead of a made-up number.
Item {
    id: tw
    property var pal: null
    property real bg: 1
    property bool running: true
    StatsHold { on: tw.running && !Look.covered && !Look.fullscreen }
    readonly property int cpuT: Math.round(Stats.st.temp || 0)
    readonly property int gpuT: Math.round(Stats.st.gtemp || 0)
    readonly property bool none: cpuT <= 0 && gpuT <= 0
    readonly property color cFg: pal ? pal.fg : "#F6F5F4"
    readonly property color cFg3: pal ? pal.fg3 : "#8a8a8f"
    function hot(t) { return t >= 85 }

    Card { anchors.fill: parent; k: tw.bg; pal: tw.pal }

    Column {
        anchors.fill: parent; anchors.margins: Look.spaceL
        spacing: Look.spaceS
        T { text: Tr.t("Temperatures"); font.pixelSize: 12; color: tw.cFg3 }
        T { visible: tw.none; text: Tr.t("No temperature sensors found"); font.pixelSize: 14; color: tw.cFg3; wrapMode: Text.WordWrap; width: parent.width }
        Row {
            visible: !tw.none; spacing: Look.spaceXl
            Repeater {
                model: [{ n: "CPU", k: "cpu" }, { n: "GPU", k: "gpu" }]
                delegate: Column {
                    required property var modelData
                    readonly property int v: modelData.k === "cpu" ? tw.cpuT : tw.gpuT
                    T { text: modelData.n; font.pixelSize: 11; color: tw.cFg3 }
                    T { kind: "number"; text: parent.v > 0 ? parent.v + "\u00b0C" : Tr.t("n/a"); font.pixelSize: 26; font.bold: true
                        color: tw.hot(parent.v) && tw.pal ? tw.pal.warn : tw.cFg }
                }
            }
        }
    }
}
