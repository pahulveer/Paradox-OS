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
    title: "Scribe — " + scribeEngine.currentTitle + (scribeEngine.currentDirty ? " *" : "")

    readonly property bool light: scribeEngine.isLight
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

    property bool markdownPreview: false
    property bool syncingText: false
    color: bg

    function syncEditorFromEngine() {
        syncingText = true
        editor.text = scribeEngine.currentContent
        syncingText = false
    }

    Component.onCompleted: syncEditorFromEngine()

    Connections {
        target: scribeEngine
        function onActiveChanged() { syncEditorFromEngine() }
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: scribeEngine.newTab() }
    Shortcut { sequence: "Ctrl+O"; onActivated: scribeEngine.openFileDialog() }
    Shortcut { sequence: "Ctrl+S"; onActivated: scribeEngine.saveCurrent() }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: scribeEngine.saveCurrentAs() }
    Shortcut { sequence: "Ctrl+W"; onActivated: scribeEngine.closeTab(scribeEngine.activeIndex) }
    Shortcut { sequence: "Ctrl+M"; onActivated: markdownPreview = !markdownPreview }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Multi-Tab Header
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 44; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8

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
                                PathSvg { path: "M 4 20 L 8.5 19 L 19.5 8 L 16 4.5 L 5 15.5 Z M 13.5 7 L 17 10.5" }
                            }
                        }
                    }
                    Text { text: "SCRIBE"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                // Document Tabs
                Flickable {
                    Layout.fillWidth: true; Layout.preferredHeight: 30
                    contentWidth: tabRow.implicitWidth; contentHeight: 30; clip: true
                    Row {
                        id: tabRow; spacing: 4; height: 30
                        Repeater {
                            model: scribeEngine.tabs
                            delegate: PxBox {
                                required property var modelData
                                required property int index
                                readonly property bool isCur: index === scribeEngine.activeIndex
                                height: 28; width: Math.min(180, Math.max(96, tName.implicitWidth + 34)); radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                color: isCur ? surface : (tbMa.containsMouse ? elevated : "transparent")
                                borderColor: isCur ? stroke : "transparent"; borderWidth: isCur ? 1 : 0

                                MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: scribeEngine.activeIndex = index }

                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6; spacing: 6
                                    Text {
                                        id: tName; Layout.fillWidth: true
                                        text: modelData.title + (modelData.dirty ? " \u2022" : "")
                                        textFormat: Text.PlainText; elide: Text.ElideRight
                                        font.family: "Manrope"; font.pixelSize: 12; font.bold: isCur
                                        color: isCur ? fg : muted
                                    }
                                    Text {
                                        text: "\u00D7"; font.family: "Manrope"; font.pixelSize: 13; color: muted
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: scribeEngine.closeTab(index) }
                                    }
                                }
                            }
                        }
                        PxBox {
                            width: 26; height: 26; radius: 7; anchors.verticalCenter: parent.verticalCenter
                            color: addMa.containsMouse ? elevated : "transparent"; borderColor: "transparent"; borderWidth: 0
                            Text { anchors.centerIn: parent; text: "+"; font.family: "Manrope"; font.pixelSize: 15; color: muted }
                            MouseArea { id: addMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: scribeEngine.newTab() }
                        }
                    }
                }

                // Toolbar Actions
                Repeater {
                    model: [
                        { label: "Open", active: false, act: function() { scribeEngine.openFileDialog() } },
                        { label: "Save", active: scribeEngine.currentDirty, act: function() { scribeEngine.saveCurrent() } },
                        { label: "MD Preview", active: markdownPreview, act: function() { markdownPreview = !markdownPreview } }
                    ]
                    delegate: PxBox {
                        required property var modelData
                        height: 28; width: bLbl.implicitWidth + 18; radius: 7
                        color: modelData.active ? accent : (bMa.containsMouse ? elevated : surface)
                        borderColor: modelData.active ? accent : stroke; borderWidth: 1
                        Text { id: bLbl; anchors.centerIn: parent; text: modelData.label; font.family: "Manrope"; font.pixelSize: 11; font.bold: modelData.active; color: modelData.active ? accentFg : fg }
                        MouseArea { id: bMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Editor + Optional Live Markdown Split Pane
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

            // Line Numbers Gutter + Code/Text Area
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

                Rectangle {
                    Layout.preferredWidth: 44; Layout.fillHeight: true; color: rail
                    Column {
                        anchors.top: parent.top; anchors.topMargin: 14; anchors.right: parent.right; anchors.rightMargin: 10
                        y: 14 - edFlick.contentY
                        Repeater {
                            model: Math.max(1, editor.lineCount)
                            delegate: Text {
                                required property int index
                                height: editor.font.pixelSize * 1.48
                                text: index + 1
                                font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted; opacity: 0.55
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke; opacity: 0.6 }
                }

                Flickable {
                    id: edFlick
                    Layout.fillWidth: true; Layout.fillHeight: true
                    contentWidth: width; contentHeight: Math.max(height, editor.paintedHeight + 32)
                    clip: true

                    TextEdit {
                        id: editor
                        width: edFlick.width - 28
                        x: 14; y: 14
                        font.family: "JetBrains Mono"
                        font.pixelSize: 13
                        color: fg
                        selectionColor: accent
                        selectedTextColor: accentFg
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        tabStopDistance: 32
                        focus: true
                        onTextChanged: if (!syncingText) scribeEngine.updateContent(text)
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded; width: 6
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: stroke }
                        background: Item {}
                    }
                }
            }

            // Live Markdown Preview Pane
            Rectangle {
                visible: markdownPreview
                Layout.fillWidth: true; Layout.fillHeight: true
                color: surface
                Rectangle { anchors.left: parent.left; width: 1; height: parent.height; color: stroke }

                ScrollView {
                    anchors.fill: parent; anchors.margins: 18; clip: true
                    Text {
                        width: parent.width - 12
                        text: editor.text
                        textFormat: Text.MarkdownText
                        wrapMode: Text.WordWrap
                        font.family: "Manrope"; font.pixelSize: 14
                        color: fg
                        linkColor: accent
                    }
                }
            }
        }

        // Telemetry Footer
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text {
                    readonly property int words: editor.text.trim().length === 0 ? 0 : editor.text.trim().split(/\s+/).length
                    text: editor.lineCount + " lines  \u00B7  " + words + " words  \u00B7  " + editor.text.length + " chars" + (scribeEngine.currentPath.length > 0 ? ("  \u00B7  " + scribeEngine.currentPath) : "  \u00B7  Auto-saved session")
                    textFormat: Text.PlainText; elide: Text.ElideMiddle; Layout.fillWidth: true
                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                }
                Text { text: scribeEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
