// The Vela brand mark: swept sail silhouette with amber-to-vermilion gradient
// matching Frame 55 and the traced Vela brand assets. Drawn on Canvas so it stays
// crisp under software UI rendering at every scale; assets/veyra.ico and
// veyra-app-icon.png use the same geometry (tools/qt_probe/make-vela-icon.py).
import QtQuick

Canvas {
    id: mark
    property real size: 24
    // Kept for callers on dark player surfaces; the gradient mark reads cleanly on both.
    property bool onPlayer: false
    // Optional solid override (e.g. monochrome white/black variants); empty uses the brand gradient.
    property string solidColor: ""
    readonly property real aspect: 1.9215
    implicitWidth: Math.round(size * 1.48)
    implicitHeight: size
    width: implicitWidth
    height: implicitHeight
    onSizeChanged: requestPaint()
    onOnPlayerChanged: requestPaint()
    onSolidColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        // Fit the 1.9215:1 sail inside the canvas with slight vertical breathing room.
        const padX = Math.max(0.5, width * 0.02)
        const availW = Math.max(1, width - padX * 2)
        const availH = Math.max(1, height * 0.86)
        const w = Math.min(availW, availH * aspect)
        const h = w / aspect
        const ox = (width - w) / 2
        const oy = (height - h) / 2

        g.save()
        g.translate(ox, oy)
        g.beginPath()
        // Horizontal top edge: left needle -> top-right corner
        g.moveTo(0, 0)
        g.lineTo(w, 0)
        // Exact 45-degree diagonal: top-right corner -> bottom needle
        g.lineTo(0.4796 * w, h)
        // Sweeping concave inner arc: bottom needle -> left needle
        g.bezierCurveTo(0.8029 * w, 0.3663 * h, 0.5609 * w, 0.0341 * h, 0, 0)
        g.closePath()

        if (solidColor.length > 0) {
            g.fillStyle = solidColor
        } else {
            const grad = g.createLinearGradient(0, 0, w, 0)
            grad.addColorStop(0.00, "#F19E18")
            grad.addColorStop(0.35, "#EE7A17")
            grad.addColorStop(0.55, "#EA5715")
            grad.addColorStop(0.75, "#E73414")
            grad.addColorStop(1.00, "#E62414")
            g.fillStyle = grad
        }
        g.fill()
        g.restore()
    }
}
