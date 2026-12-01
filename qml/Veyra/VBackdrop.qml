import QtQuick

// The window behind the panels: one flat neutral, so nothing tints how the
// picture looks. A Rectangle draws the same in the GPU and software renderers.
Rectangle {
    property color strokeColor: Theme.wash(0.14)
    radius: Theme.rWindow
    color: Theme.bgOuter
    border.width: 1
    border.color: strokeColor
}
