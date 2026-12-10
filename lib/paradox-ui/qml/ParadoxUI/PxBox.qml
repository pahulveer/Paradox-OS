import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property color color: "transparent"
    property color borderColor: "transparent"
    property real borderWidth: 1
    property real radius: 8

    Shape {
        anchors.fill: parent
        visible: root.width > 2 && root.height > 2
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: root.borderWidth > 0 ? root.borderColor : "transparent"
            strokeWidth: root.borderWidth
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap

            PathSvg {
                path: {
                    const bw = root.borderWidth > 0 ? root.borderWidth : 0
                    const ins = bw * 0.5
                    const w = Math.max(0, root.width - bw)
                    const h = Math.max(0, root.height - bw)
                    const r = Math.max(0, Math.min(root.radius, w * 0.5, h * 0.5))
                    const x0 = ins
                    const y0 = ins
                    const x1 = ins + w
                    const y1 = ins + h
                    if (r <= 0.25) {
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
}
