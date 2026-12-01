// Frame rate and load, at the foot of the chain. Reported values only: one that
// has not been measured shows as a dash, never as 0. Clicking it opens the rest.
//
// Load budget = chainTotalMs / stageBudgetMs, a share of one content frame (after
// duplicate frames are removed). Amber from 70%, red from 100%, when the chain
// can no longer keep up; the tick marks 70%. Stage times are not added up here:
// the engine's own total is the only total.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: budget
    property bool current: false
    // Short windows keep the frame rate and the bar.
    property bool compact: false
    signal picked()

    readonly property bool known: veyra.chainTotalMsKnown === true && veyra.stageBudgetMs > 0
    readonly property real load: known ? veyra.chainTotalMs / veyra.stageBudgetMs : 0
    readonly property string action: veyra.runStatusAction || ""
    readonly property string status: (veyra.runStatus || "") + (action.length > 0 ? " · " + action : "")

    implicitHeight: column.implicitHeight + 20

    Rectangle {
        id: panel
        objectName: "pro-budget"
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        radius: Theme.rCtl
        color: budget.current ? Theme.card3 : hover.hovered ? Theme.card2 : "transparent"
        activeFocusOnTab: true
        border.width: activeFocus ? 2 : 0
        border.color: Theme.ring
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Frame rate and pacing")
        Accessible.onPressAction: budget.picked()
        function isPress(key) { return key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space }
        Keys.onShortcutOverride: event => { if (isPress(event.key)) event.accepted = true }
        Keys.onPressed: event => {
            if (!isPress(event.key)) return
            event.accepted = true
            if (!event.isAutoRepeat) budget.picked()
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: budget.picked() }
    }

    component Reading: Text {
        color: Theme.t1
        font.family: Theme.fontUi
        font.pixelSize: 13
    }

    ColumnLayout {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.pad
        anchors.rightMargin: Theme.pad
        spacing: 0

        // The submit rate counts Present calls, as an overlay such as RTSS does, not
        // pictures seen on screen. The 1% low is the 99th-percentile present interval
        // of the last 10 s.
        Item {
            Layout.fillWidth: true
            implicitHeight: 36
            Text {
                id: fps
                objectName: "fps-submit"
                anchors.left: parent.left
                anchors.baseline: parent.bottom
                anchors.baselineOffset: -4
                text: veyra.submitFpsKnown ? veyra.submitFps.toFixed(1) : qsTr("N/A")
                color: Theme.t1
                font.family: veyra.submitFpsKnown ? Theme.fontMono : Theme.fontUi
                font.pixelSize: veyra.submitFpsKnown ? 34 : 19
                font.letterSpacing: veyra.submitFpsKnown ? -1 : 0
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
            Text {
                anchors.left: fps.right
                anchors.leftMargin: 4
                anchors.right: low.left
                anchors.rightMargin: 8
                anchors.baseline: fps.baseline
                elide: Text.ElideRight
                text: (veyra.submitFpsLabel || "") + " fps"
                color: Theme.t1
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsField
            }
            Text {
                id: low
                objectName: "fps-low1"
                anchors.right: parent.right
                anchors.baseline: fps.baseline
                text: qsTr("1% low") + " " + (veyra.submitLowFpsKnown ? veyra.submitLowFps.toFixed(1) : "—")
                color: Theme.t2
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsField
            }
        }

        Rectangle {
            id: bar
            objectName: "pro-load-bar"
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            implicitHeight: 8
            radius: 4
            color: Theme.track
            Accessible.role: Accessible.ProgressBar
            Accessible.name: qsTr("Load budget") + " " + (budget.known ? Math.round(budget.load * 100) + "%" : "—")
            Rectangle {
                height: parent.height
                // Below its own height a rounded bar would draw as a dot, not a share.
                width: budget.load > 0 ? Math.max(parent.height, Math.round(Math.min(1, budget.load) * parent.width)) : 0
                visible: budget.load >= 0.005
                radius: parent.radius
                color: budget.load >= 1 ? Theme.errFill : budget.load >= 0.7 ? Theme.warnFill : Theme.t1
                Behavior on width {
                    enabled: budget.visible
                    NumberAnimation { duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move }
                }
            }
            Rectangle { x: Math.round(parent.width * 0.7); width: 2; height: parent.height; color: Theme.card }
            HoverHandler { id: barHover; margin: 6 }
            ToolTip.visible: barHover.hovered
            ToolTip.delay: 400
            ToolTip.text: qsTr("Enhancement chain GPU time (last-second average) as a share of one source frame (") + Number(veyra.stageBudgetMs || 0).toFixed(1)
                          + qsTr(" ms); above 100% it cannot keep up with the source frame rate. Current state: ") + (veyra.runStatus || "")
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !budget.compact
            spacing: 12
            Reading {
                objectName: "pro-load"
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: qsTr("Load budget") + " " + (budget.known ? Math.round(budget.load * 100) + "%" : "—")
            }
            Reading {
                text: qsTr("Processing time") + " " + (veyra.chainTotalMsKnown ? veyra.chainTotalMs.toFixed(1) + " ms" : "—")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            visible: !budget.compact
            spacing: 12
            // An action (what to do about it) always shows in full; a plain state may not.
            Reading {
                id: statusText
                objectName: "pro-run-status"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignTop
                text: budget.status
                color: veyra.runStatusLevel === "err" ? Theme.err : veyra.runStatusLevel === "warn" ? Theme.warn : Theme.t2
                wrapMode: Text.Wrap
                maximumLineCount: budget.action.length > 0 ? 6 : 2
                elide: Text.ElideRight
                HoverHandler { id: statusHover }
                ToolTip {
                    visible: statusHover.hovered && text.length > 0
                    delay: 400
                    width: 320
                    text: budget.status + (veyra.runStatusDetail ? " · " + veyra.runStatusDetail : "")
                          + (veyra.runStatusHint ? "\n\n" + veyra.runStatusHint : "")
                    contentItem: Text {
                        text: budget.status + (veyra.runStatusDetail ? " · " + veyra.runStatusDetail : "")
                              + (veyra.runStatusHint ? "\n\n" + veyra.runStatusHint : "")
                        color: Theme.t1
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.Wrap
                    }
                }
            }
            Reading {
                Layout.alignment: Qt.AlignTop
                text: "GPU " + (veyra.gpuUtilizationKnown ? Math.round(veyra.gpuUtilization) + "%" : "—")
                color: Theme.t2
                HoverHandler { id: gpuHover }
                ToolTip.visible: gpuHover.hovered
                ToolTip.delay: 400
                ToolTip.text: qsTr("Windows GPU engine usage (") + (veyra.gpuMonitorName || qsTr("All GPUs"))
                              + qsTr(", busiest engine type, whole system), sampled every second; change the monitored GPU under Settings → General and appearance")
            }
        }
    }
}
