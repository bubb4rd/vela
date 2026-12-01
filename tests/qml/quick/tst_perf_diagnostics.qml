import QtQuick
import QtTest
import Veyra

// 性能诊断 dialog against a scripted veyra.perfDiagnostics: start, recording,
// result with three findings, dismiss. Screenshots go to the working folder.
Item {
    id: root
    width: 720; height: 640
    QtObject {
        id: veyra
        property var perfDiagnostics: QtObject {
            property string state: "idle"
            property int elapsedSeconds: 0
            property int durationSeconds: 0
            property int marks: 0
            property string message: ""
            property var findings: []
            property string headline: ""
            property string folder: ""
            property string zipPath: ""
            property string outputRoot: "C:\\Users\\%USERNAME%\\Videos\\Veyra\\Diagnostics"
            property bool analyzerAvailable: true
            property int startedMinutes: 0
            property int markCalls: 0
            property bool dismissed: false
            function start(minutes) { startedMinutes = minutes; state = "recording"; durationSeconds = minutes * 60; return true }
            function stop() { state = "analyzing" }
            function mark() { ++markCalls; ++marks }
            function openReport() { }
            function openFolder() { }
            function copyPath() { }
            function dismiss() { dismissed = true; state = "idle" }
        }
        function logUi(category, text) { }
    }
    PerfDiagnosticsDialog { id: dialog }

    function byText(item, text) {
        if (!item) return null
        if (item.text === text && item.visible) return item
        for (const child of item.children || []) {
            const found = byText(child, text)
            if (found) return found
        }
        return null
    }
    function save(name) {
        const image = testCase.grabImage(dialog.contentItem)
        image.save("perf-diagnostics-" + name + ".png")
    }

    TestCase {
        id: testCase
        name: "PerfDiagnostics"
        when: windowShown
        function test_flow() {
            const d = veyra.perfDiagnostics
            dialog.open()
            tryCompare(dialog, "opened", true)
            wait(300)
            const start = root.byText(dialog.contentItem, "Start diagnostics")
            verify(start !== null, "start button")
            verify(root.byText(dialog.contentItem, "5 min") !== null, "duration choices")
            root.save("idle")
            mouseClick(start, start.width / 2, start.height / 2)
            compare(d.startedMinutes, 5)
            tryCompare(dialog, "opened", false)

            d.elapsedSeconds = 65
            dialog.open()
            tryCompare(dialog, "opened", true)
            wait(300)
            verify(root.byText(dialog.contentItem, "Recording 01:05 / 05:00") !== null, "recording clock")
            const mark = root.byText(dialog.contentItem, "Mark")
            verify(mark !== null)
            mouseClick(mark, mark.width / 2, mark.height / 2)
            compare(d.markCalls, 1)
            root.save("recording")

            d.state = "done"
            d.headline = "Average 59.8 fps · slowest 1% average 57.1 fps · 3 stutters"
            d.zipPath = "C:\\Users\\%USERNAME%\\Videos\\Veyra\\Diagnostics\\Veyra-diagnostics_2026-11-27_1530.zip"
            d.findings = [
                { id: "R1", severity: "high", title: "NVIDIA Smooth Motion is acting on Veyra", advice: "Turn off Smooth Motion for Veyra in NVIDIA App.", evidence: "NvPresent64.dll is loaded" },
                { id: "R9", severity: "medium", title: "Frame generation exceeds the GPU budget", advice: "Lower the frame generation tier.", evidence: "Frame pairs rejected: 126/771" },
                { id: "R14", severity: "info", title: "The picture is composed by the system (windowed)", advice: "Full screen can cut delay by about one frame.", evidence: "" }
            ]
            wait(300)
            verify(root.byText(dialog.contentItem, "Open report") !== null, "open report")
            verify(root.byText(dialog.contentItem, "Frame generation exceeds the GPU budget") !== null, "finding shown")
            root.save("done")
            const done = root.byText(dialog.contentItem, "Done")
            mouseClick(done, done.width / 2, done.height / 2)
            verify(d.dismissed)
            tryCompare(dialog, "opened", false)
        }
    }
}
