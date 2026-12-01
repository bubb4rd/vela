import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Item {
    id: row
    property string label: ""
    property string hint: ""
    property color hintColor: Theme.t2
    property string value: ""
    // Keep status/path/dynamic hints visible inline even when longer than a phrase.
    property bool hintInline: false
    // Narrow panels with a wide control (导出 输出设置): the hint runs under the
    // whole row instead of being squeezed beside the control.
    property bool hintBelow: false
    // In a wide VFields grid: the label above the control, the hint behind an icon.
    readonly property bool isFieldRow: true
    readonly property real fieldWidth: parent && parent.fieldWidth > 0 ? parent.fieldWidth : 0
    readonly property bool field: fieldWidth > 0
    // A hint with its own colour says something is wrong, so it stays in view.
    readonly property bool hintUrgent: !Qt.colorEqual(hintColor, Theme.t2) && !Qt.colorEqual(hintColor, Theme.t3)
    // Long static explanations sit behind an accessible info button so rows stay scannable.
    readonly property bool hintPopover: !field && hint.length > 0 && !hintUrgent && !hintInline && !hintBelow
        && (hint.length > 52 || hint.indexOf("\n") >= 0)
    // Draw a subtle separator above every row after the first visible item in a group.
    readonly property bool showDivider: {
        if (field || !parent || !parent.children) return false
        const siblings = parent.children
        for (let i = 0; i < siblings.length; ++i) {
            const c = siblings[i]
            if (c === row) return false
            if (c && c.visible && !(c instanceof Repeater) && c.isColumn !== true) return true
        }
        return false
    }
    // Width left for the label and hint beside the control.
    readonly property real textRoom: width - slot.visibleControlWidth - (value.length ? 56 : 0) - 14
    readonly property bool stacked: !field && width > 0 && textRoom < Math.min(180, labelMetrics.advanceWidth(label) + (hintPopover ? 28 : 0))
    // Longer translations widen the control; a long hint left beside it would be
    // squeezed into a narrow column, so it also runs under the row then.
    readonly property bool hintUnder: hint.length > 0 && !hintPopover && (field ? hintUrgent : hintBelow
        || (width > 0 && !stacked && textRoom < 170 && hintMetrics.advanceWidth(hint) > textRoom * 2))
    FontMetrics { id: labelMetrics; font.family: Theme.fontUi; font.pixelSize: Theme.fsBody; font.weight: Font.Medium }
    FontMetrics { id: hintMetrics; font.family: Theme.fontUi; font.pixelSize: Theme.fsSmall }
    default property alias control: slot.data
    Accessible.description: hint
    // The row's slider, when its control is one (typed values beside the number).
    readonly property Item valueSlider: {
        for (let i = 0; i < slot.children.length; ++i) {
            const c = slot.children[i]
            if (c && c.commitValue !== undefined && c.inputDecimals !== undefined) return c
        }
        return null
    }

    // The layout reads Layout.preferredHeight. `height` is deliberately NOT set: a
    // layout-managed item that sets its own height is undefined behaviour, and this
    // row is only ever placed inside a layout.
    // A hint that wraps (narrow panels) grows the row instead of running into
    // the next one.
    readonly property bool compactDensity: !field && width > 0 && width < 420
    implicitHeight: (field ? mainRow.implicitHeight
        : Math.max(compactDensity ? Theme.rowMinHeight : Theme.dialogRowHeight,
                   mainRow.implicitHeight + (compactDensity ? 8 : 16)))
        + (hintUnder ? belowHint.implicitHeight + 8 : 0)
    Layout.preferredHeight: implicitHeight
    Layout.fillWidth: !field
    Layout.preferredWidth: field ? fieldWidth : -1
    Layout.alignment: field ? Qt.AlignTop | Qt.AlignLeft : Qt.AlignVCenter

    Rectangle {
        visible: row.showDivider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.stroke
    }

    GridLayout {
        id: mainRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: row.field ? 0 : (row.compactDensity ? 4 : 8)
        columns: 3
        columnSpacing: 14
        rowSpacing: row.field ? 8 : 8
        // Label and value share the first line of a field; the control has the second.
        ColumnLayout {
            id: textColumn
            Layout.row: 0
            Layout.column: 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.columnSpan: row.stacked ? 3 : row.field ? 2 : 1
            Layout.alignment: row.field ? Qt.AlignTop : Qt.AlignVCenter
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                // fillWidth here too: without a hint the label is the column's only child,
                // and a layout with no filling child cannot grow, which left the control
                // beside the label instead of at the row's right edge.
                // Grow the row for long labels instead of hiding translated text. A field
                // keeps one line, so its control lines up with its neighbours'.
                Text {
                    id: labelText
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.maximumWidth: (row.field || row.hintPopover) ? Math.ceil(implicitWidth) : Infinity
                    Layout.preferredHeight: row.field ? 20 : -1
                    text: row.label
                    color: Theme.t1
                    font.family: Theme.fontUi
                    font.pixelSize: row.field ? Theme.fsField : Theme.fsBody
                    font.weight: Font.Medium
                    font.variableAxes: Theme.axesMedium
                    wrapMode: row.field ? Text.NoWrap : Text.Wrap
                    elide: row.field ? Text.ElideRight : Text.ElideNone
                    HoverHandler { id: labelHover }
                    ToolTip {
                        id: truncTip
                        visible: row.field && labelHover.hovered && labelText.truncated
                        text: row.label
                        padding: 8
                        background: Rectangle { radius: 8; color: Theme.popover; border.width: 1; border.color: Theme.stroke2 }
                        contentItem: Text { text: truncTip.text; color: Theme.t1; font.family: Theme.fontUi; font.pixelSize: Theme.fsSmall }
                    }
                }
                VIcon {
                    objectName: "vrow-hint"
                    visible: row.field && row.hint.length > 0 && !row.hintUrgent
                    name: "info"
                    size: 14
                    color: hintHover.hovered ? Theme.t1 : Theme.t2
                    HoverHandler { id: hintHover; margin: 5 }
                    ToolTip {
                        id: hintTip
                        visible: hintHover.hovered
                        delay: 200
                        width: Math.min(340, hintMetrics.advanceWidth(row.hint) * 1.15 + 28)
                        text: row.hint
                        padding: 10
                        background: Rectangle { radius: 9; color: Theme.popover; border.width: 1; border.color: Theme.stroke2 }
                        contentItem: Text {
                            text: hintTip.text
                            color: Theme.t1
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fsSmall
                            wrapMode: Text.Wrap
                            lineHeight: 1.3
                        }
                    }
                }
                Rectangle {
                    id: infoBtn
                    objectName: "vrow-info"
                    property bool pinned: false
                    visible: row.hintPopover
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 6
                    color: infoBtn.pinned || infoHover.hovered ? Theme.card3 : "transparent"
                    border.width: infoBtn.activeFocus ? 2 : 0
                    border.color: Theme.ring
                    activeFocusOnTab: visible
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("About %1").arg(row.label)
                    Accessible.description: row.hint
                    Accessible.onPressAction: infoBtn.pinned = !infoBtn.pinned
                    Keys.onSpacePressed: infoBtn.pinned = !infoBtn.pinned
                    Keys.onReturnPressed: infoBtn.pinned = !infoBtn.pinned
                    Keys.onEnterPressed: infoBtn.pinned = !infoBtn.pinned
                    Keys.onEscapePressed: infoBtn.pinned = false
                    onActiveFocusChanged: if (!activeFocus) pinned = false
                    VIcon {
                        anchors.centerIn: parent
                        name: "info"
                        size: 15
                        color: infoBtn.pinned || infoHover.hovered || infoBtn.activeFocus ? Theme.t1 : Theme.t2
                    }
                    HoverHandler { id: infoHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: { infoBtn.forceActiveFocus(); infoBtn.pinned = !infoBtn.pinned } }
                    ToolTip {
                        id: infoTip
                        visible: row.hintPopover && (infoBtn.pinned || infoHover.hovered)
                        delay: infoBtn.pinned ? 0 : 180
                        timeout: infoBtn.pinned ? 12000 : -1
                        width: Math.min(340, hintMetrics.advanceWidth(row.hint) * 1.15 + 28)
                        text: row.hint
                        padding: 10
                        background: Rectangle { radius: 9; color: Theme.popover; border.width: 1; border.color: Theme.stroke2 }
                        contentItem: Text {
                            text: infoTip.text
                            color: Theme.t1
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                            lineHeight: 1.35
                        }
                    }
                }
                Item { visible: row.field || row.hintPopover; Layout.fillWidth: true }
            }
            Text {
                visible: !row.field && !row.hintPopover && row.hint.length > 0 && !row.hintUnder
                text: row.hint
                color: row.hintColor
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsSmall
                wrapMode: Text.Wrap
                lineHeight: 1.3
                Layout.fillWidth: true
            }
        }
        Item {
            id: slot
            Layout.row: row.field || row.stacked ? 1 : 0
            Layout.column: row.field || row.stacked ? 0 : 1
            Layout.columnSpan: row.field ? 3 : 1
            Layout.alignment: row.field ? Qt.AlignTop : Qt.AlignVCenter
            // VSelect, VSeg and VSlider fill this width; 0 keeps their own.
            readonly property real controlWidth: row.field ? row.fieldWidth : 0
            // Ignore alternative hidden controls and layout-assigned x positions.
            readonly property real visibleControlWidth: {
                let w = 0
                for (let i = 0; i < children.length; ++i) {
                    const c = children[i]
                    if (c && c.visible) w = Math.max(w, c.implicitWidth > 0 ? c.implicitWidth : c.width)
                }
                return w
            }
            implicitHeight: childrenRect.height
            Layout.preferredWidth: row.field ? row.fieldWidth : visibleControlWidth
            Layout.preferredHeight: childrenRect.height
            Layout.topMargin: row.field && childrenRect.height < 30 ? 6 : 0
        }
        // A row whose control is a slider: its number can be clicked and typed.
        VSliderValue {
            Layout.row: row.stacked ? 1 : 0
            Layout.column: row.stacked ? 1 : 2
            Layout.alignment: Qt.AlignVCenter
            visible: row.value.length > 0
            text: row.value
            slider: row.valueSlider
            Layout.minimumWidth: 44
        }
    }
    Text {
        id: belowHint
        visible: row.hintUnder
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: mainRow.bottom
        anchors.topMargin: 6
        text: row.hint
        color: row.hintColor
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsSmall
        wrapMode: Text.WordWrap
        lineHeight: 1.3
    }
}
