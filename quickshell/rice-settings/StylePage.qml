import Quickshell
import Quickshell.Io
import QtQuick

// Settings > Appearance > Style: the shape language of the whole shell (~/.config/rice/style.json, read live by
// rice-desktop Look.qml). Presets change corners, lines, shadows and density, not only colors.
// Undo keeps the values before each change (style and motion). Quick sets write style.json and motion.json together.
Item {
    id: page
    property var ctl

    // what the file says now
    property var st: ({ preset: "material", radiusScale: 1.0, density: "comfy", highContrast: false, saver: false })
    property bool loaded: false
    property bool failed: false
    // the values before each change: [{ style: {...}, motion: {...} }], newest last
    property var undoStack: []

    function norm(j) {
        const p = ["material", "glass", "minimal", "concrete"].indexOf(j.preset) >= 0 ? j.preset : "material"
        let r = Number(j.radiusScale); if (isNaN(r)) r = 1
        return { preset: p, radiusScale: Math.max(0, Math.min(2, r)), density: j.density === "compact" ? "compact" : "comfy",
                 highContrast: j.highContrast === true, saver: j.saver === true }
    }
    function motionNow() { return { reduce: Prefs.reducedMotion, speed: Prefs.shellSpeed, style: Prefs.shellStyle } }
    function remember() {
        const s = undoStack.concat([{ style: Object.assign({}, st), motion: motionNow() }])
        undoStack = s.slice(-20)
    }
    function writeStyle(o) {
        Quickshell.execDetached(["python3", "-c",
            "import os,sys\np=os.path.expanduser('~/.config/rice/style.json')\n" +
            "os.makedirs(os.path.dirname(p),exist_ok=True)\n" +
            "open(p+'.tmp','w').write(sys.argv[1])\nos.replace(p+'.tmp',p)",
            JSON.stringify(o)])
    }
    function writeMotion(m) {
        Prefs.reducedMotion = m.reduce === true
        Prefs.shellSpeed = m.speed
        Prefs.setShellStyle(m.style)
    }
    // one change: keep the old values, show the new one at once, write the file
    function set(key, value) {
        if (st[key] === value) return
        remember()
        const o = Object.assign({}, st); o[key] = value
        st = o
        writeStyle(o)
        if (ctl) ctl.status = I18n.t("Style saved")
    }
    function undo() {
        if (!undoStack.length) return
        const last = undoStack[undoStack.length - 1]
        undoStack = undoStack.slice(0, -1)
        st = last.style
        writeStyle(last.style)
        writeMotion(last.motion)
        if (ctl) ctl.status = I18n.t("Last change undone")
    }
    function applySet(k) {
        const s = sets.find(x => x.k === k); if (!s) return
        remember()
        st = Object.assign({}, s.style)
        writeStyle(st)
        writeMotion(s.motion)
        if (ctl) ctl.status = I18n.t("Set applied: ") + I18n.t(s.n)
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/rice/style.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let j = {}
            try { j = JSON.parse(text()) } catch (e) { page.failed = true; j = {} }
            page.st = page.norm(j); page.loaded = true
        }
        // no file yet: the defaults are in use
        onLoadFailed: { page.st = page.norm({}); page.loaded = true }
    }

    readonly property var presets: [
        { k: "material", n: "Material", d: "Big round cards, soft shadows", rk: 1, lw: 1, la: 0.07, sh: 1 },
        { k: "glass", n: "Glass", d: "Rounder, glass on the island and launcher", rk: 1.15, lw: 1, la: 0.07, sh: 1 },
        { k: "minimal", n: "Minimal", d: "Small corners, thin lines, no shadows", rk: 0.5, lw: 1, la: 0.14, sh: 0 },
        { k: "concrete", n: "Concrete", d: "Square corners, strong lines, flat", rk: 0, lw: 2, la: 0.28, sh: 0.5 }
    ]
    readonly property var sets: [
        { k: "gaming", n: "Gaming", sym: "sports_esports", d: "Flat and quiet: saver on, motion reduced",
          style: { preset: "minimal", radiusScale: 1, density: "compact", highContrast: false, saver: true },
          motion: { reduce: true, speed: 1.5, style: "calm" } },
        { k: "work", n: "Work", sym: "work", d: "Clear lines, compact, calm motion",
          style: { preset: "concrete", radiusScale: 1, density: "compact", highContrast: false, saver: false },
          motion: { reduce: false, speed: 1.2, style: "calm" } },
        { k: "saver", n: "Saver", sym: "battery_saver", d: "Least work for the computer: no shadows, glass or loops",
          style: { preset: "minimal", radiusScale: 0.8, density: "comfy", highContrast: false, saver: true },
          motion: { reduce: true, speed: 1, style: "material" } },
        { k: "default", n: "Default", sym: "restart_alt", d: "Material, normal motion",
          style: { preset: "material", radiusScale: 1, density: "comfy", highContrast: false, saver: false },
          motion: { reduce: false, speed: 1, style: "material" } }
    ]
    function cur() { for (const p of presets) if (p.k === st.preset) return p; return presets[0] }

    PageScroll {
        anchors.fill: parent

        // ---------- live preview: a panel drawn with the chosen preset ----------
        Rectangle {
            id: stage
            width: parent.width; height: 190
            radius: M3.sq ? 0 : M3.rL
            gradient: Gradient {
                GradientStop { position: 0; color: M3.stageTop }
                GradientStop { position: 1; color: M3.stageBottom }
            }
            readonly property var p: page.cur()
            readonly property real k: p.rk * page.st.radiusScale
            readonly property real gap: page.st.density === "compact" ? 6 : 10
            readonly property real lw: page.st.highContrast ? 2 : p.lw
            readonly property real la: page.st.highContrast ? 0.5 : p.la

            T { visible: !page.loaded; anchors.centerIn: parent; text: I18n.t("Loading…"); color: M3.inkDim }
            Row {
                visible: page.loaded
                anchors.centerIn: parent
                spacing: 24
                // a panel
                Rectangle {
                    width: 230; height: 140
                    radius: 24 * stage.k
                    color: M3.surfaceC
                    border.width: stage.lw; border.color: M3.alpha(M3.ink, stage.la)
                    Behavior on radius { NumberAnimation { duration: M3.reduce ? 0 : 220 } }
                    Column {
                        anchors.fill: parent; anchors.margins: 14
                        spacing: stage.gap
                        Row {
                            spacing: stage.gap
                            Repeater {
                                model: 3
                                Rectangle {
                                    width: 58; height: 34; radius: 12 * stage.k
                                    color: index === 0 ? M3.primary : M3.surfaceHighest
                                    border.width: index === 0 ? 0 : stage.lw; border.color: M3.alpha(M3.ink, stage.la)
                                    Icon { anchors.centerIn: parent; name: ["wifi", "bluetooth", "dark_mode"][index]; size: 16
                                        color: index === 0 ? M3.inkPrimary : M3.inkDim }
                                }
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 8; radius: 4 * stage.k; color: M3.surfaceHighest
                            Rectangle { width: parent.width * 0.62; height: parent.height; radius: parent.radius; color: M3.primary }
                        }
                        Rectangle {
                            width: parent.width; height: 8; radius: 4 * stage.k; color: M3.surfaceHighest
                            Rectangle { width: parent.width * 0.35; height: parent.height; radius: parent.radius; color: M3.primary }
                        }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    T { text: I18n.t(stage.p.n); font.pixelSize: 24; font.weight: Font.Bold }
                    T { width: 260; wrapMode: Text.WordWrap; color: M3.inkDim; font.pixelSize: 13; text: I18n.t(stage.p.d) }
                    T { visible: page.st.saver; color: M3.primary; font.pixelSize: 12; text: I18n.t("Saver is on") }
                    T { visible: page.failed; color: M3.error; font.pixelSize: 12; text: I18n.t("style.json could not be read, defaults are shown") }
                }
            }
        }

        // ---------- undo ----------
        Item {
            width: parent.width; height: 56
            Btn {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                variant: "outlined"; sym: "undo"
                text: I18n.t("Undo last change")
                opacity: page.undoStack.length ? 1 : 0.4
                onClicked: page.undo()
            }
            T { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; color: M3.inkDim; font.pixelSize: 13
                text: page.undoStack.length ? I18n.t("Changes you can undo: %1", page.undoStack.length) : I18n.t("Nothing to undo yet") }
        }

        // ---------- presets ----------
        SectionTitle { text: I18n.t("Style preset"); sub: I18n.t("Changes the corners, lines, shadows and density of the bar, panels, dock and notifications.") }
        Flow {
            id: pflow
            width: parent.width
            spacing: 10
            Repeater {
                model: page.presets
                delegate: Rectangle {
                    readonly property bool on: page.st.preset === modelData.k
                    width: (pflow.width - 30) / 4; height: 118
                    radius: M3.sq ? 0 : M3.rM
                    color: on ? M3.primaryContainer : (pm.containsMouse ? M3.surfaceHighest : M3.surfaceHigh)
                    border.width: pm.activeFocus ? 2 : 0; border.color: M3.primary
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Rectangle {
                        x: 14; y: 14; width: 54; height: 36
                        radius: 14 * modelData.rk
                        color: "transparent"
                        border.width: modelData.lw * 1.5; border.color: parent.on ? M3.inkPrimaryC : M3.alpha(M3.ink, Math.max(0.3, modelData.la * 2.5))
                    }
                    T { x: 14; y: 60; text: I18n.t(modelData.n); font.pixelSize: 15; font.weight: Font.DemiBold
                        color: parent.on ? M3.inkPrimaryC : M3.ink }
                    T { x: 14; y: 82; width: parent.width - 28; elide: Text.ElideRight; font.pixelSize: 11
                        color: parent.on ? M3.inkPrimaryC : M3.inkDim; text: I18n.t(modelData.d) }
                    MouseArea {
                        id: pm
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        activeFocusOnTab: true
                        onClicked: page.set("preset", modelData.k)
                        Keys.onReturnPressed: page.set("preset", modelData.k)
                        Keys.onSpacePressed: page.set("preset", modelData.k)
                    }
                }
            }
        }

        // ---------- details ----------
        SectionTitle { text: I18n.t("Details"); sub: I18n.t("Applied at once to the desktop, no restart.") }
        SliderRow {
            label: I18n.t("Corner scale")
            desc: I18n.t("0 is square, 1 is the preset, 2 is twice as round")
            from: 0; to: 2; step: 0.05; decimals: 2; unit: "x"
            value: page.st.radiusScale
            dflt: 1
            onCommitted: function(v) { page.set("radiusScale", Math.round(v * 20) / 20) }
        }
        SegRow {
            label: I18n.t("Density")
            desc: I18n.t("Space between things in panels")
            options: [{ label: I18n.t("Comfortable"), value: "comfy" }, { label: I18n.t("Compact"), value: "compact" }]
            current: page.st.density
            dflt: "comfy"
            onChosen: function(v) { page.set("density", v) }
        }
        ToggleRow {
            label: I18n.t("High contrast")
            desc: I18n.t("Thicker, brighter lines around panels and buttons")
            checked: page.st.highContrast
            dflt: false
            onToggled: function(v) { page.set("highContrast", v) }
        }
        ToggleRow {
            label: I18n.t("Saver mode")
            desc: I18n.t("No shadows or glass; the visualizer, logo and decorations stop")
            checked: page.st.saver
            dflt: false
            onToggled: function(v) { page.set("saver", v) }
        }

        // ---------- quick sets (style + motion) ----------
        SectionTitle { text: I18n.t("Quick sets"); sub: I18n.t("Style and motion together, in one click. Undo brings back what you had.") }
        Flow {
            id: sflow
            width: parent.width
            spacing: 10
            Repeater {
                model: page.sets
                delegate: Rectangle {
                    width: (sflow.width - 10) / 2; height: 72
                    radius: M3.sq ? 0 : M3.rM
                    color: sm.containsMouse ? M3.surfaceHighest : M3.surfaceHigh
                    border.width: sm.activeFocus ? 2 : 0; border.color: M3.primary
                    Rectangle {
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        width: 44; height: 44; radius: M3.sq ? 0 : 22
                        color: M3.secondaryContainer
                        Icon { anchors.centerIn: parent; name: modelData.sym; size: 22; color: M3.inkSecondaryC }
                    }
                    Column {
                        x: 72; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 86
                        spacing: 2
                        T { text: I18n.t(modelData.n); font.pixelSize: 15; font.weight: Font.DemiBold }
                        T { width: parent.width; elide: Text.ElideRight; color: M3.inkDim; font.pixelSize: 12; text: I18n.t(modelData.d) }
                    }
                    MouseArea {
                        id: sm
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        activeFocusOnTab: true
                        onClicked: page.applySet(modelData.k)
                        Keys.onReturnPressed: page.applySet(modelData.k)
                    }
                }
            }
        }
        Item { width: 1; height: 24 }
    }
}
