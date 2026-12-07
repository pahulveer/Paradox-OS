import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.settingsOpen || stAnim.running

    WlrLayershell.namespace: "paradox:settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.settingsOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "settings"
        function toggle(): void { ShellState.toggleSettings(""); }
        function open(cat: string): void { ShellState.openSettings(cat); }
        function close(): void { ShellState.closeSettings(); }
    }

    readonly property var categories: [
        "Overview",
        "Appearance",
        "Displays",
        "Workspaces",
        "Keyboard & mouse",
        "Network & Bluetooth",
        "Sound",
        "Power & battery",
        "Privacy & security",
        "About Paradox"
    ]

    readonly property var filteredCategories: {
        const q = catSearch.text.trim().toLowerCase();
        if (q.length === 0) return categories;
        return categories.filter(c => c.toLowerCase().includes(q));
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Connections {
        target: ShellState
        function onSettingsOpenChanged() {
            if (ShellState.settingsOpen) {
                catSearch.text = "";
                stKeys.forceActiveFocus();
            }
        }
    }

    Item {
        id: stKeys
        anchors.fill: parent
        Keys.onEscapePressed: ShellState.closeSettings()
    }

    // Backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2810211D" : "#5208120F"
        opacity: ShellState.settingsOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { id: stAnim; duration: Theme.animMid; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeSettings()
        }
    }

    // Main Settings Window (matches PDF panel_5, 860x528 sized for 1280x720)
    Rectangle {
        id: win
        width: 860
        height: 528
        anchors.centerIn: parent
        radius: Theme.panelRadius
        color: Theme.bgPanelGlass
        border.width: 1
        border.color: Theme.borderHairline
        opacity: ShellState.settingsOpen ? 1.0 : 0.0
        scale: ShellState.settingsOpen ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animMid } }
        Behavior on scale { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Window Titlebar
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 38

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14

                    SvgIcon { name: "brightness"; size: 13; color: Theme.textSecondary }

                    Item { Layout.fillWidth: true }
                    Text {
                        text: "Settings"
                        color: Theme.textSecondary
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }

                    // Close Button
                    Rectangle {
                        width: 24; height: 24; radius: 12
                        color: closeBtnM.containsMouse ? Theme.bgTileHover : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.textSecondary
                            font.pixelSize: 15
                        }
                        MouseArea {
                            id: closeBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeSettings()
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderHairline }

            // Split Sidebar + Content Area
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Left Category Sidebar
                Item {
                    Layout.preferredWidth: 208
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        // Sidebar Search Box
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            radius: 10
                            color: Theme.bgTile
                            border.width: 1
                            border.color: Theme.borderHairline

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8
                                SvgIcon { name: "search"; size: 12; color: Theme.textMuted }
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Find a setting"
                                        color: Theme.textDim
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        visible: catSearch.text.length === 0
                                    }
                                    TextInput {
                                        id: catSearch
                                        anchors.fill: parent
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        clip: true
                                    }
                                }
                            }
                        }

                        // Category List
                        ListView {
                            id: catList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 3
                            clip: true
                            model: root.filteredCategories
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Rectangle {
                                id: catItem
                                required property string modelData
                                readonly property bool active: ShellState.settingsCategory === modelData
                                width: catList.width
                                height: 32
                                radius: 10
                                color: active ? Theme.accent : (catM.containsMouse ? Theme.bgTile : "transparent")
                                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    text: catItem.modelData
                                    color: catItem.active ? Theme.textOnAccent : Theme.textSecondary
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    font.weight: catItem.active ? Font.Medium : Font.Normal
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: catM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.settingsCategory = catItem.modelData
                                }
                            }
                        }
                    }

                    // Right Sidebar Border
                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        width: 1
                        color: Theme.borderHairline
                    }
                }

                // Right Main Content Area
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: contentCol.implicitHeight + 28
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: contentCol
                        width: parent.width - 48
                        x: 24
                        y: 16
                        spacing: 11

                        // Section Header
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                spacing: 2
                                Text {
                                    text: ShellState.settingsCategory
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 20
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    text: {
                                        if (ShellState.settingsCategory === "Appearance") return "Make space feel like you.";
                                        if (ShellState.settingsCategory === "Overview") return "System telemetry and active desktop summary.";
                                        if (ShellState.settingsCategory === "Displays") return "Resolution, scaling and Night Light color warmth.";
                                        if (ShellState.settingsCategory === "Workspaces") return "Space labels and multi-workspace layout behavior.";
                                        if (ShellState.settingsCategory === "Keyboard & mouse") return "Paradox compositor shortcuts and Side Crown.";
                                        if (ShellState.settingsCategory === "Network & Bluetooth") return "Connectivity radios and active interfaces.";
                                        if (ShellState.settingsCategory === "Sound") return "PipeWire output volume and mute controls.";
                                        if (ShellState.settingsCategory === "Power & battery") return "Performance profile and Focus Session defaults.";
                                        if (ShellState.settingsCategory === "Privacy & security") return "Session lock, Do not disturb and notification privacy.";
                                        return "Paradox OS workstation environment details.";
                                    }
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: ShellState.settingsCategory === "Appearance"
                                text: "Changes save automatically"
                                color: Theme.textDim
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                renderType: Text.NativeRendering
                            }
                        }

                        // ============ CATEGORY 1: APPEARANCE (matches PDF panel_5 pixel-perfect!) ============
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: ShellState.settingsCategory === "Appearance"
                            spacing: 12

                            // Two Side-by-Side Live Preview Cards: Moss · Dark vs Chalk · Light
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                // Moss · Dark Preview Card
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 102
                                        radius: Theme.cardRadius
                                        clip: true
                                        border.width: !Theme.isLight ? 2 : 1
                                        border.color: !Theme.isLight ? Theme.accent : Theme.borderHairline

                                        Image {
                                            anchors.fill: parent
                                            source: Qt.resolvedUrl("assets/wallpaper_moss.png")
                                            fillMode: Image.PreserveAspectCrop
                                        }

                                        // Mini badge "Moss"
                                        Rectangle {
                                            x: 12; y: 12
                                            width: 44; height: 22; radius: 7
                                            color: "#E81B3028"
                                            Text { anchors.centerIn: parent; text: "Moss"; color: "#EEE9D6"; font.family: Theme.fontUI; font.pixelSize: 10 }
                                        }

                                        // Mini inner Appearance preview card
                                        Rectangle {
                                            x: 66; y: 12
                                            width: parent.width - 80
                                            height: 60
                                            radius: 8
                                            color: "#E81D3029"
                                            border.width: 1; border.color: "#22EAE6D2"
                                            Column {
                                                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 12; spacing: 6
                                                Text { text: "Appearance"; color: "#EEE9D6"; font.family: Theme.fontUI; font.pixelSize: 11 }
                                                Row {
                                                    spacing: 8
                                                    Text { text: "Accent"; color: "#90A496"; font.family: Theme.fontUI; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                                                    Rectangle { width: 28; height: 12; radius: 6; color: Theme.accent }
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.themeMode = "moss"
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "Moss · Dark"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; renderType: Text.NativeRendering }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: !Theme.isLight ? "✓ Selected" : "○"
                                            color: !Theme.isLight ? Theme.textSecondary : Theme.textDim
                                            font.family: Theme.fontUI
                                            font.pixelSize: 11
                                        }
                                    }
                                }

                                // Chalk · Light Preview Card
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 102
                                        radius: Theme.cardRadius
                                        clip: true
                                        border.width: Theme.isLight ? 2 : 1
                                        border.color: Theme.isLight ? Theme.accent : Theme.borderHairline

                                        Image {
                                            anchors.fill: parent
                                            source: Qt.resolvedUrl("assets/wallpaper_chalk.png")
                                            fillMode: Image.PreserveAspectCrop
                                        }

                                        Rectangle {
                                            x: 12; y: 12
                                            width: 46; height: 22; radius: 7
                                            color: "#F3EFE0"
                                            Text { anchors.centerIn: parent; text: "Chalk"; color: "#1D3029"; font.family: Theme.fontUI; font.pixelSize: 10 }
                                        }

                                        Rectangle {
                                            x: 68; y: 12
                                            width: parent.width - 82
                                            height: 60
                                            radius: 8
                                            color: "#F5EAE6D2"
                                            border.width: 1; border.color: "#221D3029"
                                            Column {
                                                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 12; spacing: 6
                                                Text { text: "Appearance"; color: "#1D3029"; font.family: Theme.fontUI; font.pixelSize: 11 }
                                                Row {
                                                    spacing: 8
                                                    Text { text: "Accent"; color: "#586C5F"; font.family: Theme.fontUI; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                                                    Rectangle { width: 28; height: 12; radius: 6; color: Theme.accent }
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.themeMode = "chalk"
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "Chalk · Light"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; renderType: Text.NativeRendering }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: Theme.isLight ? "✓ Selected" : "○"
                                            color: Theme.isLight ? Theme.textBone : Theme.textDim
                                            font.family: Theme.fontUI
                                            font.pixelSize: 11
                                        }
                                    }
                                }
                            }

                            // Accent color card (5 interactive circular swatches)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 54
                                radius: Theme.cardRadius
                                color: Theme.bgTile
                                border.width: 1; border.color: Theme.borderHairline

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16

                                    ColumnLayout {
                                        spacing: 2
                                        Text { text: "Accent color"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                        Text { text: Theme.accentTagline; color: Theme.textMuted; font.family: Theme.fontUI; font.pixelSize: 11 }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Row {
                                        spacing: 10
                                        Repeater {
                                            model: Theme.accentSwatches
                                            delegate: Rectangle {
                                                required property var modelData
                                                readonly property bool chosen: ShellState.accentId === modelData.id
                                                width: 24; height: 24; radius: 12
                                                color: modelData.hex
                                                border.width: chosen ? 2 : 0
                                                border.color: Theme.surfaceChalkBright

                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: parent.chosen
                                                    text: "✓"
                                                    color: "#15251D"
                                                    font.pixelSize: 12
                                                    font.weight: Font.Bold
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.accentId = parent.modelData.id
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Grouped Behavior Controls Card (Scale, Window corners, Reduce motion, Desktop widgets)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: behaviorCol.implicitHeight + 16
                                radius: Theme.cardRadius
                                color: Theme.bgTile
                                border.width: 1; border.color: Theme.borderHairline

                                ColumnLayout {
                                    id: behaviorCol
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 8
                                    spacing: 0

                                    // Row 1: Interface scale
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 43
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                            ColumnLayout {
                                                spacing: 1
                                                Text { text: "Interface scale"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                                Text { text: "Balanced spacing for everyday use"; color: Theme.textMuted; font.family: Theme.fontUI; font.pixelSize: 10 }
                                            }
                                            Item { Layout.fillWidth: true }
                                            Rectangle {
                                                height: 28; width: scaleLbl.implicitWidth + 24; radius: 8
                                                color: scaleM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                                Text {
                                                    id: scaleLbl
                                                    anchors.centerIn: parent
                                                    text: ShellState.scalePreset.charAt(0).toUpperCase() + ShellState.scalePreset.slice(1) + "  ⌄"
                                                    color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 11
                                                }
                                                MouseArea {
                                                    id: scaleM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const s = ["compact", "comfortable", "spacious"];
                                                        ShellState.scalePreset = s[(s.indexOf(ShellState.scalePreset) + 1) % s.length];
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.rightMargin: 10; height: 1; color: Theme.borderHairline }

                                    // Row 2: Window corners
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 43
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                            ColumnLayout {
                                                spacing: 1
                                                Text { text: "Window corners"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                                Text { text: "A softer edge to your workspace"; color: Theme.textMuted; font.family: Theme.fontUI; font.pixelSize: 10 }
                                            }
                                            Item { Layout.fillWidth: true }
                                            Rectangle {
                                                height: 28; width: cornLbl.implicitWidth + 24; radius: 8
                                                color: cornM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                                Text {
                                                    id: cornLbl
                                                    anchors.centerIn: parent
                                                    text: ShellState.cornerRadius + " px  ⌄"
                                                    color: Theme.textBone; font.family: Theme.fontMono; font.pixelSize: 11
                                                }
                                                MouseArea {
                                                    id: cornM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const r = [8, 12, 16, 24];
                                                        const idx = r.indexOf(ShellState.cornerRadius);
                                                        ShellState.cornerRadius = r[(idx + 1) % r.length];
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.rightMargin: 10; height: 1; color: Theme.borderHairline }

                                    // Row 3: Reduce motion
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 43
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                            ColumnLayout {
                                                spacing: 1
                                                Text { text: "Reduce motion"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                                Text { text: "Replace spatial transitions with instant response"; color: Theme.textMuted; font.family: Theme.fontUI; font.pixelSize: 10 }
                                            }
                                            Item { Layout.fillWidth: true }
                                            Rectangle {
                                                width: 36; height: 20; radius: 10
                                                color: ShellState.reduceMotion ? Theme.accent : Theme.bgTileHover
                                                Rectangle {
                                                    width: 14; height: 14; radius: 7; anchors.verticalCenter: parent.verticalCenter
                                                    x: ShellState.reduceMotion ? 19 : 3
                                                    color: ShellState.reduceMotion ? Theme.textOnAccent : Theme.surfaceChalkBright
                                                    Behavior on x { NumberAnimation { duration: Theme.animFast } }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.reduceMotion = !ShellState.reduceMotion }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.rightMargin: 10; height: 1; color: Theme.borderHairline }

                                    // Row 4: Desktop widgets strip
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 43
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                            ColumnLayout {
                                                spacing: 1
                                                Text { text: "Home desktop widgets"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                                Text { text: "Show clock, media, focus timer and telemetry cards"; color: Theme.textMuted; font.family: Theme.fontUI; font.pixelSize: 10 }
                                            }
                                            Item { Layout.fillWidth: true }
                                            Rectangle {
                                                width: 36; height: 20; radius: 10
                                                color: ShellState.widgetsVisible ? Theme.accent : Theme.bgTileHover
                                                Rectangle {
                                                    width: 14; height: 14; radius: 7; anchors.verticalCenter: parent.verticalCenter
                                                    x: ShellState.widgetsVisible ? 19 : 3
                                                    color: ShellState.widgetsVisible ? Theme.textOnAccent : Theme.surfaceChalkBright
                                                    Behavior on x { NumberAnimation { duration: Theme.animFast } }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.widgetsVisible = !ShellState.widgetsVisible }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ============ CATEGORY 2+: FUNCTIONAL DETAIL CARDS FOR EVERY TAB ============
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: genCol.implicitHeight + 28
                            radius: Theme.cardRadius
                            color: Theme.bgTile
                            border.width: 1; border.color: Theme.borderHairline
                            visible: ShellState.settingsCategory !== "Appearance"

                            ColumnLayout {
                                id: genCol
                                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                                anchors.margins: 16
                                spacing: 12

                                // Dynamic live settings details depending on active tab
                                Repeater {
                                    model: {
                                        const c = ShellState.settingsCategory;
                                        if (c === "Overview" || c === "About Paradox") {
                                            return [
                                                { k: "Desktop",    v: "Paradox OS · Moss / Chalk Edition" },
                                                { k: "Compositor", v: "Hyprland (Lua Config) · Virtual-1" },
                                                { k: "Shell",      v: "Quickshell 0.2.1 · Software Rasterizer" },
                                                { k: "CPU Load",   v: Math.round(ShellState.cpuPercent) + "%" },
                                                { k: "Memory",     v: ShellState.ramUsedGb + " / " + ShellState.ramTotalGb },
                                                { k: "OS",         v: "Fedora Linux 45" }
                                            ];
                                        }
                                        if (c === "Displays") {
                                            return [
                                                { k: "Primary output", v: "Virtual-1 · 1920 × 1080 @ 60 Hz" },
                                                { k: "Fractional scale", v: "1.5× (1280 × 720 logical)" },
                                                { k: "Night Light", v: ShellState.nightLight ? "Warm (4200K On)" : "Off (6500K Standard)" },
                                                { k: "Software Brightness", v: ShellState.brightnessVal + "%" }
                                            ];
                                        }
                                        if (c === "Workspaces") {
                                            return [
                                                { k: "Space 01", v: ShellState.workspaceNames[1] },
                                                { k: "Space 02", v: ShellState.workspaceNames[2] },
                                                { k: "Space 03", v: ShellState.workspaceNames[3] },
                                                { k: "Space 04", v: ShellState.workspaceNames[4] }
                                            ];
                                        }
                                        if (c === "Keyboard & mouse") {
                                            return [
                                                { k: "Super / Alt + Space", v: "Open Paradox Search & App Actions" },
                                                { k: "Super + W",           v: "Open Your Spaces workspace overview" },
                                                { k: "Alt + E / Super + E", v: "Open Side Command Crown (Non-CC)" },
                                                { k: "Super + A / Alt + C", v: "Open Side Device Controls Drawer" },
                                                { k: "Super + N",           v: "Open Notifications & Calendar Drawer" },
                                                { k: "Super + ,",           v: "Open Settings" },
                                                { k: "Super + X",           v: "Open Session / Power Guard" },
                                                { k: "Super + L",           v: "Lock Screen (PAM Auth)" },
                                                { k: "Super + G",           v: "Toggle Play Mode HUD" }
                                            ];
                                        }
                                        if (c === "Network & Bluetooth") {
                                            return [
                                                { k: "Primary Connection", v: ShellState.netLabel + " (" + ShellState.wifiDetail + ")" },
                                                { k: "Wi-Fi Radio",        v: ShellState.wifiOn ? "Enabled" : "Disabled" },
                                                { k: "Bluetooth",          v: ShellState.btDetail }
                                            ];
                                        }
                                        if (c === "Sound") {
                                            return [
                                                { k: "Default Output", v: root.sink ? (root.sink.description || root.sink.name) : "PipeWire Default Sink" },
                                                { k: "Output Volume",  v: (root.sinkAudio ? Math.round(root.sinkAudio.volume * 100) : 0) + "%" },
                                                { k: "Muted",          v: (root.sinkAudio && root.sinkAudio.muted) ? "Yes" : "No" }
                                            ];
                                        }
                                        if (c === "Power & battery") {
                                            return [
                                                { k: "Power Profile",    v: ShellState.powerMode },
                                                { k: "Power Source",     v: ShellState.batteryDetail },
                                                { k: "Focus Duration",   v: ShellState.focusDurationMins + " minutes" },
                                                { k: "Play Mode",        v: ShellState.playMode ? "Active (Blur disabled)" : "Calm (Default)" }
                                            ];
                                        }
                                        return [
                                            { k: "Screen Locker",    v: "PAM (hyprlock) · Password required" },
                                            { k: "Do Not Disturb",   v: ShellState.doNotDisturb ? "Enabled" : "Disabled" },
                                            { k: "Notifications",    v: ShellState.recentNotifications.length + " stored" }
                                        ];
                                    }

                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Text {
                                            text: modelData.k
                                            color: Theme.textMuted
                                            font.family: Theme.fontUI
                                            font.pixelSize: 12
                                            renderType: Text.NativeRendering
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: modelData.v
                                            color: Theme.textBone
                                            font.family: Theme.fontMono
                                            font.pixelSize: 12
                                            renderType: Text.NativeRendering
                                        }
                                    }
                                }

                                // Quick contextual action buttons inside subpages
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 8
                                    spacing: 8

                                    Rectangle {
                                        visible: ShellState.settingsCategory === "Displays"
                                        height: 30; width: 140; radius: 15
                                        color: Theme.accent
                                        Text { anchors.centerIn: parent; text: ShellState.nightLight ? "Disable Night Light" : "Enable Night Light"; color: Theme.textOnAccent; font.family: Theme.fontUI; font.pixelSize: 11; font.weight: Font.Medium }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNightLight() }
                                    }

                                    Rectangle {
                                        visible: ShellState.settingsCategory === "Sound"
                                        height: 30; width: 130; radius: 15
                                        color: Theme.accent
                                        Text { anchors.centerIn: parent; text: (root.sinkAudio && root.sinkAudio.muted) ? "Unmute Audio" : "Mute Audio"; color: Theme.textOnAccent; font.family: Theme.fontUI; font.pixelSize: 11; font.weight: Font.Medium }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted; } }
                                    }

                                    Rectangle {
                                        visible: ShellState.settingsCategory === "Power & battery"
                                        height: 30; width: 148; radius: 15
                                        color: Theme.accent
                                        Text { anchors.centerIn: parent; text: "Cycle Power Mode"; color: Theme.textOnAccent; font.family: Theme.fontUI; font.pixelSize: 11; font.weight: Font.Medium }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.cyclePowerMode() }
                                    }

                                    Rectangle {
                                        visible: ShellState.settingsCategory === "Privacy & security"
                                        height: 30; width: 140; radius: 15
                                        color: Theme.accentCoral
                                        Text { anchors.centerIn: parent; text: "Lock Session Now"; color: Theme.textOnCoral; font.family: Theme.fontUI; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.lock() }
                                    }

                                    Item { Layout.fillWidth: true }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
