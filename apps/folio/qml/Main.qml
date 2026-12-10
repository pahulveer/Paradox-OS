import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 610
    minimumWidth: 680
    minimumHeight: 460
    title: "Folio — " + folioEngine.docTitle

    readonly property bool light: folioEngine.isLight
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

    color: bg

    Shortcut { sequence: "Ctrl+O"; onActivated: folioEngine.openFileDialog() }
    Shortcut { sequence: "Left"; onActivated: folioEngine.prevPage() }
    Shortcut { sequence: "Right"; onActivated: folioEngine.nextPage() }
    Shortcut { sequence: "Ctrl+F"; onActivated: { findIn.forceActiveFocus(); findIn.selectAll() } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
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
                                PathSvg { path: "M 5 3 H 14.5 L 19.5 8 V 21 H 5 Z M 14.5 3 V 8 H 19.5 M 8.5 13 H 15.5 M 8.5 16.5 H 13.5" }
                            }
                        }
                    }
                    Text { text: "FOLIO"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                Text {
                    Layout.fillWidth: true
                    text: folioEngine.docTitle
                    textFormat: Text.PlainText; elide: Text.ElideMiddle
                    font.family: "Manrope"; font.pixelSize: 12; color: muted
                }

                // Search input
                PxBox {
                    visible: folioEngine.hasDoc
                    Layout.preferredWidth: 165; height: 28; radius: 7; color: bg; borderColor: findIn.activeFocus ? accent : stroke; borderWidth: 1
                    TextInput {
                        id: findIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter; font.family: "Manrope"; font.pixelSize: 12; color: fg
                        onAccepted: folioEngine.findText(text)
                        Text { anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter; text: "Find in PDF..."; font.family: "Manrope"; font.pixelSize: 11; color: muted; opacity: 0.65; visible: findIn.text.length === 0 }
                    }
                }

                // Page Controls
                PxBox {
                    visible: folioEngine.hasDoc
                    height: 28; width: 124; radius: 7; color: surface; borderColor: stroke; borderWidth: 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6
                        Text {
                            text: "\u2039"; font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: folioEngine.prevPage() }
                        }
                        Text {
                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                            text: (folioEngine.currentPage + 1) + " / " + folioEngine.pageCount
                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg
                        }
                        Text {
                            text: "\u203A"; font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: folioEngine.nextPage() }
                        }
                    }
                }

                Repeater {
                    model: [
                        { label: "-", active: false, act: function() { folioEngine.zoom = folioEngine.zoom - 0.15 } },
                        { label: "+", active: false, act: function() { folioEngine.zoom = folioEngine.zoom + 0.15 } },
                        { label: "Dark Invert", active: folioEngine.darkInvert, act: function() { folioEngine.darkInvert = !folioEngine.darkInvert } },
                        { label: "Open PDF", active: true, act: function() { folioEngine.openFileDialog() } }
                    ]
                    delegate: PxBox {
                        required property var modelData
                        height: 28; width: fLbl.implicitWidth + 16; radius: 7
                        color: modelData.active ? accent : (fMa.containsMouse ? elevated : surface)
                        borderColor: modelData.active ? accent : stroke; borderWidth: 1
                        Text { id: fLbl; anchors.centerIn: parent; text: modelData.label; font.family: "Manrope"; font.pixelSize: 11; font.bold: modelData.active; color: modelData.active ? accentFg : fg }
                        MouseArea { id: fMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Document Canvas
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            contentWidth: Math.max(availableWidth, pageImg.width + 36)
            contentHeight: Math.max(availableHeight, pageImg.height + 36)

            Item {
                width: Math.max(win.width, pageImg.width + 36)
                height: Math.max(win.height - 72, pageImg.height + 36)

                Image {
                    id: pageImg
                    anchors.centerIn: parent
                    visible: folioEngine.hasDoc
                    cache: false
                    source: folioEngine.hasDoc
                            ? ("image://folio/" + folioEngine.currentPage + "_" + Math.round(folioEngine.zoom * 100) + "_" + (folioEngine.darkInvert ? "1" : "0") + "_" + folioEngine.renderSeq)
                            : ""
                }

                Text {
                    anchors.centerIn: parent
                    visible: !folioEngine.hasDoc
                    text: "No PDF loaded  \u00B7  Press Ctrl+O or click Open PDF"
                    font.family: "Manrope"; font.pixelSize: 13; color: muted
                }
            }
        }

        // Footer
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: "Zoom " + Math.round(folioEngine.zoom * 100) + "%"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: folioEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
