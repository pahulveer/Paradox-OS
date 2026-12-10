import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name: "nexus"
    property int size: 16
    property color color: "#ECEAE4"
    property real strokeWidth: 1.7

    width: size
    height: size

    function svgFor(n) {
        switch (n) {
            case "nexus":           return "M 12 2.5 L 20.5 7.5 V 16.5 L 12 21.5 L 3.5 16.5 V 7.5 Z M 12 7.5 A 4.5 4.5 0 1 0 12 16.5 A 4.5 4.5 0 1 0 12 7.5"
            case "system":          return "M 4 5.5 H 20 V 15 H 4 Z M 8 19 H 16 M 12 15 V 19"
            case "bluetooth":       return "M 7 7 L 17 17 L 12 21.5 V 2.5 L 17 7 L 7 17"
            case "network":         return "M 4 10 C 8.5 6 15.5 6 20 10 M 7 13.5 C 9.8 11 14.2 11 17 13.5 M 10.5 17 A 1.5 1.5 0 1 0 13.5 17 A 1.5 1.5 0 1 0 10.5 17"
            case "personalization": return "M 12 3 A 9 9 0 1 0 21 12 C 21 10.3 19.6 9 18 9 H 15.5 C 14.4 9 13.5 9.9 13.5 11 C 13.5 11.6 13.8 12.1 14.1 12.6 C 14.5 13.2 14.7 13.8 14.7 14.5 C 14.7 16.4 13.1 18 11.2 18"
            case "audio":           return "M 4 9.5 H 8.5 L 14 5 V 19 L 8.5 14.5 H 4 Z M 17.5 8.5 C 19.5 10.5 19.5 13.5 17.5 15.5"
            case "display":         return "M 3.5 5 H 20.5 V 15.5 H 3.5 Z M 9 19 H 15 M 12 15.5 V 19"
            case "input":           return "M 7 8 A 5 5 0 0 1 17 8 V 15 A 5 5 0 0 1 7 15 Z M 12 6 V 9.5"
            case "power":           return "M 13 2.5 L 5.5 13.5 H 12 L 11 21.5 L 18.5 10.5 H 12 Z"
            case "privacy":         return "M 12 3 L 19 6 V 11.5 C 19 16.2 16 19.8 12 21 C 8 19.8 5 16.2 5 11.5 V 6 Z M 9.5 12 L 11.3 13.8 L 15 10"
            case "usb":             return "M 12 4 V 19 M 9.5 6.5 L 12 4 L 14.5 6.5 M 12 14 L 7.5 11.5 V 9 M 12 12 L 16.5 9.5 V 7.5"
            case "search":          return "M 11 4.5 A 6.5 6.5 0 1 0 11 17.5 A 6.5 6.5 0 1 0 11 4.5 M 16 16 L 20 20"
            case "refresh":         return "M 19 12 A 7 7 0 1 1 16.8 6.8 M 19 4 V 8.5 H 14.5"
            default:                return "M 12 4 A 8 8 0 1 0 12 20 A 8 8 0 1 0 12 4"
        }
    }

    Shape {
        width: 24; height: 24
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: root.size / 24.0; yScale: root.size / 24.0 }
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.svgFor(root.name) }
        }
    }
}
