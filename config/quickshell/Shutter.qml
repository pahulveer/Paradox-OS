import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Item {
    id: root
    property bool open: false
    property string captureMode: "shot" // "shot" | "rec"
    property string targetMode: "region" // "region" | "screen" | "window"
    property bool annotate: false
    property string audioMode: "none" // "none" | "system" | "mic"

    IpcHandler {
        target: "shutter"
        function toggle(): void { root.open = !root.open; }
        function close(): void { root.open = false; }
    }

    Loader {
        active: root.open
        sourceComponent: Component {
            PanelWindow {
                id: win
                anchors { bottom: true }
                margins.bottom: 24
                implicitWidth: pill.implicitWidth + 4
                implicitHeight: pill.implicitHeight + 4
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "paradox:shutter"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

                Shortcut {
                    sequence: "Escape"
                    onActivated: root.open = false
                }

                Rectangle {
                    id: pill
                    anchors.centerIn: parent
                    implicitWidth: barRow.implicitWidth + 20
                    implicitHeight: 46
                    radius: 14
                    color: Theme.bgPanel
                    border.width: 1
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: barRow
                        anchors.centerIn: parent
                        spacing: 8

                        // Mode switch: Screenshot vs Record
                        Rectangle {
                            height: 30
                            width: modeRow.implicitWidth + 6
                            radius: 9
                            color: Theme.bgSurface
                            border.width: 1
                            border.color: Theme.borderHairline

                            RowLayout {
                                id: modeRow
                                anchors.centerIn: parent
                                spacing: 2

                                Repeater {
                                    model: [
                                        { id: "shot", label: "Screenshot" },
                                        { id: "rec",  label: "Record" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: root.captureMode === modelData.id
                                        height: 24
                                        width: mTxt.implicitWidth + 16
                                        radius: 7
                                        color: sel ? (modelData.id === "rec" ? "#D47A6A" : Theme.accent) : "transparent"

                                        Text {
                                            id: mTxt
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: Theme.fontUI
                                            font.pixelSize: 11
                                            font.weight: sel ? Font.DemiBold : Font.Normal
                                            color: sel ? (modelData.id === "rec" ? "#0D1210" : Theme.textOnAccent) : Theme.textSecondary
                                            renderType: Text.NativeRendering
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.captureMode = modelData.id;
                                                if (root.captureMode === "rec" && root.targetMode === "window") {
                                                    root.targetMode = "region";
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle { width: 1; height: 22; color: Theme.borderHairline }

                        // Target chips: Region / Screen / Window
                        RowLayout {
                            spacing: 4
                            Repeater {
                                model: [
                                    { id: "region", label: "Region" },
                                    { id: "screen", label: "Screen" },
                                    { id: "window", label: "Window" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    visible: !(root.captureMode === "rec" && modelData.id === "window")
                                    readonly property bool sel: root.targetMode === modelData.id
                                    height: 28
                                    width: tTxt.implicitWidth + 16
                                    radius: 8
                                    color: sel ? Theme.bgTileAlt : (tMa.containsMouse ? Theme.bgTile : "transparent")
                                    border.width: 1
                                    border.color: sel ? Theme.borderStrong : Theme.borderHairline

                                    Text {
                                        id: tTxt
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        font.family: Theme.fontUI
                                        font.pixelSize: 11
                                        font.weight: sel ? Font.Medium : Font.Normal
                                        color: sel ? Theme.textPrimary : Theme.textMuted
                                        renderType: Text.NativeRendering
                                    }

                                    MouseArea {
                                        id: tMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.targetMode = modelData.id
                                    }
                                }
                            }
                        }

                        Rectangle { width: 1; height: 22; color: Theme.borderHairline }

                        // Contextual option: Annotate (Shot) or Audio cycle (Rec)
                        Rectangle {
                            visible: root.captureMode === "shot"
                            height: 28
                            width: annTxt.implicitWidth + 16
                            radius: 8
                            color: root.annotate ? Theme.bgTileAlt : (annMa.containsMouse ? Theme.bgTile : "transparent")
                            border.width: 1
                            border.color: root.annotate ? Theme.accent : Theme.borderHairline

                            Text {
                                id: annTxt
                                anchors.centerIn: parent
                                text: root.annotate ? "Annotate: On" : "Annotate"
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                color: root.annotate ? Theme.accent : Theme.textMuted
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: annMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.annotate = !root.annotate
                            }
                        }

                        Rectangle {
                            visible: root.captureMode === "rec"
                            height: 28
                            width: audTxt.implicitWidth + 16
                            radius: 8
                            color: root.audioMode !== "none" ? Theme.bgTileAlt : (audMa.containsMouse ? Theme.bgTile : "transparent")
                            border.width: 1
                            border.color: root.audioMode !== "none" ? Theme.accent : Theme.borderHairline

                            Text {
                                id: audTxt
                                anchors.centerIn: parent
                                text: root.audioMode === "system" ? "Audio: System" : (root.audioMode === "mic" ? "Audio: Mic" : "Audio: Off")
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                color: root.audioMode !== "none" ? Theme.accent : Theme.textMuted
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: audMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.audioMode === "none") root.audioMode = "system";
                                    else if (root.audioMode === "system") root.audioMode = "mic";
                                    else root.audioMode = "none";
                                }
                            }
                        }

                        // Primary CTA Button
                        Rectangle {
                            height: 30
                            width: ctaTxt.implicitWidth + 22
                            radius: 9
                            color: root.captureMode === "rec" ? "#D47A6A" : Theme.accent

                            Text {
                                id: ctaTxt
                                anchors.centerIn: parent
                                text: root.captureMode === "rec" ? "Start Rec" : "Capture"
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: root.captureMode === "rec" ? "#0D1210" : Theme.textOnAccent
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const isRec = root.captureMode === "rec";
                                    const tgt = root.targetMode;
                                    const ann = root.annotate;
                                    const aud = root.audioMode;
                                    root.open = false;

                                    if (isRec) {
                                        const cmd = tgt === "screen" ? "rec-screen" : "rec-region";
                                        Quickshell.execDetached([ShellState.shutterBin, cmd, "--audio=" + aud]);
                                    } else {
                                        const cmd = tgt === "screen" ? "shot-screen" : (tgt === "window" ? "shot-window" : "shot-region");
                                        if (ann) Quickshell.execDetached([ShellState.shutterBin, cmd, "--annotate"]);
                                        else Quickshell.execDetached([ShellState.shutterBin, cmd]);
                                    }
                                }
                            }
                        }

                        // Close button
                        Rectangle {
                            height: 26
                            width: 26
                            radius: 8
                            color: clsMa.containsMouse ? Theme.bgTile : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                font.family: Theme.fontUI
                                font.pixelSize: 14
                                color: Theme.textMuted
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: clsMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.open = false
                            }
                        }
                    }
                }
            }
        }
    }
}
