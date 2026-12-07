import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Item {
    id: root

    property int metricPercent: 0
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Process {
        id: metricProc
        command: [
            "sh", "-c",
            "if ls /sys/class/power_supply/BAT*/capacity >/dev/null 2>&1; then cat /sys/class/power_supply/BAT*/capacity | head -n 1; else awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {if (t>0) printf \"%.0f\\n\", (t-a)*100/t; else print 0}' /proc/meminfo; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(this.text.trim(), 10);
                if (!isNaN(v)) {
                    root.metricPercent = Math.max(0, Math.min(100, v));
                }
            }
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!metricProc.running) {
                metricProc.running = true;
            }
        }
    }

    // Matte Top Bar (Page 3)
    PanelWindow {
        id: topBar
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: 32
        exclusiveZone: 32
        color: Theme.bgVoid
        WlrLayershell.namespace: "paradox:bar"

        // Razor-thin 1px bottom border
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.borderHairline
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            // Left side ONLY: clean workspace numbers 1  2  3  4
            RowLayout {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                Repeater {
                    model: 4

                    delegate: Item {
                        id: wsItem
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property bool isActive: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === wsId

                        Layout.preferredWidth: wsTxt.implicitWidth + 4
                        Layout.preferredHeight: 24

                        Text {
                            id: wsTxt
                            anchors.centerIn: parent
                            text: wsItem.wsId
                            color: wsItem.isActive
                                ? Theme.textBone
                                : (wsMouse.containsMouse ? Theme.textMuted : Theme.textInactive)
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            font.weight: wsItem.isActive ? Font.Medium : Font.Normal
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsItem.wsId + " })")
                        }
                    }
                }
            }

            // Right cluster: HH:mm • wifi • volume icon + int • metric % • Calm/Play pill
            RowLayout {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.textBone
                    font.family: Theme.fontMono
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }

                Text {
                    text: "•"
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 11
                }

                // Status cluster -> opens Control Center
                Item {
                    Layout.preferredWidth: statusRow.implicitWidth
                    Layout.preferredHeight: 24

                    RowLayout {
                        id: statusRow
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            text: "wifi"
                            color: statusMouse.containsMouse ? Theme.textBone : Theme.textMuted
                            font.family: Theme.fontIcons
                            font.pixelSize: 16
                            renderType: Text.NativeRendering
                        }

                        RowLayout {
                            spacing: 4
                            Text {
                                text: (root.sinkAudio && root.sinkAudio.muted) ? "volume_off" : "volume_up"
                                color: statusMouse.containsMouse ? Theme.textBone : Theme.textMuted
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }
                            Text {
                                text: root.sinkAudio ? Math.round(root.sinkAudio.volume * 100) : "0"
                                color: Theme.textBone
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                font.weight: Font.Normal
                                renderType: Text.NativeRendering
                            }
                        }

                        RowLayout {
                            spacing: 3
                            Text {
                                text: "battery_std"
                                color: statusMouse.containsMouse ? Theme.textBone : Theme.textMuted
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }
                            Text {
                                text: root.metricPercent + "%"
                                color: Theme.textBone
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                font.weight: Font.Normal
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    MouseArea {
                        id: statusMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleControl()
                    }
                }

                // Compact Calm / Play pill
                Rectangle {
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: modeRow.implicitWidth + 4
                    radius: 6
                    color: Theme.bgSurface
                    border.width: 1
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: modeRow
                        anchors.centerIn: parent
                        spacing: 2

                        Rectangle {
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 18
                            radius: 4
                            color: !ShellState.playMode ? Theme.bgElevated : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "Calm"
                                color: !ShellState.playMode ? Theme.textBone : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 18
                            radius: 4
                            color: ShellState.playMode ? Theme.accentPlay : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "Play"
                                color: ShellState.playMode ? Theme.bgVoid : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.togglePlayMode()
                    }
                }
            }
        }
    }

    // Bottom hint strip (centered at bottom margin 12, hidden in Play Mode)
    PanelWindow {
        id: hintBar
        anchors {
            bottom: true
        }
        margins {
            bottom: 12
        }
        implicitWidth: hintText.implicitWidth + 16
        implicitHeight: 20
        exclusiveZone: 0
        color: "transparent"
        visible: !ShellState.playMode
        WlrLayershell.namespace: "paradox:hint"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Text {
            id: hintText
            anchors.centerIn: parent
            text: "Super + Space launcher   •   Super + G play mode   •   Super + A control center"
            color: Theme.textDim
            font.family: Theme.fontMono
            font.pixelSize: 11
            renderType: Text.NativeRendering
        }
    }
}
