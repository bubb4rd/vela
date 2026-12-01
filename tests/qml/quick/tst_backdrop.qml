import QtQuick
import QtTest
import Veyra

Item {
    width: 400; height: 240
    VBackdrop { id: backdrop; anchors.fill: parent }
    TestCase {
        name: "SoftwareBackdrop"
        when: windowShown
        function cleanupTestCase() { Theme.paletteName="classic" }
        function test_opaque_background_data() { return [{tag:"light",palette:"classic",value:218},{tag:"dark",palette:"dusk",value:12}] }
        function test_opaque_background(data) {
            Theme.paletteName=data.palette
            waitForRendering(backdrop)
            const shot=grabImage(backdrop)
            compare(shot.alpha(200,120),255)
            compare(shot.red(200,120),data.value)
            compare(shot.green(200,120),data.value)
            compare(shot.blue(200,120),data.value)
        }
    }
}
