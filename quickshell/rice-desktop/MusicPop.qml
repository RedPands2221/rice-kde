import Quickshell
import Quickshell.Io
import QtQuick

// The music card the bar's Music module opens (inside BarPop.qml): the cover, the song, its lyrics running with it
// (rice-lyrics, LRCLIB; fetched only while the card is open; one big line at a time), a wavy progress line you can
// drag, the buttons and the volume. With no player at all it shows only a short empty state, no dead buttons.
// Colors: the accent marks only what is on (playing); everything else uses the card's neutral roles.
Item {
    id: mp
    property var bp: null                       // the card it lives in (colors, open, t)
    property var sink: null                     // the speakers (the volume buttons)
    readonly property bool on: !!bp && bp.open && bp.kind === "music"
    readonly property color fg: bp ? bp.fg : "white"
    readonly property color dim: bp ? bp.dim : "#aaa"
    readonly property color acc: bp ? bp.acc : "#9ec9bd"
    readonly property color chip: bp ? bp.chip : "#2a2c30"
    readonly property color ink: bp && bp.pal ? bp.pal.inkPrimary : "#10201c"
    readonly property color hi: bp && bp.pal ? bp.pal.cardHi : "#3a3c40"
    readonly property color track: bp && bp.pal ? bp.pal.track : Qt.rgba(1, 1, 1, 0.12)
    readonly property bool hasSong: Player.has
    width: 380
    implicitHeight: hasSong ? 368 : 196

    Instantiator { model: mp.on ? 1 : 0; delegate: QtObject { Component.onCompleted: Player.hold(); Component.onDestruction: Player.release() } }

    // one after another: each part gets its own moment while the card opens (all at once without decoration)
    property real e: 0
    onOnChanged: {
        eA.stop()
        if (!on) return
        if (Look.reduceMotion || !Look.decorate) e = 1
        else { e = 0; eA.start() }
    }
    NumberAnimation { id: eA; target: mp; property: "e"; from: 0; to: 1; duration: Look.dur(760); easing.type: Easing.Linear }
    function st(i) { const p = Math.max(0, Math.min(1, (e - i * 0.09) / 0.55)); return 1 - Math.pow(1 - p, 3) }

    // ---------- nothing playing ----------
    Column {
        visible: !mp.hasSong
        anchors.horizontalCenter: parent.horizontalCenter
        y: Look.spaceXl
        width: mp.width - 2 * Look.spaceL
        spacing: Look.spaceM
        opacity: mp.st(0)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64; height: 64; radius: Look.r(32); color: mp.chip
            MIcon { anchors.centerIn: parent; size: 30; name: "music_note"; glyph: String.fromCodePoint(0xF0387); color: mp.dim }
        }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Tr.t("Nothing playing"); color: mp.fg
            font.family: Fonts.main; font.pixelSize: 17; font.weight: Font.DemiBold }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: Tr.t("Start music in any player and it shows up here"); color: mp.dim
            font.family: Fonts.main; font.pixelSize: 13; lineHeight: 1.2 }
    }

    // ---------- the lyrics (looked up only while a song is shown) ----------
    LyricsUser { active: mp.on && mp.hasSong }
    readonly property var lines: Lyrics.lines
    readonly property string plain: Lyrics.plain
    readonly property bool lyOff: Lyrics.lyOff
    readonly property bool loading: Lyrics.loading

    Item {
        id: song
        visible: mp.hasSong
        anchors.fill: parent

        // ---------- the cover and the song ----------
        Item {
            id: cov
            x: Look.spaceS; y: Look.spaceXs; width: 118; height: 118
            opacity: mp.st(0)
            scale: 0.7 + 0.3 * mp.st(0)
            // a halo of your shape behind it, in the accent and turning only while the song plays
            Blob {
                anchors.centerIn: parent; width: parent.width + 16; height: width
                kind: Look.shape
                color: Player.playing ? Qt.rgba(mp.acc.r, mp.acc.g, mp.acc.b, 0.22) : mp.track
                SlowSpin { turn: 360; period: 22000; running: mp.on && Player.playing && Look.decorate }
            }
            ShapeImage { anchors.fill: parent; anchors.margins: 6; kind: "square"; source: Player.art; empty: mp.chip; fallbackColor: mp.dim }
        }
        Column {
            x: cov.x + cov.width + Look.spaceL; y: Look.spaceS
            width: mp.width - x - Look.spaceXs
            spacing: Look.spaceXs
            opacity: mp.st(1)
            transform: Translate { x: Look.reduceMotion ? 0 : (1 - mp.st(1)) * 26 }
            // the player's name; the small bars dance (accent) only while it plays
            Rectangle {
                height: 24; radius: Look.r(12); width: idRow.implicitWidth + 2 * Look.spaceM
                color: mp.chip
                Row { id: idRow; anchors.centerIn: parent; spacing: Look.spaceXs + 2
                    Item { visible: Player.playing; width: 12; height: 12; anchors.verticalCenter: parent.verticalCenter
                        Row { anchors.centerIn: parent; spacing: 1.5
                            Repeater { model: 3
                                Rectangle { width: 2.5; radius: Look.r(1.25); anchors.bottom: parent.bottom; color: mp.acc
                                    height: 3 + 9 * (Look.decorate ? mpPulse.lv(index) : 0.4)
                                    Pulse { id: mpPulse; running: mp.on && Player.playing } } } } }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: Player.p ? (Player.p.identity || Tr.t("Music")) : ""
                        color: mp.dim; font.family: Fonts.main; font.pixelSize: 12; font.weight: Font.DemiBold } }
            }
            Text { width: parent.width; text: Player.title; color: mp.fg; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                font.family: Fonts.main; font.pixelSize: 19; font.weight: Font.Bold; lineHeight: 0.95 }
            Text { width: parent.width; text: Player.artist + (Player.album !== "" ? "  ·  " + Player.album : ""); color: mp.dim; elide: Text.ElideRight
                font.family: Fonts.main; font.pixelSize: 13 }
        }

        // ---------- the lyrics ----------
        Rectangle {
            id: words
            x: 0; y: cov.y + cov.height + Look.spaceM; width: mp.width; height: 112
            radius: Look.radiusXl; color: mp.chip; clip: true
            opacity: mp.st(2)
            transform: Translate { y: Look.reduceMotion ? 0 : (1 - mp.st(2)) * 22 }
            // only the line being sung, big; its words fill as they are sung
            LyricLine {
                anchors.fill: parent; anchors.leftMargin: Look.spaceL; anchors.rightMargin: Look.spaceL; anchors.topMargin: Look.spaceS; anchors.bottomMargin: Look.spaceS
                visible: mp.lines.length > 0
                size: 24; minSize: 15; maxRows: 2
                sung: mp.acc; dim: Qt.rgba(mp.fg.r, mp.fg.g, mp.fg.b, 0.4)
                live: mp.on && Look.decorate
            }
            Flickable {
                anchors.fill: parent; anchors.margins: Look.spaceM
                visible: mp.lines.length === 0 && mp.plain !== ""
                contentHeight: ptx.implicitHeight
                contentY: Math.max(0, (ptx.implicitHeight - height) * Player.frac)
                interactive: false
                Text { id: ptx; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: mp.plain
                    color: mp.dim; font.family: Fonts.main; font.pixelSize: 13; lineHeight: 1.3 }
            }
            Row {
                anchors.centerIn: parent
                visible: mp.lines.length === 0 && mp.plain === ""
                spacing: Look.spaceS
                Blob { id: lyrBlob; visible: mp.loading; width: 16; height: 16; kind: Look.shape; color: mp.dim; anchors.verticalCenter: parent.verticalCenter
                    RotationAnimator on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: mp.loading && mp.on && Look.decorate } }
                Text { anchors.verticalCenter: parent.verticalCenter; color: mp.dim; font.family: Fonts.main; font.pixelSize: 13
                    text: mp.loading ? Tr.t("Looking for the lyrics...") : (mp.lyOff ? Tr.t("Lyrics are off: Settings > Language & region") : Tr.t("No lyrics for this song")) }
            }
            // soft edges for the plain words that scroll
            Rectangle { visible: mp.lines.length === 0 && mp.plain !== ""; anchors.top: parent.top; width: parent.width; height: 30; radius: words.radius; gradient: Gradient {
                GradientStop { position: 0; color: mp.chip } GradientStop { position: 1; color: Qt.rgba(mp.chip.r, mp.chip.g, mp.chip.b, 0) } } }
            Rectangle { visible: mp.lines.length === 0 && mp.plain !== ""; anchors.bottom: parent.bottom; width: parent.width; height: 30; radius: words.radius; gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(mp.chip.r, mp.chip.g, mp.chip.b, 0) } GradientStop { position: 1; color: mp.chip } } }
        }

        // ---------- where the song is ----------
        Item {
            id: prog
            x: 0; y: words.y + words.height + Look.spaceM; width: mp.width; height: 20
            opacity: mp.st(3)
            transform: Translate { y: Look.reduceMotion ? 0 : (1 - mp.st(3)) * 18 }
            Text { id: tA; anchors.left: parent.left; anchors.leftMargin: Look.spaceXs; anchors.verticalCenter: parent.verticalCenter; text: Player.clock(Player.pos)
                color: mp.dim; font.family: Fonts.numbers; font.pixelSize: 12 }
            WavyLine {
                anchors.left: tA.right; anchors.leftMargin: Look.spaceS; anchors.right: tB.left; anchors.rightMargin: Look.spaceS
                anchors.verticalCenter: parent.verticalCenter; height: 18
                value: Player.frac; moving: Player.playing && mp.on && Look.decorate
                seekable: Player.p ? Player.p.canSeek && Player.length > 0 : false
                color: Player.playing ? mp.acc : mp.fg; track: mp.track
                onMoved: function(v) { Player.seekTo(v) }
            }
            Text { id: tB; anchors.right: parent.right; anchors.rightMargin: Look.spaceXs; anchors.verticalCenter: parent.verticalCenter; text: Player.clock(Player.length)
                color: mp.dim; font.family: Fonts.numbers; font.pixelSize: 12 }
        }

        // ---------- the buttons ----------
        Row {
            id: btns
            anchors.horizontalCenter: parent.horizontalCenter
            y: prog.y + prog.height + Look.spaceM
            spacing: Look.spaceS
            opacity: mp.st(4)
            transform: Translate { y: Look.reduceMotion ? 0 : (1 - mp.st(4)) * 18 }
            readonly property real vol: Vol.of(mp.sink)
            readonly property bool hasSink: !!mp.sink && !!mp.sink.audio
            function setVol(d) { Vol.nudge(mp.sink, d) }
            Btn { w: 48; icon: "volume_down"; g: 0xF075E; tip: Tr.t("Volume down"); usable: btns.hasSink; onHit: btns.setVol(-0.05) }
            Btn { w: 56; icon: "skip_previous"; g: 0xF04AE; tip: Tr.t("Previous track"); usable: !!Player.p && Player.p.canGoPrevious; onHit: Player.prev() }
            Btn { w: 84; icon: Player.playing ? "pause" : "play_arrow"; g: Player.playing ? 0xF03E4 : 0xF040A; tip: Player.playing ? Tr.t("Pause") : Tr.t("Play")
                big: true; lit: Player.playing; usable: !!Player.p && Player.p.canTogglePlaying; onHit: Player.toggle() }
            Btn { w: 56; icon: "skip_next"; g: 0xF04AD; tip: Tr.t("Next track"); usable: !!Player.p && Player.p.canGoNext; onHit: Player.next() }
            Btn { w: 48; icon: "volume_up"; g: 0xF057E; tip: Tr.t("Volume up"); usable: btns.hasSink; onHit: btns.setVol(0.05) }
        }
        // the volume, as a thin line under the buttons
        Rectangle {
            visible: btns.hasSink
            anchors.horizontalCenter: parent.horizontalCenter
            y: btns.y + 48 + Look.spaceS; width: 150; height: 4; radius: Look.r(2)
            color: mp.track
            opacity: mp.st(5)
            Rectangle { width: Math.max(4, parent.width * Math.min(1, btns.vol)); height: 4; radius: parent.radius; color: mp.dim
                Behavior on width { NumberAnimation { duration: Look.durFast; easing.type: Easing.OutCubic } } }
        }
    }

    // a round button: neutral card color, the accent only while lit (the play button while it plays)
    component Btn: Item {
        id: b
        property real w: 50
        property string icon: ""
        property int g: 0
        property string tip: ""
        property bool big: false
        property bool lit: false
        property bool usable: true
        signal hit()
        width: w; height: 48
        opacity: usable ? 1 : 0.4
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Rectangle {
            anchors.fill: parent
            radius: Look.r(bm.pressed ? 14 : height / 2)
            color: b.lit ? mp.acc : (bm.containsMouse && b.usable ? Qt.lighter(mp.hi, 1.15) : mp.hi)
            Behavior on color { ColorAnimation { duration: Look.durFast } }
            scale: bm.pressed && !Look.reduceMotion ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: Look.durFast } }
        }
        MIcon { anchors.centerIn: parent; size: b.big ? 26 : 22; name: b.icon; glyph: String.fromCodePoint(b.g); color: b.lit ? mp.ink : mp.fg }
        MouseArea { id: bm; anchors.fill: parent; enabled: b.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { Sfx.play("click"); b.hit() } }
        Rectangle {
            visible: bm.containsMouse && b.tip !== ""
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.top; anchors.bottomMargin: Look.spaceS
            width: tipT.implicitWidth + 2 * Look.spaceM; height: 26; radius: Look.radiusS; color: mp.fg
            Text { id: tipT; anchors.centerIn: parent; text: b.tip; color: mp.chip; font.family: Fonts.main; font.pixelSize: 12 }
        }
    }
}
