// Shared dialog callout note.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    property string text: ""
    Layout.fillWidth: true
    Layout.topMargin: 10
    implicitHeight: noteRow.implicitHeight + 22
    radius: 10
    color: Theme.warnGlow
    border.width: 1
    border.color: Theme.stroke
    RowLayout {
        id: noteRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10
        VIcon {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 2
            name: "info"
            size: 16
            color: Theme.warn
        }
        Text {
            Layout.fillWidth: true
            text: parent.parent.text
            color: Theme.t1
            font.family: Theme.fontUi
            font.pixelSize: 13
            lineHeight: 1.35
            wrapMode: Text.WordWrap
        }
    }
}
