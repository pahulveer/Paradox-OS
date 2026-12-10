import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 1000
    height: 610
    minimumWidth: 780
    minimumHeight: 500
    title: "Nexus — System Settings"
    readonly property bool light: PxTheme.isLight
    readonly property color bg:       PxTheme.bg
    readonly property color rail:     PxTheme.rail
    readonly property color surface:  PxTheme.surface
    readonly property color elevated: PxTheme.elevated
    readonly property color stroke:   PxTheme.stroke
    readonly property color fg:       PxTheme.fg
    readonly property color muted:    PxTheme.muted
    readonly property color accent:   PxTheme.accent
    readonly property color accentFg: PxTheme.accentFg
    readonly property color moss:     PxTheme.moss
    readonly property color slate:    PxTheme.slate
    readonly property color danger:   PxTheme.danger

    property string pendingSsid: ""
    property string searchQuery: ""

    readonly property var pages: [
        { id: "system",          label: "System",              sub: "Device hardware, hostname, and shortcuts",         icon: "system" },
        { id: "bluetooth",       label: "Bluetooth & devices", sub: "Wireless peripherals, pairing, and battery",       icon: "bluetooth" },
        { id: "network",         label: "Network & internet",  sub: "Ethernet, USB tethering, Wi-Fi, DNS, and VPN",     icon: "network" },
        { id: "personalization", label: "Personalization",     sub: "Moss/Chalk themes, wallpapers, and window layout", icon: "personalization" },
        { id: "audio",           label: "Sound",               sub: "Output/input devices, chime test, and app mixer",  icon: "audio" },
        { id: "display",         label: "Display",             sub: "Resolution, refresh rate, scaling, and Night Light", icon: "display" },
        { id: "input",           label: "Mouse & keyboard",    sub: "Pointer speed, acceleration, touchpad, and repeat", icon: "input" },
        { id: "power",           label: "Power & battery",     sub: "Performance profiles and energy telemetry",        icon: "power" },
        { id: "privacy",         label: "Privacy & security",  sub: "Firewall, SSH remote access, and session lock",    icon: "privacy" }
    ]

    readonly property var currentMeta: {
        for (let i = 0; i < pages.length; ++i) {
            if (pages[i].id === nexusEngine.activePage) return pages[i]
        }
        return pages[0]
    }

    readonly property var searchHits: {
        let q = searchQuery.trim().toLowerCase()
        if (q.length === 0) return []
        let out = []
        for (let i = 0; i < nexusEngine.searchCatalog.length; ++i) {
            let item = nexusEngine.searchCatalog[i]
            if (item.title.toLowerCase().indexOf(q) !== -1 ||
                item.cat.toLowerCase().indexOf(q) !== -1 ||
                item.keys.toLowerCase().indexOf(q) !== -1) {
                out.push(item)
            }
        }
        return out
    }

    color: bg

    Shortcut { sequence: "F5"; onActivated: nexusEngine.refreshActivePage() }
    Shortcut { sequence: "Ctrl+F"; onActivated: { sideSearch.forceActiveFocus(); sideSearch.selectAll() } }

    component NxToggle: Item {
        id: tg
        property bool checked: false
        signal toggled(bool value)
        width: 42; height: 24

        PxBox {
            anchors.fill: parent; radius: 12
            color: tg.checked ? accent : elevated
            borderColor: tg.checked ? accent : stroke; borderWidth: 1
        }
        PxBox {
            width: 18; height: 18; radius: 9; y: 3
            x: tg.checked ? 21 : 3
            color: tg.checked ? accentFg : fg; borderWidth: 0
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: tg.toggled(!tg.checked)
        }
    }

    component NxSlider: Item {
        id: sl
        property real value: 50
        property real from: 0
        property real to: 100
        property real stepSize: 1
        property color fillCol: accent
        signal movedValue(real v)

        height: 24
        readonly property real ratio: Math.max(0, Math.min(1, (value - from) / Math.max(0.0001, to - from)))

        PxBox {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 6; radius: 3
            color: bg; borderColor: stroke; borderWidth: 1
        }
        PxBox {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(6, parent.width * sl.ratio); height: 6; radius: 3
            color: sl.fillCol; borderWidth: 0
        }
        PxBox {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - 14, parent.width * sl.ratio - 7))
            width: 14; height: 14; radius: 7
            color: fg; borderColor: sl.fillCol; borderWidth: 1.5
        }

        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            function updateAt(mx) {
                let r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                let raw = sl.from + r * (sl.to - sl.from)
                let stepped = Math.round(raw / sl.stepSize) * sl.stepSize
                let v = Math.round(stepped * 100) / 100
                sl.value = v
                sl.movedValue(v)
            }
            onPressed: function(m) { updateAt(m.x) }
            onPositionChanged: function(m) { if (pressed) updateAt(m.x) }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

            // ==================== LEFT WINDOWS 11-STYLE SIDEBAR ====================
            Rectangle {
                Layout.preferredWidth: 252; Layout.fillHeight: true; color: rail
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke }

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 8

                    // User & Device Identity Header (Draggable window handle)
                    Item {
                        Layout.fillWidth: true; Layout.preferredHeight: 46
                        MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

                        RowLayout {
                            anchors.fill: parent; spacing: 10
                            PxBox {
                                width: 38; height: 38; radius: 19
                                color: accent; borderColor: accent; borderWidth: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: (nexusEngine.systemInfo.user || "C").slice(0, 1).toUpperCase()
                                    font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: accentFg
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 1
                                Text {
                                    text: nexusEngine.systemInfo.user || "creberus"
                                    textFormat: Text.PlainText; elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg
                                }
                                Text {
                                    text: (nexusEngine.systemInfo.host || "paradox") + "  \u00B7  Paradox OS"
                                    textFormat: Text.PlainText; elide: Text.ElideRight
                                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                                }
                            }
                        }
                    }

                    // Global Search Box (Ctrl+F)
                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8
                        color: bg; borderColor: sideSearch.activeFocus ? accent : stroke; borderWidth: 1

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 7
                            NexusIcon { name: "search"; size: 13; color: muted }
                            TextInput {
                                id: sideSearch
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: "Manrope"; font.pixelSize: 12
                                color: fg; selectionColor: accent; selectedTextColor: accentFg
                                selectByMouse: true
                                onTextChanged: searchQuery = text
                                Keys.onEscapePressed: { text = ""; focus = false }

                                Text {
                                    anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter
                                    text: "Find a setting  (Ctrl+F)"
                                    font.family: "Manrope"; font.pixelSize: 12; color: muted; opacity: 0.7
                                    visible: sideSearch.text.length === 0
                                }
                            }
                        }
                    }

                    // Search Results List (replaces categories while searching)
                    ListView {
                        visible: searchQuery.trim().length > 0
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 4
                        model: searchHits
                        delegate: PxBox {
                            required property var modelData
                            width: parent ? parent.width : 228
                            height: 46; radius: 8
                            color: srMa.containsMouse ? surface : "transparent"
                            borderColor: srMa.containsMouse ? stroke : "transparent"; borderWidth: 1
                            ColumnLayout {
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 6; anchors.bottomMargin: 6; spacing: 1
                                Text { Layout.fillWidth: true; text: modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg }
                                Text { text: modelData.cat; font.family: "JetBrains Mono"; font.pixelSize: 10; color: accent }
                            }
                            MouseArea {
                                id: srMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    nexusEngine.activePage = modelData.page
                                    sideSearch.text = ""
                                }
                            }
                        }
                    }

                    // 9 Windows 11-style Navigation Categories
                    ListView {
                        visible: searchQuery.trim().length === 0
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 3
                        model: pages
                        delegate: PxBox {
                            required property var modelData
                            readonly property bool sel: nexusEngine.activePage === modelData.id
                            width: parent ? parent.width : 228
                            height: 36; radius: 8
                            color: sel ? surface : (navMa.containsMouse ? elevated : "transparent")
                            borderColor: sel ? stroke : "transparent"; borderWidth: sel ? 1 : 0

                            PxBox {
                                visible: sel
                                width: 3; height: 16; radius: 1.5; color: accent; borderWidth: 0
                                anchors.left: parent.left; anchors.leftMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 10
                                NexusIcon { name: modelData.icon; size: 15; color: sel ? accent : muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label; textFormat: Text.PlainText; elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 13; font.bold: sel
                                    color: sel ? fg : muted
                                }
                            }

                            MouseArea {
                                id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: nexusEngine.activePage = modelData.id
                            }
                        }
                    }

                    // Bottom Live Theme Switcher
                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 36; radius: 8
                        color: surface; borderColor: stroke; borderWidth: 1
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            Text {
                                Layout.fillWidth: true
                                text: light ? "Chalk - Light" : "Moss - Dark"
                                font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg
                            }
                            NxToggle { checked: light; onToggled: function(v) { nexusEngine.setThemeMode(v) } }
                        }
                    }
                }
            }

            // ==================== RIGHT CONTENT PANE ====================
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

                // Windows 11-style Page Title Header (also draggable)
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 68
                    MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 12
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text {
                                text: currentMeta.label
                                font.family: "Manrope"; font.pixelSize: 20; font.bold: true; color: fg
                            }
                            Text {
                                text: currentMeta.sub
                                font.family: "Manrope"; font.pixelSize: 12; color: muted
                            }
                        }

                        PxBox {
                            height: 28; width: 82; radius: 7
                            color: refMa.containsMouse ? elevated : surface
                            borderColor: stroke; borderWidth: 1
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                NexusIcon { name: "refresh"; size: 12; color: muted; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Refresh"; font.family: "Manrope"; font.pixelSize: 11; color: fg; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: refMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.refreshActivePage() }
                        }
                    }
                }

                // Scrollable Settings Body
                ScrollView {
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    contentWidth: availableWidth

                    ColumnLayout {
                        width: win.width - 292
                        x: 20; y: 4
                        spacing: 12

                        // ==================== 1. SYSTEM ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "system"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: heroSys.implicitHeight + 28; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1

                                ColumnLayout {
                                    id: heroSys
                                    anchors.fill: parent; anchors.margins: 14; spacing: 10
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        PxBox {
                                            width: 44; height: 44; radius: 10; color: bg; borderColor: accent; borderWidth: 1
                                            NexusIcon { anchors.centerIn: parent; name: "nexus"; size: 22; color: accent }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            Text { text: nexusEngine.systemInfo.host || "fedora"; font.family: "Manrope"; font.pixelSize: 16; font.bold: true; color: fg }
                                            Text { text: nexusEngine.systemInfo.os || "Paradox OS"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: moss }
                                        }
                                        PxBox {
                                            height: 28; width: 104; radius: 7; color: bg; borderColor: stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "Rename PC"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: { hostInput.text = nexusEngine.systemInfo.host || ""; hostModal.open(); hostInput.forceActiveFocus() }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: stroke }

                                    Repeater {
                                        model: [
                                            { k: "KERNEL", v: nexusEngine.systemInfo.kernel || "" },
                                            { k: "COMPOSITOR", v: nexusEngine.systemInfo.compositor || "" },
                                            { k: "PROCESSOR", v: nexusEngine.systemInfo.cpu || "" },
                                            { k: "GRAPHICS", v: nexusEngine.systemInfo.gpu || "" },
                                            { k: "INSTALLED RAM", v: nexusEngine.systemInfo.ram || "" }
                                        ]
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true; spacing: 10
                                            Text { Layout.preferredWidth: 118; text: modelData.k; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                            Text { Layout.fillWidth: true; text: modelData.v; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 58; radius: 10
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "Paradox Core Utilities"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Text { text: "Launch native system managers directly"; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                    }
                                    Repeater {
                                        model: [
                                            { label: "Rift Files", bin: "rift" },
                                            { label: "Pulse Monitor", bin: "pulse" },
                                            { label: "Vault Disks", bin: "vault" }
                                        ]
                                        delegate: PxBox {
                                            required property var modelData
                                            height: 28; width: qlTxt.implicitWidth + 18; radius: 7
                                            color: bg; borderColor: stroke; borderWidth: 1
                                            Text { id: qlTxt; anchors.centerIn: parent; text: modelData.label; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.launchTool(modelData.bin) }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: kbCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: kbCol; anchors.fill: parent; anchors.margins: 12; spacing: 6
                                    Text { text: "SYSTEM KEYBOARD SHORTCUTS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Repeater {
                                        model: nexusEngine.keybinds
                                        delegate: RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true; spacing: 10
                                            PxBox {
                                                Layout.preferredWidth: 180; height: 24; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData.keys; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: moss }
                                            }
                                            Text { Layout.fillWidth: true; text: modelData.desc; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                                        }
                                    }
                                }
                            }
                        }

                        // ==================== 2. BLUETOOTH ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "bluetooth"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 60; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    NexusIcon { name: "bluetooth"; size: 18; color: nexusEngine.btPowered ? slate : muted }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: nexusEngine.btAvailable ? "Bluetooth" : "No Bluetooth Controller Detected"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Text { text: nexusEngine.btAvailable ? (nexusEngine.btPowered ? "Discoverable & ready to pair" : "Turn on to connect wireless audio or input") : "Attach a USB Bluetooth adapter to enable."; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                    }
                                    PxBox {
                                        visible: nexusEngine.btAvailable && nexusEngine.btPowered
                                        height: 28; width: 104; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: nexusEngine.btScanning ? "Scanning..." : "+ Add device"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.scanBluetooth() }
                                    }
                                    NxToggle { visible: nexusEngine.btAvailable; checked: nexusEngine.btPowered; onToggled: function(v) { nexusEngine.toggleBluetooth(v) } }
                                }
                            }

                            Repeater {
                                model: nexusEngine.btDevices
                                delegate: PxBox {
                                    required property var modelData
                                    Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 10
                                    color: surface; borderColor: modelData.connected ? slate : stroke; borderWidth: 1
                                    RowLayout {
                                        anchors.fill: parent; anchors.margins: 12; spacing: 10
                                        NexusIcon { name: "bluetooth"; size: 16; color: modelData.connected ? slate : muted }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            Text { text: modelData.name; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                            Text {
                                                text: modelData.mac + (modelData.connected ? "  \u00B7  Connected" : (modelData.paired ? "  \u00B7  Paired" : "  \u00B7  Available")) + (modelData.battery >= 0 ? ("  \u00B7  " + modelData.battery + "%") : "")
                                                font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                                            }
                                        }
                                        PxBox {
                                            height: 26; width: 84; radius: 7
                                            color: modelData.connected ? bg : accent
                                            borderColor: modelData.connected ? stroke : accent; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair"); font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: modelData.connected ? fg : accentFg }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (modelData.connected) nexusEngine.disconnectBt(modelData.mac)
                                                    else if (modelData.paired) nexusEngine.connectBt(modelData.mac)
                                                    else nexusEngine.pairBt(modelData.mac)
                                                }
                                            }
                                        }
                                        PxBox {
                                            visible: modelData.paired
                                            height: 26; width: 62; radius: 7; color: bg; borderColor: danger; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "Forget"; font.family: "Manrope"; font.pixelSize: 11; color: danger }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.removeBt(modelData.mac) }
                                        }
                                    }
                                }
                            }
                        }

                        // ==================== 3. NETWORK & INTERNET ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "network"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 74; radius: 12
                                color: surface; borderColor: nexusEngine.activeConnName !== "Offline" ? moss : stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 14
                                    PxBox {
                                        width: 42; height: 42; radius: 10; color: bg; borderColor: stroke; borderWidth: 1
                                        NexusIcon { anchors.centerIn: parent; name: "network"; size: 20; color: nexusEngine.activeConnName !== "Offline" ? moss : muted }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 2
                                        Text { text: nexusEngine.activeConnName; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg }
                                        Text { text: "IPv4 " + nexusEngine.activeIp + "  \u00B7  Gateway " + nexusEngine.activeGateway + "  \u00B7  DNS " + nexusEngine.activeDns; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 62; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "DNS Server Assignment"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Text { text: "Encrypted/fast public resolvers override DHCP DNS"; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                    }
                                    Repeater {
                                        model: [
                                            { id: "auto", label: "Auto" },
                                            { id: "cloudflare", label: "1.1.1.1" },
                                            { id: "google", label: "8.8.8.8" },
                                            { id: "quad9", label: "9.9.9.9" }
                                        ]
                                        delegate: PxBox {
                                            required property var modelData
                                            readonly property bool act: nexusEngine.dnsPreset === modelData.id
                                            height: 28; width: 64; radius: 7
                                            color: act ? accent : bg
                                            borderColor: act ? accent : stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: modelData.label; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: act; color: act ? accentFg : fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setDnsPreset(modelData.id) }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: ifaceCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: ifaceCol; anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    Text { text: "ADAPTERS & USB TETHERING"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Repeater {
                                        model: nexusEngine.interfaces
                                        delegate: PxBox {
                                            required property var modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 50; radius: 9
                                            color: bg; borderColor: modelData.connected ? (modelData.isUsb ? accent : moss) : stroke; borderWidth: 1
                                            RowLayout {
                                                anchors.fill: parent; anchors.margins: 10; spacing: 10
                                                NexusIcon { name: modelData.isUsb ? "usb" : "network"; size: 16; color: modelData.connected ? (modelData.isUsb ? accent : moss) : muted }
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: 1
                                                    RowLayout {
                                                        spacing: 8
                                                        Text { text: modelData.connection; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                                        PxBox {
                                                            height: 17; width: kLbl.implicitWidth + 10; radius: 4; color: surface; borderColor: stroke; borderWidth: 1
                                                            Text { id: kLbl; anchors.centerIn: parent; text: modelData.kind; font.family: "JetBrains Mono"; font.pixelSize: 9; font.bold: true; color: modelData.isUsb ? accent : moss }
                                                        }
                                                    }
                                                    Text { text: modelData.device + "  \u00B7  " + modelData.ip + "  \u00B7  " + modelData.state; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                                }
                                                PxBox {
                                                    visible: modelData.connected
                                                    height: 26; width: 84; radius: 7; color: surface; borderColor: stroke; borderWidth: 1
                                                    Text { anchors.centerIn: parent; text: "Disconnect"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.disconnectDevice(modelData.device) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: wifiCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: wifiCol; anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "WI-FI & VPN TUNNELS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        Item { Layout.fillWidth: true }
                                        PxBox {
                                            height: 24; width: 92; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "+ Import VPN"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { vpnPathInput.text = "~/Downloads/"; vpnModal.open(); vpnPathInput.forceActiveFocus() } }
                                        }
                                        PxBox {
                                            visible: nexusEngine.wifiAvailable && nexusEngine.wifiEnabled
                                            height: 24; width: 64; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "Scan"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.scanWifi() }
                                        }
                                        NxToggle { visible: nexusEngine.wifiAvailable; checked: nexusEngine.wifiEnabled; onToggled: function(v) { nexusEngine.toggleWifi(v) } }
                                    }

                                    Text {
                                        visible: !nexusEngine.wifiAvailable && nexusEngine.vpns.length === 0
                                        text: "Wired/USB connection active. Import an OpenVPN (.ovpn) or WireGuard (.conf) profile anytime."
                                        font.family: "Manrope"; font.pixelSize: 12; color: muted
                                    }

                                    Repeater {
                                        model: nexusEngine.wifiNetworks
                                        delegate: PxBox {
                                            required property var modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 8
                                            color: bg; borderColor: modelData.active ? accent : stroke; borderWidth: 1
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10
                                                Text { Layout.fillWidth: true; text: modelData.ssid; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; color: fg }
                                                Text { text: modelData.security + "  \u00B7  " + modelData.signal + "%"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                                PxBox {
                                                    height: 24; width: 72; radius: 6; color: modelData.active ? surface : accent; borderColor: modelData.active ? stroke : accent; borderWidth: 1
                                                    Text { anchors.centerIn: parent; text: modelData.active ? "Active" : "Connect"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: modelData.active ? moss : accentFg }
                                                    MouseArea {
                                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (modelData.active) return
                                                            if (modelData.secured) { pendingSsid = modelData.ssid; wifiPassInput.text = ""; wifiModal.open(); wifiPassInput.forceActiveFocus() }
                                                            else nexusEngine.connectWifi(modelData.ssid, "")
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Repeater {
                                        model: nexusEngine.vpns
                                        delegate: PxBox {
                                            required property var modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 8
                                            color: bg; borderColor: modelData.active ? moss : stroke; borderWidth: 1
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10
                                                Text { Layout.fillWidth: true; text: modelData.name + "  (" + modelData.type + ")"; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                                                NxToggle { checked: modelData.active; onToggled: function(v) { nexusEngine.toggleVpn(modelData.name, v) } }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ==================== 4. PERSONALIZATION ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "personalization"
                            Layout.fillWidth: true; spacing: 12

                            Text { text: "PARADOX REALMS (WORLDS)"; font.family: "JetBrains Mono"; font.pixelSize: 9.5; font.letterSpacing: 1.5; color: muted }

                            GridLayout {
                                Layout.fillWidth: true; columns: 5; columnSpacing: 8; rowSpacing: 8
                                Repeater {
                                    model: [
                                        { id: "moss",        name: "Moss",        sub: "Sanctuary",   bgCol: "#0D1210", cardCol: "#161E1B", actCol: "#EFA27A", rad: 10, bw: 1 },
                                        { id: "chronograph", name: "Chronograph", sub: "Watchmaker",  bgCol: "#0E0E10", cardCol: "#19191D", actCol: "#D99B4E", rad: 3,  bw: 1 },
                                        { id: "sumi",        name: "Sumi",        sub: "Manga Ink",   bgCol: "#09090B", cardCol: "#141418", actCol: "#E03E2D", rad: 0,  bw: 2 },
                                        { id: "vitreous",    name: "Vitreous",    sub: "LiquidGlass", bgCol: "#0A1016", cardCol: "#14202C", actCol: "#6CE0D4", rad: 13, bw: 1 },
                                        { id: "monolith",    name: "Monolith",    sub: "Brutalist",   bgCol: "#101012", cardCol: "#1C1C20", actCol: "#E85D3F", rad: 1,  bw: 2 }
                                    ]
                                    delegate: PxBox {
                                        required property var modelData
                                        readonly property bool isCurRealm: nexusEngine.activeRealm === modelData.id
                                        Layout.fillWidth: true; Layout.preferredHeight: 112; radius: 10
                                        color: surface
                                        borderColor: isCurRealm ? accent : stroke
                                        borderWidth: isCurRealm ? 1.5 : 1

                                        ColumnLayout {
                                            anchors.fill: parent; anchors.margins: 9; spacing: 6
                                            Rectangle {
                                                Layout.fillWidth: true; Layout.fillHeight: true
                                                radius: modelData.rad
                                                color: modelData.bgCol
                                                border.width: modelData.bw
                                                border.color: isCurRealm ? modelData.actCol : "#323A38"
                                                Rectangle {
                                                    width: 44; height: 22; radius: Math.max(0, modelData.rad - 2)
                                                    anchors.centerIn: parent
                                                    color: modelData.cardCol
                                                    border.width: modelData.bw
                                                    border.color: modelData.actCol
                                                    Rectangle {
                                                        width: 14; height: 4; radius: modelData.rad > 4 ? 2 : 0
                                                        color: modelData.actCol
                                                        anchors.centerIn: parent
                                                    }
                                                }
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 0
                                                Text { text: modelData.name; font.family: "Manrope"; font.pixelSize: 11.5; font.bold: true; color: isCurRealm ? accent : fg }
                                                Text { text: modelData.sub; font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: nexusEngine.setRealm(modelData.id)
                                        }
                                    }
                                }
                            }

                            Text { text: "POLARITY"; font.family: "JetBrains Mono"; font.pixelSize: 9.5; font.letterSpacing: 1.5; color: muted }


                            RowLayout {
                                Layout.fillWidth: true; spacing: 12

                                Repeater {
                                    model: [
                                        { lightCard: false, title: "Moss - Dark", sub: "Deep pine-charcoal & warm bone", bgHex: "#0F1412", cardHex: "#161E1B", actHex: "#EFA27A" },
                                        { lightCard: true,  title: "Chalk - Light", sub: "Warm mineral paper & forest ink", bgHex: "#F4F2EC", cardHex: "#E6E3DA", actHex: "#C96A44" }
                                    ]
                                    delegate: PxBox {
                                        required property var modelData
                                        readonly property bool activeTheme: light === modelData.lightCard
                                        Layout.fillWidth: true; Layout.preferredHeight: 118; radius: 12
                                        color: surface; borderColor: activeTheme ? accent : stroke; borderWidth: activeTheme ? 1.5 : 1

                                        ColumnLayout {
                                            anchors.fill: parent; anchors.margins: 12; spacing: 8
                                            PxBox {
                                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                                                color: modelData.bgHex; borderColor: stroke; borderWidth: 1
                                                PxBox {
                                                    width: 84; height: 34; radius: 6; anchors.centerIn: parent
                                                    color: modelData.cardHex; borderColor: modelData.actHex; borderWidth: 1
                                                    PxBox { width: 24; height: 8; radius: 4; color: modelData.actHex; borderWidth: 0; anchors.centerIn: parent }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: 0
                                                    Text { text: modelData.title; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                                    Text { text: modelData.sub; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                                }
                                                Text { visible: activeTheme; text: "ACTIVE"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: accent }
                                            }
                                        }

                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setThemeMode(modelData.lightCard) }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: wallCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: wallCol; anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    Text { text: "DESKTOP WALLPAPERS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Text {
                                        visible: nexusEngine.wallpapers.length === 0
                                        text: "Drop images into ~/Pictures to see live wallpaper thumbnails here."
                                        font.family: "Manrope"; font.pixelSize: 12; color: muted
                                    }
                                    GridLayout {
                                        visible: nexusEngine.wallpapers.length > 0
                                        Layout.fillWidth: true; columns: 4; columnSpacing: 8; rowSpacing: 8
                                        Repeater {
                                            model: nexusEngine.wallpapers
                                            delegate: PxBox {
                                                required property var modelData
                                                readonly property bool isCur: nexusEngine.activeWallpaper === modelData.path
                                                Layout.fillWidth: true; Layout.preferredHeight: 82; radius: 8
                                                color: bg; borderColor: isCur ? accent : stroke; borderWidth: isCur ? 1.5 : 1
                                                Image {
                                                    anchors.fill: parent; anchors.margins: 2
                                                    source: "file://" + modelData.path
                                                    sourceSize.width: 240; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.applyWallpaper(modelData.path) }
                                            }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: geoCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: geoCol; anchors.fill: parent; anchors.margins: 12; spacing: 10
                                    Text { text: "WINDOW GEOMETRY & SPACING (LIVE)"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 110; text: "CORNER RADIUS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 0; to: 22; value: nexusEngine.cornerRadius; onMovedValue: function(v) { nexusEngine.setWindowGeometry(nexusEngine.gapsIn, nexusEngine.gapsOut, v, nexusEngine.borderSize) } }
                                        Text { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; text: nexusEngine.cornerRadius + "px"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 110; text: "OUTER GAPS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 0; to: 32; value: nexusEngine.gapsOut; fillCol: moss; onMovedValue: function(v) { nexusEngine.setWindowGeometry(nexusEngine.gapsIn, v, nexusEngine.cornerRadius, nexusEngine.borderSize) } }
                                        Text { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; text: nexusEngine.gapsOut + "px"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 110; text: "BORDER WIDTH"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 0; to: 4; value: nexusEngine.borderSize; fillCol: slate; onMovedValue: function(v) { nexusEngine.setWindowGeometry(nexusEngine.gapsIn, nexusEngine.gapsOut, nexusEngine.cornerRadius, v) } }
                                        Text { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; text: nexusEngine.borderSize + "px"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                }
                            }
                        }

                        // ==================== 5. SOUND ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "audio"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 122; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 74; text: "OUTPUT"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 0; to: 150; value: nexusEngine.masterVolume; fillCol: nexusEngine.masterMuted ? muted : accent; onMovedValue: function(v) { nexusEngine.setMasterVolume(v) } }
                                        Text { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; text: nexusEngine.masterVolume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                                        PxBox {
                                            height: 26; width: 56; radius: 7; color: bg; borderColor: stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "Test"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.playTestSound() }
                                        }
                                        PxBox {
                                            height: 26; width: 62; radius: 7; color: nexusEngine.masterMuted ? danger : bg; borderColor: nexusEngine.masterMuted ? danger : stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: nexusEngine.masterMuted ? "Muted" : "Mute"; font.family: "Manrope"; font.pixelSize: 11; color: nexusEngine.masterMuted ? accentFg : fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleMasterMute() }
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 74; text: "INPUT MIC"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 0; to: 150; value: nexusEngine.micVolume; fillCol: nexusEngine.micMuted ? muted : moss; onMovedValue: function(v) { nexusEngine.setMicVolume(v) } }
                                        Text { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; text: nexusEngine.micVolume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                                        PxBox {
                                            height: 26; width: 62; radius: 7; color: nexusEngine.micMuted ? danger : bg; borderColor: nexusEngine.micMuted ? danger : stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: nexusEngine.micMuted ? "Muted" : "Mute"; font.family: "Manrope"; font.pixelSize: 11; color: nexusEngine.micMuted ? accentFg : fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleMicMute() }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: sinkCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: sinkCol; anchors.fill: parent; anchors.margins: 12; spacing: 6
                                    Text { text: "OUTPUT DEVICES"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Repeater {
                                        model: nexusEngine.audioSinks
                                        delegate: PxBox {
                                            required property var modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 38; radius: 8
                                            color: modelData.isDefault ? elevated : bg; borderColor: modelData.isDefault ? accent : stroke; borderWidth: 1
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                                Text { Layout.fillWidth: true; text: modelData.desc; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: modelData.isDefault; color: fg }
                                                Text { visible: modelData.isDefault; text: "ACTIVE"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: accent }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setDefaultSink(modelData.name) }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: appStreamCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: appStreamCol; anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    Text { text: "APP VOLUME MIXER"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Text { visible: nexusEngine.audioStreams.length === 0; text: "No active audio streams."; font.family: "Manrope"; font.pixelSize: 12; color: muted }
                                    Repeater {
                                        model: nexusEngine.audioStreams
                                        delegate: PxBox {
                                            required property var modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 8
                                            color: bg; borderColor: stroke; borderWidth: 1
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10
                                                Text { Layout.preferredWidth: 140; text: modelData.appName; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg }
                                                NxSlider { Layout.fillWidth: true; from: 0; to: 150; value: modelData.volume; fillCol: modelData.muted ? muted : moss; onMovedValue: function(v) { nexusEngine.setStreamVolume(modelData.id, v) } }
                                                Text { Layout.preferredWidth: 40; horizontalAlignment: Text.AlignRight; text: modelData.volume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                                PxBox {
                                                    height: 24; width: 54; radius: 6; color: modelData.muted ? danger : surface; borderColor: modelData.muted ? danger : stroke; borderWidth: 1
                                                    Text { anchors.centerIn: parent; text: modelData.muted ? "Off" : "Mute"; font.family: "Manrope"; font.pixelSize: 10; color: modelData.muted ? accentFg : fg }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleStreamMute(modelData.id) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ==================== 6. DISPLAY ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "display"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 112; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                Row {
                                    anchors.centerIn: parent; spacing: 12
                                    Repeater {
                                        model: nexusEngine.monitors
                                        delegate: PxBox {
                                            required property var modelData
                                            required property int index
                                            width: 156; height: 84; radius: 9
                                            color: bg; borderColor: accent; borderWidth: 1.5
                                            Column {
                                                anchors.centerIn: parent; spacing: 2
                                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: (index + 1) + "  \u00B7  " + modelData.name; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.width + " \u00D7 " + modelData.height; font.family: "JetBrains Mono"; font.pixelSize: 10; color: accent }
                                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.refresh + "  \u00B7  " + modelData.scale + "x"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                            }
                                        }
                                    }
                                }
                            }

                            Repeater {
                            model: nexusEngine.monitors
                            delegate: PxBox {
                                id: monCard
                                required property var modelData
                                readonly property var mon: modelData

                                Layout.fillWidth: true; implicitHeight: monCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1

                                ColumnLayout {
                                    id: monCol; anchors.fill: parent; anchors.margins: 12; spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 6
                                        Text { text: "SCALE"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; Layout.rightMargin: 6 }
                                        Repeater {
                                            model: ["1.00", "1.25", "1.50", "2.00"]
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool curScale: monCard.mon.scale === modelData
                                                height: 26; width: 54; radius: 6; color: curScale ? accent : bg; borderColor: curScale ? accent : stroke; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData + "x"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: curScale; color: curScale ? accentFg : fg }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.applyMonitor(monCard.mon.name, monCard.mon.currentMode, modelData) }
                                            }
                                        }
                                    }

                                    Text { text: "RESOLUTION PRESETS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }

                                    Flow {
                                        Layout.fillWidth: true; spacing: 6
                                        Repeater {
                                            model: monCard.mon.modes
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool curMode: monCard.mon.currentMode === modelData
                                                height: 26; width: mTxt.implicitWidth + 16; radius: 6; color: curMode ? elevated : bg; borderColor: curMode ? moss : stroke; borderWidth: 1
                                                Text { id: mTxt; anchors.centerIn: parent; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: curMode; color: curMode ? moss : fg }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: nexusEngine.applyMonitor(monCard.mon.name, modelData, monCard.mon.scale)
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 8
                                        Text { text: "CUSTOM"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        PxBox {
                                            Layout.preferredWidth: 164; height: 28; radius: 6; color: bg; borderColor: customModeIn.activeFocus ? accent : stroke; borderWidth: 1
                                            TextInput {
                                                id: customModeIn
                                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg; selectByMouse: true
                                                text: monCard.mon.currentMode.replace("Hz", "")
                                                Keys.onReturnPressed: nexusEngine.applyMonitor(monCard.mon.name, text, monCard.mon.scale)
                                            }
                                        }
                                        PxBox {
                                            height: 28; width: 68; radius: 6; color: accent; borderColor: accent; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: "Apply"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.applyMonitor(monCard.mon.name, customModeIn.text, monCard.mon.scale) }
                                        }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: nlCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            ColumnLayout {
                                id: nlCol; anchors.fill: parent; anchors.margins: 12; spacing: 12
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 100; text: "BRIGHTNESS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { visible: nexusEngine.brightnessAvailable; Layout.fillWidth: true; from: 5; to: 100; value: nexusEngine.brightness; onMovedValue: function(v) { nexusEngine.setBrightness(v) } }
                                        Text { visible: nexusEngine.brightnessAvailable; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; text: nexusEngine.brightness + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                        Text { visible: !nexusEngine.brightnessAvailable; Layout.fillWidth: true; text: "Hardware backlight unavailable on virtual/external display."; font.family: "Manrope"; font.pixelSize: 12; color: muted }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 100; text: "NIGHT LIGHT"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 2500; to: 6000; value: nexusEngine.nightLightTemp; fillCol: nexusEngine.nightLightActive ? accent : muted; onMovedValue: function(v) { nexusEngine.setNightLight(true, v) } }
                                        Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: nexusEngine.nightLightTemp + "K"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                        NxToggle { checked: nexusEngine.nightLightActive; onToggled: function(v) { nexusEngine.setNightLight(v, nexusEngine.nightLightTemp) } }
                                    }
                                }
                            }
                        }

                        // ==================== 7. MOUSE & KEYBOARD ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "input"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: msCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: msCol; anchors.fill: parent; anchors.margins: 12; spacing: 12
                                    Text { text: "MOUSE & POINTER (LIVE HYPRLAND)"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 120; text: "POINTER SPEED"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: -1.0; to: 1.0; stepSize: 0.05; value: nexusEngine.pointerSpeed; onMovedValue: function(v) { nexusEngine.setPointerSpeed(v) } }
                                        Text { Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight; text: (nexusEngine.pointerSpeed >= 0 ? "+" : "") + nexusEngine.pointerSpeed.toFixed(2); font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 8
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 1
                                            Text { text: "Acceleration Profile"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                            Text { text: "Flat gives raw 1:1 gaming precision; Adaptive accelerates fast flicks"; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                        }
                                        Repeater {
                                            model: ["flat", "adaptive"]
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool act: nexusEngine.accelProfile === modelData
                                                height: 28; width: 82; radius: 7; color: act ? accent : bg; borderColor: act ? accent : stroke; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData === "flat" ? "Flat (Raw)" : "Adaptive"; font.family: "Manrope"; font.pixelSize: 11; font.bold: act; color: act ? accentFg : fg }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setAccelProfile(modelData) }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { Layout.fillWidth: true; text: "Reverse / Natural Mouse Scroll"; font.family: "Manrope"; font.pixelSize: 13; color: fg }
                                        NxToggle { checked: nexusEngine.naturalScroll; onToggled: function(v) { nexusEngine.setNaturalScroll(v) } }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: tpCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: tpCol; anchors.fill: parent; anchors.margins: 12; spacing: 12
                                    Text { text: "TOUCHPAD & KEYBOARD"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { Layout.fillWidth: true; text: "Touchpad Tap-to-Click"; font.family: "Manrope"; font.pixelSize: 13; color: fg }
                                        NxToggle { checked: nexusEngine.tapToClick; onToggled: function(v) { nexusEngine.setTapToClick(v) } }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { Layout.fillWidth: true; text: "Touchpad Natural Scrolling"; font.family: "Manrope"; font.pixelSize: 13; color: fg }
                                        NxToggle { checked: nexusEngine.touchpadNaturalScroll; onToggled: function(v) { nexusEngine.setTouchpadNaturalScroll(v) } }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 120; text: "KEY REPEAT RATE"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 15; to: 70; value: nexusEngine.repeatRate; fillCol: moss; onMovedValue: function(v) { nexusEngine.setKeyboardRepeat(v, nexusEngine.repeatDelay) } }
                                        Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: nexusEngine.repeatRate + "/s"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Text { Layout.preferredWidth: 120; text: "REPEAT DELAY"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        NxSlider { Layout.fillWidth: true; from: 150; to: 650; stepSize: 10; value: nexusEngine.repeatDelay; fillCol: slate; onMovedValue: function(v) { nexusEngine.setKeyboardRepeat(nexusEngine.repeatRate, v) } }
                                        Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: nexusEngine.repeatDelay + "ms"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                }
                            }
                        }

                        // ==================== 8. POWER & BATTERY ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "power"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: ppCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                ColumnLayout {
                                    id: ppCol; anchors.fill: parent; anchors.margins: 12; spacing: 10
                                    Text { text: "POWER MODE"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 8
                                        Repeater {
                                            model: nexusEngine.availableProfiles
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool act: nexusEngine.powerProfile === modelData
                                                Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 9
                                                color: act ? elevated : bg; borderColor: act ? accent : stroke; borderWidth: 1
                                                Column {
                                                    anchors.centerIn: parent; spacing: 2
                                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData === "power-saver" ? "Best Power Efficiency" : (modelData === "performance" ? "Best Performance" : "Balanced"); font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: act ? accent : fg }
                                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setPowerProfile(modelData) }
                                            }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 92; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 14
                                    NexusIcon { name: "power"; size: 22; color: nexusEngine.batteryPresent ? moss : muted }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 4
                                        Text { text: nexusEngine.batteryPresent ? (nexusEngine.batteryPercent + "%  \u00B7  " + nexusEngine.batteryStatus) : nexusEngine.batteryStatus; font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg }
                                        Text {
                                            text: nexusEngine.batteryPresent ? ((nexusEngine.batteryWatts.length > 0 ? ("Draw: " + nexusEngine.batteryWatts + "  \u00B7  ") : "") + (nexusEngine.batteryHealth.length > 0 ? nexusEngine.batteryHealth : "Healthy cell telemetry")) : "Running on desktop/VM AC power."
                                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                                        }
                                        PxBox {
                                            visible: nexusEngine.batteryPresent; Layout.fillWidth: true; height: 6; radius: 3; color: bg; borderColor: stroke; borderWidth: 1
                                            PxBox { width: parent.width * (nexusEngine.batteryPercent / 100.0); height: parent.height; radius: 3; borderWidth: 0; color: nexusEngine.batteryPercent <= 20 ? danger : moss }
                                        }
                                    }
                                }
                            }
                        }

                        // ==================== 9. PRIVACY & SECURITY ====================
                        ColumnLayout {
                            visible: nexusEngine.activePage === "privacy"
                            Layout.fillWidth: true; spacing: 12

                            PxBox {
                                Layout.fillWidth: true; implicitHeight: fwCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: nexusEngine.firewallActive ? moss : stroke; borderWidth: 1
                                ColumnLayout {
                                    id: fwCol; anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 10
                                        NexusIcon { name: "privacy"; size: 18; color: nexusEngine.firewallActive ? moss : danger }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 1
                                            Text { text: "Paradox Firewall (firewalld)"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                            Text { text: nexusEngine.firewallActive ? ("Active  \u00B7  Zone: " + nexusEngine.firewallZone) : "Firewall is currently stopped"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        }
                                        NxToggle { checked: nexusEngine.firewallActive; onToggled: function(v) { nexusEngine.toggleFirewall(v) } }
                                    }
                                    Flow {
                                        visible: nexusEngine.firewallActive && nexusEngine.firewallServices.length > 0
                                        Layout.fillWidth: true; spacing: 6
                                        Repeater {
                                            model: nexusEngine.firewallServices
                                            delegate: PxBox {
                                                required property string modelData
                                                height: 22; width: fwSvc.implicitWidth + 14; radius: 5; color: bg; borderColor: stroke; borderWidth: 1
                                                Text { id: fwSvc; anchors.centerIn: parent; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
                                            }
                                        }
                                    }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 62; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "Remote SSH Access (sshd)"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Text { text: nexusEngine.sshdActive ? "Listening for SSH connections" : "SSH server stopped"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    }
                                    NxToggle { checked: nexusEngine.sshdActive; onToggled: function(v) { nexusEngine.toggleSshd(v) } }
                                }
                            }

                            PxBox {
                                Layout.fillWidth: true; Layout.preferredHeight: 62; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "PAM Wayland Session Lock"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Text { text: "Immediately lock screen with native PAM authentication"; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                                    }
                                    PxBox {
                                        height: 30; width: 96; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: "Lock Now"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.lockScreenNow() }
                                    }
                                }
                            }
                        }

                        Item { height: 14 }
                    }
                }

                // Bottom Status Bar
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
                    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                        Text { text: nexusEngine.busy ? "Applying system changes..." : ("Nexus  \u00B7  " + currentMeta.label); font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                        Item { Layout.fillWidth: true }
                        Text { text: nexusEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
                    }
                }
            }
        }
    }

    // Hostname Rename Modal
    Popup {
        id: hostModal; anchors.centerIn: parent; width: 360; modal: true; padding: 16
        background: PxBox { color: surface; radius: 12; borderColor: accent; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: "Rename This PC"; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Use letters, numbers, and hyphens (no spaces). Polkit authorization will be requested."; font.family: "Manrope"; font.pixelSize: 12; color: muted }
            PxBox {
                Layout.fillWidth: true; height: 34; radius: 8; color: bg; borderColor: stroke; borderWidth: 1
                TextInput {
                    id: hostInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter; font.family: "JetBrains Mono"; font.pixelSize: 12; color: fg; selectByMouse: true
                    Keys.onReturnPressed: { hostModal.close(); nexusEngine.setHostname(text) }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                PxBox {
                    width: 76; height: 28; radius: 7; color: elevated; borderColor: stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hostModal.close() }
                }
                PxBox {
                    width: 84; height: 28; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Save"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { hostModal.close(); nexusEngine.setHostname(hostInput.text) } }
                }
            }
        }
    }

    // Wi-Fi Password Modal
    Popup {
        id: wifiModal; anchors.centerIn: parent; width: 350; modal: true; padding: 16
        background: PxBox { color: surface; radius: 12; borderColor: accent; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: "Connect to " + pendingSsid; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            PxBox {
                Layout.fillWidth: true; height: 34; radius: 8; color: bg; borderColor: stroke; borderWidth: 1
                TextInput {
                    id: wifiPassInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter; echoMode: TextInput.Password
                    font.family: "Manrope"; font.pixelSize: 13; color: fg
                    Keys.onReturnPressed: { wifiModal.close(); nexusEngine.connectWifi(pendingSsid, text) }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                PxBox {
                    width: 76; height: 28; radius: 7; color: elevated; borderColor: stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wifiModal.close() }
                }
                PxBox {
                    width: 84; height: 28; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Connect"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { wifiModal.close(); nexusEngine.connectWifi(pendingSsid, wifiPassInput.text) } }
                }
            }
        }
    }

    // VPN Import Modal
    Popup {
        id: vpnModal; anchors.centerIn: parent; width: 410; modal: true; padding: 16
        background: PxBox { color: surface; radius: 12; borderColor: accent; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: "Import VPN Profile"; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Enter path to an OpenVPN (.ovpn) or WireGuard (.conf) profile:"; font.family: "Manrope"; font.pixelSize: 12; color: muted }
            PxBox {
                Layout.fillWidth: true; height: 34; radius: 8; color: bg; borderColor: stroke; borderWidth: 1
                TextInput {
                    id: vpnPathInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter; font.family: "JetBrains Mono"; font.pixelSize: 12; color: fg; selectByMouse: true
                    Keys.onReturnPressed: { vpnModal.close(); nexusEngine.importVpn(text) }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                PxBox {
                    width: 76; height: 28; radius: 7; color: elevated; borderColor: stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: vpnModal.close() }
                }
                PxBox {
                    width: 84; height: 28; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Import"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { vpnModal.close(); nexusEngine.importVpn(vpnPathInput.text) } }
                }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
