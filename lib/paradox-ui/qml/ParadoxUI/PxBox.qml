import QtQuick
import QtQuick.Shapes
import ParadoxUI 1.0

Item {
    id: root
    property color color: "transparent"
    property color borderColor: "transparent"
    property real borderWidth: 1
    property real radius: 8

    readonly property real effRadius: radius <= 0 ? 0 : Math.round(radius * PxTheme.radiusScale)
    readonly property real effBorderWidth: borderWidth <= 0 ? 0 : Math.max(borderWidth, PxTheme.borderWidth)

    Shape {
        anchors.fill: parent
        visible: root.width > 2 && root.height > 2
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: root.effBorderWidth > 0 ? root.borderColor : "transparent"
            strokeWidth: root.effBorderWidth
            joinStyle: ShapePath.MiterJoin
            capStyle: ShapePath.SquareCap

            PathSvg {
                path: {
                    const bw = root.effBorderWidth
                    const ins = bw * 0.5
                    const w = Math.max(0, root.width - bw)
                    const h = Math.max(0, root.height - bw)
                    const r = Math.max(0, Math.min(root.effRadius, w * 0.5, h * 0.5))
                    const x0 = ins
                    const y0 = ins
                    const x1 = ins + w
                    const y1 = ins + h
                    if (r <= 0.5) {
                        return "M " + x0 + " " + y0 + " H " + x1 + " V " + y1 + " H " + x0 + " Z"
                    }
                    return "M " + (x0 + r) + " " + y0 +
                           " H " + (x1 - r) +
                           " A " + r + " " + r + " 0 0 1 " + x1 + " " + (y0 + r) +
                           " V " + (y1 - r) +
                           " A " + r + " " + r + " 0 0 1 " + (x1 - r) + " " + y1 +
                           " H " + (x0 + r) +
                           " A " + r + " " + r + " 0 0 1 " + x0 + " " + (y1 - r) +
                           " V " + (y0 + r) +
                           " A " + r + " " + r + " 0 0 1 " + (x0 + r) + " " + y0 + " Z"
                }
            }
        }
    }

    // Vitreous Liquid-Glass top-edge specular refraction highlight
    Rectangle {
        visible: PxTheme.specularRim && root.effBorderWidth > 0 && root.width > 24 && root.height > 18
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(8, root.width - root.effRadius * 2 - 4)
        height: 1
        color: "#FFFFFF"
        opacity: PxTheme.isLight ? 0.55 : 0.16
    }
}
