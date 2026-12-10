import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 600
    minimumWidth: 680
    minimumHeight: 440
    title: "Prism — " + prismEngine.fileName

    readonly property bool light: prismEngine.isLight
    readonly property color bg:       light ? "#F4F2EC" : "#0D1210"
    readonly property color rail:     light ? "#ECE9E1" : "#111715"
    readonly property color surface:  light ? "#E6E3DA" : "#161E1B"
    readonly property color elevated: light ? "#DDD9CE" : "#1E2824"
    readonly property color stroke:   light ? "#D4CFC2" : "#222E29"
    readonly property color fg:       light ? "#141917" : "#ECEAE4"
    readonly property color muted:    light ? "#636D68" : "#7F8E87"
    readonly property color accent:   light ? "#C96A44" : "#EFA27A"
    readonly property color accentFg: light ? "#F4F2EC" : "#0D1210"
    readonly property color moss:     light ? "#35634E" : "#8FB89F"

    property real zoomLevel: 1.0
    property bool eyedropper: false
    color: bg

    Shortcut { sequence: "Left"; onActivated: { zoomLevel = 1.0; prismEngine.prevImage() } }
    Shortcut { sequence: "Right"; onActivated: { zoomLevel = 1.0; prismEngine.nextImage() } }
    Shortcut { sequence: "Ctrl+O"; onActivated: prismEngine.openFileDialog() }
    Shortcut { sequence: "+"; onActivated: zoomLevel = Math.min(6.0, zoomLevel + 0.25) }
    Shortcut { sequence: "-"; onActivated: zoomLevel = Math.max(0.25, zoomLevel - 0.25) }
    Shortcut { sequence: "0"; onActivated: zoomLevel = 1.0 }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header Toolbar
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 46; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8

                Row {
                    spacing: 7
                    Item {
                        width: 17; height: 17; anchors.verticalCenter: parent.verticalCenter
                        Shape {
                            width: 24; height: 24; preferredRendererType: Shape.CurveRenderer
                            transform: Scale { xScale: 0.71; yScale: 0.71 }
                            ShapePath {
                                strokeColor: accent; strokeWidth: 1.9; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 12 3 L 21 19 H 3 Z M 12 3 L 15 19" }
                            }
                        }
                    }
                    Text { text: "PRISM"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                Text {
                    Layout.fillWidth: true
                    text: prismEngine.fileName + "  \u00B7  " + prismEngine.dimensionsText + "  \u00B7  " + Math.round(zoomLevel * 100) + "%"
                    textFormat: Text.PlainText; elide: Text.ElideMiddle
                    font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                }

                // Picked Hex Swatch
                PxBox {
                    height: 28; width: 92; radius: 7; color: surface; borderColor: stroke; borderWidth: 1
                    Row {
                        anchors.centerIn: parent; spacing: 6
                        PxBox { width: 12; height: 12; radius: 3; color: prismEngine.pickedHex; borderColor: stroke; borderWidth: 1; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: prismEngine.pickedHex; font.family: "JetBrains Mono"; font.pixelSize: 10; color: fg; anchors.verticalCenter: parent.verticalCenter }
                    }
                }

                Repeater {
                    model: [
                        { label: "Open", active: false, act: function() { prismEngine.openFileDialog() } },
                        { label: "Pick Hex", active: eyedropper, act: function() { eyedropper = !eyedropper } },
                        { label: "Rotate", active: false, act: function() { prismEngine.rotateImage(90) } },
                        { label: "Flip", active: false, act: function() { prismEngine.flipHorizontal() } },
                        { label: "Fit", active: false, act: function() { zoomLevel = 1.0 } },
                        { label: "Wallpaper", active: true, act: function() { prismEngine.setAsWallpaper() } }
                    ]
                    delegate: PxBox {
                        required property var modelData
                        height: 28; width: pLbl.implicitWidth + 16; radius: 7
                        color: modelData.active ? accent : (pMa.containsMouse ? elevated : surface)
                        borderColor: modelData.active ? accent : stroke; borderWidth: 1
                        Text { id: pLbl; anchors.centerIn: parent; text: modelData.label; font.family: "Manrope"; font.pixelSize: 11; font.bold: modelData.active; color: modelData.active ? accentFg : fg }
                        MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Image Viewport
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true

            Image {
                id: mainImg
                anchors.centerIn: parent
                width: parent.width * 0.92 * zoomLevel
                height: parent.height * 0.92 * zoomLevel
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                source: prismEngine.currentPath.length > 0 ? ("file://" + prismEngine.currentPath + "?v=" + prismEngine.imageVersion) : ""

                MouseArea {
                    anchors.fill: parent
                    cursorShape: eyedropper ? Qt.CrossCursor : Qt.ArrowCursor
                    onClicked: function(m) {
                        if (!eyedropper || mainImg.paintedWidth <= 0 || mainImg.paintedHeight <= 0) return
                        let ox = (mainImg.width - mainImg.paintedWidth) * 0.5
                        let oy = (mainImg.height - mainImg.paintedHeight) * 0.5
                        let nx = (m.x - ox) / mainImg.paintedWidth
                        let ny = (m.y - oy) / mainImg.paintedHeight
                        if (nx >= 0 && nx <= 1 && ny >= 0 && ny <= 1)
                            prismEngine.samplePixel(nx, ny)
                    }
                }
            }

            WheelHandler {
                onWheel: function(ev) {
                    if (ev.angleDelta.y > 0) zoomLevel = Math.min(6.0, zoomLevel * 1.15)
                    else if (ev.angleDelta.y < 0) zoomLevel = Math.max(0.25, zoomLevel / 1.15)
                }
            }

            Text {
                anchors.centerIn: parent
                visible: prismEngine.currentPath.length === 0
                text: "No image open  \u00B7  Press Ctrl+O to browse"
                font.family: "Manrope"; font.pixelSize: 13; color: muted
            }
        }

        // Bottom Thumbnail Filmstrip
        Rectangle {
            visible: prismEngine.siblings.length > 1
            Layout.fillWidth: true; Layout.preferredHeight: 62; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }

            ListView {
                anchors.fill: parent; anchors.margins: 6
                orientation: ListView.Horizontal
                spacing: 6; clip: true
                model: prismEngine.siblings
                delegate: PxBox {
                    required property string modelData
                    required property int index
                    readonly property bool cur: index === prismEngine.currentIndex
                    width: 68; height: 48; radius: 6
                    color: bg; borderColor: cur ? accent : stroke; borderWidth: cur ? 1.5 : 1
                    Image {
                        anchors.fill: parent; anchors.margins: 2
                        source: "file://" + modelData
                        sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { zoomLevel = 1.0; prismEngine.openImage(modelData) } }
                }
            }
        }

        // Status Strip
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: (prismEngine.currentIndex + 1) + " / " + prismEngine.siblings.length + "  \u00B7  " + prismEngine.fileSizeText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: prismEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
