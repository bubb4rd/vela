// The signal path: every stage in the order the engine runs it. The wire passes
// through a stage that is on and goes around one that is off.
//
// The wire is a Canvas because the software renderer, the default, draws no
// Shape. It repaints only when the path or the theme changes, so an idle page
// stays idle.
import QtQuick
import QtQuick.Controls

Item {
    id: chain
    // Stage ids in running order, and what each row shows:
    // { name, detail, note, strong, on, toggle, add, addTip, available, reason, icon }
    // toggle: it has a switch; add: it has nothing to switch yet, only a + button.
    property var stages: []
    // Rows under the chain that the signal does not run through (audio).
    property var beside: []
    readonly property var rows: stages.concat(beside)
    property var info: id => ({})
    property string selected: ""
    // Off: nothing is playing, so the wire carries no signal.
    property bool live: true
    property int rowHeight: 52
    signal picked(string id)
    signal toggled(string id, bool on)
    signal added(string id)

    implicitHeight: rows.length * rowHeight + (beside.length > 0 ? 8 : 0)

    readonly property real onX: 34
    readonly property real offX: 13
    // The wire's position at each stage. A string, so it changes only when it really does.
    readonly property string route: stages.map(id => chain.info(id).on ? "1" : "0").join("")
    property var fromXs: []
    property var toXs: []
    property real t: 1
    function xs() { return route.split("").map(c => c === "1" ? onX : offX) }
    onRouteChanged: {
        const next = xs()
        // Stages came or went: there is nothing to move between.
        if (next.length !== toXs.length || Theme.d(1) === 0) {
            moveWire.stop()
            fromXs = next
            toXs = next
            t = 1
            wire.requestPaint()
            return
        }
        const now = toXs.map((x, i) => fromXs[i] + (x - fromXs[i]) * t)
        moveWire.stop()
        fromXs = now
        toXs = next
        t = 0
        moveWire.start()
    }
    onTChanged: wire.requestPaint()
    NumberAnimation {
        id: moveWire
        target: chain; property: "t"; from: 0; to: 1
        duration: Theme.d(Theme.durMove); easing.bezierCurve: Theme.move
    }
    Component.onCompleted: { toXs = xs(); fromXs = toXs; wire.requestPaint() }

    Repeater {
        // The count, not the list, so a stage changing place does not rebuild every row.
        model: chain.rows.length
        delegate: Item {
            id: row
            required property int index
            readonly property string stage: chain.rows[index] || ""
            readonly property var s: chain.info(stage)
            readonly property bool current: chain.selected === stage
            y: index * chain.rowHeight + (index >= chain.stages.length ? 8 : 0)
            width: chain.width
            height: chain.rowHeight

            Rectangle {
                id: pick
                objectName: "pro-stage-" + row.stage
                anchors.fill: parent
                anchors.topMargin: 2
                anchors.bottomMargin: 2
                anchors.leftMargin: 56
                anchors.rightMargin: 8
                radius: Theme.rCtl
                color: row.current ? Theme.card3 : pickHover.hovered ? Theme.card2 : "transparent"
                activeFocusOnTab: true
                border.width: activeFocus ? 2 : 0
                border.color: Theme.ring
                Accessible.role: Accessible.Button
                Accessible.name: row.s.name + (row.s.detail ? ", " + row.s.detail : "")
                Accessible.onPressAction: chain.picked(row.stage)
                function isPress(key) { return key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space }
                Keys.onShortcutOverride: event => { if (isPress(event.key)) event.accepted = true }
                Keys.onPressed: event => {
                    if (!isPress(event.key)) return
                    event.accepted = true
                    if (!event.isAutoRepeat) chain.picked(row.stage)
                }
                HoverHandler { id: pickHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: chain.picked(row.stage) }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 12 + 36 + 12 + (note.text.length ? note.width + 10 : 0)
                    Text {
                        id: nameText
                        width: parent.width
                        elide: Text.ElideRight
                        text: row.s.name || ""
                        color: row.s.on ? Theme.t1 : Theme.t2
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: row.s.on ? Font.DemiBold : Font.Normal
                        font.variableAxes: row.s.on ? Theme.axesDemiBold : ({})
                    }
                    Text {
                        id: detailText
                        width: parent.width
                        visible: text.length > 0
                        elide: Text.ElideRight
                        text: row.s.detail || ""
                        color: Theme.t2
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                    }
                }
                ToolTip.visible: pickHover.hovered && (nameText.truncated || detailText.truncated || (row.s.reason || "").length > 0)
                ToolTip.delay: 500
                ToolTip.text: (row.s.reason || "").length > 0 ? row.s.reason
                              : nameText.text + (detailText.text.length ? "\n" + detailText.text : "")
            }

            VIcon {
                visible: (row.s.icon || "").length > 0
                x: chain.onX - width / 2
                anchors.verticalCenter: parent.verticalCenter
                name: row.s.icon || ""
                size: 18
                color: Theme.t2
            }
            Text {
                id: note
                objectName: "pro-stage-note-" + row.stage
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad + 36 + 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.s.note || ""
                color: row.s.strong ? Theme.t1 : Theme.t2
                font.family: Theme.fontUi
                font.pixelSize: row.s.strong ? 13 : 12
            }
            VSwitch {
                objectName: "pro-stage-switch-" + row.stage
                visible: row.s.toggle === true
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                // An effect that became unavailable can still be switched off.
                enabled: row.s.available !== false || row.s.on
                opacity: enabled ? 1 : 0.4
                checked: row.s.on === true
                onToggled: on => chain.toggled(row.stage, on)
            }
            VButton {
                objectName: "pro-stage-add-" + row.stage
                visible: row.s.add === true
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad + 4
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 28
                implicitHeight: 28
                icon: true
                ghost: true
                iconName: "plus"
                enabled: row.s.available !== false
                tip: row.s.addTip || ""
                onClicked: chain.added(row.stage)
            }
        }
    }

    Canvas {
        id: wire
        objectName: "pro-chain-wire"
        width: 60
        height: chain.stages.length * chain.rowHeight
        onHeightChanged: requestPaint()
        // A Canvas does not repaint by itself when a theme colour changes.
        readonly property string look: [Theme.wireFrom, Theme.wireTo, Theme.wireIdle, Theme.wireDot, chain.live, chain.rowHeight].join()
        onLookChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            const n = chain.toXs.length, step = chain.rowHeight
            if (n === 0 || chain.fromXs.length !== n) return
            const at = i => chain.fromXs[i] + (chain.toXs[i] - chain.fromXs[i]) * chain.t
            if (chain.live) {
                const signal = g.createLinearGradient(0, 0, 0, height)
                signal.addColorStop(0, Theme.wireFrom)
                signal.addColorStop(1, Theme.wireTo)
                g.strokeStyle = signal
            } else g.strokeStyle = Theme.wireIdle
            g.lineWidth = 10
            g.lineCap = "round"
            g.lineJoin = "round"
            g.beginPath()
            g.moveTo(at(0), step / 2)
            for (let i = 1; i < n; ++i) {
                // Straight for 8px past each stage, so the bends sit between rows.
                const y = i * step + step / 2, top = y - step + 8, end = y - 8, mid = (top + end) / 2
                const a = at(i - 1), b = at(i)
                g.lineTo(a, top)
                g.bezierCurveTo(a, mid, b, mid, b, end)
                g.lineTo(b, y)
            }
            g.stroke()
            for (let i = 0; i < n; ++i) {
                const on = chain.toXs[i] === chain.onX
                g.fillStyle = !on ? Theme.wireIdle : chain.live ? Theme.wireDot : "#FFFFFF"
                g.beginPath()
                g.arc(chain.onX, i * step + step / 2, on ? 2.5 : 3, 0, Math.PI * 2)
                g.fill()
            }
        }
    }
}
