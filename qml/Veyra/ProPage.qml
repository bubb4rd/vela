// 专业模式 · 列表视图: the Chain layout (chain.html / chain.png, 2026-11-30).
//
// Left: the player, one dark slab (source and output on top, the picture, the
// transport), above the settings of the selected stage. Right: the processing
// chain (ProChain), audio, and the frame rate and load (ProBudget). Short windows
// and the fullscreen quick-adjust panel put the settings under the chain instead.
//
// The order shown is the engine's own (compileChainExecutionPlan) and is NOT
// reorderable here: the user's reason was that dragging breaks the pipeline for
// beginners. Node mode is where free arrangement lives, and it is a separate page
// reached through the view toggle (which confirms first, per the design).
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import "EffectSupport.js" as Support
import QtQuick.Shapes
import QtQuick.Effects

VPage {
    id: root
    property alias videoBackgroundHost: videoArea
    signal requestPage(string page)
    signal requestDialog(string key)
    signal requestFullscreen()
    // Fullscreen quick-adjust (Home, Main.qml): only the inspector is shown, moved
    // to the left of the picture, cut out of the native video window.
    property bool overlay: false
    property bool onboardingActive: false
    property bool playlistActionEnabled: true
    function saveOnboardingView() {
        return { stage: selectedStage, stageTab: stageTab, scroll: inspFlick.contentY, chain: chainFlick.contentY }
    }
    function restoreOnboardingView(view) {
        selectStage(view.stage, view.stageTab)
        inspFlick.contentY = view.scroll
        chainFlick.contentY = view.chain
    }
    function showOnboardingStep(step) {
        const stages = { sr: ["sr", 0], nr: ["nr", 0], hdr: ["video-hdr", 0],
                         fg: ["frame-generation", 0], dedup: ["frame-generation", 1] }
        const to = stages[step.target]
        if (to) selectStage(to[0], to[1])
    }
    function onboardingTarget(key) {
        if (key === "timing") return { item: budget }
        if (key === "dedup") return { item: dedupRow, viewport: inspFlick }
        return { item: settingsPanel }
    }
    readonly property bool hdrMeterObserved: visible && selectedStage === "present" && displayCol.hdrMeterObserved
    onHdrMeterObservedChanged: veyra.observeHdrCoverage(hdrMeterObserved)
    function overlayContains(x, y) {
        const hit = item => x >= item.x && x <= item.x + item.width && y >= item.y && y <= item.y + item.height
        return overlay && (hit(insp) || hit(settingsPanel))
    }
    // Leaving the page (or switching to the node editor) disarms region drawing.
    onVisibleChanged: {
        if (!visible && !onboardingActive && veyra.protectionDrawShape.length > 0) veyra.beginProtectionDraw("")
    }

    // M30: the NR layer card that was just added pops in; the number is reset
    // shortly after so a later rebuild of the list does not pop it again.
    property int popLayer: -1
    property int popBeauty: -1
    Timer { id: popReset; interval: 900; onTriggered: { root.popLayer = -1; root.popBeauty = -1 } }
    function markPop(number) { popLayer = number; popReset.restart() }
    function markBeautyPop(number) { popBeauty = number; popReset.restart() }

    // --- stages -------------------------------------------------------------
    // What the settings panel shows: one of the engine's effect ids, or input,
    // present, audio or performance; and the tab inside it.
    property string selectedStage: "sr"
    property int stageTab: 0
    readonly property var effectStages: ["video-denoise", "aa", "sr", "nr", "protection", "beauty", "video-hdr"]
    // The same choice under its older names: quality / fg / color / audio / display
    // (Main.qml, --tab and the review scripts set it). Empty for input and performance.
    property string tab: "quality"
    function tabOf(stage) {
        return stage === "frame-generation" ? "fg" : stage === "present" ? "display"
             : stage === "color" || stage === "audio" ? stage
             : effectStages.indexOf(stage) >= 0 ? "quality" : ""
    }
    onTabChanged: {
        if (tab.length === 0 || tabOf(selectedStage) === tab) return
        selectStage(tab === "fg" ? "frame-generation" : tab === "display" ? "present" : tab === "quality" ? "sr" : tab)
    }
    function selectStage(stage, tabIndex) {
        // Both are set inside another stage, so that is where they open.
        if (stage === "exclusion") { selectStage("frame-generation", 3); return }
        if (stage === "nr-stabilizer") { selectStage("nr"); return }
        const next = tabIndex === undefined ? (stage === selectedStage ? stageTab : 0) : tabIndex
        if (stage !== selectedStage || next !== stageTab) inspFlick.contentY = 0
        selectedStage = stage
        stageTab = next
        tab = tabOf(stage)
    }
    readonly property var stageTabs: selectedStage === "sr" ? [qsTr("Size and quality"), qsTr("Options")]
        : selectedStage === "frame-generation" ? [qsTr("Method"), qsTr("Frame rate"), qsTr("Optical flow"), qsTr("HUD protection")]
        : selectedStage === "color" ? colourPanel.sections.concat([qsTr("Color presets")]) : []

    property int selectedEffect: -1
    // Smart SR runs anti-aliasing behind the SR / NR / beauty group instead of in
    // front of SR (compileChainExecutionPlan).
    readonly property bool smartSrOrder: veyra.smartSrRunning === true && veyra.nodeMode !== 1
    // Read once per change: the bridge builds these lists anew on every read.
    readonly property var chainNodes: veyra.chain || []
    readonly property var nrList: veyra.nrLayers || []
    readonly property var beautyList: veyra.beautyLayers || []
    function plainType(type) { return /-fg$/.test(type) ? "frame-generation" : type }
    function nodesOf(stage) { return chainNodes.filter(n => plainType(n.type) === stage) }
    // The order the engine runs, from compileChainExecutionPlan (EffectChain.cpp).
    // Denoise comes before colour. With NR on, anti-aliasing follows beauty. A
    // string, so the rows change only when the order does.
    readonly property string route: {
        if (veyra.nodeMode === 1) {
            const seen = []
            for (const n of chainNodes) {
                const type = plainType(n.type)
                if (seen.indexOf(type) < 0) seen.push(type)
            }
            return ["input"].concat(seen, "present").join(" ")
        }
        const has = type => chainNodes.some(n => n.type === type)
        const nrOn = veyra.nrAnyEnabled === true
        const nr = ["nr", "protection"].concat(has("nr-stabilizer") ? ["nr-stabilizer"] : [])
        const group = nrOn && veyra.lowLatency === true ? nr.concat("beauty", "aa", "sr")
                    : nrOn || smartSrOrder ? ["sr"].concat(nr, "beauty", "aa")
                    : ["aa", "sr"].concat(nr, "beauty")
        return ["input", "video-denoise", "color"].concat(group, "video-hdr",
            has("exclusion") ? ["exclusion"] : [], "frame-generation", "present").join(" ")
    }
    readonly property var stages: route.split(" ")

    // Input is always the first row the engine times and Present the last.
    readonly property var stageRows: veyra.stageTimings || []
    function rowTime(row) { return row && row.measured ? row.ms.toFixed(1) + " ms" : "" }
    // A stage with one running node shows that node's time. Several layers are not
    // added up; each layer shows its own in the settings.
    readonly property var stageTimes: {
        const timings = veyra.nodeTimings || ({}), out = {}
        for (const n of chainNodes) {
            if (!n.enabled) continue
            const type = plainType(n.type)
            const key = veyra.nodeMode === 1 ? n.id : n.index + 2
            out[type] = out[type] ? { state: "several" } : (timings[String(key)] || { state: "" })
        }
        return out
    }
    function timeNote(stage) {
        const t = stageTimes[stage] || ({})
        return t.state === "several" ? "" : t.state === "measured" ? t.ms.toFixed(1) + " ms"
             : t.state === "failed" ? qsTr("Failed to enable") : t.state === "pending" ? qsTr("Waiting for samples") : qsTr("Not measured")
    }
    function effectInfo(stage, capability, name, on, detail, more) {
        const available = capability.length === 0 || Support.available(veyra, capability)
        const experimental = stage === "nr" || stage === "beauty"
        return Object.assign({
            name: name, on: on, detail: on ? detail || "" : "", toggle: true, available: available,
            reason: available ? "" : Support.reason(veyra, capability),
            note: on ? timeNote(stage) : experimental ? qsTr("Experimental") : "",
            strong: on && (stageTimes[stage] || ({})).state === "measured"
        }, more || {})
    }
    readonly property string inputDetail: {
        if (!veyra.hasSource || !veyra.sourceSummary) return qsTr("Not open")
        const parts = [veyra.sourceSummary.replace("x", "×")]
        if (veyra.sourceFps > 0) parts.push(Number(veyra.sourceFps.toFixed(2)) + " fps")
        return parts.concat((veyra.sourceFormatText || "").split(" · ").slice(1)).join(", ")
    }
    readonly property string presentDetail: [veyra.displayRefreshHz > 0 ? veyra.displayRefreshHz.toFixed(0) + " Hz" : "",
        [qsTr("Allow tearing"), qsTr("VSync"), qsTr("Auto")][veyra.displaySync] || ""].filter(s => s.length > 0).join(", ")
    function stageInfo(stage) {
        switch (stage) {
        case "input": return { name: qsTr("Input"), on: true, detail: inputDetail, strong: true, note: rowTime(stageRows[0]) }
        case "present": return { name: qsTr("Present"), on: true, detail: presentDetail, strong: true,
                                 note: rowTime(stageRows[stageRows.length - 1]) }
        case "audio": return { name: qsTr("Audio"), on: true, icon: "music",
                               detail: qsTr("Volume") + " " + (veyra.muted ? "0" : Math.round((veyra.volume || 0) * 100)) + "%" }
        case "video-denoise": return effectInfo(stage, "", qsTr("Video denoise"), veyra.videoDenoiseEnabled === true)
        case "color": return effectInfo(stage, "", qsTr("Color"), nodesOf(stage).some(n => n.enabled))
        case "aa": return effectInfo(stage, "", qsTr("Anti-aliasing"), veyra.antiAliasEnabled === true, (veyra.antiAliasParams || ({})).summary)
        case "sr": return effectInfo(stage, "sr", qsTr("Super resolution"), veyra.srEnabled === true, srCard.summary)
        case "nr": return effectInfo(stage, "nr", qsTr("NR enhancement"), veyra.nrAnyEnabled === true,
                                     nrList.length > 1 ? nrList.length + qsTr(" layers in sequence") : "",
                                     { toggle: nrList.length > 0, add: nrList.length === 0, addTip: qsTr("+  Add NR layer") })
        case "protection": return effectInfo(stage, "", qsTr("Protected areas"), veyra.protectionEnabled === true)
        case "beauty": return effectInfo(stage, "", qsTr("Beauty"), veyra.beautyAnyEnabled === true, veyra.beautyStatus,
                                         { toggle: beautyList.length > 0, add: beautyList.length === 0, addTip: qsTr("+  Add beauty layer") })
        case "video-hdr": return effectInfo(stage, "video-hdr", "RTX Video HDR", veyra.videoHdr === true, veyra.videoHdrStatus)
        case "frame-generation": return effectInfo(stage, stage, qsTr("Frame generation"), veyra.fgEnabled === true,
            Support.fgBackendShortLabel(fgCard.backendOption).replace(" 👑", "") + ", " + veyra.fgMultiplier + "X")
        }
        // The output stabiliser and effect exclusion are in the chain only while on.
        const nodes = nodesOf(stage)
        return effectInfo(stage, "", nodes.length > 0 ? nodes[0].label : stage, nodes.some(n => n.enabled))
    }
    function toggleStage(stage, on) {
        switch (stage) {
        case "video-denoise": veyra.videoDenoiseEnabled = on; break
        case "color": veyra.colorEnabled = on; break
        case "aa": veyra.antiAliasEnabled = on; break
        case "sr": veyra.srEnabled = on; break
        case "nr": veyra.setAllNrEnabled(on); break
        case "protection": veyra.protectionEnabled = on; break
        case "beauty": veyra.setAllBeautyEnabled(on); break
        case "video-hdr": veyra.videoHdr = on; break
        case "frame-generation": veyra.fgEnabled = on; break
        case "nr-stabilizer": veyra.nrHoldStrength = on ? 0.8 : 0; break
        default: for (const n of nodesOf(stage)) veyra.setEffectEnabled(n.index, on)
        }
    }
    // Nothing to switch on yet: add the first layer and show it.
    function addStage(stage) {
        if (stage === "beauty") markBeautyPop(1)
        else markPop(1)
        selectedEffect = veyra.addEffect(stage)
        selectStage(stage)
    }
    onSelectedEffectChanged: {
        veyra.selectedNrLayer = selectedEffect
        veyra.selectedColourLayer = selectedEffect
    }

    // The NR layer card wraps the shared editor (NrLayerEditor.qml).
    // 显示同步 and 输出上限 (1.4.4 PresentationSettings), shared by the list 补帧
    // page and the node editor's output box (ProPage.PresentationRows).
    component PresentationRows: ProPresentationRows {}    // A performance orb: a ring filled to `fraction` (green under 70 %, amber
    // under 100 %, red above), the value in the middle, the label under it.
    // Shared with the node page as ProPage.PerfOrb.
    component PerfOrb: ProPerfOrb {}
    // The three orbs every performance readout shows: total processing time
    // against the source frame budget, GPU utilization, and whether the output
    // keeps up with its target rate.
    component PerfOrbs: ProPerfOrbs {}
    // The status light: 1.4.4's 当前状态 (正常 / 补帧调度降档 / 输出未达标 /
    // 输入帧率不足 …) as a glowing strip with the detail beside it.
    component StatusLight: ProStatusLight {}

    component StatusSummary: ProStatusSummary {}

    component NrLayerCard: VAccordion {
        id: card
        required property var layerData
        property int layerNumber: 1
        property int layerCount: 1
        property bool nrFirst: false
        signal edited(int nodeIndex, string key, double amount)
        signal enabledEdited(int nodeIndex, bool enabled)
        signal duplicateRequested(int nodeIndex)
        signal removeRequested(int nodeIndex)
        signal orderEdited(bool enabled)
        objectName: "nr-card-" + layerNumber
        Layout.fillWidth: true
        glyph: "wand"
        compactHeader: true
        popIn: layerNumber === root.popLayer
        title: qsTr("NR layer ") + layerNumber
        // .lnum: the layer number where a stage card has its icon.
        headerLeadingActions: Rectangle {
            implicitWidth: 22; implicitHeight: 22; radius: 7
            color: Theme.card3
            Text {
                anchors.centerIn: parent
                text: card.layerNumber
                color: Theme.t1
                font.family: Theme.fontMono; font.pixelSize: 11
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
        }
        headerActions: VButton {
            objectName: "nr-card-more-" + card.layerNumber
            icon: true; ghost: true; iconName: "dup"
            implicitWidth: 26; implicitHeight: 26
            tip: qsTr("Copy · reset · delete")
            onClicked: { nrLayerMenu.layer = card; nrLayerMenu.openAt(this, "down") }
        }
        // This layer's own GPU time (list mode keys a node by its index + 2).
        readonly property var timing: veyra.nodeTimings[String(layerData.index + 2)] || ({})
        readonly property string timingText: timing.state === "measured" ? timing.ms.toFixed(2) + " ms"
                                           : timing.state === "pending" ? qsTr("Waiting for samples")
                                           : timing.state === "failed" ? qsTr("Failed to enable") : ""
        summary: nrEditor.sizeLabel + qsTr(" · strength ") + layerData.intensity.toFixed(2)
                 + (layerData.enabled ? (timingText.length > 0 ? " · " + timingText : "") : qsTr(" · bypassed"))
        on: layerData.enabled
        onToggled: on => enabledEdited(layerData.index, on)
        NrLayerEditor {
            id: nrEditor
            Layout.fillWidth: true
            layerData: card.layerData
            layerCount: card.layerCount
            nrFirst: card.nrFirst
            onEdited: (i, k, v) => card.edited(i, k, v)
            onDuplicateRequested: i => card.duplicateRequested(i)
            onRemoveRequested: i => card.removeRequested(i)
            onOrderEdited: e => card.orderEdited(e)
        }
    }

    // A beauty layer: the shared editor (BeautyEditor.qml) under a numbered header.
    component BeautyLayerCard: VAccordion {
        id: card
        required property var layerData
        property int layerNumber: 1
        objectName: "beauty-card-" + layerNumber
        Layout.fillWidth: true
        glyph: "heart"
        compactHeader: true
        popIn: layerNumber === root.popBeauty
        title: qsTr("Beauty layer ") + layerNumber
        headerLeadingActions: Rectangle {
            implicitWidth: 22; implicitHeight: 22; radius: 7
            color: Theme.card3
            Text {
                anchors.centerIn: parent
                text: card.layerNumber
                color: Theme.t1
                font.family: Theme.fontMono; font.pixelSize: 11
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
        }
        headerActions: RowLayout {
            spacing: 2
            VButton {
                objectName: "beauty-card-more-" + card.layerNumber
                icon: true; ghost: true; iconName: "dup"
                implicitWidth: 26; implicitHeight: 26
                tip: qsTr("Copy · move · reset · delete")
                onClicked: { beautyLayerMenu.layer = card; beautyLayerMenu.openAt(this, "down") }
            }
            VButton {
                objectName: "beauty-card-delete-" + card.layerNumber
                icon: true; ghost: true; iconName: "trash"
                implicitWidth: 26; implicitHeight: 26
                tip: qsTr("Delete this layer")
                onClicked: veyra.removeEffect(card.layerData.index)
            }
        }
        readonly property var timing: veyra.nodeTimings[String(layerData.index + 2)] || ({})
        readonly property string timingText: timing.state === "measured" ? timing.ms.toFixed(2) + " ms"
                                           : timing.state === "pending" ? qsTr("Waiting for samples") : ""
        summary: layerData.summary + (layerData.enabled && timingText.length > 0 ? " · " + timingText : "")
        on: layerData.enabled
        onToggled: on => veyra.setBeautyParameterAt(layerData.index, "enabled", on ? 1 : 0)
        BeautyEditor {
            Layout.fillWidth: true
            namePrefix: "list-beauty-" + card.layerNumber
            params: card.layerData
            showDetection: false
            onEdited: (key, amount) => veyra.setBeautyParameterAt(card.layerData.index, key, amount)
            onPresetPicked: preset => veyra.applyBeautyPreset(card.layerData.index, preset)
        }
    }

    // .addlayer: the dashed button at the bottom of a layered stage (NR, beauty).
    component AddLayerButton: ProAddLayerButton {}

    // --- geometry -----------------------------------------------------------
    // One contract for this layout and Main's native video HWND. These are
    // available before the first layout pass when a source is opened.
    readonly property real columnHeight: Math.max(1, height - 2 * Theme.gap)
    readonly property real videoColumnWidth: Math.max(1, width - inspectorWidth - 3 * Theme.gap)
    readonly property real barsHeight: head.height + transport.height
    // Room for a header, one line of fields and the start of the next.
    readonly property real minSettings: 168
    // Too short for settings under the picture, or over the fullscreen picture: they
    // go under the chain instead, so they are never out of reach.
    readonly property bool stackedSide: overlay || columnHeight < barsHeight + 80 + Theme.gap + minSettings
    readonly property real maxSettings: Math.max(minSettings, columnHeight - Theme.gap - barsHeight - 80)
    // The player takes its picture's 16:9 height and the settings take the rest.
    // Dragging the gap between them changes that for this session.
    property real settingsDrag: -1
    readonly property real settingsHeight: Math.round(Math.max(minSettings, Math.min(maxSettings, settingsDrag >= 0 ? settingsDrag
        : columnHeight - Theme.gap - barsHeight - videoColumnWidth * 9 / 16)))
    readonly property real playerHeight: stackedSide ? columnHeight : columnHeight - Theme.gap - settingsHeight
    readonly property rect videoViewport: Qt.rect(Theme.gap, Theme.gap + head.height,
        root.videoColumnWidth, Math.max(1, root.playerHeight - root.barsHeight))

    // The panels on the right, or on the left of the fullscreen picture.
    readonly property real sideX: overlay ? 16 : width - inspectorWidth - Theme.gap
    readonly property real sideY: overlay ? 16 : Theme.gap
    readonly property real sideWidth: overlay ? 376 : inspectorWidth
    readonly property real sideSpace: Math.max(1, overlay ? height - 32 : columnHeight)
    readonly property int stackedRow: 44
    readonly property real sideHeight: !stackedSide ? sideSpace
        : Math.round(Math.min(sideSpace * 0.56, 56 + (stages.length + 1) * stackedRow + budget.implicitHeight + 24))

    // --- the player -------------------------------------------------------
    Rectangle {
        id: vwrap
        objectName: "pro-player"
        visible: !root.overlay
        x: Theme.gap
        y: Theme.gap
        width: root.videoColumnWidth
        height: root.playerHeight
        radius: Theme.rCard
        color: Theme.player

        // --- source on the left, output on the right --------------------------
        Item {
            id: head
            objectName: "pro-header"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 12
            anchors.rightMargin: Theme.pad
            readonly property bool compactActions: width < 660
            readonly property bool compact: width - headActions.implicitWidth < 220
            height: compact ? 92 : 52

            RowLayout {
                id: sourceInfo
                objectName: "pro-source-info"
                y: 9
                width: head.compact ? head.width : Math.max(0, head.width - actionViewport.width - 16)
                height: 34
                spacing: 8
                // What is playing; the chevron opens the sources.
                VButton {
                    id: sourceBtn
                    objectName: "pro-source-button"
                    ghost: true
                    onPlayer: true
                    strong: true
                    fontSize: 15
                    text: veyra.sourceTitle.length > 0 ? veyra.sourceTitle : qsTr("Source")
                    tip: text
                    maxTextWidth: Math.max(48, sourceInfo.width - 43 - (sourceLoading.visible ? sourceLoading.implicitWidth + 8 : 0))
                    trailingIcon: "down"
                    onClicked: sourceMenu.openAt(this, "down")
                }
                Item {
                    id: sourceLoading
                    objectName: "pro-source-loading"
                    visible: veyra.openingSource === true || veyra.captureEnhancementLoading === true
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Math.max(68, Math.min(144, loadingLabel.implicitWidth, sourceInfo.width * 0.36))
                    implicitHeight: loadingLabel.implicitHeight + 3 + loadingProgress.height

                    Text {
                        id: loadingLabel
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        text: veyra.captureEnhancementLoading === true ? qsTr("Preparing enhancements") : qsTr("Opening")
                        color: Theme.playerT2
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }

                    Basic.ProgressBar {
                        id: loadingProgress
                        objectName: "pro-source-loading-progress"
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 4
                        padding: 0
                        indeterminate: true
                        Accessible.name: loadingLabel.text
                        background: Rectangle { radius: 2; color: Theme.playerTrack }
                        contentItem: Item {
                            clip: true
                            Rectangle {
                                width: parent.width * 0.42
                                height: parent.height
                                radius: 2
                                color: Theme.playerT1
                                x: Theme.reduced ? (parent.width - width) / 2
                                                 : travel * (parent.width + width) - width
                                property real travel: 0
                                NumberAnimation on travel {
                                    from: 0; to: 1
                                    duration: 1450
                                    loops: Animation.Infinite
                                    running: loadingProgress.visible && !Theme.reduced
                                }
                            }
                        }
                    }
                    ToolTip.visible: loadingHover.hovered && loadingLabel.truncated
                    ToolTip.text: loadingLabel.text
                    HoverHandler { id: loadingHover }
                }
                Item { Layout.fillWidth: true }
            }

            Flickable {
                id: actionViewport
                objectName: "pro-header-actions"
                anchors.right: parent.right
                y: head.compact ? 50 : 9
                width: Math.min(head.width, headActions.implicitWidth)
                height: 34
                contentWidth: headActions.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                interactive: contentWidth > width
                boundsBehavior: Flickable.StopAtBounds
                clip: interactive
                ScrollBar.horizontal: VScrollBar { }
            }
            RowLayout {
                id: headActions
                parent: actionViewport.contentItem
                width: implicitWidth
                height: actionViewport.height
                spacing: head.compactActions ? 10 : 12
                RowLayout {
                    objectName: "pro-virtual-camera-control"
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10
                    VIcon { visible: head.compactActions; name: "video"; size: 16; color: Theme.playerT2 }
                    Text {
                        visible: !head.compactActions
                        text: qsTr("Virtual camera")
                        color: Theme.playerT1
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsField
                    }
                    VSwitch {
                        objectName: "pro-virtual-camera-toggle"
                        onPlayer: true
                        checked: veyra.virtualCameraEnabled
                        onToggled: enabled => veyra.setVirtualCameraEnabled(enabled)
                    }
                    HoverHandler { id: cameraHover }
                    ToolTip.visible: head.compactActions && cameraHover.hovered
                    ToolTip.text: qsTr("Virtual camera")
                }
                Item { visible: !head.compactActions; implicitWidth: 0 }
                RowLayout {
                    objectName: "pro-replay-control"
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10
                    VIcon { visible: head.compactActions; name: "clock"; size: 16; color: Theme.playerT2 }
                    Text {
                        visible: !head.compactActions
                        text: qsTr("Instant replay")
                        color: Theme.playerT1
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsField
                    }
                    VSwitch {
                        objectName: "pro-replay-toggle"
                        onPlayer: true
                        checked: veyra.replayEnabled
                        onToggled: checked => veyra.setPreference("replayEnabled", checked)
                    }
                    HoverHandler { id: replayHover }
                    ToolTip.visible: head.compactActions && replayHover.hovered
                    ToolTip.text: qsTr("Instant replay")
                }
                VButton {
                    id: replayBtn
                    objectName: "pro-replay-save"
                    onPlayer: true
                    visible: veyra.replayEnabled
                    readonly property var replay: veyra.replayState || ({})
                    readonly property int held: Math.max(0, replay.seconds || 0)
                    iconName: "clock"
                    text: replay.saving ? qsTr("Saving…")
                          : qsTr("Replay %1").arg(Math.floor(held / 60) + ":" + (held % 60 < 10 ? "0" : "") + held % 60)
                    tip: qsTr("Save the latest picture and sound (%1)").arg(veyra.shortcuts.replay || qsTr("no shortcut set"))
                    maxTextWidth: head.compactActions ? 84 : 0
                    enabled: !replay.saving && held > 0
                    onClicked: veyra.saveReplay("pro-button")
                }
                VButton {
                    id: screenshotButton
                    objectName: "pro-screenshot"
                    onPlayer: true
                    ghost: true
                    icon: true
                    iconName: "camera"
                    tip: qsTr("Screenshot")
                    Accessible.name: tip
                    onClicked: veyra.takeScreenshot()
                }
                Rectangle {
                    id: recordControl
                    objectName: "pro-record-control"
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: recordRow.implicitWidth + 24
                    Layout.preferredHeight: Theme.ctlHeight
                    implicitWidth: recordRow.implicitWidth + 24
                    implicitHeight: Theme.ctlHeight
                    radius: Theme.rCtl
                    readonly property bool active: veyra.recording || countdown > 0
                    // White on the dark player, red while it records.
                    color: active ? Theme.errFill : recordMouse.containsMouse && recordMouse.enabled ? "#DEDEDE" : "#FCFCFC"
                    opacity: recordMouse.enabled ? 1 : 0.5
                    property int countdown: 0
                    // Elapsed recording time, m:ss (h:mm:ss after an hour).
                    readonly property string elapsed: {
                        const total = Math.max(0, Math.floor((veyra.recordingState && veyra.recordingState.seconds) || 0))
                        const h = Math.floor(total / 3600), m = Math.floor(total / 60) % 60, s = total % 60
                        const two = n => (n < 10 ? "0" : "") + n
                        return h > 0 ? h + ":" + two(m) + ":" + two(s) : two(m) + ":" + two(s)
                    }
                    readonly property bool saving: !veyra.recording && !!(veyra.recordingState && veyra.recordingState.finishing)
                    Behavior on color { ColorAnimation { duration: Theme.d(Theme.durFast) } }

                    Row {
                        id: recordRow
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle {
                            id: recordDot
                            width: 9; height: 9; radius: 4.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: recordControl.active ? Theme.errInk : Theme.errFill
                            SequentialAnimation on opacity {
                                running: veyra.recording || recordControl.countdown > 0
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.25; duration: veyra.recording ? 700 : 380; easing.type: Easing.InOutQuad }
                                NumberAnimation { to: 1.0; duration: veyra.recording ? 700 : 380; easing.type: Easing.InOutQuad }
                            }
                        }
                        Text {
                            id: recordLabel
                            width: head.compactActions ? Math.min(96, implicitWidth) : implicitWidth
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: recordControl.countdown > 0 ? qsTr("Record in %1 s").arg(recordControl.countdown)
                                  : veyra.recording ? qsTr("Stop %1").arg(recordControl.elapsed)
                                  : recordControl.saving ? qsTr("Saving…") : qsTr("Record")
                            color: recordControl.active ? Theme.errInk : "#171717"
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fsField
                            font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
                        }
                    }
                    ToolTip.visible: recordMouse.containsMouse && recordLabel.truncated
                    ToolTip.text: recordLabel.text
                    MouseArea {
                        id: recordMouse
                        objectName: "pro-record-mouse"
                        anchors.fill: parent
                        enabled: veyra.hasSource && !recordControl.saving
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (veyra.recording) { veyra.stopRecording("pro-button"); recordControl.countdown = 0; recordTick.stop(); return }
                            if (recordControl.countdown > 0) { recordControl.countdown = 0; recordTick.stop(); return }
                            recordControl.countdown = 3
                            recordTick.restart()
                        }
                    }
                    // The countdown number pops on every tick.
                    NumberAnimation {
                        id: recordPop
                        target: recordLabel
                        property: "scale"
                        from: 1.18
                        to: 1.0
                        duration: Theme.d(Theme.durFast)
                        easing.bezierCurve: Theme.move
                    }
                    Timer {
                        id: recordTick
                        interval: 1000
                        repeat: true
                        onTriggered: {
                            if (!veyra.hasSource) { recordControl.countdown = 0; stop(); return }
                            recordControl.countdown -= 1
                            recordPop.restart()
                            if (recordControl.countdown <= 0) {
                                recordControl.countdown = 0
                                recordTick.stop()
                                veyra.startRecording("pro-button")
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: videoArea
            objectName: "videoArea"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: head.bottom
            anchors.bottom: transport.top
            // Drawing an NR protection region: the native video window lets the
            // pointer through, so this catches the drag; the outline itself is
            // drawn by the bridge on a layered child of the video window.
            MouseArea {
                id: protectionDraw
                objectName: "pro-protection-draw"
                anchors.fill: parent
                enabled: false // Main.qml owns mask input on every page and in fullscreen.
                visible: enabled
                cursorShape: Qt.CrossCursor
                preventStealing: true
                property point start
                // Fractions of the video host, whatever the page layout is.
                function hostFraction(x, y) {
                    const content = protectionDraw.Window.contentItem
                    let host = null
                    for (let i = 0; content && i < content.children.length; ++i)
                        if (content.children[i].objectName === "videoHost") host = content.children[i]
                    const p = protectionDraw.mapToItem(content, x, y)
                    if (!host || host.width <= 0 || host.height <= 0) return Qt.point(x / width, y / height)
                    return Qt.point((p.x - host.x) / host.width, (p.y - host.y) / host.height)
                }
                onPressed: mouse => { start = hostFraction(mouse.x, mouse.y) }
                onPositionChanged: mouse => {
                    const p = hostFraction(mouse.x, mouse.y)
                    veyra.updateProtectionDraw(start.x, start.y, p.x, p.y)
                }
                onReleased: mouse => {
                    const p = hostFraction(mouse.x, mouse.y)
                    veyra.commitProtectionDraw(start.x, start.y, p.x, p.y)
                }
            }
            // 分屏对比: drag the divider (the presenter draws it) across the picture.
            MouseArea {
                objectName: "pro-compare-drag"
                anchors.fill: parent
                enabled: veyra.compareMode === 2 && veyra.protectionDrawShape.length === 0
                visible: enabled
                cursorShape: Qt.SplitHCursor
                preventStealing: true
                function drag(mouse) { veyra.setCompareSplitAt(protectionDraw.hostFraction(mouse.x, mouse.y).x) }
                onPressed: mouse => drag(mouse)
                onPositionChanged: mouse => { if (pressed) drag(mouse) }
            }
            Shortcut {
                sequence: "Escape"
                enabled: root.visible && !root.onboardingActive && (!root.shell || !root.shell.fullscreen) &&
                         veyra.protectionDrawShape.length > 0
                onActivated: veyra.beginProtectionDraw("")
            }
            Text {
                anchors.centerIn: parent
                visible: !veyra.hasSource
                text: veyra.statusText
                width: parent.width - 48
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: Theme.playerT1
                font.family: Theme.fontUi
                font.pixelSize: 22
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
        }

        // --- transport --------------------------------------------------------
        Item {
            id: transport
            objectName: "pro-transport"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            readonly property bool compact: width < 560
            height: compact ? 88 : 48
            component BarButton: Rectangle {
                id: barBtn
                property string glyph: ""
                property string tip: ""
                property bool filled: false
                property bool highlighted: false
                signal tapped()
                implicitWidth: 34; implicitHeight: 34
                radius: Theme.rCtl
                color: barHover.hovered && enabled ? Theme.playerHover : "transparent"
                opacity: enabled ? 1 : 0.4
                Accessible.role: Accessible.Button
                Accessible.name: tip
                Accessible.onPressAction: if (enabled) barBtn.tapped()
                VIcon {
                    anchors.centerIn: parent
                    name: barBtn.glyph
                    size: 18
                    filled: barBtn.filled
                    color: barBtn.highlighted ? Theme.playerWarn : barBtn.filled || barHover.hovered ? Theme.playerT1 : Theme.playerT2
                }
                HoverHandler { id: barHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: barBtn.tapped() }
                ToolTip.visible: barHover.hovered && barBtn.tip.length > 0
                ToolTip.delay: 400
                ToolTip.text: barBtn.tip
            }
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: transport.compact ? 8 : playbackActions.width + 8
                height: transport.compact ? 44 : 48
                spacing: 8
                // Also pauses a live source.
                BarButton {
                    objectName: "pro-play"
                    readonly property bool playing: veyra.running === true && !veyra.paused
                    glyph: playing ? "pausefill" : "playfill"
                    filled: true
                    tip: qsTr("Play / pause")
                    onTapped: veyra.togglePlayPause()
                }
                // A capture card has no timeline; its state takes that place.
                Text {
                    visible: veyra.isCapture === true
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: veyra.statusText
                    color: veyra.failed ? Theme.playerErr : veyra.captureRecovering ? Theme.playerWarn : Theme.playerT2
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsField
                }
                Text {
                    visible: !veyra.isCapture
                    text: veyra.positionText
                    color: Theme.playerT1
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fsField
                }
                Item {
                    id: proSeekArea
                    objectName: "pro-seek"
                    visible: !veyra.isCapture
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    implicitHeight: 20
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: 2
                        color: Theme.playerTrack
                        Rectangle {
                            width: parent.width * proSeekArea.frac
                            height: parent.height
                            radius: 2
                            color: Theme.playerT1
                        }
                    }
                    // Press or drag anywhere on the rail: the picture follows the
                    // pointer (a seek every 120 ms) and lands on release.
                    property bool scrubbing: false
                    property real scrubFrac: 0
                    readonly property real frac: scrubbing ? scrubFrac : Math.max(0, Math.min(1, veyra.progress))
                    Rectangle {
                        width: 16; height: 16; radius: 8
                        color: Theme.playerT1
                        anchors.verticalCenter: parent.verticalCenter
                        x: proSeekArea.frac * proSeekArea.width - width / 2
                        visible: veyra.hasSource && proSeekMouse.enabled
                    }
                    Timer {
                        id: proScrubSeek
                        // Restarted on every move, so it fires only once the drag settles
                        // (see CineBar.qml for why overlapping seeks break playback).
                        interval: 250
                        onTriggered: if (proSeekArea.scrubbing) veyra.seekTo(veyra.timelineSeconds(proSeekArea.scrubFrac))
                    }
                    MouseArea {
                        id: proSeekMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: veyra.timelineSeekable
                        cursorShape: Qt.PointingHandCursor
                        preventStealing: true
                        function fracAt(x) { return Math.max(0, Math.min(1, x / Math.max(1, proSeekArea.width))) }
                        onPressed: mouse => { proSeekArea.scrubFrac = fracAt(mouse.x); proSeekArea.scrubbing = true }
                        onPositionChanged: mouse => {
                            if (!proSeekArea.scrubbing) return
                            proSeekArea.scrubFrac = fracAt(mouse.x)
                            proScrubSeek.restart()
                        }
                        onReleased: mouse => {
                            proScrubSeek.stop()
                            const target = veyra.timelineSeconds(fracAt(mouse.x))
                            proSeekArea.scrubbing = false
                            veyra.seekTo(target)
                        }
                        onCanceled: { proScrubSeek.stop(); proSeekArea.scrubbing = false }
                    }
                }
                Text {
                    text: veyra.durationText
                    visible: !veyra.isCapture && !veyra.liveTimeshift.available
                    color: Theme.playerT2
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fsField
                }
                VButton {
                    objectName: "pro-return-live"
                    visible: veyra.liveTimeshift.available
                    ghost: true
                    onPlayer: true
                    text: qsTr("Go live")
                    onClicked: veyra.returnToLive()
                }
            }
            RowLayout {
                id: playbackActions
                objectName: "pro-transport-actions"
                anchors.right: parent.right
                y: transport.compact ? 44 : 0
                height: transport.compact ? 44 : 48
                spacing: transport.compact ? 2 : 8
                PlaybackRateButton { objectName: "pro-playback-rate" }
                RotateButton { objectName: "pro-rotate"; implicitWidth: 34; implicitHeight: 34; iconSize: 18 }
                // A status, not a button.
                Text {
                    objectName: "pro-fg-tag"
                    visible: veyra.hasSource
                    Layout.minimumWidth: 44
                    horizontalAlignment: Text.AlignHCenter
                    text: veyra.fgEnabled ? veyra.fgMultiplier + "X" : qsTr("FG off")
                    color: veyra.fgEnabled ? Theme.playerT1 : Theme.playerT2
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsField
                }
                // Subtitle and audio-track menus (field request 2026-10-01), the same menus as the
                // 极简 pill's, beside the fullscreen button.
                BarButton {
                    id: proCcButton
                    objectName: "pro-subtitles"
                    glyph: "cc"
                    tip: qsTr("Subtitles")
                    visible: veyra.hasSource && !veyra.isCapture
                    onTapped: proCcMenu.openAt(proCcButton, "up")
                }
                BarButton {
                    id: proAudioButton
                    objectName: "pro-audio-tracks"
                    glyph: proAudioMenu.captureSource ? "vol" : "music"
                    tip: proAudioMenu.buttonLabel
                    highlighted: proAudioMenu.monitorOff
                    visible: veyra.hasSource && (!veyra.isCapture || proAudioMenu.captureSource)
                    onTapped: proAudioMenu.openAt(proAudioButton, "up")
                }
                BarButton {
                    id: proPlaylistButton
                    objectName: "pro-playlist"
                    glyph: "list"
                    tip: qsTr("Playlist")
                    enabled: root.playlistActionEnabled
                    onTapped: veyra.showPlaylist()
                }
                // Fullscreen, at the picture's bottom-right corner where players put it.
                BarButton {
                    objectName: "pro-fullscreen"
                    glyph: "max"
                    tip: qsTr("Fullscreen (double-click / F11) · Press %1 for quick adjustments").arg("Home")
                    onTapped: root.requestFullscreen()
                }
            }
        }
    }

    // --- the selected stage's settings --------------------------------------
    // Drag the gap above them to make room; a double click goes back.
    MouseArea {
        id: settingsSplit
        objectName: "pro-settings-split"
        visible: !root.stackedSide
        x: Theme.gap
        y: settingsPanel.y - height
        width: root.videoColumnWidth
        height: Theme.gap
        cursorShape: Qt.SplitVCursor
        hoverEnabled: true
        preventStealing: true
        property real pressY: 0
        property real pressHeight: 0
        onPressed: mouse => {
            pressY = mapToItem(root, 0, mouse.y).y
            pressHeight = root.settingsHeight
        }
        onPositionChanged: mouse => {
            if (pressed) root.settingsDrag = Math.max(root.minSettings,
                Math.min(root.maxSettings, pressHeight - (mapToItem(root, 0, mouse.y).y - pressY)))
        }
        onDoubleClicked: root.settingsDrag = -1
        Rectangle {
            anchors.centerIn: parent
            width: 36
            height: 3
            radius: 1.5
            color: settingsSplit.pressed ? Theme.t1 : Theme.wireIdle
            opacity: settingsSplit.containsMouse || settingsSplit.pressed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.d(150) } }
        }
    }
    Rectangle {
        id: settingsPanel
        objectName: "pro-settings"
        readonly property bool videoCover: root.overlay
        property real coverRadius: radius
        readonly property real inset: root.stackedSide ? 14 : Theme.pad
        x: root.stackedSide ? root.sideX : Theme.gap
        y: root.stackedSide ? root.sideY + root.sideHeight + Theme.gap : Theme.gap + root.playerHeight + Theme.gap
        width: root.stackedSide ? root.sideWidth : root.videoColumnWidth
        height: Math.max(1, root.stackedSide ? root.sideSpace - root.sideHeight - Theme.gap : root.settingsHeight)
        radius: Theme.rCard
        color: Theme.card
        clip: true
        // A click on the panel's own background is not a click on the picture.
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }

        Flow {
            id: settingsHead
            x: settingsPanel.inset
            y: root.stackedSide ? 8 : 14
            width: settingsPanel.width - 2 * settingsPanel.inset - (settingsTools.visible ? settingsTools.width + 8 : 0)
            spacing: 2
            Text {
                objectName: "pro-settings-title"
                height: 34
                rightPadding: 12
                verticalAlignment: Text.AlignVCenter
                text: root.selectedStage === "performance" ? qsTr("Frame rate and pacing")
                    : root.selectedStage === "present" ? qsTr("Display") : root.stageInfo(root.selectedStage).name || ""
                color: Theme.t1
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsH2
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
            Repeater {
                model: root.stageTabs
                delegate: Rectangle {
                    id: tabButton
                    required property string modelData
                    required property int index
                    readonly property bool current: root.stageTab === index
                    objectName: "pro-settings-tab-" + index
                    y: 1
                    width: tabLabel.implicitWidth + 20
                    height: 32
                    radius: Theme.rCtl
                    color: current ? Theme.card3 : "transparent"
                    activeFocusOnTab: true
                    border.width: activeFocus ? 2 : 0
                    border.color: Theme.ring
                    Accessible.role: Accessible.PageTab
                    Accessible.name: modelData
                    Accessible.onPressAction: root.selectStage(root.selectedStage, index)
                    function isPress(key) { return key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space }
                    Keys.onShortcutOverride: event => { if (isPress(event.key)) event.accepted = true }
                    Keys.onPressed: event => {
                        if (!isPress(event.key)) return
                        event.accepted = true
                        if (!event.isAutoRepeat) root.selectStage(root.selectedStage, index)
                    }
                    Text {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: tabButton.modelData
                        color: tabButton.current || tabHover.hovered ? Theme.t1 : Theme.t2
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsField
                        font.weight: tabButton.current ? Font.DemiBold : Font.Normal
                        font.variableAxes: tabButton.current ? Theme.axesDemiBold : ({})
                    }
                    HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: root.selectStage(root.selectedStage, tabButton.index) }
                }
            }
            // Why a stage cannot run here, or that it is experimental.
            Text {
                readonly property var info: root.stageInfo(root.selectedStage)
                height: 34
                width: Math.min(implicitWidth, settingsHead.width)
                leftPadding: root.stageTabs.length > 0 ? 10 : 0
                visible: text.length > 0
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: (info.reason || "").length > 0 ? info.reason
                    : root.selectedStage === "nr" || root.selectedStage === "beauty" ? qsTr("Experimental") : ""
                color: Theme.t2
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsField
            }
        }
        Row {
            id: settingsTools
            visible: root.selectedStage === "color" || root.selectedStage === "input"
            anchors.right: parent.right
            anchors.rightMargin: settingsPanel.inset - 6
            y: settingsHead.y
            spacing: 2
            VButton {
                visible: root.selectedStage === "color"
                icon: true; ghost: true; iconName: "undo"; tip: qsTr("Undo")
                enabled: veyra.colourCanUndo === true
                onClicked: veyra.colourUndo()
            }
            VButton {
                visible: root.selectedStage === "color"
                icon: true; ghost: true; iconName: "refresh"; tip: qsTr("Redo")
                enabled: veyra.colourCanRedo === true
                onClicked: veyra.colourRedo()
            }
            VButton {
                visible: root.selectedStage === "color"
                icon: true; ghost: true; iconName: "eye"; tip: qsTr("Hold for original")
                MouseArea {
                    anchors.fill: parent
                    onPressed: colourPanel.originalHeld = true
                    onReleased: colourPanel.originalHeld = false
                    onCanceled: colourPanel.originalHeld = false
                }
            }
            VButton {
                objectName: "pro-capture-settings"
                visible: root.selectedStage === "input" && veyra.isCapture === true
                ghost: true
                text: qsTr("Capture card settings…")
                onClicked: veyra.openCaptureDialog()
            }
            // Windows HDR, refresh rate and variable refresh are read on events only
            // (startup, a display or monitor change, the 可变刷新 switch turned on);
            // this asks the driver again.
            VButton {
                objectName: "pro-display-refresh"
                visible: root.selectedStage === "input" && !veyra.displayChecking
                icon: true; ghost: true; iconName: "refresh"; tip: qsTr("Refresh display state")
                onClicked: veyra.recheckDisplay()
            }
            Item {
                visible: root.selectedStage === "input" && veyra.displayChecking === true
                width: 34; height: 34
                VSpinner { anchors.centerIn: parent }
            }
        }

        // Every control the engine has. Where it has none, the panel says so
        // instead of offering one that would do nothing.
        Flickable {
            id: inspFlick
            objectName: "pro-settings-body"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: settingsHead.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: root.stackedSide ? 4 : 12
            anchors.bottomMargin: 4
            contentHeight: body.implicitHeight + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: VScrollBar { objectName: "pro-inspector-scrollbar"; wide: true }

            ColumnLayout {
                    id: body
                    x: settingsPanel.inset
                    width: Math.max(1, inspFlick.width - 2 * settingsPanel.inset)
                    spacing: 6

                    // --- 画质 -------------------------------------------------
                    ColumnLayout {
                        id: qualityCol
                        Layout.fillWidth: true
                        spacing: 6
                        visible: root.effectStages.indexOf(root.selectedStage) >= 0 || !veyra.chainValid

                        // The design builds the inspector from accordion cards, not
                        // flat rows: an icon, a title, a live summary line, a switch
                        // and a chevron, with nested groups inside.
                        VAccordion {
                            objectName: "list-video-denoise"
                            visible: root.selectedStage === "video-denoise"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "sparkles"
                            title: qsTr("Video denoise")
                            summary: veyra.videoDenoiseEnabled ? qsTr("On") : qsTr("Off")
                            on: !!veyra.videoDenoiseEnabled
                            onToggled: checked => veyra.videoDenoiseEnabled = checked

                            VideoDenoiseEditor {
                                Layout.fillWidth: true
                                namePrefix: "list-denoise"
                                params: veyra.videoDenoiseParams || ({})
                                enabled: !!veyra.videoDenoiseEnabled
                                onEdited: (channel, amount) => veyra.setVideoDenoiseStrength(channel, amount)
                            }
                        }
                        // Spatial anti-aliasing (#53) runs at source size right after the
                        // input conversion, in front of SR, so jaggies are never enlarged.
                        VAccordion {
                            objectName: "list-anti-alias"
                            visible: root.selectedStage === "aa"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "type"
                            title: qsTr("Anti-aliasing")
                            summary: veyra.antiAliasEnabled ? veyra.antiAliasParams.summary : qsTr("Off")
                            on: veyra.antiAliasEnabled
                            onToggled: on => veyra.antiAliasEnabled = on
                            AntiAliasEditor {
                                Layout.fillWidth: true
                                namePrefix: "list-aa"
                                params: veyra.antiAliasParams
                                onEdited: (key, amount) => veyra.setAntiAliasParameter(key, amount)
                            }
                        }

                        VAccordion {
                            id: srCard
                            objectName: "list-sr"
                            visible: root.selectedStage === "sr"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "sparkles"
                            title: qsTr("Super resolution")
                            switchAvailable: Support.available(veyra, "sr")
                            summary: !switchAvailable ? Support.reason(veyra, "sr") : (veyra.srEnabled ? (veyra.srBackendChoices?.find(o => o.id === veyra.srAlgorithmOf(veyra.videoSrQuality))?.label || qsTr("RTX Video Super Resolution")) : qsTr("Off"))
                                     + " · " + veyra.srTargetLabel
                                     + (supersampleShown ? "→" + (veyra.srOutput === 1 ? qsTr("Source size") : ["", "", "2K", "4K", "5K", "6K", "7K"][veyra.srOutput]) : "")
                                     + (dualShown ? "→" + (veyra.srPrescale >= 150 ? (veyra.srPrescale - 100) + "%" : ["", "720p", "900p", "1080p", "1440p"][veyra.srPrescale]) + "→" + ["", "2K", "4K", "8K", "5K", "6K", "7K"][veyra.dualSrTargetIndex] : "")
                                     + (rtxVideoSr ? " · " + veyra.srQualityLabel(veyra.videoSrQuality, false) + (dualShown ? " / " + secondLabel : "")
                                        : dualShown ? " · " + qsTr("second pass %1").arg(secondLabel) : "")
                            // Base target, then the supersample shrink (RTX Video SR), or the double SR
                            // reduction and second target while double SR is on (any algorithm), then the
                            // tier and the second algorithm. Each kept value is hidden while its mode is off.
                            readonly property bool rtxVideoSr: veyra.srAlgorithmOf(veyra.videoSrQuality).startsWith("rtx")
                            readonly property bool supersampleShown: !veyra.dualSrEnabled && veyra.srOutput > 0 && rtxVideoSr
                            readonly property bool dualShown: veyra.dualSrEnabled && veyra.srPrescale > 0
                            // "高码率 超高" for an RTX family, the algorithm name for DLSS SR / FSR.
                            readonly property string secondLabel: veyra.srQualityLabel(veyra.dualSrQuality, true)
                                || veyra.srBackendChoices?.find(o => o.id === veyra.srAlgorithmOf(veyra.dualSrQuality))?.label || ""
                            on: veyra.srEnabled
                            open: true
                            onToggled: on => veyra.srEnabled = on

                            SrStageEditor {
                                Layout.fillWidth: true
                                namePrefix: "list"
                                showAlgorithm: true
                                tab: root.stageTab
                            }


                        }

                        // RTX Video HDR: SDR -> HDR before frame generation. Runs
                        // only on an HDR display path; the status says why not.
                        VAccordion {
                            id: hdrCard
                            objectName: "list-video-hdr"
                            visible: root.selectedStage === "video-hdr"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "sun"
                            title: "RTX Video HDR"
                            switchAvailable: Support.available(veyra, "video-hdr")
                            summary: !switchAvailable ? Support.reason(veyra, "video-hdr") : veyra.videoHdr ? (veyra.videoHdrStatus.length > 0 ? veyra.videoHdrStatus : qsTr("On")) : qsTr("Off")
                            on: veyra.videoHdr
                            onToggled: on => veyra.videoHdr = on
                            // RTX Video HDR is an SDR -> HDR stage: an HDR source
                            // keeps the native HDR path (and the HDR brightness
                            // management), so there is no "convert HDR sources" switch.
                            Repeater {
                                model: [{key:"contrast",label:qsTr("Contrast"),from:0,to:200,def:125},
                                        {key:"saturation",label:qsTr("Saturation"),from:0,to:200,def:75},
                                        {key:"middleGray",label:qsTr("Mid gray"),from:10,to:100,def:44},
                                        {key:"peakNits",label:qsTr("Peak brightness (nit)"),from:400,to:2000,def:1000}]
                                delegate: VRow {
                                    required property var modelData
                                    enabled: Support.available(veyra, "video-hdr")
                                    opacity: enabled ? 1 : 0.4
                                    label: modelData.label
                                    // modelData.scale turns an integer parameter into a
                                    // readable number (exposure is 1/100 EV); the unit
                                    // lives in the label, so every value stays short
                                    // enough for the rows to line up.
                                    value: modelData.scale
                                        ? (Number(veyra.videoHdrParams[modelData.key] ?? modelData.def) / modelData.scale).toFixed(2)
                                        : String(veyra.videoHdrParams[modelData.key] ?? "—")
                                    VSlider {
                                        objectName: "list-hdr-" + modelData.key
                                        implicitWidth: 120
                                        valueFromModel: true
                                        resettable: true; defaultValue: modelData.def
                                        from: modelData.from; to: modelData.to
                                        value: veyra.videoHdrParams[modelData.key] ?? modelData.def
                                        onMoved: value => veyra.setVideoHdrParameter(modelData.key, Math.round(value))
                                    }
                                }
                            }
                        }

                        // .stage: one NR card, its layers inside (pages-pro.js nrStage):
                        // "N 层依次处理 · 每层参数独立", a bar per layer lit when it
                        // runs, the add button at the bottom of the stage.
                        VAccordion {
                            id: nrStage
                            objectName: "list-nr-stage"
                            visible: root.selectedStage === "nr"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "wand"
                            title: qsTr("NR enhancement")
                            summary: veyra.nrLayers.length > 0 ? veyra.nrLayers.length + qsTr(" layers in sequence · each with its own settings") : qsTr("No NR layer added")
                            // Master switch (field request 2026-10-02): every layer off
                            // at once; on again brings back the layers that were on.
                            enabledSwitch: veyra.nrLayers.length > 0
                            switchAvailable: Support.available(veyra, "nr")
                            switchObjectName: "list-nr-master"
                            on: veyra.nrAnyEnabled
                            bypassed: veyra.nrLayers.length > 0 && !veyra.nrAnyEnabled
                            onToggled: on => veyra.setAllNrEnabled(on)
                            open: true
                            headerActions: [
                                VTag { text: qsTr("Experimental"); kind: "exp" },
                                Row {
                                    objectName: "list-nr-count"
                                    spacing: 3
                                    Repeater {
                                        model: veyra.nrLayers
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: 14; height: 4; radius: 3
                                            color: modelData.enabled ? Theme.accent : Theme.wash(0.18)
                                            Behavior on color { ColorAnimation { duration: Theme.d(200) } }
                                        }
                                    }
                                }
                            ]
                            Repeater {
                                // Numeric count preserves delegates during slider edits.
                                model: veyra.nrLayers.length
                                delegate: NrLayerCard {
                                    id: layerCard
                                    required property int index
                                    Layout.topMargin: 4
                                    layerData: veyra.nrLayers[index]
                                    open: index === 0
                                    layerNumber: index + 1
                                    layerCount: veyra.nrLayers.length
                                    nrFirst: veyra.lowLatency
                                    onEdited: (nodeIndex,key,amount) => veyra.setNrLayerParameter(nodeIndex,key,amount)
                                    onEnabledEdited: (nodeIndex,enabled) => veyra.setEffectEnabled(nodeIndex,enabled)
                                    onDuplicateRequested: nodeIndex => { root.markPop(layerNumber + 1); root.selectedEffect = veyra.duplicateNrLayer(nodeIndex) }
                                    onRemoveRequested: nodeIndex => layerCard.bye(() => veyra.removeEffect(nodeIndex))
                                    onOrderEdited: enabled => veyra.lowLatency = enabled
                                }
                            }

                            // .addlayer: dashed, inside the stage; list mode adds and
                            // toggles layers, never reorders them.
                            AddLayerButton {
                                objectName: "list-nr-add"
                                full: veyra.nrLayers.length >= 4
                                label: qsTr("+  Add NR layer")
                                note: full ? qsTr(" (max 4 layers)") : qsTr(" (added after NR ") + veyra.nrLayers.length + qsTr(" · max 4 layers)")
                                onAdd: { root.markPop(veyra.nrLayers.length + 1); root.selectedEffect = veyra.addEffect("nr") }
                            }

                            // Global NR options sit inside the NR stage, beside its layers
                            // (field request 2026-11-07): each runs once over the whole stack.
                            // Stage-5 output stabiliser. Global, not per-layer: it
                            // runs once after the whole NR stack. Default off, and
                            // off means the pass is never even dispatched.
                            VAccordion {
                                objectName: "list-output-stabiliser"
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: veyra.nodeMode === 0
                                title: qsTr("Output stabilizer · anti-flicker")
                                glyph: "shield"
                                summary: veyra.nrHoldStrength > 0
                                         ? qsTr("On · strength ") + Math.round(veyra.nrHoldStrength * 100) + "%"
                                         : qsTr("Off by default · only steadies parts of the picture that do not change; moving parts do not smear")
                                on: veyra.nrHoldStrength > 0
                                onToggled: on => veyra.nrHoldStrength = on ? 0.8 : 0
                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Compares the source with the previous frame: pixels without a clear change reuse the previous output; clearly changed areas take the new result directly.") +
                                          qsTr("No reprojection and no optical flow, so moving areas do not smear. Runs after the last NR layer, before super resolution and frame generation.")
                                    wrapMode: Text.WordWrap
                                    color: Theme.t3
                                    font.family: Theme.fontUi; font.pixelSize: 11
                                }
                                VRow {
                                    label: qsTr("Stabilization strength")
                                    hint: qsTr("Higher is steadier; too high looks dull")
                                    visible: veyra.nrHoldStrength > 0
                                    value: Math.round(veyra.nrHoldStrength * 100) + "%"
                                    VSlider {
                                        objectName: "list-hold-strength"
                                        implicitWidth: 110
                                        from: 0.1; to: 1.0; inputScale: 100
                                        value: veyra.nrHoldStrength
                                        onMoved: value => veyra.nrHoldStrength = value
                                    }
                                }
                                VRow {
                                    label: qsTr("Change tolerance")
                                    hint: qsTr("Smaller is more sensitive; larger holds more steady")
                                    visible: veyra.nrHoldStrength > 0
                                    value: Number(veyra.nrHoldTolerance).toFixed(3)
                                    VSlider {
                                        objectName: "list-hold-tolerance"
                                        implicitWidth: 110
                                        inputDecimals: 3
                                        from: 0.005; to: 0.10
                                        value: veyra.nrHoldTolerance
                                        onMoved: value => veyra.nrHoldTolerance = value
                                    }
                                }
                            }

                            // NR inference reuse (src/pipeline/NrReuse.h). Global like the
                            // stabiliser and realtime preview only; default off, and off
                            // builds no reuse pass at all.
                            VAccordion {
                                objectName: "list-nr-reuse"
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: veyra.nodeMode === 0
                                title: qsTr("NR automatic inference reuse")
                                glyph: "zap"
                                summary: veyra.nrReuseMode === 0
                                         ? qsTr("Off by default · when the preview cannot keep up, some frames reuse the previous frame's NR result")
                                         : veyra.nrReuseStatus.length > 0 ? veyra.nrReuseStatus
                                         : veyra.nrReuseMode === 1 ? qsTr("On · automatic")
                                         : qsTr("On · 1 reused in every ") + veyra.nrReuseMode + qsTr(" frames")
                                on: veyra.nrReuseMode !== 0
                                onToggled: on => veyra.nrReuseMode = on ? 1 : 0
                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Live preview only: a reused frame skips NR inference and applies the previous frame's NR change, aligned by optical flow; the next frame always runs inference again. Where the alignment does not match, the original picture is shown.") +
                                          qsTr("Export, paused frames and images still run full inference on every frame. Currently NVIDIA NR, SDR and list mode only.")
                                    wrapMode: Text.WordWrap
                                    color: Theme.t3
                                    font.family: Theme.fontUi; font.pixelSize: 11
                                }
                                VRow {
                                    label: qsTr("Reuse mode")
                                    hint: qsTr("Automatic: reuses only when the preview cannot keep up, at most 1 frame in 2. Manual: a fixed ratio")
                                    visible: veyra.nrReuseMode !== 0
                                    VSelect {
                                        objectName: "list-nr-reuse-mode"
                                        implicitWidth: 210
                                        options: [
                                            { id: "1", label: qsTr("Auto") },
                                            { id: "2", label: qsTr("Manual 1/2 · reuse 1 frame in 2") },
                                            { id: "3", label: qsTr("Manual 1/3 · reuse 1 frame in 3") },
                                            { id: "4", label: qsTr("Manual 1/4 · reuse 1 frame in 4") }
                                        ]
                                        value: (options.find(o => o.id === String(veyra.nrReuseMode)) || options[0]).label
                                        onPicked: id => veyra.nrReuseMode = Number(id)
                                    }
                                }
                            }
                        }

                        VAccordion {
                            objectName: "list-global-protection"
                            Layout.fillWidth: true
                            visible: root.selectedStage === "protection"
                            bare: true
                            title: qsTr("NR global protected areas")
                            glyph: "shield"
                            summary: qsTr("Exclude every NR layer inside the regions")
                            on: veyra.protectionEnabled
                            onToggled: on=>veyra.protectionEnabled=on
                            MaskEditor { namePrefix: "list-protection" }
                        }

                        // Beauty: face restore and skin smoothing, after the whole NR group
                        // (and its protection). Layers run in order; one face detection
                        // serves all of them.
                        VAccordion {
                            id: beautyStage
                            objectName: "list-beauty-stage"
                            visible: root.selectedStage === "beauty"
                            bare: true
                            Layout.fillWidth: true
                            glyph: "heart"
                            title: qsTr("Beauty")
                            summary: veyra.beautyLayers.length === 0 ? qsTr("No beauty layer · original face restore and skin smoothing")
                                     : !veyra.beautyAnyEnabled ? qsTr("Off")
                                     : veyra.beautyStatus.length > 0 ? veyra.beautyStatus
                                     : veyra.beautyLayers.length + qsTr(" layers in sequence")
                            enabledSwitch: veyra.beautyLayers.length > 0
                            switchObjectName: "list-beauty-master"
                            on: veyra.beautyAnyEnabled
                            bypassed: veyra.beautyLayers.length > 0 && !veyra.beautyAnyEnabled
                            onToggled: on => veyra.setAllBeautyEnabled(on)
                            headerActions: VTag { text: qsTr("Experimental"); kind: "exp" }
                            Repeater {
                                model: veyra.beautyLayers.length
                                delegate: BeautyLayerCard {
                                    id: beautyCard
                                    required property int index
                                    Layout.topMargin: 4
                                    layerData: veyra.beautyLayers[index]
                                    open: index === 0
                                    layerNumber: index + 1
                                }
                            }
                            AddLayerButton {
                                objectName: "list-beauty-add"
                                full: veyra.beautyLayers.length >= 6
                                label: qsTr("+  Add beauty layer")
                                note: full ? qsTr(" (max 6 layers)") : qsTr(" (new layers start off · max 6 layers)")
                                onAdd: { root.markBeautyPop(veyra.beautyLayers.length + 1); root.selectedEffect = veyra.addEffect("beauty") }
                            }
                            // The detection every layer shares, drawn once for the group.
                            BeautyEditor {
                                id: beautyDetectionPanel
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                visible: veyra.beautyLayers.length > 0
                                namePrefix: "list-beauty-detection"
                                // Only the detection rows: no layer's values here.
                                params: ({})
                                detection: veyra.beautyDetection
                                status: veyra.beautyStatus
                                detectionOnly: true
                                onDetectionEdited: (key, amount) => veyra.setBeautyDetection(key, amount)
                            }
                        }

                        // A refused edit explains itself here rather than in a modal.
                        Text {
                            Layout.fillWidth: true
                            visible: !veyra.chainValid
                            text: veyra.chainError
                            color: Theme.err
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.fsSmall
                            wrapMode: Text.WordWrap
                        }
                    }

                    // --- 补帧 -------------------------------------------------
                    // pages-pro.js fg tab: one 补帧 card with its switch ("始终在所有
                    // 画质效果之后"), the optical-flow and presentation groups nested
                    // as sub-panels. Backend choices share the node editor's
                    // bridge contract; FSR 4 requests never silently become 3.1.
                    ColumnLayout {
                        id: fgCol
                        Layout.fillWidth: true
                        spacing: 6
                        visible: root.selectedStage === "frame-generation"
                        objectName: "list-fg-group"

                        HudProtectControl {
                            objectName: "list-hud-protect"
                            namePrefix: "list"
                            bare: true
                            visible: root.stageTab === 3
                        }

                        VAccordion {
                            id: fgCard
                            objectName: "list-fg-card"
                            readonly property var backendOption: veyra.fgBackendChoices.find(o => o.id === veyra.fgBackendName)
                            instantExpansion: root.onboardingActive
                            bare: true
                            visible: root.stageTab < 3
                            Layout.fillWidth: true
                            glyph: "layers"
                            title: qsTr("Frame Gen")
                            summary: qsTr("Always after every picture effect") + (veyra.fgEnabled
                                     ? " · " + veyra.fgMultiplier + "X " + Support.fgBackendShortLabel(backendOption)
                                     : qsTr(" · off"))
                            switchObjectName: "list-fg-enabled"
                            switchAvailable: Support.available(veyra, "frame-generation")
                            on: veyra.fgEnabled
                            onToggled: on => veyra.fgEnabled = on
                            open: true

                            VRow {
                                visible: root.stageTab === 0
                                label: qsTr("Frame generation method")
                                hint: veyra.fgProviderText
                                VSelect {
                                    id: fgBackendSelect
                                    objectName: "list-fg-backend"
                                    options: veyra.fgBackendChoices
                                    value: (fgCard.backendOption || options[0] || {}).label || ""
                                    displayValue: Support.fgBackendShortLabel(selectedOption) || value
                                    onPicked: id => veyra.fgBackendName = id
                                }
                            }
                            AnrDownloadRow {}
                            VRow {
                                label: qsTr("Frame generation motion source")
                                visible: root.stageTab === 0 && (veyra.fgBackendName !== "vfg")
                                hint: qsTr("XeSS uses zero motion by default; FSR still computes its own optical flow")
                                VSeg { objectName: "list-fg-motion"; options: [{id:"0",label:qsTr("Zero motion")},{id:"1",label:qsTr("Optical flow")}]; current: String(veyra.fgMotionSource); onPicked: id => veyra.fgMotionSource = Number(id) }
                            }
                            VRow {
                                visible: root.stageTab === 0
                                label: qsTr("Multiplier")
                                // 档位与作者原版一致（只有数字档）；自动选择由下方独立开关控制。
                                hint: veyra.fgDisplayHint.length > 0 ? veyra.fgDisplayHint : veyra.fgMaxMultiplier + qsTr("X is the cap")
                                hintColor: veyra.fgDisplayHint.length > 0 ? Theme.warn : Theme.t3
                                VSeg {
                                    visible: veyra.fgBackendName !== "vfg"
                                    options: veyra.fgMultiplierChoices
                                    current: String(veyra.fgMultiplier)
                                    onPicked: id => veyra.fgMultiplier = parseInt(id)
                                }
                                VSelect {
                                    objectName: "list-vfg-multiplier"
                                    visible: veyra.fgBackendName === "vfg"
                                    options: veyra.fgMultiplierChoices
                                    value: String(veyra.fgMultiplier) + "X"
                                    onPicked: id => veyra.fgMultiplier = Number(id)
                                }
                            }
                            VRow {
                                label: qsTr("DLSS performance mode")
                                visible: root.stageTab === 0 && (veyra.fgBackendName === "dlss")
                                enabled: veyra.dlssgLiteAvailable
                                opacity: enabled ? 1 : 0.5
                                hint: veyra.dlssgLiteHint
                                VSwitch {
                                    objectName: "list-dlssg-lite"
                                    checked: veyra.dlssgLite
                                    onToggled: checked => veyra.dlssgLite = checked
                                }
                            }
                            VRow {
                                label: qsTr("VFG quality")
                                visible: root.stageTab === 0 && (veyra.fgBackendName === "vfg")
                                hint: qsTr("Higher quality takes longer. Mixed tiers: the middle frame of each source pair uses the first model, the others the second.")
                                VSelect {
                                    objectName: "list-vfg-quality"
                                    options: [{id:"0",label:qsTr("Low")},{id:"1",label:qsTr("Medium")},{id:"2",label:qsTr("High")},{id:"3",label:qsTr("High+Medium")},{id:"4",label:qsTr("High+Low")},{id:"5",label:qsTr("Medium+Low")}]
                                    value: options[veyra.vfgQuality].label
                                    onPicked: id => veyra.vfgQuality = Number(id)
                                }
                            }
                            VRow {
                                label: qsTr("VFG auto regulation")
                                visible: root.stageTab === 0 && (veyra.fgBackendName === "vfg")
                                enabled: veyra.vfgQuality !== 0 && veyra.fgMultiplier === 2
                                opacity: enabled ? 1 : 0.5
                                hint: qsTr("During live capture at 2X, when the current level cannot make the screen refresh, that frame pair uses the next faster level: no dropped frame and no added latency. Uses about 2 GB more VRAM; does nothing when VRAM is short")
                                VSwitch {
                                    objectName: "list-vfg-auto-regulate"
                                    checked: veyra.vfgAutoRegulate
                                    onToggled: checked => veyra.vfgAutoRegulate = checked
                                }
                            }
                            VRow {
                                label: qsTr("Strict frame pacing for files")
                                visible: root.stageTab === 1 && (veyra.sourceKind === "file")
                                hint: qsTr("Skip a group if its first generated frame would arrive late. This can reduce output FPS.")
                                VSwitch {
                                    checked: veyra.fgStrict
                                    onToggled: checked => veyra.fgStrict = checked
                                }
                            }
                            VRow {
                                objectName: "list-fg-adaptive"
                                label: qsTr("Adaptive multiplier")
                                visible: root.stageTab === 1 && (veyra.fgMultiplier > 2 && (veyra.fgBackendName === "dlss" || veyra.fgBackendName === "anr" || veyra.fgBackendName === "vfg"))
                                hint: qsTr("Treats the chosen multiplier as a ceiling and, for each pair of frames, uses the one that lands closest to the target (the output cap or the screen refresh rate) at the game's live frame rate, so the output stays even when the game dips; frame generation is not rebuilt · off by default")
                                VSwitch {
                                    objectName: "list-fg-adaptive-switch"
                                    checked: veyra.fgAdaptive
                                    onToggled: checked => veyra.fgAdaptive = checked
                                }
                            }
                            VRow {
                                objectName: "list-pacing-repair"
                                label: qsTr("Frame pacing repair")
                                visible: root.stageTab === 1 && (veyra.fgBackendName !== "xess")
                                hint: qsTr("For console games locked to 30 FPS whose frames arrive unevenly (17/50 ms in turn), puts the real frames back on an even spacing before frames are generated; it only acts on what it can confirm as uneven delivery and shows a frame at most one capture refresh later · needs automatic duplicate removal · off by default")
                                VSwitch {
                                    objectName: "list-pacing-repair-switch"
                                    checked: veyra.pacingRepair
                                    onToggled: checked => veyra.pacingRepair = checked
                                }
                            }
                            VSubGroup {
                                id: fgFlowGroup
                                objectName: "list-fg-flow-group"
                                Layout.fillWidth: true
                                visible: root.stageTab === 2
                                bare: true
                                VRow {
                                    label: qsTr("Optical flow algorithm")
                                    hint: qsTr("Shared by frame generation and NR · computed once after the input")
                                    VSelect {
                                        objectName: "list-flow-choice"
                                        options: [Support.option(veyra,"0","NVIDIA NVOF","flow0"),Support.option(veyra,"1","AMD FidelityFX","flow1")]
                                        value: options[veyra.opticalFlowChoice]?.label ?? (veyra.opticalFlowChoice === 2 ? qsTr("GPU DIS has been removed; choose again") : qsTr("Unknown configuration"))
                                        onPicked: id => veyra.setOpticalFlowChoice(Number(id))
                                    }
                                }
                                VRow {
                                    label: qsTr("Edge Aegis")
                                    hint: qsTr("For DLSS, FSR and ANR frame generation, and XeSS with the optical-flow motion source: stops the jelly at character edges, so the background no longer drags along")
                                    VSwitch {
                                        objectName: "list-edge-aegis"
                                        checked: veyra.edgeAegis
                                        onToggled: checked => veyra.edgeAegis = checked
                                    }
                                }
                                VRow {
                                    label: qsTr("AMD performance")
                                    hint: qsTr("Optical flow at half width and height: cheaper but coarser")
                                    visible: veyra.opticalFlowChoice === 1
                                    VSwitch {
                                        objectName: "list-amd-half"
                                        checked: veyra.amdFlowHalf
                                        onToggled: checked => veyra.amdFlowHalf = checked
                                    }
                                }
                                VRow {
                                    label: qsTr("Motion estimation quality")
                                    VSeg {
                                        objectName: "list-flow-quality"
                                        options: [{ id: "0", label: qsTr("Performance") }, { id: "1", label: qsTr("Balance") }, { id: "2", label: qsTr("Quality") }]
                                        current: String(veyra.flowQuality)
                                        onPicked: id => veyra.flowQuality = Number(id)
                                    }
                                }
                            }
                            DedupModeRow { id: dedupRow; visible: root.stageTab === 1; backend: veyra; namePrefix: "list" }
                            NvidiaLowLatencyEditor { visible: root.stageTab === 1; namePrefix: "list" }
                            VRow {
                                visible: root.stageTab === 1 && (!veyra.nvidiaLowLatencyAvailable)
                                label: qsTr("Low-latency queue")
                                hint: qsTr("Reduce processing queue depth")
                                VSwitch {
                                    objectName: "list-low-queue"
                                    checked: veyra.fgLowQueue
                                    onToggled: checked => veyra.fgLowQueue = checked
                                }
                            }
                        }
                    }

                    // --- 色彩 -------------------------------------------------
                    // The same real-instance editor is used by the node inspector.
                    ColourPanel {
                        id: colourPanel
                        Layout.fillWidth: true
                        visible: root.selectedStage === "color"
                        tab: root.stageTab
                        api: veyra
                    }

                    // --- 声音 -------------------------------------------------
                    ProAudioPanel {
                        id: audioCol
                        Layout.fillWidth: true
                        visible: root.selectedStage === "audio"
                    }

                    // --- 显示 -------------------------------------------------
                    ProDisplayPanel {
                        id: displayCol
                        Layout.fillWidth: true
                        visible: root.selectedStage === "present"
                    }

                    // --- input: what comes in, goes out and is shown on ------------
                    // Reported values only.
                    GridLayout {
                        id: inputPane
                        objectName: "pro-input"
                        visible: root.selectedStage === "input"
                        Layout.fillWidth: true
                        columns: width >= 760 ? 3 : width >= 460 ? 2 : 1
                        columnSpacing: 32
                        rowSpacing: 8
                        uniformCellWidths: true
                        component Fact: RowLayout {
                            property string label: ""
                            property string value: ""
                            property color valueColor: Theme.t1
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 16
                            Text { text: parent.label; color: Theme.t2; font.family: Theme.fontUi; font.pixelSize: Theme.fsField }
                            Text {
                                id: factValue
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideRight
                                text: parent.value
                                color: parent.valueColor
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fsField
                                HoverHandler { id: factHover }
                                ToolTip.visible: factHover.hovered && factValue.truncated
                                ToolTip.text: factValue.text
                            }
                        }
                        Fact { label: qsTr("Input"); value: root.inputDetail }
                        Fact { label: qsTr("Output"); value: (veyra.outputSummary || "—").replace("x", "×") }
                        Fact { label: qsTr("Color"); value: veyra.colorStatus || "—" }
                        Fact { label: qsTr("Optical flow"); value: veyra.flowBackend || qsTr("Not run") }
                        // The shown monitor: the video's while playing, otherwise the window's.
                        Fact {
                            objectName: "pro-display-hdr"
                            label: qsTr("Windows HDR")
                            value: veyra.displayHdr > 0 ? qsTr("On") : veyra.displayHdr === 0 ? qsTr("Off") : qsTr("Unknown")
                        }
                        Fact {
                            objectName: "pro-display-vrr"
                            label: qsTr("Variable refresh")
                            value: (veyra.vrrSummary || "—") + (veyra.displayRefreshHz > 0 ? " · " + veyra.displayRefreshHz.toFixed(0) + " Hz" : "")
                            valueColor: veyra.vrrState >= 4 ? Theme.ok : Theme.t1
                        }
                        // Network / server playback (#48): buffer, download speed, reconnects.
                        Fact {
                            objectName: "pro-network-summary"
                            visible: veyra.networkActive === true
                            Layout.columnSpan: inputPane.columns
                            label: qsTr("Network")
                            value: veyra.networkSummary || ""
                            valueColor: veyra.networkHolding ? Theme.warn : Theme.t1
                        }
                    }

                    // --- performance -----------------------------------------------
                    GridLayout {
                        id: perfPane
                        objectName: "pro-performance"
                        visible: root.selectedStage === "performance"
                        Layout.fillWidth: true
                        readonly property bool wide: width >= 700
                        columns: wide ? 2 : 1
                        columnSpacing: 32
                        rowSpacing: 16

                        // Per-stage GPU cost. Only stages the engine actually timed have a
                        // value, and they are not added up: nothing says they run in turn.
                        ColumnLayout {
                            id: stageMeter
                            objectName: "pro-meter-stages"
                            readonly property bool narrow: width < 360
                            Layout.fillWidth: true
                            Layout.preferredWidth: 3
                            Layout.alignment: Qt.AlignTop
                            spacing: 8
                            RowLayout {
                                Layout.fillWidth: true
                                VEyebrow { text: qsTr("GPU stages · 1 s average"); Layout.fillWidth: true; elide: Text.ElideRight }
                                Text {
                                    visible: !stageMeter.narrow && veyra.stageBudgetMs > 0
                                    text: qsTr("Budget ") + Number(veyra.stageBudgetMs || 0).toFixed(1) + qsTr(" ms / frame")
                                    color: Theme.t2
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                }
                            }
                            // One column when two complete translated readings do not fit.
                            GridLayout {
                                id: stageGrid
                                objectName: "pro-stage-grid"
                                FontMetrics { id: stageLabelMetrics; font.family: Theme.fontUi; font.pixelSize: Theme.fsBody }
                                readonly property real labelWidth: {
                                    let w = 52
                                    for (const r of root.stageRows) w = Math.max(w, Math.ceil(stageLabelMetrics.advanceWidth(r.label || "")) + 6)
                                    return w
                                }
                                readonly property real valueWidth: Math.min(120, 2 + Math.ceil(Math.max(
                                    stageLabelMetrics.advanceWidth("000.0 ms"), stageLabelMetrics.advanceWidth(qsTr("Not measured")))))
                                Layout.fillWidth: true
                                columns: stageMeter.width >= 2 * (labelWidth + valueWidth + 16) + 24 ? 2 : 1
                                rows: Math.max(1, Math.ceil(root.stageRows.length / columns))
                                flow: GridLayout.TopToBottom
                                columnSpacing: 24
                                rowSpacing: 6
                                // The model is the row count, not the list: the list is a new array on
                                // every snapshot, and a list model rebuilt the rows each time, so every
                                // bar restarted from 0 (the 0 / 5.8 / 0 / 5.8 flicker in the field).
                                Repeater {
                                    model: root.stageRows.length
                                    delegate: RowLayout {
                                        id: stageRow
                                        required property int index
                                        readonly property var reading: root.stageRows[index] || ({ label: "", ms: 0, fraction: 0, measured: false })
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        spacing: 8
                                        Text {
                                            Layout.preferredWidth: stageGrid.labelWidth
                                            elide: Text.ElideRight
                                            text: stageRow.reading.label
                                            color: Theme.t2
                                            font.family: Theme.fontUi
                                            font.pixelSize: Theme.fsBody
                                        }
                                        Rectangle {
                                            visible: !stageMeter.narrow
                                            Layout.fillWidth: true
                                            implicitHeight: 4
                                            radius: 2
                                            color: Theme.track
                                            Rectangle {
                                                objectName: "stage-bar-fill"
                                                width: Math.round(parent.width * liveFraction.value)
                                                height: parent.height
                                                radius: 2
                                                color: Theme.t1
                                                VTelemetryValue {
                                                    id: liveFraction
                                                    targetValue: Math.max(0, Math.min(1, stageRow.reading.fraction))
                                                    animate: stageRow.visible && perfPane.visible && !Theme.reduced
                                                    duration: 800
                                                }
                                            }
                                        }
                                        Item { visible: stageMeter.narrow; Layout.fillWidth: true }
                                        Text {
                                            Layout.preferredWidth: stageGrid.valueWidth
                                            horizontalAlignment: Text.AlignRight
                                            elide: Text.ElideRight
                                            text: stageRow.reading.measured ? stageRow.reading.ms.toFixed(1) + " ms" : qsTr("Not measured")
                                            color: stageRow.reading.measured ? Theme.t1 : Theme.t3
                                            font.family: Theme.fontUi
                                            font.pixelSize: Theme.fsBody
                                            HoverHandler { id: stageValueHover }
                                            ToolTip.visible: stageValueHover.hovered && stageRow.reading.measured
                                            ToolTip.text: qsTr("Average ") + Number(stageRow.reading.ms).toFixed(2) + " ms · P95 "
                                                          + Number(stageRow.reading.p95 || 0).toFixed(2) + qsTr(" ms (last second)")
                                        }
                                    }
                                }
                            }
                        }

                        // Pacing.
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 2
                            Layout.alignment: Qt.AlignTop
                            spacing: 8
                            // Submit interval over the last 12 s; the dashed line is the frame budget.
                            Canvas {
                                id: spark
                                objectName: "fps-sparkline"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                // Only while shown: the list is new on every snapshot.
                                readonly property var points: perfPane.visible ? veyra.frameTimes : []
                                readonly property bool themeDark: Theme.dark
                                onPointsChanged: requestPaint()
                                onWidthChanged: requestPaint()
                                onThemeDarkChanged: requestPaint()
                                onPaint: {
                                    const g = getContext("2d"); g.reset()
                                    const pts = points || []
                                    const budget = veyra.stageBudgetMs
                                    if (pts.length < 2) return
                                    let lo = budget > 0 ? budget : pts[0], hi = lo
                                    for (const v of pts) { lo = Math.min(lo, v); hi = Math.max(hi, v) }
                                    const pad = Math.max(0.5, (hi - lo) * 0.2); lo -= pad; hi += pad
                                    const y = v => height - 2 - (v - lo) / (hi - lo) * (height - 4)
                                    if (budget > 0) {
                                        g.strokeStyle = Theme.stroke2; g.lineWidth = 1; g.setLineDash([3, 3])
                                        g.beginPath(); g.moveTo(0, y(budget)); g.lineTo(width, y(budget)); g.stroke(); g.setLineDash([])
                                    }
                                    const x = i => i / 47 * width + (48 - pts.length) / 47 * width
                                    g.beginPath(); pts.forEach((v, i) => i ? g.lineTo(x(i), y(v)) : g.moveTo(x(i), y(v)))
                                    g.strokeStyle = Theme.t1; g.lineWidth = 1.5; g.stroke()
                                }
                            }
                            Fact {
                                label: qsTr("Waiting to present in-process")
                                value: veyra.queuedFramesKnown ? veyra.queuedFrames.toFixed(0) + qsTr(" frames") : qsTr("N/A")
                            }
                            Fact { label: qsTr("Skipped source frames"); value: String(veyra.skippedFrames ?? "—") }
                            StatusSummary { Layout.fillWidth: true }
                            Text {
                                objectName: "pro-inspector-status"
                                Layout.fillWidth: true
                                text: veyra.statusText
                                color: Theme.t2
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fsSmall
                                wrapMode: Text.Wrap
                            }
                        }
                    }
            }
        }
    }

    // --- side panel: the chain, audio, frame rate and load --------------------
    // It can be widened by dragging the gap between it and the player (field
    // request 2026-10-05); the width is remembered, and a double click returns to
    // 376px. It never goes narrower, and the player keeps at least 640px.
    readonly property real inspectorMax: Math.max(376, root.width - 3 * Theme.gap - 640)
    property real inspectorDrag: -1
    readonly property real inspectorWidth: Math.max(376, Math.min(inspectorMax,
        inspectorDrag >= 0 ? inspectorDrag : Number((veyra.preferences || ({})).listInspectorWidth || 376)))
    MouseArea {
        id: inspectorSplit
        objectName: "pro-inspector-split"
        visible: !root.overlay
        x: insp.x - width
        y: insp.y
        width: Theme.gap
        height: insp.height
        cursorShape: Qt.SplitHCursor
        hoverEnabled: true
        preventStealing: true
        property real pressX: 0
        property real pressWidth: 0
        onPressed: mouse => {
            pressX = mapToItem(root, mouse.x, 0).x
            pressWidth = root.inspectorWidth
            root.inspectorDrag = pressWidth
        }
        onPositionChanged: mouse => {
            if (!pressed) return
            root.inspectorDrag = Math.max(376, Math.min(root.inspectorMax, pressWidth - (mapToItem(root, mouse.x, 0).x - pressX)))
        }
        onReleased: {
            const width = Math.round(root.inspectorWidth)
            root.inspectorDrag = -1
            veyra.setPreference("listInspectorWidth", width)
        }
        onCanceled: root.inspectorDrag = -1
        onDoubleClicked: veyra.setPreference("listInspectorWidth", 376)
        // A hairline handle while the pointer is on the gap.
        Rectangle {
            anchors.centerIn: parent
            width: 3
            height: 36
            radius: 1.5
            color: inspectorSplit.pressed ? Theme.t1 : Theme.wireIdle
            opacity: inspectorSplit.containsMouse || inspectorSplit.pressed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.d(150) } }
        }
        // Beside the pointer: the attached tip sat at the top of this full-height strip.
        ToolTip {
            visible: inspectorSplit.containsMouse && !inspectorSplit.pressed
            delay: 600
            x: -implicitWidth - 6
            y: inspectorSplit.mouseY + 16
            text: qsTr("Drag to resize the settings panel · double-click to reset")
        }
    }
    Rectangle {
        id: insp
        objectName: "pro-inspector"
        readonly property bool videoCover: root.overlay
        property real coverRadius: radius
        x: root.sideX
        y: root.sideY
        width: root.sideWidth
        height: root.sideHeight
        radius: Theme.rCard
        color: Theme.card
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }

        Item {
            id: sideHead
            width: parent.width
            height: 56
            Text {
                id: sideTitle
                anchors.left: parent.left
                anchors.leftMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Processing")
                color: Theme.t1
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsH2
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                VButton {
                    id: presetBtn
                    objectName: "pro-preset"
                    ghost: true
                    trailingIcon: "down"
                    fontSize: Theme.fsField
                    text: qsTr("Preset: ") + (veyra.currentPresetName || "")
                    tip: text
                    maxTextWidth: Math.max(60, insp.width - sideTitle.width - 2 * 34 - Theme.pad - 60)
                    onClicked: presetMenu.openAt(this, "down")
                }
                // Choosing 节点 asks first, because switching rebuilds the whole
                // processing chain (design note: 切换需要确认，会重建处理链).
                VButton {
                    objectName: "pro-mode-switch"
                    icon: true; ghost: true
                    iconName: "nodes"
                    tip: qsTr("Node mode")
                    Accessible.name: tip
                    onClicked: {
                        if (veyra.nodeMode === 1) { root.requestPage("node"); return }
                        switchDialog.targetMode = 1
                        switchDialog.open()
                    }
                }
                VButton {
                    objectName: "pro-theme"
                    icon: true; ghost: true
                    tip: qsTr("Dark theme")
                    Accessible.name: tip
                    onClicked: veyra.setPreference("palette", Theme.dark ? "classic" : "dusk")
                    // A circle, half of it filled.
                    Rectangle {
                        id: themeRing
                        anchors.centerIn: parent
                        width: 16; height: 16; radius: 8
                        color: "transparent"
                        border.width: 1.6
                        border.color: parent.ink
                        Item {
                            x: 8; width: 8; height: 16
                            clip: true
                            Rectangle { x: -8; width: 16; height: 16; radius: 8; color: themeRing.border.color }
                        }
                    }
                }
            }
        }

        Flickable {
            id: chainFlick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: sideHead.bottom
            anchors.bottom: problem.visible ? problem.top : budget.visible ? budget.top : parent.bottom
            contentHeight: chainView.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: VScrollBar { }
            ProChain {
                id: chainView
                objectName: "pro-chain"
                width: chainFlick.width
                height: implicitHeight
                stages: root.stages
                beside: ["audio"]
                info: root.stageInfo
                selected: root.selectedStage
                live: veyra.hasSource === true && veyra.failed !== true
                // From the space the page gives, never from this panel's own height.
                rowHeight: root.stackedSide ? root.stackedRow : Math.max(40, Math.min(52, Math.floor(
                    (root.sideSpace - sideHead.height - budget.implicitHeight - 16) / (root.stages.length + 1))))
                onPicked: stage => root.selectStage(stage)
                onToggled: (stage, on) => root.toggleStage(stage, on)
                onAdded: stage => root.addStage(stage)
            }
        }
        // Only when something is wrong; the full status is under 帧率与节奏.
        RowLayout {
            id: problem
            visible: veyra.failed === true || veyra.captureRecovering === true
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: budget.visible ? budget.top : parent.bottom
            anchors.leftMargin: Theme.pad
            anchors.rightMargin: Theme.pad
            spacing: 10
            VDot { Layout.alignment: Qt.AlignTop; Layout.topMargin: 6; warn: !veyra.failed; err: veyra.failed === true }
            Text {
                Layout.fillWidth: true
                text: veyra.statusText
                color: veyra.failed ? Theme.err : Theme.warn
                font.family: Theme.fontUi
                font.pixelSize: 13
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }
        }
        ProBudget {
            id: budget
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            // A short window keeps the room for the chain.
            visible: !root.stackedSide || insp.height >= 280
            compact: root.stackedSide
            current: root.selectedStage === "performance"
            onPicked: root.selectStage("performance")
        }
    }

    // Test hook (--menu, motion probe "menu"): open a header menu from its button.
    function openTestMenu(name) {
        if (name === "source") sourceMenu.openAt(sourceBtn, "down")
        else if (name === "preset") presetMenu.openAt(presetBtn, "down")
    }
    readonly property real testMenuScale: sourceMenu.motionScale

    // The pill's 字幕 / 音轨 menus, for the video bar's buttons.
    VMenu {
        id: proCcMenu
        title: qsTr("Subtitles")
        items: [{ label: qsTr("Off", "off"), checked: veyra.subtitlePrimary < 0, track: -1 }]
            .concat(veyra.subtitleTracks.map(t => ({ label: t.label, note: t.note, track: t.index,
                                                     disabled: !t.usable, checked: t.index === veyra.subtitlePrimary })))
            .concat([{ label: qsTr("Load external subtitles…"), icon: "import", act: "load" },
                     { sep: true },
                     { label: qsTr("Subtitle settings…"), note: qsTr("Font, size, outline, position, delay"), icon: "type", act: "dlg" },
                     { label: qsTr("Live translation settings…"), icon: "type", act: "translation" }])
        onPicked: (i, o) => {
            if (o.act === "load") veyra.loadSubtitleDialog()
            else if (o.act === "dlg") root.requestDialog("subtitle")
            else if (o.act === "translation") root.requestDialog("translation")
            else if (o.track !== undefined) veyra.subtitlePrimary = o.track
        }
    }
    PlayerAudioMenu {
        id: proAudioMenu
        objectName: "pro-audio-menu"
        backend: veyra
        onSettingsRequested: root.requestDialog("audio")
    }
    // pages-pro.js data-srcbtn: the open source first (checked), then the ways in.
    VMenu {
        id: sourceMenu
        title: qsTr("Source")
        items: (veyra.sourceName.length > 0
                ? [{ label: (veyra.isCapture ? qsTr("Capture card · ") : "") + veyra.sourceName, note: veyra.sourceSummary,
                     checked: true, icon: "video", act: "" }] : [])
            .concat([{ label: qsTr("Open file…"), icon: "folder", act: "file" },
                { label: qsTr("Open media URL…"), icon: "cast", act: "network" },
                     { label: qsTr("PS5 streaming…"), icon: "gamepad", act: "ps5" },
                     { label: qsTr("PC streaming…"), icon: "cast", act: "moonlight" },
                     { label: qsTr("Xbox streaming…"), icon: "gamepad", act: "xbox" },
                     { label: qsTr("Screen capture…"), icon: "monitor", act: "screen" },
                     { sep: true },
                     { label: qsTr("Capture card settings…"), icon: "settings", act: "capture" }])
        onPicked: (i, o) => {
            if (o.act === "file") veyra.openFileDialog()
            else if (o.act === "network") veyra.openNetworkDialog()
            else if (o.act === "ps5") veyra.openPs5Dialog()
            else if (o.act === "moonlight") veyra.openMoonlightDialog()
            else if (o.act === "xbox") veyra.openXboxDialog()
            else if (o.act === "screen") veyra.openScreenCaptureDialog()
            else if (o.act === "capture") veyra.openCaptureDialog()
        }
    }
    // The design puts 另存为 / 管理 in the professional page's preset menu.
    // presets.js VY.presetMenu(app, anchor, 'list').
    VMenu {
        id: presetMenu
        title: veyra.nodeMode === 1 ? qsTr("Node presets") : qsTr("List presets")
        items: veyra.presets.filter(p => p.nodeMode === (veyra.nodeMode === 1))
            .map(p => ({ label: p.name, note: p.note, checked: p.name === veyra.currentPresetName,
                         tag: p.builtin ? qsTr("Built-in") : "", preset: p.index }))
            .concat([{ sep: true },
                     { label: qsTr("Save the current settings as a preset…"), icon: "plus", act: "save" },
                     { label: qsTr("Manage presets…"), note: qsTr("Rename · copy · delete"), icon: "settings", act: "manage" },
                     { sep: true },
                     { label: qsTr("Reset this page"), icon: "reset", act: "reset" }])
        onPicked: (i, o) => {
            if (o.act === "reset") veyra.resetCurrentPage()
            else if (o.act) root.requestDialog(o.act)
            else veyra.applyPresetIndex(o.preset)
        }
    }

    // pages-pro.js layer "更多": copy as a new layer, back to defaults, remove.
    VMenu {
        id: nrLayerMenu
        objectName: "nr-layer-menu"
        property Item layer: null
        title: layer ? qsTr("NR layer ") + layer.layerNumber : ""
        items: layer ? [
            { label: qsTr("Copy as a new layer"), icon: "dup", act: "dup", disabled: veyra.nrLayers.length >= 4 },
            { label: qsTr("Reset to default"), icon: "reset", act: "reset" },
            { label: qsTr("Delete this layer"), icon: "trash", act: "del", disabled: veyra.nrLayers.length <= 1 }
        ] : []
        onPicked: (i, o) => {
            const card = layer
            if (!card) return
            const nodeIndex = card.layerData.index
            if (o.act === "dup") { root.markPop(card.layerNumber + 1); root.selectedEffect = veyra.duplicateNrLayer(nodeIndex) }
            else if (o.act === "reset") veyra.resetNrLayer(nodeIndex)
            else if (o.act === "del") card.bye(() => veyra.removeEffect(nodeIndex))
        }
    }

    // A beauty layer's "更多": copy, move within the group, back to defaults, remove.
    VMenu {
        id: beautyLayerMenu
        objectName: "beauty-layer-menu"
        property Item layer: null
        title: layer ? qsTr("Beauty layer ") + layer.layerNumber : ""
        items: layer ? [
            { label: qsTr("Copy as a new layer"), icon: "dup", act: "dup", disabled: veyra.beautyLayers.length >= 6 },
            { label: qsTr("Move up"), icon: "left", act: "up", disabled: layer.layerNumber <= 1 },
            { label: qsTr("Move down"), icon: "right", act: "down", disabled: layer.layerNumber >= veyra.beautyLayers.length },
            { label: qsTr("Reset to default"), icon: "reset", act: "reset" },
            { label: qsTr("Delete this layer"), icon: "trash", act: "del" }
        ] : []
        onPicked: (i, o) => {
            const card = layer
            if (!card) return
            const nodeIndex = card.layerData.index
            if (o.act === "dup") { root.markBeautyPop(card.layerNumber + 1); root.selectedEffect = veyra.duplicateBeautyLayer(nodeIndex) }
            else if (o.act === "up") veyra.moveBeautyLayer(nodeIndex, -1)
            else if (o.act === "down") veyra.moveBeautyLayer(nodeIndex, 1)
            else if (o.act === "reset") veyra.resetBeautyLayer(nodeIndex)
            // Let the model remove the card only after acceptance; a fade also
            // hides a retained layer when the engine refuses deletion.
            else if (o.act === "del") veyra.removeEffect(nodeIndex)
        }
    }

    // presets.js DIALOGS.toNode / toList: the two modes side by side, then what
    // switching means. Independent configurations; the node canvas starts empty
    // the first time and keeps its chain afterwards.
    component ModeCard: Rectangle {
        id: mc
        property string glyph: ""
        property string heading: ""
        property string detail: ""
        property string tag: ""
        property bool active: false
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: modeCol.implicitHeight + 24
        radius: 12
        color: active ? Theme.card3 : Theme.card2
        border.width: 1
        border.color: active ? Theme.t1 : Theme.stroke
        ColumnLayout {
            id: modeCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 6
            Rectangle {
                implicitWidth: 28; implicitHeight: 28; radius: 8
                color: Theme.wash(0.06)
                VIcon { anchors.centerIn: parent; name: mc.glyph; size: 14 }
            }
            Text {
                text: mc.heading
                color: Theme.t1
                font.family: Theme.fontUi; font.pixelSize: 13
                font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
            }
            Text {
                Layout.fillWidth: true
                text: mc.detail
                color: Theme.t3
                font.family: Theme.fontUi; font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
            VTag { text: mc.tag; kind: mc.active ? "acc" : "" }
        }
    }
    component Bullet: RowLayout {
        id: bl
        property string text: ""
        Layout.fillWidth: true
        spacing: 8
        Rectangle { Layout.alignment: Qt.AlignTop; Layout.topMargin: 7; implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.t3 }
        Text {
            Layout.fillWidth: true
            text: bl.text
            color: Theme.t2
            font.family: Theme.fontUi; font.pixelSize: 12
            wrapMode: Text.WordWrap
            lineHeight: 1.25
        }
    }

    VConfirm {
        id: switchDialog
        property int targetMode: 1
        objectName: "node-switch-dialog"
        cardWidth: targetMode === 1 ? 560 : 480
        glyph: targetMode === 1 ? "nodes" : "list"
        title: targetMode === 1 ? qsTr("Switch to node mode?") : qsTr("Switch back to list mode?")
        acceptText: targetMode === 1 ? qsTr("Switch to node mode") : qsTr("Switch to list mode")
        acceptIcon: targetMode === 1 ? "nodes" : "list"
        RowLayout {
            objectName: "node-switch-cards"
            visible: switchDialog.targetMode === 1
            Layout.fillWidth: true
            spacing: 8
            ModeCard {
                glyph: "list"
                heading: qsTr("List mode")
                detail: qsTr("Fixed order: super resolution → NR → protection → HDR → frame generation")
                tag: qsTr("Current · settings are kept as they are")
            }
            VIcon { name: "right"; color: Theme.t3 }
            ModeCard {
                glyph: "nodes"
                heading: qsTr("Node mode")
                detail: qsTr("Arrange nodes freely; they run in link order")
                tag: qsTr("Starts as an empty canvas the first time; after that the last node chain is kept")
                active: true
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Bullet { visible: switchDialog.targetMode === 1; text: qsTr("The two modes keep their settings and presets completely separate; switching back to list restores the list's own settings.") }
            Bullet { visible: switchDialog.targetMode === 1; text: qsTr("Switching rebuilds the processing chain; the picture may pause for a few hundred milliseconds.") }
            Bullet { visible: switchDialog.targetMode === 1; text: qsTr("Node mode really runs in link order; offline export supports list mode only.") }
            Bullet { visible: switchDialog.targetMode === 0; text: qsTr("Back to list mode, restoring the list's previous settings and presets.") }
            Bullet { visible: switchDialog.targetMode === 0; text: qsTr("The node chain is kept and used again the next time you switch to node mode.") }
            Bullet { visible: switchDialog.targetMode === 0; text: qsTr("Switching rebuilds the processing chain; the picture may pause for a few hundred milliseconds.") }
        }
        onAccepted: {
            veyra.nodeMode = targetMode
            if (veyra.nodeMode === targetMode) root.requestPage(targetMode === 1 ? "node" : "pro")
        }
    }

    // [data-in] entrance order from pages-pro.js.
    VRise { id: playerRise; target: vwrap; d: 0 }
    readonly property alias probeRise: playerRise
    VRise { target: settingsPanel; d: 1 }
    VRise { target: insp; d: 2 }
}
