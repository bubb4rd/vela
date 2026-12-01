import QtQuick
import QtQuick.Layouts
import "EffectSupport.js" as Support

VFields {
    id: editor
    property string namePrefix: "list"
    // The list page's settings panel shows the algorithm here and has two tabs:
    // 0 size and quality, 1 options. -1 shows everything (the node editor, which
    // has its own algorithm rows).
    property bool showAlgorithm: false
    property int tab: -1
    function shows(n) { return tab < 0 || tab === n }
    spacing: 6
    // Tiers and the supersample shrink belong to the RTX Video SR families
    // (standard / high bitrate / streaming); double SR takes every SR algorithm.
    readonly property bool srAvailable: Support.available(veyra,"sr")
    readonly property bool supported: veyra.srAlgorithmOf(veyra.videoSrQuality).startsWith("rtx") && srAvailable
    readonly property bool secondRtx: veyra.srAlgorithmOf(veyra.dualSrQuality).startsWith("rtx")
    // RTX Video SR takes no motion, in either pass.
    readonly property bool usesMotion: !veyra.srAlgorithmOf(veyra.videoSrQuality).startsWith("rtx")
                                       || (veyra.dualSrEnabled && !secondRtx)
    readonly property bool finalFsr: veyra.srAlgorithmOf(veyra.dualSrEnabled ? veyra.dualSrQuality : veyra.videoSrQuality) === "5"
    readonly property bool smartSrSupported: veyra.srAlgorithmOf(veyra.videoSrQuality) === "rtx" && srAvailable
    readonly property bool manual: veyra.srPrescale >= 150 && veyra.srPrescale <= 190
    readonly property var targets: [{id:"1",label:"2K"},{id:"2",label:"4K"},{id:"4",label:"5K"},{id:"5",label:"6K"},{id:"6",label:"7K"},{id:"3",label:"8K"}]
    VRow {
        visible: editor.showAlgorithm && editor.shows(0)
        label: qsTr("Upscaling algorithm")
        VSelect {
            objectName: "list-sr-backend"
            implicitWidth: 210 // the RTX Video SR family names need more than the default 150
            options: veyra.srBackendChoices || []
            value: options.find(o => o.id === veyra.srAlgorithmOf(veyra.videoSrQuality))?.label || ""
            // Switching between RTX families keeps the tier.
            onPicked: id => veyra.videoSrQuality = veyra.srQualityFor(id, veyra.srTierOf(veyra.videoSrQuality))
        }
    }
    VRow {
        label: qsTr("DLSS model")
        hint: qsTr("K retains the original model; M and L use DLSS 4.5. L targets lower input resolutions. Quality and processing time depend on the source.")
        // Also the model of a DLSS SR second pass under double SR.
        visible: editor.showAlgorithm && editor.shows(0)
                 && (veyra.videoSrQuality === 0 || (veyra.dualSrEnabled && veyra.dualSrQuality === 0))
        enabled: Support.available(veyra, "sr0")
        VSelect {
            objectName: "list-dlss-sr-model"
            options: veyra.dlssSrModelChoices || []
            value: options.find(o => o.id === String(veyra.dlssSrModel))?.label || ""
            onPicked: id => veyra.dlssSrModel = Number(id)
        }
    }
    VRow {
        visible: editor.shows(0)
        label: qsTr("Target size")
        hint: qsTr("Base SR size; with a shrink set, this is the intermediate size.")
        VSelect {
            objectName: editor.namePrefix+"-sr-target"
            options: editor.targets
            value: options.find(o => o.id === String(veyra.srTargetIndex))?.label || ""
            onPicked: id => veyra.srTargetIndex=Number(id)
        }
    }
    VRow {
        visible: editor.shows(0)
        label: qsTr("Tier")
        hint: qsTr("Higher tiers are sharper and take longer; Streaming has only Medium and Ultra.")
        enabled: editor.supported; opacity: enabled ? 1 : 0.4
        VSeg {
            objectName: editor.namePrefix+"-sr-quality"
            options: veyra.srTierChoices(veyra.videoSrQuality)
            current: String(veyra.srTierOf(veyra.videoSrQuality))
            onPicked: id => veyra.videoSrQuality = veyra.srQualityFor(veyra.srAlgorithmOf(veyra.videoSrQuality), Number(id))
        }
    }
    VRow {
        visible: editor.shows(0)
        enabled: editor.usesMotion; opacity: enabled ? 1 : 0.4
        label: qsTr("Super resolution motion source")
        hint: qsTr("Zero motion limits temporal reconstruction; RTX Video Super Resolution does not use this input")
        VSeg { options:[{id:"0",label:qsTr("Zero motion")},{id:"1",label:qsTr("Optical flow")}]; current:String(veyra.srMotionSource); onPicked:id=>veyra.srMotionSource=Number(id) }
    }
    // Supersampling: a single RTX Video SR pass at the target, shrunk into this size.
    VRow {
        visible: editor.shows(1)
        label: qsTr("Shrink after SR to")
        hint: !editor.supported ? qsTr("Shrink after SR currently uses RTX Video SR")
            : veyra.dualSrEnabled ? qsTr("Not used while double SR is on; it returns when double SR is turned off.")
            : qsTr("Upscale to the target size, then downsample with Lanczos-2 AA. NR and frame generation run at the reduced size.")
        enabled: editor.supported && !veyra.dualSrEnabled
        opacity: enabled ? 1 : 0.4
        VSelect {
            objectName: editor.namePrefix+"-sr-output"
            options: [{id:"0",label:qsTr("No shrink")},{id:"1",label:qsTr("Source size")},{id:"2",label:"2K"},{id:"3",label:"4K"},{id:"4",label:"5K"},{id:"5",label:"6K"},{id:"6",label:"7K"}]
            value: options.find(o=>o.id===String(veyra.srOutput))?.label||qsTr("No shrink")
            onPicked: id => veyra.srOutput=Number(id)
        }
    }
    // Smart SR: detect a source's render extent (console 4K output of a 1080p/1440p game),
    // invert that upscale and let the standard RTX Video SR enlarge the render instead.
    VRow {
        visible: editor.shows(1)
        label: qsTr("Smart SR")
        hint: !editor.smartSrSupported ? qsTr("Smart SR currently supports RTX Video SR (Standard) only")
            : veyra.dualSrEnabled || veyra.srOutput !== 0 ? qsTr("Not used while double SR or the shrink after SR is on.")
            : qsTr("Consoles often upscale a 1080p or 1440p picture to a 4K output. When on, the actual render resolution is detected, the picture is restored to it exactly and then super-resolved; native pictures are processed as usual. For live video, SDR and HDR10. In list mode anti-aliasing then runs after SR.")
        enabled: editor.smartSrSupported && !veyra.dualSrEnabled && veyra.srOutput === 0
        opacity: enabled ? 1 : 0.4
        VSwitch { objectName: editor.namePrefix+"-smart-sr-toggle"; checked: veyra.smartSr; onToggled: checked => veyra.smartSr=checked }
    }
    Text { text: veyra.smartSrStatus; visible: text.length>0 && veyra.smartSr && editor.shows(1); color: Theme.t2; font.pixelSize: Theme.fsSmall; wrapMode: Text.WordWrap; Layout.fillWidth: true }
    VRow {
        visible: editor.shows(1)
        label: qsTr("Double super resolution")
        hint: qsTr("Finish base SR, reduce its result, then run SR again. The two evaluations increase GPU time and memory.")
        enabled: editor.srAvailable
        opacity: enabled ? 1 : 0.4
        VSwitch { objectName: editor.namePrefix+"-dual-sr-toggle"; checked: veyra.dualSrEnabled; onToggled: checked => veyra.dualSrEnabled=checked }
    }
    VFields {
        objectName: editor.namePrefix+"-dual-sr-panel"
        visible: veyra.dualSrEnabled && editor.shows(1)
        enabled: editor.srAvailable
        Layout.fillWidth: true
        spacing: 6
        VRow {
            label: qsTr("Reduce the first result to")
            hint: qsTr("This reduces the base SR result, not the original input. Select a size below both the base result and the second SR target.")
            VSelect {
                objectName: editor.namePrefix+"-sr-prescale"
                options: [{id:"1",label:"720p"},{id:"2",label:"900p"},{id:"3",label:"1080p"},{id:"4",label:"1440p"},{id:"manual",label:qsTr("Manual")}]
                value: editor.manual ? qsTr("Manual") : (options.find(o=>o.id===String(veyra.srPrescale))?.label||"1080p")
                onPicked: id => veyra.srPrescale=id==="manual"?175:Number(id)
            }
        }
        VRow {
            visible: editor.manual
            label: qsTr("Second-pass scale")
            value: Math.round(percent.displayedValue)+"%"
            VSlider {
                id: percent; objectName: editor.namePrefix+"-sr-prescale-percent"
                valueFromModel: true; from: 50; to: 90; stepSize: 5; live: false
                value: editor.manual?veyra.srPrescale-100:75
                onMoved: value => veyra.srPrescale=100+Math.round(value)
            }
        }
        VRow {
            label: qsTr("Second SR target")
            VSeg { objectName: editor.namePrefix+"-dual-sr-target"; options: editor.targets; current: String(veyra.dualSrTargetIndex); onPicked: id=>veyra.dualSrTargetIndex=Number(id) }
        }
        VRow {
            label: qsTr("Second SR algorithm")
            hint: qsTr("Independent of the base SR; any SR algorithm works. Both DLSS SR passes use the DLSS model above.")
            VSelect {
                objectName: editor.namePrefix+"-dual-sr-algorithm"
                implicitWidth: 210
                options: veyra.srBackendChoices || []
                value: options.find(o => o.id === veyra.srAlgorithmOf(veyra.dualSrQuality))?.label || ""
                // Switching between RTX families keeps the tier; DLSS SR and FSR have none.
                onPicked: id => veyra.dualSrQuality = veyra.srQualityFor(id, veyra.srTierOf(veyra.dualSrQuality))
            }
        }
        VRow {
            visible: editor.secondRtx
            label: qsTr("Second SR tier")
            VSeg {
                objectName: editor.namePrefix+"-dual-sr-quality"
                options: veyra.srTierChoices(veyra.dualSrQuality)
                current: String(veyra.srTierOf(veyra.dualSrQuality))
                onPicked: id => veyra.dualSrQuality = veyra.srQualityFor(veyra.srAlgorithmOf(veyra.dualSrQuality), Number(id))
            }
        }
    }
    VRow {
        visible: editor.finalFsr && editor.shows(1)
        enabled: Support.available(veyra, "sr5")
        opacity: enabled ? 1 : 0.4
        label: qsTr("FSR sharpening")
        hint: qsTr("Uses FSR’s built-in RCAS in the final upscaling pass. Set to 0 to turn it off.")
        value: Math.round(sharpness.displayedValue) + "%"
        VSlider {
            id: sharpness
            objectName: editor.namePrefix + "-fsr-sr-sharpness"
            from: 0; to: 100; stepSize: 1; live: false; valueFromModel: true
            value: veyra.fsrSrSharpness
            onMoved: value => veyra.fsrSrSharpness = Math.round(value)
        }
    }
    // Running sizes of double SR or supersampling, and why a choice did not apply.
    Text { text: veyra.srStageSummary; visible:text.length>0; color: Theme.t2; font.family: Theme.fontUi; font.pixelSize: Theme.fsSmall; wrapMode:Text.WordWrap; Layout.fillWidth:true }
    Text { text: veyra.srStageNote; visible:text.length>0; color:Theme.t2; font.pixelSize: Theme.fsSmall; wrapMode:Text.WordWrap; Layout.fillWidth:true }
}
