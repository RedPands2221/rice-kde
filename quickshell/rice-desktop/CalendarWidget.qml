import QtQuick

// Desktop widget "Calendar": the month with today marked in your shape. Ticks only while shown; the marker turns
// only when decorations are allowed (Look.decorate).
Item {
    id: cal
    property real bg: 1   // card background opacity (widget editor)
    property var pal: null
    property bool running: true
    readonly property bool live: running && !Look.covered
    readonly property color cFg: pal ? pal.fg : "#F6F5F4"
    readonly property color cFg3: pal ? pal.fg3 : "#8a8a8f"
    property date now: new Date()
    property int off: 0
    readonly property var days: Tr.week(false)

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }
    function monthStart() { return new Date(now.getFullYear(), now.getMonth() + off, 1) }
    function title() { return monthStart().toLocaleDateString(Tr.loc, "MMMM yyyy") }
    function cells() {
        const m = monthStart()
        const lead = (m.getDay() + 6) % 7
        const out = []
        for (let i = 0; i < 42; i++) {
            const c = new Date(m.getFullYear(), m.getMonth(), 1 - lead + i)
            out.push({ d: c.getDate(), cur: c.getMonth() === m.getMonth(), today: sameDay(c, now) })
        }
        return out
    }

    Timer { interval: 30000; running: cal.live; repeat: true; triggeredOnStart: true; onTriggered: cal.now = new Date() }

    Card { anchors.fill: parent; k: cal.bg; pal: cal.pal }

    Row {
        id: head
        x: Look.spaceXl
        y: Look.spaceL + Look.spaceXs
        width: parent.width - 2 * Look.spaceXl
        spacing: Look.spaceXs
        T {
            kind: "title"
            text: cal.title()
            font.pixelSize: 17
            font.bold: true
            color: cal.cFg
            width: parent.width - 2 * 34 - 2 * Look.spaceXs
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
        Repeater {
            model: [{ g: "‹", d: -1 }, { g: "›", d: 1 }]
            delegate: Rectangle {
                width: 34
                height: 34
                radius: Look.r(17)
                color: navMouse.containsMouse ? (cal.pal ? cal.pal.chipHover : Qt.rgba(1, 1, 1, 0.14)) : (cal.pal ? cal.pal.chip : Qt.rgba(1, 1, 1, 0.07))
                border.width: Look.highContrast ? Look.lineW : 0
                border.color: Qt.rgba(cal.cFg.r, cal.cFg.g, cal.cFg.b, Look.lineAlpha)
                Behavior on color { ColorAnimation { duration: Look.durFast } }
                T { anchors.centerIn: parent; text: modelData.g; font.pixelSize: 18; color: cal.cFg }
                MouseArea {
                    id: navMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    property bool sfxOwn: true
                    onClicked: { Sfx.play(modelData.d > 0 ? "page-next" : "page-prev"); cal.off += modelData.d }
                }
            }
        }
    }

    Grid {
        id: grid
        x: Look.spaceXl
        y: head.y + 34 + Look.spaceL
        columns: 7
        columnSpacing: 0
        rowSpacing: Look.spaceXs
        readonly property real cellW: (cal.width - 2 * Look.spaceXl) / 7

        Repeater {
            model: cal.days
            delegate: Item {
                width: grid.cellW
                height: 24
                T { anchors.centerIn: parent; text: modelData; font.pixelSize: 12; color: cal.cFg3 }
            }
        }
        Repeater {
            model: cal.cells()
            delegate: Item {
                width: grid.cellW
                height: 34
                // today in your shape (the only accent: the active day)
                Blob {
                    anchors.centerIn: parent
                    width: 32; height: 32
                    visible: modelData.today
                    kind: Look.shape
                    color: cal.pal ? cal.pal.primary : "#F6F5F4"
                    SlowSpin { turn: 360; period: 30000; running: modelData.today && cal.live && Look.decorate }
                }
                T {
                    kind: "number"
                    anchors.centerIn: parent
                    text: modelData.d
                    font.pixelSize: 13
                    font.bold: modelData.today
                    // days of other months use fg3 (fg4 was below 3:1 on dark cards)
                    color: modelData.today ? (cal.pal ? cal.pal.inkOn : "#0d0d0d") : (modelData.cur ? cal.cFg : cal.cFg3)
                    opacity: modelData.cur || modelData.today ? 1 : 0.7
                }
            }
        }
    }
}
