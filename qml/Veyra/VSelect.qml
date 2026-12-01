import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Rectangle {
    id: sel
    property string value: ""
    property string displayValue: value
    readonly property bool compactLabel: displayValue !== value
    readonly property var selectedOption: options.find(o => o.label === value) || ({})
    readonly property color valueColor: selectedOption.danger === true ? Theme.err
                                       : selectedOption.gold === true ? Theme.warn : Theme.t1
    property var options: []      // [{ id, label, danger?, gold? }]
    // .pop h6: the design titles a select's menu with the row label (core.js sel()).
    property string title: ""
    signal picked(string id)

    implicitWidth: 160
    implicitHeight: compactLabel ? Theme.ctlHeight : Math.max(Theme.ctlHeight, valueLabel.implicitHeight + 10)
    // A settings field (VRow) sets controlWidth: the select then fills it.
    width: parent && parent.controlWidth > 0 ? parent.controlWidth : implicitWidth
    radius: Theme.rCtl
    color: hover.hovered ? Theme.card3 : Theme.card
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? Theme.ring : Theme.stroke2
    Behavior on color { ColorAnimation { duration: Theme.d(Theme.durFast) } }

    activeFocusOnTab: enabled
    Accessible.role: Accessible.ComboBox
    Accessible.name: (menu.title.length > 0 ? menu.title + ": " : "") + sel.value
    Accessible.onPressAction: if (enabled) menu.openAt(sel, "down")
    Keys.onReturnPressed: if (enabled) menu.openAt(sel, "down")
    Keys.onEnterPressed: if (enabled) menu.openAt(sel, "down")
    Keys.onSpacePressed: if (enabled) menu.openAt(sel, "down")
    Keys.onDownPressed: if (enabled) menu.openAt(sel, "down")

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: menu.openAt(sel, "down") }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 6
        Text {
            id: valueLabel
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: sel.displayValue
            color: sel.valueColor
            font.family: Theme.fontUi
            font.pixelSize: sel.parent && sel.parent.controlWidth > 0 ? Theme.fsField : Theme.fsBody
            font.weight: Font.Medium
            font.variableAxes: Theme.axesMedium
            wrapMode: sel.compactLabel ? Text.NoWrap : Text.Wrap
            elide: sel.compactLabel ? Text.ElideRight : Text.ElideNone
        }
        VIcon { name: "down"; size: 14; color: Theme.t2 }
    }

    ToolTip {
        id: selTip
        visible: hover.hovered && (sel.compactLabel || valueLabel.truncated)
        delay: 400
        text: sel.value
        padding: 8
        background: Rectangle { radius: 8; color: Theme.popover; border.width: 1; border.color: Theme.stroke2 }
        contentItem: Text { text: selTip.text; color: Theme.t1; font.family: Theme.fontUi; font.pixelSize: Theme.fsSmall }
    }

    VMenu {
        id: menu
        // Default to the enclosing VRow's label, as the design's sel(label, ...) does.
        title: {
            if (sel.title.length > 0) return sel.title
            for (let p = sel.parent; p; p = p.parent)
                if (p instanceof VRow) return p.label
            return ""
        }
        items: sel.options.map(o => ({ label: o.label, checked: o.label === sel.value, disabled: o.disabled === true, danger: o.danger === true, gold: o.gold === true, note: o.note || "" }))
        onPicked: (i, o) => sel.picked(sel.options[i].id)
    }
}
