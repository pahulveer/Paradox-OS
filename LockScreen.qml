import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: Theme.bgVoid
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.locked
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paradox:lockscreen"
    WlrLayershell.keyboardFocus: ShellState.locked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onVisibleChanged: {
        if (visible) {
            keyCatcher.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgVoid
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: ShellState.locked

        Keys.onReturnPressed: ShellState.unlock()
        Keys.onEnterPressed: ShellState.unlock()
        Keys.onEscapePressed: ShellState.unlock()

        // Center-aligned clock + date + unlock field
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: Theme.textBone
                font.family: Theme.fontUI
                font.pixelSize: 72
                font.weight: Font.Light
                font.letterSpacing: 1.5
                renderType: Text.NativeRendering
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "dddd · dd MMMM")
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 13
                renderType: Text.NativeRendering
            }

            Item { Layout.preferredHeight: 8 }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 240
                height: 38
                radius: 10
                color: Theme.bgSurface
                border.width: 1
                border.color: unlockMouse.containsMouse ? Theme.accentPlay : "#88FF643B"

                Text {
                    anchors.centerIn: parent
                    text: "•  •  •  •  •  •"
                    color: Theme.textBone
                    font.family: Theme.fontMono
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: unlockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.unlock()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Enter to unlock   •   Esc to switch user"
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
                renderType: Text.NativeRendering
            }
        }

        // Bottom-center quiet power row: Sleep, Restart, Power off
        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            spacing: 10

            Rectangle {
                Layout.preferredHeight: 32
                Layout.preferredWidth: sleepRow.implicitWidth + 20
                radius: 8
                color: sleepMouse.containsMouse ? Theme.bgElevated : Theme.bgSurface
                border.width: 1
                border.color: Theme.borderSubtle

                RowLayout {
                    id: sleepRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "bedtime"
                        color: Theme.textMuted
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Sleep"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: sleepMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["systemctl", "suspend"])
                }
            }

            Rectangle {
                Layout.preferredHeight: 32
                Layout.preferredWidth: restartRow.implicitWidth + 20
                radius: 8
                color: restartMouse.containsMouse ? Theme.bgElevated : Theme.bgSurface
                border.width: 1
                border.color: Theme.borderSubtle

                RowLayout {
                    id: restartRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "refresh"
                        color: Theme.textMuted
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Restart"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: restartMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["systemctl", "reboot"])
                }
            }

            Rectangle {
                Layout.preferredHeight: 32
                Layout.preferredWidth: offRow.implicitWidth + 20
                radius: 8
                color: offMouse.containsMouse ? Theme.bgElevated : Theme.bgSurface
                border.width: 1
                border.color: Theme.borderSubtle

                RowLayout {
                    id: offRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "power_settings_new"
                        color: Theme.textMuted
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Power off"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: offMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["systemctl", "poweroff"])
                }
            }
        }
    }
}
