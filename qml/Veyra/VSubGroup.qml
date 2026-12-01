// .sub — the nested collapsible panel inside an accordion body.
//
// From pages.css .editor .sub: a slim rounded strip whose summary row shows the
// group name, an item count on the right, and a chevron that flips when open.
// The design uses one for each advanced group (模型参数 6 项, 增强变化量 5 项,
// 实验 2 项).
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: sub
    property string label: ""
    property string iconName: ""
    property int count: 0
    property bool expanded: false
    property bool instantExpansion: false
    default property alias content: inner.data
    // Only the body, always open: the stage settings panel names the group in a tab.
    property bool bare: false
    readonly property bool shown: expanded || bare

    implicitHeight: bare ? inner.implicitHeight : header.implicitHeight + (expanded ? inner.implicitHeight + 12 : 0)
    radius: 12
    color: bare ? "transparent" : Theme.card2
    border.width: bare ? 0 : (header.activeFocus ? 2 : 1)
    border.color: header.activeFocus ? Theme.ring : Theme.stroke
    clip: true
    Behavior on implicitHeight {
        enabled: !sub.instantExpansion && !sub.bare
        NumberAnimation { duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        Item {
            id: header
            visible: !sub.bare
            Layout.fillWidth: true
            readonly property bool compact: sub.width > 0 && sub.width < 420
            implicitHeight: Math.max(compact ? 34 : 44, groupLabel.implicitHeight + (compact ? 12 : 18))
            activeFocusOnTab: visible
            Accessible.role: Accessible.Button
            Accessible.name: sub.label + (sub.expanded ? ", " + qsTr("expanded") : ", " + qsTr("collapsed"))
            Accessible.onPressAction: sub.expanded = !sub.expanded
            Keys.onReturnPressed: sub.expanded = !sub.expanded
            Keys.onEnterPressed: sub.expanded = !sub.expanded
            Keys.onSpacePressed: sub.expanded = !sub.expanded

            Rectangle {
                anchors.fill: parent
                color: headerHover.hovered ? Theme.wash(0.04) : "transparent"
                radius: 11
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 14
                spacing: 10
                VIcon {
                    visible: sub.iconName.length > 0
                    name: sub.iconName
                    size: 16
                    color: Theme.t2
                }
                Text {
                    Layout.fillWidth: true
                    id: groupLabel
                    Layout.minimumWidth: 0
                    wrapMode: Text.Wrap
                    text: sub.label
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsBody
                    font.weight: Font.Medium
                    font.variableAxes: Theme.axesMedium
                }
                Text {
                    visible: sub.count > 0
                    text: sub.count + qsTr(" items")
                    color: Theme.t2
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsSmall
                }
                VIcon {
                    name: "down"
                    size: 16
                    color: Theme.t2
                    rotation: sub.expanded ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: Theme.d(Theme.durNormal); easing.bezierCurve: Theme.move } }
                }
            }
            HoverHandler { id: headerHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: sub.expanded = !sub.expanded }
        }

        Rectangle {
            visible: !sub.bare && sub.expanded
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            implicitHeight: 1
            color: Theme.stroke
        }

        VFields {
            id: inner
            Layout.fillWidth: true
            Layout.leftMargin: sub.bare ? 0 : 16
            Layout.rightMargin: sub.bare ? 0 : 16
            Layout.topMargin: sub.bare ? 0 : 4
            Layout.bottomMargin: sub.bare ? 0 : 8
            spacing: 0
            visible: sub.shown
        }
    }
}
