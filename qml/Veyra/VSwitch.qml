import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Rectangle {
    id: sw
    property bool checked: false
    // On the player, which stays dark in both themes.
    property bool onPlayer: false
    property string accessibleName: ""
    signal toggled(bool checked)
    width: Theme.switchWidth
    height: Theme.switchHeight
    radius: height / 2
    color: checked ? Theme.accentWhite && onPlayer ? Theme.playerT1 : Theme.accent
         : onPlayer ? Theme.playerSwitchOff : Theme.switchOff
    Behavior on color { ColorAnimation { duration: Theme.d(Theme.durFast) } }

    activeFocusOnTab: enabled
    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    Accessible.name: {
        if (accessibleName.length > 0) return accessibleName
        for (let p = parent; p; p = p.parent)
            if (p && p.isFieldRow === true && p.label) return p.label
        return ""
    }
    Accessible.onToggleAction: if (enabled) toggled(!checked)
    Keys.onSpacePressed: if (enabled) toggled(!checked)
    Keys.onReturnPressed: if (enabled) toggled(!checked)
    Keys.onEnterPressed: if (enabled) toggled(!checked)

    Rectangle {
        visible: sw.activeFocus
        anchors.fill: parent
        anchors.margins: -3
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.ring
    }

    Rectangle {
        id: knob
        width: Theme.switchKnob
        height: Theme.switchKnob
        radius: height / 2
        color: !sw.checked ? "#FFFFFF" : Theme.accentWhite && sw.onPlayer ? Theme.player : Theme.accentInk
        anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? (parent.width - width - 3) : 3
        Behavior on x { NumberAnimation { duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    // Controlled: owners bind checked to their model and write the new value back in
    // onToggled. Assigning checked here destroyed that binding, so a value changed
    // elsewhere (a preset, another page) no longer moved the switch (GitHub #29).
    TapHandler { id: tap; gesturePolicy: TapHandler.WithinBounds; onTapped: sw.toggled(!sw.checked) }
}
