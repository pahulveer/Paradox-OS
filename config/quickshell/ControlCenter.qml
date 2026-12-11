import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    property bool open: ShellState.controlOpen
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volPct: sinkAudio ? Math.round(sinkAudio.volume * 100) : 0

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "paradox:controlcenter"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: root.open || slideAnim.running

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    onOpenChanged: {
        if (root.open) {
            ShellState.refreshTelemetry();
            keySink.forceActiveFocus();
        }
    }

    Item {
        id: keySink
        anchors.fill: parent
        Keys.onEscapePressed: ShellState.closeControl()
    }

    // Subtle click-outside backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2010211D" : "#4408120F"
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeControl()
        }
    }

    // Side-Docked Control Center Drawer (matches PDF Device controls + Quick access cards)
    Item {
        id: drawer
        width: 344
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
            topMargin: 52
            bottomMargin: 36
            rightMargin: 14
        }

        transform: Translate {
            x: root.open ? 0 : 374
            Behavior on x {
                NumberAnimation { id: slideAnim; duration: Theme.animMid; easing.type: Easing.OutCubic }
            }
        }

        // Eat background clicks inside drawer bounds
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            // Top Card: Device controls
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.panelRadius
                color: Theme.bgPanelGlass
                border.width: Theme.borderWidth
                border.color: Theme.borderHairline

                Rectangle {
                    visible: Theme.specularRim
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.leftMargin: Theme.panelRadius; anchors.rightMargin: Theme.panelRadius
                    height: 1; color: Theme.specularColor
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 11

                    // Title + Settings button
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Device controls"
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            height: 24
                            width: setTxt.implicitWidth + 14
                            radius: Math.min(12, Theme.capsuleRadius)
                            color: setMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile
                            Text {
                                id: setTxt
                                anchors.centerIn: parent
                                text: "Settings"
                                color: Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: setMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.openSettings("Overview")
                            }
                        }
                    }

                    // Battery / System sub-row
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: ShellState.hasBattery ? "Battery" : "Power & Memory"
                            color: Theme.textMuted
                            font.family: Theme.fontUI
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: ShellState.batteryDetail
                            color: Theme.textBone
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                    }

                    // 2x2 Separate Toggle / Detail Target Grid
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 8
                        columnSpacing: 8

                        // Tile 1: Ethernet / Wi-Fi (auto-detected via nmcli active TYPE)
                        Rectangle {
                            id: netTile
                            readonly property bool tileActive: ShellState.netType === "ethernet" ? ShellState.netConnected : ShellState.wifiOn
                            Layout.fillWidth: true
                            Layout.preferredHeight: 68
                            radius: Theme.tileRadius
                            color: netTile.tileActive ? Theme.accent : Theme.bgTile
                            border.width: Theme.borderWidth
                            border.color: netTile.tileActive ? "transparent" : Theme.borderHairline
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: ShellState.netLabel
                                        color: netTile.tileActive ? Theme.textOnAccent : Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Item { Layout.fillWidth: true }
                                    // Separate switch target
                                    Rectangle {
                                        width: 28; height: 16; radius: 8
                                        color: netTile.tileActive ? Theme.textOnAccent : Theme.bgTileHover
                                        Rectangle {
                                            width: 12; height: 12; radius: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: netTile.tileActive ? 14 : 2
                                            color: Theme.surfaceChalkBright
                                            Behavior on x { NumberAnimation { duration: Theme.animFast } }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (ShellState.netType === "ethernet") {
                                                    ShellState.openSettings("Network & Bluetooth");
                                                } else {
                                                    ShellState.wifiOn = !ShellState.wifiOn;
                                                    Quickshell.execDetached(["nmcli", "radio", "wifi", ShellState.wifiOn ? "on" : "off"]);
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 6
                                    color: netTile.tileActive ? Theme.accentSoft : Theme.bgTileAlt
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        text: ShellState.wifiDetail + "  ›"
                                        color: netTile.tileActive ? Theme.textOnAccent : Theme.textSecondary
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.openSettings("Network & Bluetooth")
                                    }
                                }
                            }
                        }

                        // Tile 2: Bluetooth
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 68
                            radius: Theme.tileRadius
                            color: ShellState.btOn ? Theme.accent : Theme.bgTile
                            border.width: Theme.borderWidth
                            border.color: ShellState.btOn ? "transparent" : Theme.borderHairline
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Bluetooth"
                                        color: ShellState.btOn ? Theme.textOnAccent : Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        width: 28; height: 16; radius: 8
                                        color: ShellState.btOn ? Theme.textOnAccent : Theme.bgTileHover
                                        Rectangle {
                                            width: 12; height: 12; radius: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: ShellState.btOn ? 14 : 2
                                            color: Theme.surfaceChalkBright
                                            Behavior on x { NumberAnimation { duration: Theme.animFast } }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                ShellState.btOn = !ShellState.btOn;
                                                ShellState.btDetail = ShellState.btOn ? "Powered" : "Not connected";
                                                Quickshell.execDetached(["bluetoothctl", "power", ShellState.btOn ? "on" : "off"]);
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 6
                                    color: ShellState.btOn ? Theme.accentSoft : Theme.bgTileAlt
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        text: ShellState.btDetail + "  ›"
                                        color: ShellState.btOn ? Theme.textOnAccent : Theme.textSecondary
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.openSettings("Network & Bluetooth")
                                    }
                                }
                            }
                        }

                        // Tile 3: Focus Session
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 68
                            radius: Theme.tileRadius
                            color: ShellState.focusRunning ? Theme.accent : Theme.bgTile
                            border.width: Theme.borderWidth
                            border.color: ShellState.focusRunning ? "transparent" : Theme.borderHairline
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Focus"
                                        color: ShellState.focusRunning ? Theme.textOnAccent : Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        width: 28; height: 16; radius: 8
                                        color: ShellState.focusRunning ? Theme.textOnAccent : Theme.bgTileHover
                                        Rectangle {
                                            width: 12; height: 12; radius: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: ShellState.focusRunning ? 14 : 2
                                            color: Theme.surfaceChalkBright
                                            Behavior on x { NumberAnimation { duration: Theme.animFast } }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.toggleFocus()
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 6
                                    color: ShellState.focusRunning ? Theme.accentSoft : Theme.bgTileAlt
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        text: (ShellState.focusRunning ? ShellState.focusFormatted : "Off") + "  ›"
                                        color: ShellState.focusRunning ? Theme.textOnAccent : Theme.textSecondary
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.focusRunning ? ShellState.resetFocus() : ShellState.toggleFocus()
                                    }
                                }
                            }
                        }

                        // Tile 4: Power mode
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 68
                            radius: Theme.tileRadius
                            color: ShellState.playMode ? Theme.bgTileAlt : Theme.bgTile
                            border.width: Theme.borderWidth
                            border.color: ShellState.playMode ? Theme.accentCoral : Theme.borderHairline

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Power mode"
                                        color: Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Item { Layout.fillWidth: true }
                                    SvgIcon {
                                        name: "bolt"
                                        size: 13
                                        color: ShellState.powerMode === "Performance" ? Theme.accentCoral : "#E7DF86"
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 6
                                    color: Theme.bgTileAlt
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        text: ShellState.powerMode + "  ›"
                                        color: Theme.textSecondary
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.cyclePowerMode()
                            }
                        }
                    }

                    // Precision Volume Slider (Terracotta track + tick marks + visible thumb)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Volume"
                                color: Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                renderType: Text.NativeRendering
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.volPct + "%"
                                color: Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                renderType: Text.NativeRendering
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26

                            // Fine vernier tick marks underneath slider
                            Item {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                height: 6
                                Repeater {
                                    model: 15
                                    Rectangle {
                                        required property int index
                                        x: Math.round(index * Math.max(0, parent.width - 1) / 14)
                                        anchors.bottom: parent.bottom
                                        width: 1
                                        height: index % 2 === 0 ? 5 : 3
                                        color: Theme.borderStrong
                                    }
                                }
                            }

                            Rectangle {
                                id: volTrack
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 6
                                height: 6
                                radius: 3
                                color: Theme.bgTileAlt

                                Rectangle {
                                    width: Math.max(6, parent.width * Math.min(1, root.volPct / 100))
                                    height: parent.height
                                    radius: 3
                                    color: Theme.accentCoral
                                }

                                // Visible circular slider thumb
                                Rectangle {
                                    width: 14
                                    height: 14
                                    radius: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - width, parent.width * Math.min(1, root.volPct / 100) - width / 2))
                                    color: Theme.surfaceChalkBright
                                    border.width: 2
                                    border.color: Theme.bgPanel
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function applyVol(mx) {
                                    if (root.sinkAudio) {
                                        root.sinkAudio.volume = Math.max(0, Math.min(1, mx / width));
                                    }
                                }
                                onPressed: mouse => applyVol(mouse.x)
                                onPositionChanged: mouse => { if (pressed) applyVol(mouse.x); }
                            }
                        }
                    }

                    // Precision Brightness Slider (Pistachio track + tick marks + visible thumb)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Brightness"
                                color: Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                renderType: Text.NativeRendering
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: ShellState.brightnessVal + "%"
                                color: Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                renderType: Text.NativeRendering
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26

                            Item {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                height: 6
                                Repeater {
                                    model: 15
                                    Rectangle {
                                        required property int index
                                        x: Math.round(index * Math.max(0, parent.width - 1) / 14)
                                        anchors.bottom: parent.bottom
                                        width: 1
                                        height: index % 2 === 0 ? 5 : 3
                                        color: Theme.borderStrong
                                    }
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 6
                                height: 6
                                radius: 3
                                color: Theme.bgTileAlt

                                Rectangle {
                                    width: Math.max(6, parent.width * (ShellState.brightnessVal / 100))
                                    height: parent.height
                                    radius: 3
                                    color: Theme.accent
                                }

                                Rectangle {
                                    width: 14
                                    height: 14
                                    radius: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - width, parent.width * (ShellState.brightnessVal / 100) - width / 2))
                                    color: Theme.surfaceChalkBright
                                    border.width: 2
                                    border.color: Theme.bgPanel
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => ShellState.setBrightness((mouse.x / width) * 100)
                                onPositionChanged: mouse => { if (pressed) ShellState.setBrightness((mouse.x / width) * 100); }
                            }
                        }
                    }

                    // Compact Chalk Media Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68
                        radius: Theme.tileRadius
                        color: Theme.surfaceChalk
                        border.width: Theme.borderWidth
                        border.color: Theme.borderHairline

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 7
                                    clip: true
                                    color: "#1B3028"
                                    Image {
                                        anchors.fill: parent
                                        source: ShellState.mediaArtSource
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: ShellState.mediaTitle
                                        color: Theme.textOnChalk
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: ShellState.mediaArtist + " · " + ShellState.mediaSubLabel
                                        color: Theme.textMutedOnChalk
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    radius: Math.min(14, Theme.capsuleRadius)
                                    opacity: ShellState.mediaCanToggle ? 1.0 : 0.45
                                    color: mPlayMouse.containsMouse && ShellState.mediaCanToggle ? Theme.accentSoft : Theme.accent
                                    SvgIcon {
                                        anchors.centerIn: parent
                                        name: ShellState.mediaPlaying ? "pause" : "play"
                                        size: 12
                                        color: Theme.textOnAccent
                                    }
                                    MouseArea {
                                        id: mPlayMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: ShellState.mediaCanToggle
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: ShellState.mediaToggle()
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: ShellState.formatDuration(ShellState.mediaElapsedSec)
                                    color: Theme.textMutedOnChalk
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    renderType: Text.NativeRendering
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 2.5
                                    radius: 1.25
                                    color: "#301D3029"
                                    Rectangle {
                                        width: parent.width * ShellState.mediaProgress
                                        height: parent.height
                                        radius: 1.25
                                        color: Theme.textOnChalk
                                    }
                                }
                                Text {
                                    text: ShellState.formatDuration(ShellState.mediaLengthSec)
                                    color: Theme.textMutedOnChalk
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    renderType: Text.NativeRendering
                                }
                            }
                        }
                    }

                    // Bottom Bar: Night light + Sound output
                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            height: 26
                            width: nlTxt.implicitWidth + 18
                            radius: 8
                            color: ShellState.nightLight ? Theme.accentCoralSoft : (nlMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile)
                            border.width: Theme.borderWidth
                            border.color: ShellState.nightLight ? Theme.accentCoral : Theme.borderHairline
                            Text {
                                id: nlTxt
                                anchors.centerIn: parent
                                text: "Night light · " + (ShellState.nightLight ? "On" : "Off")
                                color: ShellState.nightLight ? Theme.accentCoral : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: nlMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggleNightLight()
                            }
                        }

                        Rectangle {
                            height: 26
                            width: sndTxt.implicitWidth + 18
                            radius: Theme.pillRadius
                            color: ShellState.soundEnabled ? Theme.accentCoralSoft : (sndMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile)
                            border.width: Theme.borderWidth
                            border.color: ShellState.soundEnabled ? Theme.accentCoral : Theme.borderHairline
                            Text {
                                id: sndTxt
                                anchors.centerIn: parent
                                text: "Soundscapes · " + (ShellState.soundEnabled ? "On" : "Off")
                                color: ShellState.soundEnabled ? Theme.accentCoral : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: sndMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggleSound()
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "Sound output  ›"
                            color: outMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                            font.family: Theme.fontUI
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                            MouseArea {
                                id: outMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.openSettings("Sound")
                            }
                        }
                    }
                }
            }

            // Bottom Card: Quick access 06 (matches PDF lower-right block)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 122
                radius: Theme.panelRadius
                color: Theme.bgPanelGlass
                border.width: Theme.borderWidth
                border.color: Theme.borderHairline

                Rectangle {
                    visible: Theme.specularRim
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.leftMargin: Theme.panelRadius; anchors.rightMargin: Theme.panelRadius
                    height: 1; color: Theme.specularColor
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Quick access"
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "06"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 3
                        rowSpacing: 7
                        columnSpacing: 7

                        Repeater {
                            model: [
                                { id: "search",   label: "Search" },
                                { id: "capture",  label: "Capture" },
                                { id: "clip",     label: "Clipboard" },
                                { id: "a11y",     label: "Accessibility" },
                                { id: "notifs",   label: "Notifications" },
                                { id: "settings", label: "All settings" }
                            ]

                            delegate: Rectangle {
                                id: qaTile
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 9
                                color: qaMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile
                                border.width: Theme.borderWidth
                                border.color: qaMouse.containsMouse ? Theme.borderStrong : Theme.borderHairline

                                Text {
                                    anchors.centerIn: parent
                                    text: qaTile.modelData.label
                                    color: Theme.textSecondary
                                    font.family: Theme.fontUI
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: qaMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const id = qaTile.modelData.id;
                                        if (id === "search") ShellState.toggleLauncher("");
                                        else if (id === "capture") ShellState.captureScreenshot(false);
                                        else if (id === "clip") ShellState.toggleLauncher("actions");
                                        else if (id === "a11y") ShellState.openSettings("Appearance");
                                        else if (id === "notifs") ShellState.toggleNotifications();
                                        else if (id === "settings") ShellState.openSettings("Overview");
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
