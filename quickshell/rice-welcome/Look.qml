pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// How see-through the desktop widgets are, and what colors they take. shell.qml fills this in from desktop.json and rice-effects.
Singleton {
    id: look
    // blurred wallpaper behind the cards (Settings > Widgets > Blur)
    property bool blur: true
    // how strong the widget cards are, for all widgets (Settings > Widgets > Transparency): 1 solid .. 0.2 see-through
    property real widgetAlpha: 1
    // no blur and no transparency at all (Settings > Services: Lite, or gaming mode)
    property bool flat: false
    // Light mode (Settings > Home): the visualizer stops and widgets pause while a window covers them
    property bool lite: false
    // the Christmas look (desktop.json "xmas", set by the Christmas theme): lights on the bar and cards, festive icons
    property bool xmas: false
    // windows cover the desktop (rice-busy): the widgets' decorative motion pauses (nobody sees it, and the
    // compositor does not have to redraw the desktop under the windows)
    property bool covered: false
    // V4.98 Minimal mode (Settings > Look & Feel; rice-minimal): square corners everywhere and plain frames.
    // sq: every corner square. frame: "double" (a color frame with a dark line outside), "single", "thin" (one quiet line)
    property bool sq: false
    property string frame: "double"
    // the frames of panels, menus, the bar, the dock and widgets (Frame.qml): the dark outer line and the color one
    readonly property real frameOut: sq && frame === "double" ? 1 : 0
    readonly property real frameIn: sq ? (frame === "thin" ? 1 : 2) : 0
    readonly property color frameColor: frame === "thin" ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(accentHi.r, accentHi.g, accentHi.b, 0.85)
    // widget style (Settings > Widgets > Theme): shadow (DarkShadow's Shell), google, outline
    property string theme: "google"
    // text and cards turn light or dark with the wallpaper behind each widget (Settings > Widgets)
    property bool adapt: true
    // shell shadows (Settings > Desktop > Windows; rice-shadows): shell.qml fills these in from shadows.json
    property bool shadowsAll: true
    property bool shadowBar: true
    property bool shadowPanels: true
    property bool shadowWidgets: true
    property bool shadowNotif: true
    property real shadowSize: 18
    property real shadowStrength: 0.45
    readonly property bool shadows: shadowsAll && !flat && !sq && !saver && stylePreset !== "minimal"      // V4.98: none in Minimal mode; none in saver mode or the minimal preset
    // your shape (Settings > Appearance > Shapes; settings-app.json): icons, loaders and highlights take it
    property string shape: "verysunny"
    // progress lines and rings: wavy or flat, and how thick (Settings > Appearance > Components; settings-app.json)
    property bool wavy: true
    property real waveThick: 4
    // Material 3 motion curves for the panels: in on emphasized-decelerate, out on emphasized-accelerate
    readonly property var decel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var accel: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property var emph: [0.2, 0, 0, 1, 1, 1]
    // Motion for the whole shell (~/.config/rice/motion.json: {"reduce": bool, "speed": 0.5..1.5,
    // "style": "material" | "spring" | "calm"}). reduce: no movement, only state changes
    property bool reduceMotion: false
    property real motionSpeed: 1
    property string motionStyle: "material"
    // a duration in ms scaled by the speed; 0 when motion is reduced
    function dur(ms) { return reduceMotion ? 0 : Math.round(ms / motionSpeed) }
    readonly property int durFast: dur(140)
    readonly property int durMed: dur(240)
    readonly property int durSlow: dur(380)
    readonly property int durEmph: dur(500)
    // one hover scale for small accents (icons, chips); 1 when motion is reduced
    readonly property real hoverScale: reduceMotion ? 1 : 1.12
    // panel curves (bezierCurve for Easing.BezierSpline), by motion style
    readonly property var panelEnter: motionStyle === "spring" ? [0.34, 1.36, 0.64, 1, 1, 1]
        : motionStyle === "calm" ? [0.25, 0.1, 0.25, 1, 1, 1] : decel
    readonly property var panelExit: motionStyle === "calm" ? [0.42, 0, 1, 1, 1, 1] : accel
    // Style presets for the whole shell (~/.config/rice/style.json: {"preset": "material" | "glass" | "minimal" |
    // "concrete", "radiusScale": 0..2, "density": "compact" | "comfy", "highContrast": bool, "saver": bool}).
    // A preset changes shapes, lines, shadows and spacing, not only colors.
    property string stylePreset: "material"
    property real radiusScale: 1
    property string density: "comfy"
    property bool highContrast: false
    // saver: no blur, no shadows, no decorative motion (the visualizer and the turning logos stop)
    property bool saver: false
    // a window is fullscreen on the shell's screen (a game, a video): decorative motion sleeps
    property bool fullscreen: false
    // decorative loops may run: not covered, not fullscreen, not in saver or reduced motion
    readonly property bool decorate: !covered && !fullscreen && !saver && !reduceMotion && !lite
    // corner size per preset (minimal: small, concrete: none, glass and material: round)
    readonly property real presetRound: stylePreset === "concrete" ? 0 : stylePreset === "minimal" ? 0.5 : stylePreset === "glass" ? 1.15 : 1
    readonly property real rk: sq ? 0 : presetRound * radiusScale
    readonly property real radiusXs: Math.round(4 * rk)
    readonly property real radiusS: Math.round(8 * rk)
    readonly property real radiusM: Math.round(12 * rk)
    readonly property real radiusL: Math.round(18 * rk)
    readonly property real radiusXl: Math.round(24 * rk)
    // the big surfaces (control center, launcher, power menu, notification cards): 32 at scale 1
    readonly property real radiusPanel: Math.round(32 * rk)
    // any other corner size in the style: r(20) is 20 in material, 10 in minimal, 0 in concrete or Minimal mode
    function r(px) { return Math.round(px * rk) }
    // spacing tokens: compact is about 3/4 of comfy
    readonly property real dk: density === "compact" ? 0.75 : 1
    readonly property real spaceXs: Math.round(4 * dk)
    readonly property real spaceS: Math.round(8 * dk)
    readonly property real spaceM: Math.round(12 * dk)
    readonly property real spaceL: Math.round(16 * dk)
    readonly property real spaceXl: Math.round(24 * dk)
    // the outline of cards and panels: concrete draws a firm line, minimal a thin one, the others a hairline
    readonly property real lineW: highContrast ? 2 : stylePreset === "concrete" ? 2 : 1
    readonly property real lineAlpha: highContrast ? 0.5 : stylePreset === "concrete" ? 0.28 : stylePreset === "minimal" ? 0.14 : 0.07
    // glass only on the accent elements (the island and the launcher), never everywhere
    readonly property bool glassAccent: stylePreset === "glass" && !saver && !flat
    // shadows per preset (concrete: hard and short, minimal: none); 0 in saver mode
    readonly property real shadowK: saver ? 0 : stylePreset === "minimal" ? 0 : stylePreset === "concrete" ? 0.5 : 1
    function applyStyle(text) {
        let j = {}
        try { j = text.trim() !== "" ? JSON.parse(text) : {} } catch (e) { j = {} }
        const p = j.preset
        look.stylePreset = p === "glass" || p === "minimal" || p === "concrete" ? p : "material"
        const r = Number(j.radiusScale)
        look.radiusScale = isNaN(r) || j.radiusScale === undefined ? 1 : Math.max(0, Math.min(2, r))
        look.density = j.density === "compact" ? "compact" : "comfy"
        look.highContrast = j.highContrast === true
        look.saver = j.saver === true
    }
    FileView {
        id: styleF
        path: Quickshell.env("HOME") + "/.config/rice/style.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: look.applyStyle(text())
        onLoadFailed: look.applyStyle("")
    }
    function applyMotion(text) {
        let j = {}
        try { j = text.trim() !== "" ? JSON.parse(text) : {} } catch (e) { j = {} }
        look.reduceMotion = j.reduce === true
        const s = Number(j.speed)
        look.motionSpeed = isNaN(s) || s <= 0 ? 1 : Math.max(0.5, Math.min(1.5, s))
        look.motionStyle = j.style === "spring" || j.style === "calm" ? j.style : "material"
    }
    FileView {
        id: motionF
        path: Quickshell.env("HOME") + "/.config/rice/motion.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: look.applyMotion(text())
        onLoadFailed: look.applyMotion("")
    }
    Timer { interval: 5000; running: true; repeat: true; onTriggered: motionF.reload() }
    // the accent color of your theme (Waybar colors), used by the Google style and the visualizer
    property color accent: "#9ec9bd"
    // V4.92: a new wallpaper's colors flow in over 0.7 s (not on the first read at start); instant with reduced motion
    property bool accentReady: false
    Behavior on accent { enabled: look.accentReady && !look.reduceMotion; ColorAnimation { duration: look.dur(700); easing.type: Easing.InOutCubic } }
    // frames a second for the moving parts of the widgets (turning shapes, the visualizer): Settings > Desktop >
    // Frame rate. 0 = as fast as the screen (180 Hz: 180)
    property int fps: 30
    // the same color made bright enough to stand out on the dark menus (a dark wallpaper gives a dark accent,
    // which looked muddy on switches and sliders): the hue stays, it gets light and a little colorful
    readonly property color accentHi: Qt.hsla(accent.hslHue < 0 ? 0 : accent.hslHue,
        accent.hslSaturation < 0.08 ? accent.hslSaturation : Math.max(0.42, Math.min(0.85, accent.hslSaturation)),
        Math.max(0.7, Math.min(0.82, accent.hslLightness)), 1)

    // brightness of the wallpaper (shell.qml's WallLum reads it): lumW x lumH cells, each 0 (black) .. 1 (white)
    property var lumGrid: []
    property int lumW: 64
    property int lumH: 36
    // average brightness of a rectangle of the screen (x, y, w, h in screen pixels); 0.3 until the wallpaper is read
    // how far a wheel event moves a slider (the volume ...), in mouse-wheel notches: one notch of a mouse is 1,
    // a touchpad gives its distance (about 50 px of finger = 1), so a swipe no longer jumps a whole step per event
    function notches(e) {
        if (e.pixelDelta && e.pixelDelta.y !== 0) return e.pixelDelta.y / 50
        return e.angleDelta.y / 120
    }
    function lumAt(x, y, w, h, sw, sh) {
        const g = lumGrid
        if (!g || g.length < lumW * lumH || sw <= 0 || sh <= 0) return 0.3
        const x0 = Math.max(0, Math.min(lumW - 1, Math.floor(x / sw * lumW)))
        const x1 = Math.max(x0, Math.min(lumW - 1, Math.floor((x + w) / sw * lumW)))
        const y0 = Math.max(0, Math.min(lumH - 1, Math.floor(y / sh * lumH)))
        const y1 = Math.max(y0, Math.min(lumH - 1, Math.floor((y + h) / sh * lumH)))
        let s = 0, n = 0
        for (let j = y0; j <= y1; j++)
            for (let i = x0; i <= x1; i++) { s += g[j * lumW + i]; n++ }
        return n > 0 ? s / n : 0.3
    }
}
