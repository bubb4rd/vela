// Shared dialog presentation; extracted without changing geometry or motion.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: dlg
    required property Item dialogHost
    property string title: ""
    property string sub: ""
    property string glyph: ""
    property int dialogWidth: 640
    property real minimumBodyWidth: dialogWidth - 40
    readonly property real bodyWidth: Math.max(1, width - 40)
    property var actions: []
    // dialogs.js `foot`: a quiet note at the left of the button row.
    property string foot: ""
    property alias headerActions: headerActionsRow.data
    default property alias body: bodyCol.data
    signal actionTriggered(string label)
    readonly property alias bodyViewport: bodyScroll
    readonly property Item primaryAction: {
        for (let i = 0; i < actionButtons.count; ++i) {
            const button = actionButtons.itemAt(i)
            if (button && button.primary) return button
        }
        return null
    }
    property bool instantTransition: false

    // Which dialog key shows this layer.
    property string key: ""
    readonly property bool shown: key.length > 0 && dialogHost.dialog === key
    Shortcut {
        sequence: "Esc"
        enabled: dlg.shown && !dlg.instantTransition
        onActivated: dialogHost.close()
    }
    property real motionS: 0.96
    property real motionDy: 10
    onShownChanged: {
        if (instantTransition) {
            enterAnim.stop()
            exitAnim.stop()
            motionS = 1
            motionDy = 0
            if (shown) dialogHost.motionScale = 1
        } else if (shown) {
            motionS = 0.96
            motionDy = 10
            enterAnim.restart()
        } else {
            exitAnim.restart()
        }
    }
    onMotionSChanged: if (shown) dialogHost.motionScale = motionS
    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: dlg; property: "motionS"; to: 1; duration: Theme.d(Theme.durNormal); easing.bezierCurve: Theme.easeOut }
        NumberAnimation { target: dlg; property: "motionDy"; to: 0; duration: Theme.d(Theme.durNormal); easing.bezierCurve: Theme.easeOut }
    }
    ParallelAnimation {
        id: exitAnim
        NumberAnimation { target: dlg; property: "motionS"; to: 0.96; duration: Theme.d(Theme.durFast); easing.bezierCurve: Theme.easeOut }
        NumberAnimation { target: dlg; property: "motionDy"; to: 10; duration: Theme.d(Theme.durFast); easing.bezierCurve: Theme.easeOut }
    }
    opacity: shown ? 1 : 0
    visible: opacity > 0
    // A closed dialog leaves the scene. Its live bindings (capture preview, fps text)
    // kept changing while hidden and Qt redrew the window for each change, ~40 times
    // a second during capture; OBS game capture then held the UI instead of the video.
    // Keyed on shown/opacity, never on visible: an item without a parent always
    // reads invisible, so "visible ? host : null" never brought a dialog back.
    parent: (shown || opacity > 0) ? dialogHost : null
    Behavior on opacity {
        enabled: !dlg.instantTransition
        NumberAnimation { duration: Theme.d(180) }
    }
    transform: [
        Scale { origin.x: dlg.width / 2; origin.y: dlg.height / 2; xScale: dlg.motionS; yScale: dlg.motionS },
        Translate { y: dlg.motionDy }
    ]
    // Cut out of the native video window (main.cpp syncVideoCovers). The flag,
    // not the objectName: each dialog below names itself for tests.
    objectName: "videoCover"
    readonly property bool videoCover: true
    property real coverRadius: 16

    // Centred by position, not anchors: the parent is null while closed.
    x: Math.round((dialogHost.width - width) / 2)
    y: Math.round((dialogHost.height - height) / 2)
    width: Math.max(1, Math.min(dialogWidth, dialogHost.width - 24))
    // Never taller than the window: the body scrolls instead of the panel
    // being cut off at the top and bottom of a small window.
    implicitHeight: Math.min(760, dialogHost.height - 24,
                             header.implicitHeight + bodyScroll.contentHeight + footer.implicitHeight + 64)
    height: implicitHeight
    // Swallow presses and hover on the panel itself so they never reach the scrim
    // or underlying page cards (prevents background tooltips bleeding through).
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; z: -1 }
    radius: 16
    color: Theme.dialog
    border.width: 1
    border.color: Theme.stroke2

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            id: header
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 16
            Layout.topMargin: 16
            Layout.bottomMargin: 14
            spacing: 12
            Rectangle {
                implicitWidth: 38; implicitHeight: 38; radius: 10
                color: Theme.card2
                border.width: 1
                border.color: Theme.stroke
                VIcon { anchors.centerIn: parent; name: dlg.glyph; size: 18; color: Theme.t1 }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text {
                    // Fill: without a subtitle this is the column's only child, and
                    // its natural width would cap the column and pull the close
                    // button in beside the title.
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: dlg.title
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsH2
                    font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
                }
                Text {
                    Layout.fillWidth: true
                    visible: dlg.sub.length > 0
                    text: dlg.sub
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    lineHeight: 1.3
                    wrapMode: Text.WordWrap
                }
            }
            RowLayout {
                id: headerActionsRow
                spacing: 6
            }
            VButton {
                icon: true
                iconName: "x"
                ghost: true
                tip: qsTr("Close")
                onClicked: dialogHost.close()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.stroke
        }

        Flickable {
            id: bodyScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 20
            Layout.rightMargin: 12
            // Very narrow film windows still need access to fixed-width device
            // address and format controls. Keep the header and actions in view.
            contentWidth: dlg.width < 520 ? Math.max(dlg.bodyWidth, dlg.minimumBodyWidth) : dlg.bodyWidth
            contentHeight: bodyCol.implicitHeight + 24 + (contentWidth > dlg.bodyWidth ? 12 : 0)
            flickableDirection: Flickable.AutoFlickIfNeeded
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: VScrollBar { }
            ScrollBar.horizontal: VScrollBar { wide: true }
            ColumnLayout {
                id: bodyCol
                y: 12
                // Keep the groups clear of the overlaid scroll bar.
                width: Math.max(1, bodyScroll.contentWidth - 8)
                spacing: 0
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.stroke
        }

        RowLayout {
            id: footer
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 14
            Layout.bottomMargin: 16
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: dlg.foot.length > 0
                spacing: 6
                VIcon { name: "info"; size: 14; color: Theme.t2 }
                Text {
                    objectName: "dialog-foot"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: dlg.foot
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsSmall
                    elide: Text.ElideRight
                }
            }
            Item { Layout.fillWidth: true; visible: dlg.foot.length === 0 }
            Repeater {
                id: actionButtons
                model: dlg.actions
                delegate: VButton {
                    required property var modelData
                    Layout.maximumWidth: Math.max(0, (dlg.width - 40 - Math.max(0, actionButtons.count - 1) * footer.spacing)
                        / Math.max(1, actionButtons.count))
                    text: modelData.label
                    iconName: modelData.icon || ""
                    primary: modelData.primary === true
                    enabled: modelData.enabled !== false
                    onClicked: dlg.actionTriggered(modelData.label)
                }
            }
        }
    }
}
