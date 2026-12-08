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
    readonly property int activeWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property string activeWsName: {
        const n = ShellState.workspaceNames[activeWsId];
        return n ? n.toUpperCase() : "PERSONAL SPACE";
    }
    readonly property string paddedWs: activeWsId < 10 ? ("0" + activeWsId) : ("" + activeWsId)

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

            // Left-Center: Active Window Capsule & 4 Geometric Controls (–, ⧉, □, ×)
            Rectangle {
                id: activeWinPill
                visible: ShellState.activeWindow !== null
                anchors.left: brandTxt.right
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                height: 28
                width: Math.min(264, activeWinRow.implicitWidth + 16)
                radius: 14
                color: Theme.bgDockGlass
                border.width: 1
                border.color: Theme.borderHairline

                RowLayout {
                    id: activeWinRow
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        Layout.maximumWidth: 130
                        text: ShellState.activeWindow ? ShellState.activeWindow.appClass : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    // 1. Minimize (–)
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: 11
                        color: minBtnMouse.containsMouse ? Theme.bgTileHover : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "–"
                            textFormat: Text.PlainText
                            color: minBtnMouse.containsMouse ? Theme.textBone : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: minBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([ShellState.winctlBin, "minimize"])
                        }
                    }

                    // 2. Float / Tile Toggle (⧉)
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: 11
                        readonly property bool isFloat: ShellState.activeWindow !== null && ShellState.activeWindow.floating
                        color: isFloat ? Theme.bgTileAlt : (fltBtnMouse.containsMouse ? Theme.bgTileHover : "transparent")
                        border.width: isFloat ? 1 : 0
                        border.color: isFloat ? Theme.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "⧉"
                            textFormat: Text.PlainText
                            color: (parent.isFloat || fltBtnMouse.containsMouse) ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: fltBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.float({ action = 'toggle' })"])
                        }
                    }

                    // 3. Expand / Revert (□)
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: 11
                        readonly property bool isMax: ShellState.activeWindow !== null && ShellState.activeWindow.fullscreen > 0
                        color: isMax ? Theme.bgTileAlt : (maxBtnMouse.containsMouse ? Theme.bgTileHover : "transparent")
                        border.width: isMax ? 1 : 0
                        border.color: isMax ? Theme.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "□"
                            textFormat: Text.PlainText
                            color: (parent.isMax || maxBtnMouse.containsMouse) ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: maxBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([ShellState.winctlBin, "expand"])
                        }
                    }

                    // 4. Close (×)
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: 11
                        readonly property color dangerCol: Theme.isLight ? "#B34C3B" : "#D47A6A"
                        color: closeBtnMouse.containsMouse ? (Theme.isLight ? "#22B34C3B" : "#28D47A6A") : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            textFormat: Text.PlainText
                            color: closeBtnMouse.containsMouse ? parent.dangerCol : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: closeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([ShellState.winctlBin, "close"])
                        }
                    }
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
                        width: 124
                        height: 28
                        radius: 14
                        color: leftMinMouse.containsMouse ? Theme.bgTile : Theme.bgDockGlass
                        border.width: 1
                        border.color: leftMinMouse.containsMouse ? Theme.accent : Theme.borderHairline
                        opacity: 0.0
                        transform: Scale { id: leftTabScale; origin.x: 62; origin.y: 14; xScale: 0.9; yScale: 0.9 }
                        Component.onCompleted: { opacity = 1.0; leftTabScale.xScale = 1.0; leftTabScale.yScale = 1.0; }
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 6
                            spacing: 6

                            Rectangle {
                                Layout.preferredWidth: 6
                                Layout.preferredHeight: 6
                                radius: 3
                                color: Theme.accent
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.appClass || "App"
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: leftMinMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                radius: 8
                                opacity: (leftMinMouse.containsMouse || leftCloseMouse.containsMouse) ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                color: leftCloseMouse.containsMouse ? (Theme.isLight ? "#22B34C3B" : "#28D47A6A") : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    textFormat: Text.PlainText
                                    color: leftCloseMouse.containsMouse ? (Theme.isLight ? "#B34C3B" : "#D47A6A") : Theme.textMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: leftCloseMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached([ShellState.winctlBin, "close", modelData.address])
                                }
                            }
                        }

                        MouseArea {
                            id: leftMinMouse
                            anchors.fill: parent
                            anchors.rightMargin: 22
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
                        width: 124
                        height: 28
                        radius: 14
                        color: rightMinMouse.containsMouse ? Theme.bgTile : Theme.bgDockGlass
                        border.width: 1
                        border.color: rightMinMouse.containsMouse ? Theme.accent : Theme.borderHairline
                        opacity: 0.0
                        transform: Scale { id: rightTabScale; origin.x: 62; origin.y: 14; xScale: 0.9; yScale: 0.9 }
                        Component.onCompleted: { opacity = 1.0; rightTabScale.xScale = 1.0; rightTabScale.yScale = 1.0; }
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 6
                            spacing: 6

                            Rectangle {
                                Layout.preferredWidth: 6
                                Layout.preferredHeight: 6
                                radius: 3
                                color: Theme.accent
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.appClass || "App"
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: rightMinMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                radius: 8
                                opacity: (rightMinMouse.containsMouse || rightCloseMouse.containsMouse) ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                color: rightCloseMouse.containsMouse ? (Theme.isLight ? "#22B34C3B" : "#28D47A6A") : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    textFormat: Text.PlainText
                                    color: rightCloseMouse.containsMouse ? (Theme.isLight ? "#B34C3B" : "#D47A6A") : Theme.textMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: rightCloseMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached([ShellState.winctlBin, "close", modelData.address])
                                }
                            }
                        }

                        MouseArea {
                            id: rightMinMouse
                            anchors.fill: parent
                            anchors.rightMargin: 22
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

    // 2. Left Floating App & Workspace Dock Rail (Top layer above DesktopHome; cleared by gaps_out.left = 64)
    PanelWindow {
        id: leftDock
        anchors {
            left: true
        }
        margins {
            left: 12
        }
        implicitWidth: 46
        implicitHeight: dockCol.implicitHeight + 16
        exclusiveZone: 0
        color: "transparent"
        visible: !ShellState.playMode && !ShellState.locked
        WlrLayershell.namespace: "paradox:dock"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            radius: 23
            color: Theme.bgDockGlass
            border.width: 1
            border.color: Theme.borderHairline

            ColumnLayout {
                id: dockCol
                anchors.centerIn: parent
                spacing: 10

                // Quick App & Surface Rail
                Repeater {
                    model: [
                        { id: "spaces", icon: "paradox-grid", primary: true },
                        { id: "term",   icon: "terminal",     primary: false },
                        { id: "files",  icon: "folder",       primary: false },
                        { id: "web",    icon: "globe",        primary: false },
                        { id: "ctrl",   icon: "sliders",      primary: false }
                    ]

                    delegate: Rectangle {
                        id: dockBtn
                        required property var modelData
                        readonly property bool highlighted: modelData.primary || (modelData.id === "ctrl" && ShellState.controlOpen)
                        Layout.alignment: Qt.AlignHCenter
                        width: modelData.primary ? 32 : 30
                        height: modelData.primary ? 32 : 30
                        radius: width / 2
                        color: modelData.primary
                            ? (ShellState.spacesOpen ? Theme.accentCoral : Theme.accent)
                            : (dockMouse.containsMouse || (modelData.id === "ctrl" && ShellState.controlOpen) ? Theme.bgTileHover : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        SvgIcon {
                            anchors.centerIn: parent
                            name: modelData.icon
                            size: 16
                            color: modelData.primary ? Theme.textOnAccent : (dockMouse.containsMouse ? Theme.textBone : Theme.textSecondary)
                        }

                        MouseArea {
                            id: dockMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (modelData.id === "spaces") {
                                    if (mouse.button === Qt.RightButton) ShellState.widgetsVisible = !ShellState.widgetsVisible;
                                    else ShellState.toggleSpaces();
                                } else if (modelData.id === "term") {
                                    Quickshell.execDetached(["foot"]);
                                } else if (modelData.id === "files") {
                                    ShellState.toggleLauncher("files");
                                } else if (modelData.id === "web") {
                                    ShellState.toggleLauncher("apps");
                                } else if (modelData.id === "ctrl") {
                                    ShellState.toggleControl();
                                }
                            }
                        }
                    }
                }

                // Subtle separator
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 20
                    height: 1
                    color: Theme.borderHairline
                }

                // Vertical Workspace Pills (Active Space glows as Terracotta Coral vertical pill)
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6

                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            id: wsPill
                            required property int index
                            readonly property int wsId: index + 1
                            readonly property bool active: root.activeWsId === wsId

                            Layout.alignment: Qt.AlignHCenter
                            width: 24
                            height: 32
                            radius: 12
                            color: active
                                ? Theme.accentCoral
                                : (wsMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile)
                            transform: Scale {
                                origin.x: 12
                                origin.y: 16
                                yScale: wsPill.active ? 1.0 : 0.6875
                                Behavior on yScale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                            }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            Text {
                                anchors.centerIn: parent
                                text: wsPill.wsId
                                color: wsPill.active ? Theme.textOnCoral : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                font.weight: wsPill.active ? Font.DemiBold : Font.Medium
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: wsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + wsPill.wsId + " })"])
                            }
                        }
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
