import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One joined group. The choice is solid ink, so cobalt keeps one meaning: on.
Rectangle {
    id: seg
    property var options: []      // [{ id, label }]
    property string current: ""
    signal picked(string id)

    implicitWidth: naturalWidth + 2
    implicitHeight: Theme.ctlHeight
    // A settings field (VRow) sets controlWidth: the group then fills it.
    width: parent && parent.controlWidth > 0 ? parent.controlWidth : implicitWidth
    radius: Theme.rCtl
    color: Theme.card
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? Theme.ring : Theme.stroke2

    activeFocusOnTab: enabled
    Accessible.role: Accessible.Grouping
    Accessible.name: {
        for (let p = parent; p; p = p.parent)
            if (p && p.isFieldRow === true && p.label) return p.label
        return ""
    }
    function stepOption(delta) {
        if (!options || options.length === 0) return
        const count = options.length
        for (let step = 1; step <= count; ++step) {
            const idx = (currentIndex + delta * step + count) % count
            if (options[idx] && options[idx].disabled !== true) {
                picked(options[idx].id)
                return
            }
        }
    }
    Keys.onLeftPressed: if (enabled) stepOption(-1)
    Keys.onRightPressed: if (enabled) stepOption(1)

    readonly property int currentIndex: {
        for (var i = 0; i < options.length; ++i)
            if (options[i].id === current) return i
        return -1
    }
    // itemAt() is not a notifying call; reading count re-runs this once the Repeater
    // has built its buttons (otherwise it stays null from the first evaluation).
    readonly property Item currentItem: (segRepeater.count > 0 && currentIndex >= 0) ? segRepeater.itemAt(currentIndex) : null
    // The buttons' own widths, then the width each gains or gives up to fit.
    readonly property real naturalWidth: {
        let w = 0
        for (let i = 0; i < segRepeater.count; ++i) {
            const item = segRepeater.itemAt(i)
            if (item) w += item.naturalWidth
        }
        return w
    }
    readonly property real spare: (width - 2 - naturalWidth) / Math.max(1, options.length)

    // Read by the motion probe (G0.5): where the indicator is, and where it is going.
    readonly property real indicatorX: indicator.x
    readonly property real targetX: currentItem ? segRow.x + currentItem.x : 1

    Rectangle {
        id: indicator
        visible: seg.currentItem !== null
        x: seg.targetX
        y: 1
        width: seg.currentItem ? seg.currentItem.width : 0
        height: seg.height - 2
        color: Theme.t1
        // Square where it meets a neighbour, round at the group's own ends. radius is
        // set too, though all four corners override it: with radius 0 the software
        // renderer takes the item for opaque and leaves stale pixels in its corners.
        readonly property real endRadius: seg.radius - 1
        radius: endRadius
        topLeftRadius: seg.currentIndex === 0 ? endRadius : 0
        bottomLeftRadius: topLeftRadius
        topRightRadius: seg.currentIndex === seg.options.length - 1 ? endRadius : 0
        bottomRightRadius: topRightRadius
        Behavior on x { NumberAnimation { duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move } }
        Behavior on width { NumberAnimation { duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move } }
    }

    Row {
        id: segRow
        x: 1
        y: 1
        Repeater {
            id: segRepeater
            model: seg.options
            delegate: Item {
                id: option
                required property var modelData
                required property int index
                readonly property bool chosen: seg.current === modelData.id
                readonly property real naturalWidth: segContent.implicitWidth + 20
                enabled: modelData.disabled !== true
                width: Math.max(1, naturalWidth + seg.spare)
                height: seg.height - 2
                // A divider, except beside the filled choice.
                Rectangle {
                    visible: option.index > 0 && !option.chosen && seg.currentIndex !== option.index - 1
                    width: 1
                    height: parent.height
                    color: Theme.stroke2
                }
                // { id, label, icon? }: the 列表 / 节点 toggle carries icons.
                Row {
                    id: segContent
                    anchors.centerIn: parent
                    spacing: 6
                    opacity: option.enabled ? 1 : 0.4
                    VIcon {
                        visible: (modelData.icon || "").length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData.icon || ""
                        size: 13
                        color: segLabel.color
                    }
                    Text {
                        id: segLabel
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: option.chosen ? Theme.card : segHover.hovered ? Theme.t1 : Theme.t2
                        Behavior on color { ColorAnimation { duration: Theme.d(Theme.durFast) } }
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsBody
                        font.weight: Font.Medium
                    }
                }
                HoverHandler { id: segHover; enabled: option.enabled; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: option.enabled; gesturePolicy: TapHandler.WithinBounds; onTapped: seg.picked(modelData.id) }
            }
        }
    }
}
