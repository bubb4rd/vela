import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

Popup {
    id: picker
    objectName: "capture-legacy-picker"
    property var formats: []
    property string selectedKey: ""
    property var filtered: []
    signal selected(string key)
    parent: Overlay.overlay
    modal: true
    focus: true
    width: Math.min(760, Math.max(1, parent ? parent.width - 32 : 640))
    height: Math.min(560, Math.max(1, parent ? parent.height - 32 : 480))
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    padding: 18
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    background: Rectangle { readonly property bool videoCover: picker.visible; readonly property real coverRadius: 14; color: Theme.bgOuter; radius: 14; border.color: Theme.stroke }

    function applySearch() {
        const words = search.text.toLowerCase().trim().split(/\s+/).filter(w => w.length)
        const snapshot = formats
        filtered = words.length ? snapshot.filter(f => {
            const label = f.label.toLowerCase()
            return words.every(w => label.indexOf(w) >= 0)
        }) : snapshot
    }
    onFormatsChanged: if (visible) applySearch()
    onOpened: { search.text = ""; applySearch(); search.forceActiveFocus() }
    onClosed: filtered = []
    Timer { id: searchDelay; interval: 150; onTriggered: picker.applySearch() }

    contentItem: ColumnLayout {
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: qsTr("Legacy format list"); color: Theme.t1; font.family: Theme.fontUi; font.pixelSize: Theme.fsH2; font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold }
            VButton { icon: true; iconName: "x"; ghost: true; tip: qsTr("Close"); onClicked: picker.close() }
        }
        Text {
            Layout.fillWidth: true
            text: qsTr("Resolution, frame rate and pixel format in one list, including uncommon rates. Both views share the same exact selection. Range candidates are verified on connection.")
            color: Theme.t2; font.family: Theme.fontUi; font.pixelSize: 13; lineHeight: 1.3; wrapMode: Text.WordWrap
        }
        Basic.TextField {
            id: search
            objectName: "capture-legacy-search"
            Layout.fillWidth: true
            implicitHeight: Theme.ctlHeight
            placeholderText: qsTr("Search, e.g. 1920 60 NV12")
            color: Theme.t1; placeholderTextColor: Theme.t3
            font.family: Theme.fontUi; font.pixelSize: Theme.fsBody
            background: Rectangle { color: Theme.card; radius: Theme.rCtl; border.width: search.activeFocus ? 2 : 1; border.color: search.activeFocus ? Theme.ring : Theme.stroke2 }
            onTextEdited: searchDelay.restart()
        }
        Text { text: qsTr("%1 / %2 formats").arg(picker.filtered.length).arg(picker.formats.length); color: Theme.t2; font.family: Theme.fontUi; font.pixelSize: Theme.fsSmall }
        ListView {
            id: list
            objectName: "capture-legacy-list"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            model: picker.filtered
            reuseItems: true
            ScrollBar.vertical: Basic.ScrollBar {}
            delegate: Basic.ItemDelegate {
                required property var modelData
                width: list.width
                height: 46
                enabled: modelData.disabled !== true
                highlighted: modelData.id === picker.selectedKey
                contentItem: Text {
                    text: modelData.label
                    color: modelData.disabled ? Theme.t3 : modelData.danger ? Theme.err : modelData.costHint ? Theme.warn : Theme.t1
                    font.family: Theme.fontMono; font.pixelSize: 13
                    elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { radius: 8; color: parent.highlighted ? Theme.wash(.1) : parent.hovered ? Theme.wash(.05) : "transparent" }
                ToolTip.visible: hovered
                ToolTip.text: modelData.label
                onClicked: { picker.selected(modelData.id); picker.close() }
            }
            Text { anchors.centerIn: parent; visible: list.count === 0; text: qsTr("No matching formats"); color: Theme.t2; font.family: Theme.fontUi; font.pixelSize: Theme.fsBody }
        }
    }
}
