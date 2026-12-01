import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Rectangle {
    id: btn
    property string text: ""
    property bool primary: false
    property bool ghost: false
    property bool icon: false
    property string glyph: ""
    // A Lucide name from IconData.js; drawn before the text with the design's 7px gap.
    property string iconName: ""
    // A chevron (or any icon) after the text: the design's dropdown buttons.
    property string trailingIcon: ""
    // Hover tooltip, for icon-only buttons.
    property string tip: ""
    // Long labels (a file name in the source button) elide in the middle.
    property int maxTextWidth: 0
    // 字号覆盖：默认 0 表示用 Theme.fsBody（所有按钮的常规尺寸）。
    // 窄容器里的短按钮（如 100px 侧栏里的账号区）需要更小的字号才放得下，
    // 但把整个 VButton 的字号改小会影响全应用，所以做成按实例覆盖。
    // Font-size override: 0 means Theme.fsBody, the normal button size. Narrow
    // containers (the 100px rail's account block) need a smaller size for a short
    // label, and changing VButton globally would resize every button, so this is per
    // instance.
    property int fontSize: 0
    // A heavier label on a button that is not primary (the source on the player).
    property bool strong: false
    property real iconSize: 16
    signal clicked()

    implicitWidth: icon ? Theme.ctlHeight : (Math.min(label.implicitWidth, maxTextWidth > 0 ? maxTextWidth : label.implicitWidth)
        + (iconName.length ? 25 : 0) + (trailingIcon.length ? 19 : 0) + 26)
    implicitHeight: Theme.ctlHeight
    radius: Theme.rCtl
    // On the player, which stays dark in both themes.
    property bool onPlayer: false
    // A primary button is ink, as a chosen option is: cobalt only means "on".
    readonly property color ink: onPlayer ? (primary ? Theme.player : ghost && !strong && !hover.hovered ? Theme.playerT2 : Theme.playerT1)
                               : primary ? Theme.card : ghost && !hover.hovered ? Theme.t2 : Theme.t1
    color: primary ? (onPlayer ? Theme.playerT1 : hover.hovered ? Theme.t2 : Theme.t1)
         : onPlayer ? (hover.hovered || !ghost ? Theme.playerHover : "transparent")
         : hover.hovered ? Theme.card3 : ghost ? "transparent" : Theme.card
    border.width: activeFocus ? 2 : (primary || ghost || onPlayer) ? 0 : 1
    border.color: activeFocus ? Theme.ring : hover.hovered ? Theme.stroke2 : Theme.stroke2
    Behavior on color { ColorAnimation { duration: Theme.d(Theme.durFast) } }
    // A disabled button reads as such (undo with nothing to undo).
    opacity: enabled ? 1.0 : 0.42
    scale: tap.pressed ? 0.97 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.d(Theme.durFast); easing.bezierCurve: Theme.move } }

    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: text.length > 0 ? text : tip
    Accessible.description: text.length > 0 && tip.length > 0 && tip !== text ? tip : ""
    Accessible.onPressAction: if (enabled) btn.clicked()
    Keys.onReturnPressed: if (enabled) btn.clicked()
    Keys.onEnterPressed: if (enabled) btn.clicked()
    Keys.onSpacePressed: if (enabled) btn.clicked()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        VIcon {
            visible: btn.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            name: btn.iconName
            size: btn.iconSize
            color: btn.ink
        }
        Text {
            id: label
            visible: text.length > 0
            width: Math.max(0, Math.min(implicitWidth, btn.maxTextWidth > 0 ? btn.maxTextWidth : implicitWidth,
                btn.width - 26 - (btn.iconName.length ? 25 : 0) - (btn.trailingIcon.length ? 19 : 0)))
            elide: Text.ElideMiddle
            anchors.verticalCenter: parent.verticalCenter
            text: btn.glyph.length > 0 ? btn.glyph + (btn.text.length > 0 ? "  " + btn.text : "") : btn.text
            color: btn.ink
            font.family: Theme.fontUi
            font.pixelSize: btn.fontSize > 0 ? btn.fontSize : Theme.fsBody
            font.weight: btn.primary || btn.strong ? Font.DemiBold : Font.Medium
            font.variableAxes: btn.primary || btn.strong ? Theme.axesDemiBold : Theme.axesMedium
        }
        VIcon {
            visible: btn.trailingIcon.length > 0
            anchors.verticalCenter: parent.verticalCenter
            name: btn.trailingIcon
            size: 14
            color: btn.onPlayer ? Theme.playerT3 : Theme.t2
        }
    }
    ToolTip {
        id: btnTip
        visible: (btn.tip.length > 0 || label.truncated) && hover.hovered
        delay: 400
        text: btn.tip.length > 0 ? btn.tip : label.text
        padding: 8
        background: Rectangle {
            radius: 8
            color: Theme.popover
            border.width: 1
            border.color: Theme.stroke2
        }
        contentItem: Text {
            text: btnTip.text
            color: Theme.t1
            font.family: Theme.fontUi
            font.pixelSize: Theme.fsSmall
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; gesturePolicy: TapHandler.WithinBounds; onTapped: btn.clicked() }
}
