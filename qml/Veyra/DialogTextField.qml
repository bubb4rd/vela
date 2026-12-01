// Shared dialog presentation; extracted without changing geometry or motion.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: box
    property string placeholder: ""
    property string accessibleName: ""
    property alias text: field.text
    property alias validator: field.validator
    property alias echoMode: field.echoMode
    function focusEditor() {
        field.forceActiveFocus()
        field.selectAll()
    }
    signal edited(string text)
    // Every keystroke. editingFinished alone needs Enter or a focus change: typing a
    // value and clicking 连接 (which takes no focus) or closing the dialog lost it.
    signal typed(string text)
    implicitHeight: Theme.ctlHeight
    radius: Theme.rCtl
    color: Theme.card
    border.width: field.activeFocus ? 2 : 1
    border.color: field.activeFocus ? Theme.ring : Theme.stroke2
    TextInput {
        id: field
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.t1
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentInk
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBody
        selectByMouse: true
        activeFocusOnTab: enabled
        Accessible.role: Accessible.EditableText
        Accessible.name: {
            if (box.accessibleName.length > 0) return box.accessibleName
            for (let p = box.parent; p; p = p.parent)
                if (p && p.isFieldRow === true && p.label) return p.label
            return box.placeholder
        }
        onEditingFinished: parent.edited(text)
        onTextEdited: parent.typed(text)
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        elide: Text.ElideRight
        visible: field.text.length === 0
        text: parent.placeholder
        color: Theme.t3
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBody
    }
}
