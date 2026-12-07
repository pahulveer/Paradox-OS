import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

PanelWindow {
    id: root

    property bool wifiEnabled: true
    property bool btEnabled: false
    property bool hasBacklight: false
    property int brightnessPercent: 40

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.controlOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paradox:controlcenter"
    WlrLayershell.keyboardFocus: ShellState.controlOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    IpcHandler {
        target: "controlcenter"
        function toggle(): void {
            ShellState.toggleControl();
        }
        function close(): void {
            ShellState.closeControl();
        }
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Process {
        id: wifiProbe
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = this.text.trim().toLowerCase();
                if (s === "enabled" || s === "disabled") {
                    root.wifiEnabled = (s === "enabled");
                }
            }
        }
    }

    Process {
        id: btProbe
        command: ["sh", "-c", "timeout 1 bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = this.text.trim().toLowerCase();
                if (s === "yes" || s === "no") {
                    root.btEnabled = (s === "yes");
                }
            }
        }
    }

    Process {
        id: brightProbe
        command: ["sh", "-c", "brightnessctl -c backlight -m 2>/dev/null | head -n 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = this.text.trim();
                if (line.length > 0) {
                    const parts = line.split(",");
                    if (parts.length >= 4) {
                        const pct = parseInt(parts[3].replace("%", ""), 10);
                        if (!isNaN(pct)) {
                            root.hasBacklight = true;
                            root.brightnessPercent = Math.max(0, Math.min(100, pct));
                            return;
                        }
                    }
                }
                root.hasBacklight = false;
            }
        }
    }

    Connections {
        target: ShellState
        function onControlOpenChanged() {
            if (ShellState.controlOpen) {
                focusScope.forceActiveFocus();
                if (!wifiProbe.running) wifiProbe.running = true;
                if (!btProbe.running) btProbe.running = true;
                if (!brightProbe.running) brightProbe.running = true;
            }
        }
    }

    Connections {
        target: root.sinkAudio
        function onVolumeChanged() {
            if (root.sinkAudio && !volumeSlider.pressed) {
                volumeSlider.value = Math.min(100, Math.max(0, Math.round(root.sinkAudio.volume * 100)));
            }
        }
    }

    Item {
        id: focusScope
        anchors.fill: parent
        focus: ShellState.controlOpen
        Keys.onEscapePressed: ShellState.closeControl()

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeControl()
        }

        // Top-right matte card (width 340, bgSurface, radius 14, 1px borderSubtle)
        Rectangle {
            id: drawerCard
            width: 340
            implicitHeight: drawerCol.implicitHeight + 32
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 42
            anchors.rightMargin: 12

            color: Theme.bgSurface
            radius: 14
            border.width: 1
            border.color: Theme.borderSubtle

            MouseArea {
                anchors.fill: parent
                onClicked: function(mouse) { mouse.accepted = true; }
            }

            ColumnLayout {
                id: drawerCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                spacing: 10

                // Header: Control + Date
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Control"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 20
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Qt.formatDateTime(clock.date, "ddd dd MMM")
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }

                // Toggle Row 1: Wi-Fi
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    spacing: 10

                    Text {
                        text: "wifi"
                        color: root.wifiEnabled ? Theme.textBone : Theme.textMuted
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Wi-Fi"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 24
                        radius: 7
                        color: Theme.bgElevated
                        border.width: 1
                        border.color: Theme.borderSubtle

                        Row {
                            anchors.centerIn: parent
                            spacing: 2

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: root.wifiEnabled ? Theme.textBone : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "On"
                                    color: root.wifiEnabled ? Theme.bgVoid : Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: !root.wifiEnabled ? Theme.textBone : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "Off"
                                    color: !root.wifiEnabled ? Theme.bgVoid : Theme.textMuted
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
                            onClicked: {
                                root.wifiEnabled = !root.wifiEnabled;
                                Quickshell.execDetached(["nmcli", "radio", "wifi", root.wifiEnabled ? "on" : "off"]);
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.borderSubtle }

                // Toggle Row 2: Bluetooth
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    spacing: 10

                    Text {
                        text: "bluetooth"
                        color: root.btEnabled ? Theme.textBone : Theme.textMuted
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Bluetooth"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 24
                        radius: 7
                        color: Theme.bgElevated
                        border.width: 1
                        border.color: Theme.borderSubtle

                        Row {
                            anchors.centerIn: parent
                            spacing: 2

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: root.btEnabled ? Theme.textBone : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "On"
                                    color: root.btEnabled ? Theme.bgVoid : Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: !root.btEnabled ? Theme.textBone : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "Off"
                                    color: !root.btEnabled ? Theme.bgVoid : Theme.textMuted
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
                            onClicked: {
                                root.btEnabled = !root.btEnabled;
                                Quickshell.execDetached(["bluetoothctl", "power", root.btEnabled ? "on" : "off"]);
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.borderSubtle }

                // Toggle Row 3: Play mode
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    spacing: 10

                    Text {
                        text: "sports_esports"
                        color: ShellState.playMode ? Theme.accentPlay : Theme.textBone
                        font.family: Theme.fontIcons
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Play mode"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 24
                        radius: 7
                        color: Theme.bgElevated
                        border.width: 1
                        border.color: Theme.borderSubtle

                        Row {
                            anchors.centerIn: parent
                            spacing: 2

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: ShellState.playMode ? Theme.accentPlay : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "On"
                                    color: ShellState.playMode ? Theme.bgVoid : Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                width: 34
                                height: 20
                                radius: 5
                                color: !ShellState.playMode ? Theme.textBone : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "Off"
                                    color: !ShellState.playMode ? Theme.bgVoid : Theme.textMuted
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

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.borderSubtle }

                // Volume Slider
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: (root.sinkAudio && root.sinkAudio.muted) ? "volume_off" : "volume_up"
                            color: Theme.textMuted
                            font.family: Theme.fontIcons
                            font.pixelSize: 16
                            renderType: Text.NativeRendering
                        }

                        Text {
                            text: "Volume · " + (root.sinkAudio ? Math.round(volumeSlider.value) : 0)
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: (root.sinkAudio && root.sinkAudio.muted) ? "Muted" : ""
                            color: Theme.accentPlay
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                            visible: text.length > 0
                        }
                    }

                    Slider {
                        id: volumeSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 18
                        from: 0
                        to: 100
                        enabled: root.sinkAudio !== null
                        value: root.sinkAudio ? Math.min(100, Math.max(0, Math.round(root.sinkAudio.volume * 100))) : 0
                        onMoved: {
                            if (root.sinkAudio) {
                                root.sinkAudio.volume = value / 100.0;
                            }
                        }

                        background: Rectangle {
                            x: volumeSlider.leftPadding
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            width: volumeSlider.availableWidth
                            height: 4
                            radius: 2
                            color: Theme.bgElevated

                            Rectangle {
                                width: volumeSlider.visualPosition * parent.width
                                height: parent.height
                                radius: 2
                                color: Theme.textBone
                            }
                        }

                        handle: Rectangle {
                            x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                            width: 12
                            height: 12
                            radius: 6
                            color: Theme.textBone
                        }
                    }
                }

                // Brightness Slider
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        spacing: 6
                        Text {
                            text: "brightness_6"
                            color: Theme.textMuted
                            font.family: Theme.fontIcons
                            font.pixelSize: 16
                            renderType: Text.NativeRendering
                        }
                        Text {
                            text: "Brightness · " + root.brightnessPercent
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                    }

                    Slider {
                        id: brightSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 18
                        from: 0
                        to: 100
                        value: root.brightnessPercent
                        onMoved: {
                            root.brightnessPercent = Math.round(value);
                            if (root.hasBacklight) {
                                Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", root.brightnessPercent + "%"]);
                            }
                        }

                        background: Rectangle {
                            x: brightSlider.leftPadding
                            y: brightSlider.topPadding + brightSlider.availableHeight / 2 - height / 2
                            width: brightSlider.availableWidth
                            height: 4
                            radius: 2
                            color: Theme.bgElevated

                            Rectangle {
                                width: brightSlider.visualPosition * parent.width
                                height: parent.height
                                radius: 2
                                color: Theme.textBone
                            }
                        }

                        handle: Rectangle {
                            x: brightSlider.leftPadding + brightSlider.visualPosition * (brightSlider.availableWidth - width)
                            y: brightSlider.topPadding + brightSlider.availableHeight / 2 - height / 2
                            width: 12
                            height: 12
                            radius: 6
                            color: Theme.textBone
                        }
                    }
                }

                // Recent Notifications
                Text {
                    text: "Recent"
                    color: Theme.textMuted
                    font.family: Theme.fontUI
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: ShellState.recentNotifications

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: notifCol.implicitHeight + 16
                            radius: 10
                            color: Theme.bgElevated
                            border.width: 1
                            border.color: Theme.borderSubtle

                            ColumnLayout {
                                id: notifCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        text: modelData.title || ""
                                        color: Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: modelData.time || ""
                                        color: Theme.textMuted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        renderType: Text.NativeRendering
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.body || ""
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
