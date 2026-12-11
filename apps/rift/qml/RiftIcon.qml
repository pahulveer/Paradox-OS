import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name: "file"
    property int size: 16
    property color color: "#ECEAE4"
    property real strokeWidth: 1.65

    width: size
    height: size

    function svgFor(n) {
        switch (n) {
            case "rift":        return "M 12 2 L 21 7 L 21 17 L 12 22 L 3 17 L 3 7 Z M 12 2 L 8 13 L 16 11 L 12 22"
            case "folder":      return "M 3 7 C 3 5.9 3.9 5 5 5 L 9.5 5 L 11.5 7.5 L 19 7.5 C 20.1 7.5 21 8.4 21 9.5 L 21 17.5 C 21 18.6 20.1 19.5 19 19.5 L 5 19.5 C 3.9 19.5 3 18.6 3 17.5 Z"
            case "code":        return "M 8 8 L 3.5 12 L 8 16 M 16 8 L 20.5 12 L 16 16 M 13.5 5.5 L 10.5 18.5"
            case "image":       return "M 4 5 H 20 V 19 H 4 Z M 4 15.5 L 9 11 L 13 15 L 16 12.5 L 20 16.5 M 9 9.5 A 1 1 0 1 0 8.99 9.5"
            case "video":       return "M 3.5 6 H 20.5 V 18 H 3.5 Z M 10 9.5 L 15.5 12 L 10 14.5 Z"
            case "audio":       return "M 9 17.5 A 2 2 0 1 1 5 17.5 A 2 2 0 1 1 9 17.5 M 19 15.5 A 2 2 0 1 1 15 15.5 A 2 2 0 1 1 19 15.5 M 9 17.5 V 6 L 19 4 V 15.5"
            case "script":      return "M 4 5 H 20 V 19 H 4 Z M 7.5 10 L 10.5 12.5 L 7.5 15 M 12.5 15 H 16.5"
            case "config":      return "M 4 7 H 20 M 4 12 H 20 M 4 17 H 20 M 9 5 V 9 M 15 10 V 14 M 10 15 V 19"
            case "archive":     return "M 4 5 H 20 V 19 H 4 Z M 4 9.5 H 20 M 10 13 H 14"
            case "pdf":         return "M 6 3 H 14 L 19 8 V 21 H 6 Z M 14 3 V 8 H 19 M 9 13 H 15 M 9 16.5 H 13"
            case "text":        return "M 6 3 H 14 L 19 8 V 21 H 6 Z M 14 3 V 8 H 19 M 9 12.5 H 15 M 9 16 H 15"
            case "file":        return "M 6 3 H 14 L 19 8 V 21 H 6 Z M 14 3 V 8 H 19"
            case "home":        return "M 3.5 11 L 12 4 L 20.5 11 M 5.5 9.5 V 20 H 18.5 V 9.5 M 10 20 V 14 H 14 V 20"
            case "drive":       return "M 3.5 7 H 20.5 V 17 H 3.5 Z M 3.5 13 H 20.5 M 16.5 15 H 17.5"
            case "back":        return "M 15 6 L 9 12 L 15 18"
            case "forward":     return "M 9 6 L 15 12 L 9 18"
            case "up":          return "M 12 18 V 6 M 6.5 11.5 L 12 6 L 17.5 11.5"
            case "search":      return "M 11 4.5 A 6.5 6.5 0 1 0 11 17.5 A 6.5 6.5 0 1 0 11 4.5 M 16 16 L 20 20"
            case "plus":        return "M 12 5 V 19 M 5 12 H 19"
            case "close":       return "M 6.5 6.5 L 17.5 17.5 M 17.5 6.5 L 6.5 17.5"
            case "list":        return "M 4 7 H 20 M 4 12 H 20 M 4 17 H 20"
            case "grid":        return "M 4 4 H 10 V 10 H 4 Z M 14 4 H 20 V 10 H 14 Z M 4 14 H 10 V 20 H 4 Z M 14 14 H 20 V 20 H 14 Z"
            case "terminal":    return "M 5 7 L 10 12 L 5 17 M 12 17 H 19"
            case "split":       return "M 3.5 5 H 20.5 V 19 H 3.5 Z M 12 5 V 19"
            case "swap":        return "M 5 9 H 19 L 15.5 5.5 M 19 15 H 5 L 8.5 18.5"
            case "panel":       return "M 3.5 5 H 20.5 V 19 H 3.5 Z M 14.5 5 V 19"
            case "lock":        return "M 5.5 11 H 18.5 V 20 H 5.5 Z M 8 11 V 7.5 A 4 4 0 0 1 16 7.5 V 11"
            case "unlock":      return "M 5.5 11 H 18.5 V 20 H 5.5 Z M 8 11 V 7.5 A 4 4 0 0 1 15.5 6"
            case "folder-plus": return "M 3 7 C 3 5.9 3.9 5 5 5 L 9.5 5 L 11.5 7.5 L 19 7.5 C 20.1 7.5 21 8.4 21 9.5 L 21 17.5 C 21 18.6 20.1 19.5 19 19.5 L 5 19.5 C 3.9 19.5 3 18.6 3 17.5 Z M 12 10.5 V 16.5 M 9 13.5 H 15"
            case "copy":        return "M 8.5 8.5 H 19.5 V 19.5 H 8.5 Z M 15.5 8.5 V 4.5 H 4.5 V 15.5 H 8.5"
            case "trash":       return "M 4.5 7 H 19.5 M 9 7 V 4.5 H 15 V 7 M 6.5 7 L 7.5 19.5 H 16.5 L 17.5 7"
            case "edit":        return "M 4 20 L 8 19 L 19 8 L 16 5 L 5 16 Z"
            default:            return "M 6 3 H 14 L 19 8 V 21 H 6 Z"
        }
    }

    Shape {
        preferredRendererType: Shape.CurveRenderer
        width: 24
        height: 24
        transform: Scale {
            xScale: root.size / 24.0
            yScale: root.size / 24.0
        }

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
