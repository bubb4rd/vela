// Shared dialog section heading (sentence-case hierarchy, no tracked eyebrow).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    property string text: ""
    property string subtitle: ""
    Layout.fillWidth: true
    Layout.topMargin: 18
    Layout.bottomMargin: 8
    spacing: 8
    Text {
        text: parent.text
        color: Theme.t1
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBody
        font.weight: Font.DemiBold
        font.variableAxes: Theme.axesDemiBold
    }
    Text {
        visible: parent.subtitle.length > 0
        Layout.fillWidth: true
        text: parent.subtitle
        color: Theme.t2
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsSmall
        elide: Text.ElideRight
    }
}
