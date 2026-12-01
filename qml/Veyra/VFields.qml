// A stack of settings that becomes a grid of fields when it is wide enough.
//
// The stage settings run across the bottom of the window; the node inspector,
// the fullscreen quick-adjust panel and narrow windows show the same editors in
// one column. Below wideFrom this is a plain column, so those keep their layout.
// VRow draws itself as a field (label above control) when fieldWidth is set; any
// other child (a note, a group, a nested editor) takes a whole line.
import QtQuick
import QtQuick.Layouts

GridLayout {
    id: grid
    property real spacing: 6
    property real wideFrom: 560
    property int maxColumns: 4
    readonly property int fieldColumns: width < wideFrom ? 1
        : Math.max(2, Math.min(maxColumns, Math.floor((width + 24) / 224)))
    // 0 in a single column: rows keep the label and control side by side.
    readonly property real fieldWidth: fieldColumns > 1
        ? Math.floor((width - (fieldColumns - 1) * 24) / fieldColumns) : 0

    // Fields have a fixed width, and a layout never grows or shrinks past its
    // children's widths unless told to. Without these the grid kept its first size:
    // it left space unused when widened and ran off the panel when narrowed.
    Layout.minimumWidth: 0
    Layout.maximumWidth: Infinity
    columns: 1
    columnSpacing: fieldColumns > 1 ? 24 : 0
    // In a grid the gap under each line is a margin on its items (place), because
    // row spacing would also open a gap under the row that holds the columns.
    rowSpacing: fieldColumns > 1 ? 0 : spacing

    // Holds every column at its width (Qt 6.8.3 spreads out a line with fewer
    // items, uniformCellWidths or not), so fields line up from line to line.
    Repeater {
        model: grid.fieldColumns > 1 ? grid.fieldColumns : 0
        delegate: Item {
            readonly property bool isFieldRow: true
            readonly property bool isColumn: true
            Layout.preferredWidth: grid.fieldWidth
            Layout.preferredHeight: 0
        }
    }

    function place() {
        // A span may never exceed the column count, not even between two
        // assignments: widen the grid before the spans, narrow it after them.
        if (fieldColumns > columns) columns = fieldColumns
        for (let i = 0; i < children.length; ++i) {
            const c = children[i]
            if (!c || c.isColumn === true || c instanceof Repeater) continue
            if (c.isFieldRow !== true) c.Layout.columnSpan = fieldColumns
            // A nested grid already ends with this gap.
            c.Layout.bottomMargin = fieldColumns > 1 && c.fieldColumns === undefined ? 14 : 0
        }
        if (fieldColumns < columns) columns = fieldColumns
    }
    onFieldColumnsChanged: place()
    onChildrenChanged: place()
    Component.onCompleted: place()
}
