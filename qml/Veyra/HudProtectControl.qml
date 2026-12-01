import QtQuick
import QtQuick.Layouts

VSubGroup {
    id: root
    property var bridge: veyra
    property string namePrefix: objectName
    Layout.fillWidth: true
    label: qsTr("HUD protection")
    expanded: false
    VRow {
        label: qsTr("Exclude from all effects")
        hintBelow: true
        hint: qsTr("Use original pixels for detected HUD elements to keep text and crosshairs sharp, even with frame generation off.")
        VSwitch {
            objectName: root.namePrefix + "-hud-all-effects"
            checked: root.bridge.hudAllEffects
            onToggled: checked => root.bridge.hudAllEffects = checked
        }
    }
    VRow {
        label: qsTr("Auto HUD lock")
        visible: root.bridge.hudAllEffects || root.bridge.fgBackendName !== "xess"
        hint: qsTr("Detect text and edges that stay still on screen.")
        VSwitch {
            objectName: root.namePrefix + "-hud-lock-switch"
            checked: root.bridge.hudLock
            onToggled: checked => root.bridge.hudLock = checked
        }
    }
    VRow {
        label: qsTr("Crosshair and HUD protection")
        hint: qsTr("Detect the center crosshair automatically or look inside selected regions.")
        VSelect {
            objectName: root.objectName + "-mode"
            title: qsTr("Crosshair and HUD protection")
            options: [
                {id:"0", label:qsTr("Off", "off")},
                {id:"1", label:qsTr("Auto · Screen center")},
                {id:"2", label:qsTr("Manual regions")}
            ]
            value: (options[root.bridge.hudProtect] || options[0]).label
            onPicked: id => root.bridge.hudProtect = Number(id)
        }
    }
    Loader {
        Layout.fillWidth: true
        active: root.bridge.hudProtect === 2
        visible: active
        sourceComponent: MaskEditor {
            bridge: root.bridge
            hud: true
            namePrefix: root.objectName
        }
    }
    VRow {
        label: qsTr("Game subtitle ghosting protection")
        hint: qsTr("Detects text burned into the lower picture, removes it before interpolation, and restores it on generated frames.")
        VSwitch {
            objectName: root.namePrefix + "-subtitle-hold"
            checked: root.bridge.subtitleHold === true
            onToggled: on => root.bridge.subtitleHold = on
        }
    }
    DynamicHudRow { backend: root.bridge; namePrefix: root.namePrefix }
}
