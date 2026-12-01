import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Rectangle {
    id: tag
    property string text: ""
    property string kind: ""   // "" | "exp" | "acc" | "warn" | "ok"
    property bool elideText: false
    // On the player, which stays dark in both themes.
    property bool onPlayer: false
    implicitWidth: tagText.implicitWidth + 16
    implicitHeight: Theme.tagHeight
    radius: 6
    color: kind === "exp" ? Theme.expSoft
         : kind === "acc" ? Theme.accentSoft
         : kind === "warn" ? Theme.warnGlow
         : kind === "ok" ? Theme.okGlow
         : onPlayer ? Theme.playerHover : Theme.card3
    Text {
        id: tagText
        anchors.centerIn: parent
        text: tag.text
        width: tag.elideText ? Math.max(0, Math.min(implicitWidth, tag.width - 16)) : implicitWidth
        elide: tag.elideText ? Text.ElideRight : Text.ElideNone
        color: tag.kind === "exp" ? Theme.exp
             : tag.kind === "acc" ? Theme.accentText
             : tag.kind === "warn" ? Theme.warn
             : tag.kind === "ok" ? Theme.ok
             : tag.onPlayer ? Theme.playerT2 : Theme.t2
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsSmall
        font.weight: Font.DemiBold; font.variableAxes: Theme.axesDemiBold
    }
}
