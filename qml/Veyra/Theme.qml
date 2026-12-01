// Vela design tokens.
//
// Source: the owner's Chain design (chain.html / chain.png, 2026-11-30).
//   * Panels are neutral, with no hue, so they do not tint how the picture looks.
//   * The player is one dark slab and stays dark in both themes (player* below).
//   * Ember (Vela orange-red) is the signal: the wire, and whatever is switched on.
//     A choice between options is solid ink, never ember.
//
// Saved ids are unchanged (Preferences.cpp accepts only these, and an older
// build can still read the same file): palette "classic" is Light, the default,
// and "dusk" is Dark. accent "orange" is ember and "white" is ink.
pragma Singleton
import QtQuick

QtObject {
    // --- palette ------------------------------------------------------------
    property string paletteName: "classic"
    readonly property bool dark: paletteName === "dusk"

    // --- surfaces -----------------------------------------------------------
    readonly property color bgOuter: dark ? "#0C0C0C" : "#DADADA"
    readonly property color card: dark ? "#1E1E1E" : "#FCFCFC"
    readonly property color card2: dark ? "#272727" : "#F2F2F2"   // controls and nested groups
    readonly property color card3: dark ? "#303030" : "#E8E8E8"   // hover and selection
    readonly property color popover: card
    readonly property color dialog: card
    readonly property color stroke: dark ? "#303030" : "#E4E4E4"
    readonly property color stroke2: dark ? "#585858" : "#BDBDBD" // control outlines
    readonly property color track: dark ? "#4C4C4C" : "#CFCFCF"   // slider rails, empty bars
    readonly property color ring: dark ? "#FFFFFF" : "#C4360E"    // keyboard focus
    readonly property color videoBlack: "#000000"
    // A translucent step off whatever is underneath: lighter in Dark, darker in Light.
    function wash(a) { return dark ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, a) }

    // --- player: always dark --------------------------------------------------
    // The player, and anything drawn over the picture (the dock, the playback
    // pill, the fullscreen bar), uses these rather than the theme's own colours.
    readonly property color player: "#0F0F0F"
    readonly property color playerHover: "#303030"
    readonly property color playerStroke: "#303030"
    readonly property color playerTrack: "#4C4C4C"
    readonly property color playerT1: "#F4F4F4"
    readonly property color playerT2: "#B0B0B0"
    readonly property color playerT3: "#969696"
    readonly property color playerWarn: "#F0B640"
    readonly property color playerOk: "#5ECF8F"
    readonly property color playerErr: "#FF7B72"
    readonly property color playerSwitchOff: "#6E6E6E"
    // A dark neutral for a surface over the picture that needs its own alpha.
    function shade(r, g, b, a) { return Qt.rgba(r / 255, g / 255, b / 255, a === undefined ? 1 : a) }

    // --- text (each at least 4.5:1 on card, card2 and card3) -----------------
    readonly property color t1: dark ? "#F4F4F4" : "#171717"
    readonly property color t2: dark ? "#B8B8B8" : "#545454"
    readonly property color t3: dark ? "#A0A0A0" : "#666666"

    // --- accent and state -----------------------------------------------------
    property string accentName: "orange"
    readonly property bool accentWhite: accentName === "white"
    readonly property color ember: dark ? "#F06222" : "#DC4414"
    readonly property color cobalt: ember // legacy token alias
    readonly property color accent: accentWhite ? t1 : ember
    readonly property color accentInk: accentWhite ? card : "#FFFFFF"
    // Text-safe ember (>= 4.5:1 on card, card2 and card3 in both themes).
    readonly property color accentText: accentWhite ? t1 : dark ? "#FF8B52" : "#B6310C"
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.18 : 0.10)
    // The signal wire runs crimson to amber along the direction of the signal.
    readonly property color wireFrom: dark ? "#E62414" : "#C82A10"
    readonly property color wireTo: dark ? "#F19E18" : "#F08A18"
    readonly property color wireIdle: dark ? "#7C7C7C" : "#929292"
    readonly property color wireDot: dark ? "#381004" : "#FFFFFF" // in a stage the signal runs through
    readonly property color switchOff: dark ? "#6E6E6E" : "#8F8F8F"
    // Text-safe state colours. The *Fill ones are for bars and dots only.
    readonly property color ok: dark ? "#5ECF8F" : "#14713A"
    readonly property color okGlow: Qt.rgba(ok.r, ok.g, ok.b, 0.16)
    readonly property color warn: dark ? "#F0B640" : "#845500"
    readonly property color warnGlow: Qt.rgba(warn.r, warn.g, warn.b, 0.16)
    readonly property color warnFill: "#D98A00"
    readonly property color err: dark ? "#FF7B72" : "#BE2A23"
    readonly property color errGlow: Qt.rgba(err.r, err.g, err.b, 0.16)
    readonly property color errFill: "#E5483D"
    readonly property color errInk: "#210302"
    // "Experimental" is a note, not a state, so it has no colour of its own.
    readonly property color exp: t2
    readonly property color expSoft: card3

    // Platform face-button accents are shared by the diagram and key reference.
    readonly property color padCross: "#6F9BE8"
    readonly property color padCircle: "#E86A6F"
    readonly property color padTriangle: "#4CC6A0"
    readonly property color padSquare: "#D58BD1"
    readonly property color padA: "#5CBF6A"
    readonly property color padB: "#E35B50"
    readonly property color padX: "#4C8DE6"
    readonly property color padY: "#E9C341"

    // --- geometry -----------------------------------------------------------
    // The window radius is 8px, small, because Windows' own default is small.
    // The picture itself is never rounded: rounding crops it.
    readonly property int rWindow: 8
    readonly property int rCard: 14
    readonly property int rCtl: 9
    readonly property int gap: 8       // between panels, and around them
    readonly property int pad: 20      // inside a panel

    // --- motion (--spring / --spring-soft / --out) ------------------------
    // easing.bezierCurve takes whole cubic segments, six numbers each
    // [c1x, c1y, c2x, c2y, endX, endY], the last one ending at (1, 1). Any other
    // length is rejected and the animation silently runs linear (G0.5/G0.6 caught
    // the old four-number curves doing exactly that).
    // --spring and --spring-soft are CSS linear() functions: straight lines between
    // stops. A cubic with its control points at 1/3 and 2/3 of a line is that line,
    // so each stop becomes one segment and the curve matches the design exactly,
    // overshoot included. Stops without a position are spread evenly, as in CSS.
    // At most 10 segments: Qt 6.8.3 corrupts the heap when a BezierSpline curve of
    // 11+ segments is destroyed (reproduced in C++ with no QML, G1.1). --spring has
    // 12, so its 1.035@28.4% and .998@38.5% stops are dropped; the remaining line
    // stays within 0.007 of the design curve (veyra_qml_easing_tests checks 0.01).
    // Reduced motion (the design's .vy.reduced: every transition and animation at
    // 0s). Main.qml binds it to the saved setting or the --reduced-motion switch;
    // every duration in the app goes through d(), so one flag covers all of them.
    // Endless animations also stop on it: a zero-length loop would spin.
    property bool reduced: false
    function d(ms) { return reduced ? 0 : ms }

    readonly property int durFast: 150
    readonly property int durNormal: 240
    readonly property int durSlow: 450
    function linearEasing(stops) {
        var out = []
        for (var i = 1; i < stops.length; ++i) {
            var a = stops[i - 1], b = stops[i]
            out.push(a[0] + (b[0] - a[0]) / 3, a[1] + (b[1] - a[1]) / 3,
                     a[0] + (b[0] - a[0]) * 2 / 3, a[1] + (b[1] - a[1]) * 2 / 3,
                     b[0], b[1])
        }
        return out
    }
    // linear(0,.009,.035 2.1%,.141 4.4%,.723 12.9%,.938 16.7%,1.017 20.2%,1.043 24%,
    //        1.035 28.4%,.998 38.5%,.99 44.1%,1.001 60.7%,1)
    readonly property var spring: linearEasing([
        [0, 0], [0.0105, 0.009], [0.021, 0.035], [0.044, 0.141], [0.129, 0.723],
        [0.167, 0.938], [0.202, 1.017], [0.24, 1.043],
        [0.441, 0.99], [0.607, 1.001], [1, 1]])
    // linear(0,.02,.08 3.2%,.3 7.5%,.84 17%,1.01 25%,1.025 31%,1.004 45%,1)
    readonly property var springSoft: linearEasing([
        [0, 0], [0.016, 0.02], [0.032, 0.08], [0.075, 0.3], [0.17, 0.84],
        [0.25, 1.01], [0.31, 1.025], [0.45, 1.004], [1, 1]])
    // A state change (a switch, the wire) settles without overshoot: cubic-bezier(.3,0,.2,1).
    readonly property int durMove: 280
    readonly property var move: [0.3, 0.0, 0.2, 1.0, 1.0, 1.0]
    // cubic-bezier(.2,.8,.2,1)
    readonly property var easeOut: [0.2, 0.8, 0.2, 1.0, 1.0, 1.0]

    // --- type -----------------------------------------------------------------
    // Hanken Grotesk (SIL OFL 1.1, fonts/HankenGrotesk-OFL.txt). Its figures are all
    // 560 units wide, so readings keep their place without a tabular feature, which
    // the font does not have. Characters it lacks (a file name in Chinese, say) come
    // from the system fonts. It is a variable font and Qt 6.8.3 can pick a thin
    // instance for weight 600, so every DemiBold also sets the wght axis directly
    // (G1.3, tmp/.../min/Font.qml).
    readonly property FontLoader hanken: FontLoader { source: "fonts/HankenGrotesk.ttf" }
    readonly property string fontUi: hanken.status === FontLoader.Ready ? hanken.name : "Segoe UI"
    readonly property var axesDemiBold: ({ "wght": 600 })
    // 500: the design's .seek .peek time strip is `font: 500 11px/1 var(--f-mono)`.
    // Same reason as DemiBold - 600 lands on a thin instance, so the axis is set
    // explicitly rather than left to font.weight.
    readonly property var axesMedium: ({ "wght": 500 })
    // Readings use the same face, for its equal-width figures.
    readonly property string fontMono: fontUi
    readonly property int fsEyebrow: 13
    readonly property int fsSmall: 12
    readonly property int fsBody: 14
    readonly property int fsField: 14     // the player and the stage settings
    readonly property int fsH3: 16
    readonly property int fsH2: 20
    readonly property int fsH1: 26

    // --- component metrics ----------------------------------------------------
    readonly property int ctlHeight: 36
    readonly property int rowMinHeight: 38
    readonly property int dialogRowHeight: 46
    readonly property int switchWidth: 40
    readonly property int switchHeight: 22
    readonly property int switchKnob: 16
    readonly property int sliderKnob: 16
    readonly property int tagHeight: 24
    readonly property int dialogWidth: 640
    readonly property int popoverMinWidth: 220
}
