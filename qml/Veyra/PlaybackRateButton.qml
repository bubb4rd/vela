import QtQuick
import QtQuick.Controls

Rectangle {
    id: control
    implicitWidth: rateRow.implicitWidth + 16
    implicitHeight: 34
    radius: Theme.rCtl
    visible: veyra.hasSource && !veyra.isCapture && veyra.duration > 0
    enabled: veyra.running
    property real menuBottomLimit: -1
    readonly property bool menuOpen: rateMenu.visible || customRate.visible
    color: hover.hovered ? Theme.playerHover : "transparent"
    readonly property string rateLabel: Number(veyra.playbackRate || 1).toFixed(2).replace(/\.?0+$/, "") + "×"
    Row {
        id: rateRow
        anchors.centerIn: parent
        spacing: 6
        Text {
            text: control.rateLabel
            color: Theme.playerT1
            font.family: Theme.fontMono
            font.pixelSize: Theme.fsField
            font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
        }
        VIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "down"
            size: 14
            color: Theme.playerT3
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: rateMenu.openAt(control, "up") }
    ToolTip.visible: hover.hovered && !control.menuOpen
    ToolTip.text: qsTr("Playback speed")
    VMenu {
        id: rateMenu
        objectName: control.objectName + "-menu"
        aboveLimit: control.menuBottomLimit
        title: qsTr("Playback speed")
        items: [1, 1.5, 2, 3].map(r => ({ label: r + "×", rate: r, checked: Number(veyra.playbackRate || 1) === r }))
            .concat([{ label: qsTr("Custom…"), custom: true, checked: [1,1.5,2,3].indexOf(Number(veyra.playbackRate)) < 0 }])
        onPicked: (i, o) => {
            if (o.custom) customRate.open()
            else veyra.playbackRate = o.rate
        }
    }
    PlaybackRateDialog { id: customRate; objectName: control.objectName + "-custom" }
}
