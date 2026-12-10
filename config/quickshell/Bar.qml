import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Item {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volPct: sinkAudio ? Math.round(sinkAudio.volume * 100) : 0
    function appIconName(cls) {
        const c = (cls || "").toLowerCase();
        if (c.includes("foot") || c.includes("kitty") || c.includes("alacritty") || c.includes("wezterm") || c.includes("ghostty") || c.startsWith("app")) return "terminal";
        if (c.includes("firefox") || c.includes("chrom") || c.includes("brave") || c.includes("zen")) return "globe";
        if (c.includes("nautilus") || c.includes("thunar") || c.includes("dolphin") || c.includes("files")) return "folder";
        if (c.includes("code") || c.includes("codium") || c.includes("nvim")) return "code";
        if (c.includes("pavucontrol") || c.includes("pulseaudio")) return "sliders";
        if (c.includes("mpv") || c.includes("vlc") || c.includes("spotify")) return "play";
        if (c.includes("loupe") || c.includes("swappy")) return "capture";
        return "window";
    }

    readonly property int activeWsId: ShellState.activeWorkspaceId
    readonly property int activeWsIndex: ShellState.activeWorkspaceIndex
    readonly property string activeWsName: {
        const n = ShellState.workspaceNames[activeWsId];
        return n ? n.toUpperCase() : "FOCUS";
    }
    readonly property string paddedWs: activeWsIndex < 10 ? ("0" + activeWsIndex) : ("" + activeWsIndex)

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // 1. Top Floating Rail (wordmark, clock/notifications pill, system cluster pill)
    PanelWindow {
        id: topBar
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: 46
        exclusiveZone: 46
        color: "transparent"
        visible: !ShellState.playMode && !ShellState.locked
        WlrLayershell.namespace: "paradox:bar"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16

            // Left: Clean Paradox wordmark (opens Launcher)
            Text {
                id: brandTxt
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "paradox"
                color: brandMouse.containsMouse ? Theme.accent : Theme.textBone
                font.family: Theme.fontUI
                font.pixelSize: 13
                font.weight: Font.Medium
                font.letterSpacing: 3.0
                renderType: Text.NativeRendering
                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                MouseArea {
                    id: brandMouse
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleLauncher("")
                }
            }

            // Center-Left Flanking Uniform Minimized Tabs (grows outward to the left)
            Row {
                id: leftMinDock
                anchors.right: clockPill.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                visible: ShellState.leftMinimized.length > 0

                Rectangle {
                    visible: ShellState.leftMinimizedOverflow > 0
                    height: 28
                    width: leftOverTxt.implicitWidth + 12
                    radius: 14
                    color: Theme.bgDockGlass
                    border.width: 1
                    border.color: Theme.borderHairline
                    Text {
                        id: leftOverTxt
                        anchors.centerIn: parent
                        text: "+" + ShellState.leftMinimizedOverflow
                        textFormat: Text.PlainText
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }

                Repeater {
                    model: ShellState.leftMinimized
                    delegate: Rectangle {
                        id: leftMinTab
                        required property var modelData
                        width: 28
                        height: 28
                        radius: 14
                        color: leftMinMouse.containsMouse ? Theme.bgTile : Theme.bgDockGlass
                        border.width: 1
                        border.color: leftMinMouse.containsMouse ? Theme.accent : Theme.borderHairline
                        opacity: 0.0
                        transform: Scale { id: leftTabScale; origin.x: 14; origin.y: 14; xScale: 0.85; yScale: 0.85 }
                        Component.onCompleted: { opacity = 1.0; leftTabScale.xScale = 1.0; leftTabScale.yScale = 1.0; }
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: root.appIconName(modelData.appClass)
                            size: 13
                            color: leftMinMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                        }

                        MouseArea {
                            id: leftMinMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.MiddleButton) Quickshell.execDetached([ShellState.winctlBin, "close", modelData.address]);
                                else Quickshell.execDetached([ShellState.winctlBin, "restore", modelData.address]);
                            }
                        }
                    }
                }
            }

            // Center: Date & Time Pill (opens Notifications & Calendar)
            Rectangle {
                id: clockPill
                anchors.centerIn: parent
                height: 30
                width: clockRow.implicitWidth + 24
                radius: 15
                color: ShellState.notificationsOpen ? Theme.bgTileAlt : (clockMouse.containsMouse ? Theme.bgTile : Theme.bgDockGlass)
                border.width: 1
                border.color: ShellState.notificationsOpen ? Theme.accent : Theme.borderHairline
                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                RowLayout {
                    id: clockRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: Qt.formatDateTime(clock.date, "ddd, dd MMM")
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleNotifications()
                }
            }

            // Center-Right Flanking Uniform Minimized Tabs (grows outward to the right)
            Row {
                id: rightMinDock
                anchors.left: clockPill.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                visible: ShellState.rightMinimized.length > 0

                Repeater {
                    model: ShellState.rightMinimized
                    delegate: Rectangle {
                        id: rightMinTab
                        required property var modelData
                        width: 28
                        height: 28
                        radius: 14
                        color: rightMinMouse.containsMouse ? Theme.bgTile : Theme.bgDockGlass
                        border.width: 1
                        border.color: rightMinMouse.containsMouse ? Theme.accent : Theme.borderHairline
                        opacity: 0.0
                        transform: Scale { id: rightTabScale; origin.x: 14; origin.y: 14; xScale: 0.85; yScale: 0.85 }
                        Component.onCompleted: { opacity = 1.0; rightTabScale.xScale = 1.0; rightTabScale.yScale = 1.0; }
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: root.appIconName(modelData.appClass)
                            size: 13
                            color: rightMinMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                        }

                        MouseArea {
                            id: rightMinMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.MiddleButton) Quickshell.execDetached([ShellState.winctlBin, "close", modelData.address]);
                                else Quickshell.execDetached([ShellState.winctlBin, "restore", modelData.address]);
                            }
                        }
                    }
                }

                Rectangle {
                    visible: ShellState.rightMinimizedOverflow > 0
                    height: 28
                    width: rightOverTxt.implicitWidth + 12
                    radius: 14
                    color: Theme.bgDockGlass
                    border.width: 1
                    border.color: Theme.borderHairline
                    Text {
                        id: rightOverTxt
                        anchors.centerIn: parent
                        text: "+" + ShellState.rightMinimizedOverflow
                        textFormat: Text.PlainText
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Right: Separated target regions (System Controls | Notifications | Side Crown | Session)
            Rectangle {
                id: sysPill
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 30
                width: sysRow.implicitWidth + 12
                radius: 15
                color: Theme.bgDockGlass
                border.width: 1
                border.color: Theme.borderHairline

                RowLayout {
                    id: sysRow
                    anchors.centerIn: parent
                    spacing: 4

                    // Region 1: Network + Sound + Battery/Metric -> Control Center
                    Rectangle {
                        Layout.preferredHeight: 24
                        Layout.preferredWidth: hwRow.implicitWidth + 14
                        radius: 12
                        color: ShellState.controlOpen ? Theme.bgTileAlt : (hwMouse.containsMouse ? Theme.bgTile : "transparent")

                        RowLayout {
                            id: hwRow
                            anchors.centerIn: parent
                            spacing: 8

                            SvgIcon {
                                name: ShellState.netType === "ethernet"
                                    ? "ethernet"
                                    : (ShellState.wifiOn ? "wifi" : "wifi-off")
                                size: 13
                                color: (ShellState.netType === "ethernet" || ShellState.wifiOn) ? Theme.textBone : Theme.textMuted
                            }

                            SvgIcon {
                                name: (root.sinkAudio && root.sinkAudio.muted) ? "mute" : "volume"
                                size: 13
                                color: (root.sinkAudio && root.sinkAudio.muted) ? Theme.accentCoral : Theme.textBone
                            }

                            RowLayout {
                                visible: ShellState.hasBattery
                                spacing: 4
                                SvgIcon {
                                    name: "battery"
                                    size: 14
                                    color: Theme.textBone
                                }
                                Text {
                                    text: ShellState.batteryPercent + "%"
                                    color: Theme.textBone
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                            }
                        }

                        MouseArea {
                            id: hwMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleControl()
                        }
                    }

                    // Region 2: Notifications Bell
                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: ShellState.notificationsOpen ? Theme.bgTileAlt : (bellMouse.containsMouse ? Theme.bgTile : "transparent")

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "bell"
                            size: 13
                            color: ShellState.doNotDisturb ? Theme.textMuted : Theme.textBone
                        }

                        Rectangle {
                            visible: ShellState.notificationCount > 0 && !ShellState.doNotDisturb
                            width: 5
                            height: 5
                            radius: 2.5
                            color: Theme.accent
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 4
                            anchors.rightMargin: 4
                        }

                        MouseArea {
                            id: bellMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleNotifications()
                        }
                    }

                    // Region 3: Side Crown Quick Dial
                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: ShellState.wheelOpen ? Theme.bgTileAlt : (crownMouse.containsMouse ? Theme.bgTile : "transparent")

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "crown"
                            size: 13
                            color: ShellState.wheelOpen ? Theme.accent : Theme.textBone
                        }

                        MouseArea {
                            id: crownMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleWheel()
                        }
                    }

                    // Region 4: Session / Power Menu
                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 12
                        color: ShellState.sessionOpen ? Theme.bgTileAlt : (pwrMouse.containsMouse ? Theme.bgTile : "transparent")

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "power"
                            size: 13
                            color: ShellState.sessionOpen ? Theme.accentCoral : Theme.textBone
                        }

                        MouseArea {
                            id: pwrMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleSession()
                        }
                    }
                }
            }
        }
    }

    // 2. Left Floating 3-Zone Smart Utility Dock + Emerging Fullscreen Circle
    PanelWindow {
        id: leftDock
        anchors {
            left: true
        }
        implicitWidth: collapsed ? 26 : 64
        implicitHeight: collapsed ? 64 : dockPill.implicitHeight + 16
        exclusiveZone: 0
        color: "transparent"
        visible: !ShellState.playMode && !ShellState.locked
        WlrLayershell.namespace: "paradox:dock"
        WlrLayershell.layer: ShellState.anyWindowExpanded ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        property bool manualExpanded: false
        readonly property bool collapsed: ShellState.anyWindowExpanded && !manualExpanded

        Connections {
            target: ShellState
            function onAnyWindowExpandedChanged() {
                if (!ShellState.anyWindowExpanded) leftDock.manualExpanded = false;
            }
            function onActiveWorkspaceIdChanged() {
                leftDock.manualExpanded = false;
            }
        }

        // COLLAPSED EMERGING CIRCLE (visible only when collapsed === true)
        Item {
            anchors.fill: parent
            visible: leftDock.collapsed

            Rectangle {
                width: 44
                height: 44
                radius: 22
                anchors.verticalCenter: parent.verticalCenter
                x: circleMouse.containsMouse ? -17 : -22
                Behavior on x {
                    NumberAnimation {
                        duration: ShellState.reduceMotion ? 0 : 150
                        easing.type: Easing.OutCubic
                    }
                }
                color: Theme.bgDockGlass
                border.width: 1
                border.color: circleMouse.containsMouse ? Theme.accentCoral : Theme.borderHairline

                Item {
                    x: 22
                    width: 22
                    height: parent.height

                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: -2
                        text: "›"
                        color: circleMouse.containsMouse ? Theme.accentCoral : Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: -2
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        color: Theme.accentCoral
                    }
                }
            }

            MouseArea {
                id: circleMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.PointingHandCursor
                onClicked: leftDock.manualExpanded = true
            }
        }

        // EXPANDED 3-ZONE SMART UTILITY DOCK
        Rectangle {
            id: dockPill
            visible: !leftDock.collapsed
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            implicitHeight: dockCol.implicitHeight + 16
            height: implicitHeight
            radius: 18
            color: Theme.bgDockGlass
            border.width: 1
            border.color: Theme.borderHairline

            ColumnLayout {
                id: dockCol
                anchors.centerIn: parent
                spacing: 6

                // Zone 1 — Launcher CTA + 4 Pinned Smart Apps
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 34
                    height: 34
                    radius: 11
                    color: (launcherBtnMouse.containsMouse && launcherBtnMouse.pressedButtons === Qt.NoButton) ? Theme.accentCoralDark : Theme.accentCoral
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }

                    SvgIcon {
                        anchors.centerIn: parent
                        name: "paradox-grid"
                        size: 16
                        color: Theme.textOnCoral
                    }

                    MouseArea {
                        id: launcherBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"]);
                            if (ShellState.anyWindowExpanded) leftDock.manualExpanded = false;
                        }
                    }
                }

                Repeater {
                    model: [
                        { id: "term",  icon: "terminal", cls: "^foot$",                                   exec: "/usr/bin/foot" },
                        { id: "files", icon: "folder",   cls: "org\\.gnome\\.Nautilus",               exec: "/usr/bin/nautilus" },
                        { id: "web",   icon: "globe",    cls: "firefox",                                  exec: "/usr/bin/firefox" },
                        { id: "code",  icon: "code",     cls: "^(code|Code|com\\.microsoft\\.VSCode)$", exec: "/usr/bin/code" }
                    ]

                    delegate: Item {
                        id: appBtn
                        required property var modelData
                        readonly property bool isRunning: ShellState.hasMatchingWindow(modelData.cls)
                        Layout.alignment: Qt.AlignHCenter
                        width: 40
                        height: 32

                        // 3x12 vertical peach-terracotta running indicator on left edge
                        Rectangle {
                            visible: appBtn.isRunning
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 12
                            radius: 1.5
                            color: Theme.accentCoral
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 32
                            height: 30
                            radius: 10
                            color: (appBtnMouse.containsMouse && appBtnMouse.pressedButtons === Qt.NoButton) ? Theme.bgTileHover : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            SvgIcon {
                                anchors.centerIn: parent
                                name: appBtn.modelData.icon
                                size: 15
                                color: (appBtnMouse.containsMouse && appBtnMouse.pressedButtons === Qt.NoButton) || appBtn.isRunning ? Theme.textBone : Theme.textSecondary
                            }
                        }

                        MouseArea {
                            id: appBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton) {
                                    ShellState.launchApp(appBtn.modelData.exec);
                                } else {
                                    ShellState.launchOrFocus(appBtn.modelData.cls, appBtn.modelData.exec);
                                }
                                if (ShellState.anyWindowExpanded) leftDock.manualExpanded = false;
                            }
                        }
                    }
                }

                // Hairline divider (22px)
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 22
                    height: 1
                    color: Theme.borderHairline
                }

                // Zone 2 — One-Click Utility Tools (Screenshot, Clipboard, Color Picker)
                Repeater {
                    model: [
                        { id: "shot", icon: "capture" },
                        { id: "clip", icon: "clipboard" },
                        { id: "pick", icon: "picker" }
                    ]

                    delegate: Rectangle {
                        id: utilBtn
                        required property var modelData
                        Layout.alignment: Qt.AlignHCenter
                        width: 32
                        height: 30
                        radius: 10
                        color: (utilMouse.containsMouse && utilMouse.pressedButtons === Qt.NoButton) ? Theme.bgTileHover : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: utilBtn.modelData.icon
                            size: 15
                            color: (utilMouse.containsMouse && utilMouse.pressedButtons === Qt.NoButton) ? Theme.textBone : Theme.textSecondary
                        }

                        MouseArea {
                            id: utilMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (utilBtn.modelData.id === "shot") {
                                    Quickshell.execDetached(["/usr/bin/sh", "-c", "$HOME/.local/bin/paradox-shot region &"]);
                                } else if (utilBtn.modelData.id === "clip") {
                                    Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggleClipboard"]);
                                } else if (utilBtn.modelData.id === "pick") {
                                    Quickshell.execDetached(["/usr/bin/sh", "-c", "$HOME/.local/bin/paradox-pick &"]);
                                }
                                if (ShellState.anyWindowExpanded) leftDock.manualExpanded = false;
                            }
                        }
                    }
                }

                // Hairline divider (22px)
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 22
                    height: 1
                    color: Theme.borderHairline
                }

                // Zone 3 — Quick OS Drawers (Spaces, Control Center, Collapse)
                Repeater {
                    model: [
                        { id: "spaces", icon: "spaces" },
                        { id: "ctrl",   icon: "sliders" }
                    ]

                    delegate: Rectangle {
                        id: drawerBtn
                        required property var modelData
                        readonly property bool active: (modelData.id === "spaces" && ShellState.spacesOpen)
                            || (modelData.id === "ctrl" && ShellState.controlOpen)
                        Layout.alignment: Qt.AlignHCenter
                        width: 32
                        height: 30
                        radius: 10
                        color: active ? Theme.bgTileAlt : ((drawerMouse.containsMouse && drawerMouse.pressedButtons === Qt.NoButton) ? Theme.bgTileHover : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: drawerBtn.modelData.icon
                            size: 15
                            color: drawerBtn.active ? Theme.accentCoral : ((drawerMouse.containsMouse && drawerMouse.pressedButtons === Qt.NoButton) ? Theme.textBone : Theme.textSecondary)
                        }

                        MouseArea {
                            id: drawerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (drawerBtn.modelData.id === "spaces") {
                                    ShellState.toggleSpaces();
                                } else if (drawerBtn.modelData.id === "ctrl") {
                                    ShellState.toggleControl();
                                }
                                if (ShellState.anyWindowExpanded) leftDock.manualExpanded = false;
                            }
                        }
                    }
                }

                // Collapse button ‹ (visible ONLY when anyWindowExpanded && manualExpanded)
                Rectangle {
                    visible: ShellState.anyWindowExpanded && leftDock.manualExpanded
                    Layout.alignment: Qt.AlignHCenter
                    width: 32
                    height: 24
                    radius: 8
                    color: collapseMouse.containsMouse ? Theme.bgTileHover : "transparent"
                    border.width: 1
                    border.color: collapseMouse.containsMouse ? Theme.accentCoral : Theme.borderHairline

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: collapseMouse.containsMouse ? Theme.accentCoral : Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: collapseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: leftDock.manualExpanded = false
                    }
                }
            }
        }
    }

    // 3. Bottom Metadata & Hint Strip (matches PDF footer across screens)
    PanelWindow {
        id: bottomBar
        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: 28
        exclusiveZone: 28
        color: "transparent"
        visible: !ShellState.playMode && !ShellState.locked
        WlrLayershell.namespace: "paradox:hint"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            anchors.leftMargin: 76
            anchors.rightMargin: 18

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.paddedWs + "  /  " + root.activeWsName
                color: spaceLinkMouse.containsMouse ? Theme.textBone : Theme.textDim
                font.family: Theme.fontMono
                font.pixelSize: 10
                font.letterSpacing: 0.6
                renderType: Text.NativeRendering

                MouseArea {
                    id: spaceLinkMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleSpaces()
                }
            }

            RowLayout {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                Text {
                    text: "Super  Search"
                    color: sHint.containsMouse ? Theme.textBone : Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                    MouseArea {
                        id: sHint
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleLauncher("")
                    }
                }
                Text { text: "/"; color: Theme.textInactive; font.pixelSize: 10 }
                Text {
                    text: "Super + W  Spaces"
                    color: wHint.containsMouse ? Theme.textBone : Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                    MouseArea {
                        id: wHint
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleSpaces()
                    }
                }
                Text { text: "/"; color: Theme.textInactive; font.pixelSize: 10 }
                Text {
                    text: "Alt + E  Crown"
                    color: cHint.containsMouse ? Theme.textBone : Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                    MouseArea {
                        id: cHint
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleWheel()
                    }
                }
                Text { text: "/"; color: Theme.textInactive; font.pixelSize: 10 }
                Text {
                    text: "Esc  Dismiss"
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
