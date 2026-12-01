import QtQuick
import QtQuick.Layouts
import QtTest
import Veyra
import VeyraTest 1.0

// The Vela design: saved palette ids, contrast, the settings grid and the chain.
Item {
    id: fixture
    width: 1440; height: 900

    QtObject {
        id: backend
        property var nodes: []
        property var chain: nodes
        property var calls: []
        property var preferences: ({})
        property var nrLayers: [{index:3,enabled:false,intensity:1,sizePolicy:0}]
        property var beautyLayers: []
        property bool beautyAnyEnabled: false
        property bool nrAnyEnabled: false
        property bool lowLatency: false
        property bool smartSrRunning: false
        property bool srEnabled: false
        property bool fgEnabled: false
        property bool hasSource: true
        property int nodeMode: 0
        property int fgMultiplier: 2
        property var beautyDetection: ({quality:1,maxFaces:4,stability:.5})
        property string beautyStatus: ""
        property var nodeTimings: ({})
        property var nrParams: ({})
        property var effectCatalog: []
        property var stageTimings: [{label:"Input",ms:.4,fraction:.01,measured:true},{label:"Present",ms:0,fraction:0,measured:false}]
        property var fgBackendChoices: [{id:"vfg",label:"NVIDIA VFG"}]
        property var gpuMonitorChoices: []
        property var protectionState: ({enabled:false,regions:[],feather:2})
        property var exclusionState: ({enabled:false,regions:[],feather:2})
        property string sourceTitle: "clip.mp4"
        property string sourceKind: "file"
        property string chainError: ""
        property string fgBackendName: "vfg"
        property string fgProviderText: ""
        property string nrReuseStatus: ""
        property int nrReuseMode: 0
        property bool chainValid: true
        property bool chainTotalMsKnown: false
        property real chainTotalMs: 0
        property real stageBudgetMs: 33.3
        function setAllNrEnabled(on) { calls = calls.concat(["nr:" + on]) }
        function addEffect(type) { calls = calls.concat(["add:" + type]); return 1 }
        function effectAvailability(id) { return {available:true,reason:""} }
        function observeHdrCoverage(on) {}
        function colourMetadata(id) { return {} }
        function nrAutoSelectionReason(index) { return "" }
        function srAlgorithmOf(quality) { return "rtx" }
        function srTierOf(quality) { return 1 }
        function srTierChoices(quality) { return [{id:"1",label:"Medium"}] }
        function srQualityLabel(quality, full) { return "Medium" }
        function logUi(category, text) {}
    }
    ProPage {
        id: page
        property var veyra: backend
        parent: fixture; width: fixture.width; height: fixture.height; visible: true; enabled: true
    }
    ColumnLayout {
        id: holder
        width: 1000
        VFields {
            id: fields
            Layout.fillWidth: true
            VRow { id: first; label: "First"; hint: "A hint"; VSelect { id: select; options: [{id:"1",label:"One"}]; value: "One" } }
            VRow { id: second; label: "Second"; VSwitch {} }
            Text { id: note; Layout.fillWidth: true; text: "A note takes a whole line" }
            VRow { id: third; label: "Third"; VSeg { options: [{id:"a",label:"A"},{id:"b",label:"B"}]; current: "a" } }
        }
    }

    TestCase {
        name: "Vela"
        when: windowShown
        function initTestCase() { Theme.reduced = true; wait(80) }
        function cleanupTestCase() { Theme.reduced = false; Theme.paletteName = "classic"; Theme.accentName = "orange" }
        function init() {
            backend.nodes = []
            backend.calls = []
            backend.nodeMode = 0
            backend.nrAnyEnabled = false
            backend.lowLatency = false
            backend.smartSrRunning = false
            backend.srEnabled = false
            backend.fgEnabled = false
            backend.chainTotalMsKnown = false
            Theme.paletteName = "classic"
            Theme.accentName = "orange"
        }

        // Preferences.cpp stores only these two ids; an unset one is Light.
        function test_saved_palette_ids() {
            compare(Theme.dark, false)
            Theme.paletteName = "dusk"
            compare(Theme.dark, true)
            compare(String(Theme.player), "#0f0f0f")
            Theme.paletteName = "classic"
            compare(Theme.dark, false)
            compare(String(Theme.player), "#0f0f0f")
        }

        function luminance(c) {
            const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
            return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
        }
        function contrast(a, b) {
            const x = luminance(a), y = luminance(b)
            return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
        }
        function test_text_contrast_data() {
            return [{tag:"light",palette:"classic",accent:"orange"},{tag:"dark",palette:"dusk",accent:"orange"},
                    {tag:"light ink",palette:"classic",accent:"white"},{tag:"dark ink",palette:"dusk",accent:"white"}]
        }
        function test_text_contrast(data) {
            Theme.paletteName = data.palette
            Theme.accentName = data.accent
            for (const ink of ["t1", "t2", "t3", "accentText", "ok", "warn", "err"])
                for (const surface of ["card", "card2", "card3"]) {
                    const ratio = contrast(Theme[ink], Theme[surface])
                    verify(ratio >= 4.5, ink + " on " + surface + " is " + ratio.toFixed(2))
                }
            for (const ink of ["playerT1", "playerT2", "playerT3", "playerWarn", "playerOk", "playerErr"])
                verify(contrast(Theme[ink], Theme.player) >= 4.5, ink)
        }

        function test_settings_grid_follows_its_width() {
            holder.width = 1000
            tryCompare(fields, "fieldColumns", 4)
            tryCompare(fields, "width", 1000)
            compare(fields.fieldWidth, 232)
            tryCompare(second, "x", 256)
            compare(first.y, 0)
            compare(second.y, 0)
            compare(select.width, 232)
            verify(findChild(first, "vrow-hint").visible)
            tryCompare(note, "width", 1000)
            // A line with one field keeps its column.
            compare(third.x, 0)
            compare(third.width, 232)
            // Back to one column, inside the narrower panel, and wide again.
            holder.width = 340
            tryCompare(fields, "fieldColumns", 1)
            tryCompare(fields, "width", 340)
            tryCompare(first, "width", 340)
            verify(second.y > first.y)
            compare(select.width, select.implicitWidth)
            verify(!findChild(first, "vrow-hint").visible)
            holder.width = 1000
            tryCompare(second, "x", 256)
        }

        // compileChainExecutionPlan in src/engine/EffectChain.cpp, list mode.
        function test_route_is_the_engine_order_data() {
            return [
                {tag:"plain", nr:false, nrFirst:false, smart:false,
                 order:"input video-denoise color aa sr nr protection beauty video-hdr frame-generation present"},
                {tag:"nr", nr:true, nrFirst:false, smart:false,
                 order:"input video-denoise color sr nr protection beauty aa video-hdr frame-generation present"},
                {tag:"nr first", nr:true, nrFirst:true, smart:false,
                 order:"input video-denoise color nr protection beauty aa sr video-hdr frame-generation present"},
                {tag:"nr first without nr", nr:false, nrFirst:true, smart:false,
                 order:"input video-denoise color aa sr nr protection beauty video-hdr frame-generation present"},
                {tag:"smart sr", nr:false, nrFirst:false, smart:true,
                 order:"input video-denoise color sr nr protection beauty aa video-hdr frame-generation present"}]
        }
        function test_route_is_the_engine_order(data) {
            backend.nrAnyEnabled = data.nr
            backend.lowLatency = data.nrFirst
            backend.smartSrRunning = data.smart
            compare(page.route, data.order)
        }
        function test_conditional_stages_take_their_engine_place() {
            backend.nodes = [{index:0,type:"nr-stabilizer",label:"Stabilizer",enabled:true},
                             {index:1,type:"exclusion",label:"Exclusion",enabled:true}]
            compare(page.route, "input video-denoise color aa sr nr protection nr-stabilizer beauty video-hdr exclusion frame-generation present")
            // Both are set inside another stage.
            page.selectStage("exclusion")
            compare(page.selectedStage, "frame-generation")
            compare(page.stageTab, 3)
            page.selectStage("nr-stabilizer")
            compare(page.selectedStage, "nr")
        }

        function test_wire_goes_through_stages_that_are_on() {
            const chain = findChild(page, "pro-chain")
            const at = stage => chain.toXs[page.stages.indexOf(stage)]
            compare(at("input"), chain.onX)
            compare(at("sr"), chain.offX)
            compare(at("present"), chain.onX)
            backend.srEnabled = true
            compare(at("sr"), chain.onX)
            compare(at("frame-generation"), chain.offX)
            backend.srEnabled = false
            compare(at("sr"), chain.offX)
            // Audio is listed under the chain but the signal does not run through it.
            compare(chain.toXs.length, page.stages.length)
            verify(findChild(chain, "pro-stage-audio") !== null)
        }

        function test_chain_selects_and_switches() {
            mouseClick(findChild(page, "pro-stage-video-hdr"), 20, 20)
            compare(page.selectedStage, "video-hdr")
            compare(page.tab, "quality")
            mouseClick(findChild(page, "pro-stage-switch-nr"))
            compare(backend.calls, ["nr:true"])
            // The switch does not change which settings are open.
            compare(page.selectedStage, "video-hdr")
            const row = findChild(page, "pro-stage-color")
            row.forceActiveFocus()
            keyClick(Qt.Key_Return)
            compare(page.selectedStage, "color")
            // With no beauty layer there is nothing to switch on, only to add.
            verify(!findChild(page, "pro-stage-switch-beauty").visible)
            mouseClick(findChild(page, "pro-stage-add-beauty"))
            compare(backend.calls, ["nr:true", "add:beauty"])
            compare(page.selectedStage, "beauty")
        }
        function test_older_tab_names_still_select() {
            page.tab = "fg"
            compare(page.selectedStage, "frame-generation")
            page.tab = "display"
            compare(page.selectedStage, "present")
            page.tab = "quality"
            compare(page.selectedStage, "sr")
            page.selectStage("performance")
            compare(page.tab, "")
            page.tab = "quality"
            compare(page.selectedStage, "sr")
        }

        function test_unmeasured_is_never_zero() {
            compare(findChild(page, "pro-stage-note-input").text, "0.4 ms")
            compare(findChild(page, "pro-stage-note-present").text, "")
            verify(findChild(page, "pro-load").text.endsWith("—"))
            backend.chainTotalMs = 33.3 * 0.86
            backend.chainTotalMsKnown = true
            verify(findChild(page, "pro-load").text.endsWith("86%"))
        }

        function test_settings_stay_reachable_in_short_windows() {
            compare(page.stackedSide, false)
            // One-line bars (100) + picture (80) + gap (8) + settings (168) need 356; this has 324.
            page.height = 340
            compare(page.stackedSide, true)
            const settings = findChild(page, "pro-settings"), side = findChild(page, "pro-inspector")
            compare(settings.x, side.x)
            verify(settings.y >= side.y + side.height)
            verify(settings.y + settings.height <= page.height)
            verify(settings.height >= 130)
            page.height = fixture.height
            compare(page.stackedSide, false)
        }
    }
}
