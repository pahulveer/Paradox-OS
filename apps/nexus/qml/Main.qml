import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 980
    height: 610
    minimumWidth: 740
    minimumHeight: 480
    title: "Nexus — Settings & Hardware Hub"

    readonly property bool light: nexusEngine.isLight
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
    readonly property color slate:    light ? "#3A6478" : "#86AAB8"
    readonly property color danger:   light ? "#B34C3B" : "#D47A6A"

    property string pendingSsid: ""
    property string selectedScale: "1.00"

    color: bg

    Shortcut { sequence: "F5"; onActivated: nexusEngine.refreshActivePage() }

    // Reusable Sleek Toggle Switch
    component NxToggle: Item {
        id: tg
        property bool checked: false
        signal toggled(bool value)
        width: 42; height: 24

        PxBox {
            anchors.fill: parent
            radius: 12
            color: tg.checked ? accent : elevated
            borderColor: tg.checked ? accent : stroke
            borderWidth: 1
        }
        PxBox {
            width: 18; height: 18; radius: 9
            y: 3
            x: tg.checked ? 21 : 3
            color: tg.checked ? accentFg : fg
            borderWidth: 0
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: tg.toggled(!tg.checked)
        }
    }

    // Reusable Sleek Slider
    component NxSlider: Item {
        id: sl
        property real value: 50
        property real from: 0
        property real to: 100
        property color fillCol: accent
        signal movedValue(real v)

        height: 24
        readonly property real ratio: Math.max(0, Math.min(1, (value - from) / Math.max(1, to - from)))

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
                let v = Math.round(sl.from + r * (sl.to - sl.from))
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

        // Header
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 46; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10

                Row {
                    spacing: 8
                    NexusIcon { name: "nexus"; size: 17; color: accent; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: "NEXUS"
                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0
                        color: fg; anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Text {
                    text: "HARDWARE & SYSTEM CONTROL"
                    font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4; color: muted
                }

                Item { Layout.fillWidth: true }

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
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Body: Left Navigation Rail + Active Page
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

            // Left Navigation Rail
            Rectangle {
                Layout.preferredWidth: 210; Layout.fillHeight: true; color: rail
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke }

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 4

                    Text {
                        text: "MODULES"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.6; color: muted
                        Layout.leftMargin: 8; Layout.bottomMargin: 4
                    }

                    Repeater {
                        model: [
                            { id: "network",   label: "Network & USB", icon: "network" },
                            { id: "bluetooth", label: "Bluetooth",     icon: "bluetooth" },
                            { id: "audio",     label: "Audio Mixer",   icon: "audio" },
                            { id: "display",   label: "Display",       icon: "display" },
                            { id: "power",     label: "Power",         icon: "power" },
                            { id: "system",    label: "System & OS",   icon: "system" }
                        ]
                        delegate: PxBox {
                            required property var modelData
                            readonly property bool sel: nexusEngine.activePage === modelData.id
                            Layout.fillWidth: true; Layout.preferredHeight: 36; radius: 8
                            color: sel ? surface : (navMa.containsMouse ? elevated : "transparent")
                            borderColor: sel ? accent : "transparent"
                            borderWidth: sel ? 1 : 0

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10
                                NexusIcon { name: modelData.icon; size: 15; color: sel ? accent : muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    font.family: "Manrope"; font.pixelSize: 13; font.bold: sel
                                    color: sel ? fg : muted
                                }
                            }

                            MouseArea {
                                id: navMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: nexusEngine.activePage = modelData.id
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Quick Theme Switch Chip
                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 36; radius: 8
                        color: surface; borderColor: stroke; borderWidth: 1
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            Text {
                                text: light ? "Chalk - Light" : "Moss - Dark"
                                font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg
                                Layout.fillWidth: true
                            }
                            NxToggle {
                                checked: light
                                onToggled: function(v) { nexusEngine.setThemeMode(v) }
                            }
                        }
                    }
                }
            }

            // Right Active Content ScrollPane
            ScrollView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: win.width - 238
                    x: 14; y: 14
                    spacing: 12

                    // ==================== 1. NETWORK ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "network"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "NETWORK, VPN & USB TETHERING"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: ifaceCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1

                            ColumnLayout {
                                id: ifaceCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 8
                                Text { text: "ACTIVE INTERFACES"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }

                                Repeater {
                                    model: nexusEngine.interfaces
                                    delegate: PxBox {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.preferredHeight: 54; radius: 9
                                        color: bg; borderColor: modelData.connected ? (modelData.isUsb ? accent : moss) : stroke; borderWidth: 1

                                        RowLayout {
                                            anchors.fill: parent; anchors.margins: 10; spacing: 10
                                            NexusIcon { name: modelData.isUsb ? "usb" : "network"; size: 17; color: modelData.connected ? (modelData.isUsb ? accent : moss) : muted }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 2
                                                RowLayout {
                                                    spacing: 8
                                                    Text { text: modelData.connection; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                                    PxBox {
                                                        height: 18; width: kLbl.implicitWidth + 10; radius: 4
                                                        color: surface; borderColor: stroke; borderWidth: 1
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
                                id: wifiCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 8
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "WI-FI NETWORKS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Item { Layout.fillWidth: true }
                                    PxBox {
                                        visible: nexusEngine.wifiAvailable && nexusEngine.wifiEnabled
                                        height: 24; width: 64; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: "Scan"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.scanWifi() }
                                    }
                                    NxToggle {
                                        visible: nexusEngine.wifiAvailable
                                        checked: nexusEngine.wifiEnabled
                                        onToggled: function(v) { nexusEngine.toggleWifi(v) }
                                    }
                                }

                                Text {
                                    visible: !nexusEngine.wifiAvailable
                                    text: "No Wi-Fi adapter detected (Ethernet / USB Tethering active)."
                                    font.family: "Manrope"; font.pixelSize: 12; color: muted
                                }

                                Repeater {
                                    model: nexusEngine.wifiNetworks
                                    delegate: PxBox {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 8
                                        color: bg; borderColor: modelData.active ? accent : stroke; borderWidth: 1
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10
                                            NexusIcon { name: "network"; size: 15; color: modelData.active ? accent : moss }
                                            Text { Layout.fillWidth: true; text: modelData.ssid; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; font.bold: modelData.active; color: fg }
                                            Text { text: modelData.security + "  \u00B7  " + modelData.signal + "%"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                            PxBox {
                                                height: 24; width: 72; radius: 6
                                                color: modelData.active ? surface : accent
                                                borderColor: modelData.active ? stroke : accent; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData.active ? "Active" : "Connect"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: modelData.active ? moss : accentFg }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        if (modelData.active) return
                                                        if (modelData.secured) {
                                                            pendingSsid = modelData.ssid
                                                            wifiPassInput.text = ""
                                                            wifiModal.open()
                                                            wifiPassInput.forceActiveFocus()
                                                        } else {
                                                            nexusEngine.connectWifi(modelData.ssid, "")
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: vpnCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1

                            ColumnLayout {
                                id: vpnCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 8
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "VPN TUNNELS (OPENVPN / WIREGUARD)"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Item { Layout.fillWidth: true }
                                    PxBox {
                                        height: 24; width: 92; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: "+ Import VPN"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { vpnPathInput.text = "~/Downloads/"; vpnModal.open(); vpnPathInput.forceActiveFocus() } }
                                    }
                                }
                                Text {
                                    visible: nexusEngine.vpns.length === 0
                                    text: "No VPN profiles imported yet. Click + Import VPN to add a .ovpn or WireGuard .conf file."
                                    font.family: "Manrope"; font.pixelSize: 12; color: muted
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

                    // ==================== 2. BLUETOOTH ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "bluetooth"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "BLUETOOTH DEVICES"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        PxBox {
                            Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 10
                                NexusIcon { name: "bluetooth"; size: 18; color: nexusEngine.btPowered ? slate : muted }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: nexusEngine.btAvailable ? "Bluetooth Controller" : "No Bluetooth Hardware Detected"; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                                    Text { text: nexusEngine.btAvailable ? (nexusEngine.btPowered ? "Powered on \u00B7 BlueZ active" : "Radio powered off") : "Connect a Bluetooth adapter or pass USB through VMware."; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                }
                                PxBox {
                                    visible: nexusEngine.btAvailable && nexusEngine.btPowered
                                    height: 28; width: 96; radius: 7; color: bg; borderColor: stroke; borderWidth: 1
                                    Text { anchors.centerIn: parent; text: nexusEngine.btScanning ? "Scanning..." : "Scan (6s)"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.scanBluetooth() }
                                }
                                NxToggle {
                                    visible: nexusEngine.btAvailable
                                    checked: nexusEngine.btPowered
                                    onToggled: function(v) { nexusEngine.toggleBluetooth(v) }
                                }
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
                                            text: modelData.mac + (modelData.connected ? "  \u00B7  Connected" : (modelData.paired ? "  \u00B7  Paired" : "  \u00B7  Discovered")) + (modelData.battery >= 0 ? ("  \u00B7  " + modelData.battery + "% Battery") : "")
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

                    // ==================== 3. AUDIO MIXER ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "audio"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "PIPEWIRE AUDIO MIXER & DEVICES"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        PxBox {
                            Layout.fillWidth: true; Layout.preferredHeight: 118; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 14

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12
                                    Text { Layout.preferredWidth: 74; text: "OUTPUT"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    NxSlider {
                                        Layout.fillWidth: true; from: 0; to: 150; value: nexusEngine.masterVolume
                                        fillCol: nexusEngine.masterMuted ? muted : accent
                                        onMovedValue: function(v) { nexusEngine.setMasterVolume(v) }
                                    }
                                    Text { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; text: nexusEngine.masterVolume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                                    PxBox {
                                        height: 26; width: 62; radius: 7
                                        color: nexusEngine.masterMuted ? danger : bg
                                        borderColor: nexusEngine.masterMuted ? danger : stroke; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: nexusEngine.masterMuted ? "Muted" : "Mute"; font.family: "Manrope"; font.pixelSize: 11; font.bold: nexusEngine.masterMuted; color: nexusEngine.masterMuted ? accentFg : fg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleMasterMute() }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12
                                    Text { Layout.preferredWidth: 74; text: "INPUT MIC"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    NxSlider {
                                        Layout.fillWidth: true; from: 0; to: 150; value: nexusEngine.micVolume
                                        fillCol: nexusEngine.micMuted ? muted : moss
                                        onMovedValue: function(v) { nexusEngine.setMicVolume(v) }
                                    }
                                    Text { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; text: nexusEngine.micVolume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                                    PxBox {
                                        height: 26; width: 62; radius: 7
                                        color: nexusEngine.micMuted ? danger : bg
                                        borderColor: nexusEngine.micMuted ? danger : stroke; borderWidth: 1
                                        Text { anchors.centerIn: parent; text: nexusEngine.micMuted ? "Muted" : "Mute"; font.family: "Manrope"; font.pixelSize: 11; font.bold: nexusEngine.micMuted; color: nexusEngine.micMuted ? accentFg : fg }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleMicMute() }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: sinkCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            ColumnLayout {
                                id: sinkCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 6
                                Text { text: "OUTPUT DEVICES"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                Repeater {
                                    model: nexusEngine.audioSinks
                                    delegate: PxBox {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.preferredHeight: 38; radius: 8
                                        color: modelData.isDefault ? elevated : bg
                                        borderColor: modelData.isDefault ? accent : stroke; borderWidth: 1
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
                                id: appStreamCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 8
                                Text { text: "APP VOLUME MIXER"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                Text {
                                    visible: nexusEngine.audioStreams.length === 0
                                    text: "No applications are currently playing audio."
                                    font.family: "Manrope"; font.pixelSize: 12; color: muted
                                }
                                Repeater {
                                    model: nexusEngine.audioStreams
                                    delegate: PxBox {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 8
                                        color: bg; borderColor: stroke; borderWidth: 1
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10
                                            ColumnLayout {
                                                Layout.preferredWidth: 150; spacing: 1
                                                Text { Layout.fillWidth: true; text: modelData.appName; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg }
                                                Text { Layout.fillWidth: true; visible: modelData.mediaName.length > 0; text: modelData.mediaName; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted }
                                            }
                                            NxSlider {
                                                Layout.fillWidth: true; from: 0; to: 150; value: modelData.volume
                                                fillCol: modelData.muted ? muted : moss
                                                onMovedValue: function(v) { nexusEngine.setStreamVolume(modelData.id, v) }
                                            }
                                            Text { Layout.preferredWidth: 40; horizontalAlignment: Text.AlignRight; text: modelData.volume + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                            PxBox {
                                                height: 24; width: 54; radius: 6
                                                color: modelData.muted ? danger : surface
                                                borderColor: modelData.muted ? danger : stroke; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData.muted ? "Off" : "Mute"; font.family: "Manrope"; font.pixelSize: 10; color: modelData.muted ? accentFg : fg }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.toggleStreamMute(modelData.id) }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ==================== 4. DISPLAY & NIGHT LIGHT ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "display"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "DISPLAYS, BRIGHTNESS & NIGHT LIGHT"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        Repeater {
                            model: nexusEngine.monitors
                            delegate: PxBox {
                                required property var modelData
                                Layout.fillWidth: true; implicitHeight: monCol.implicitHeight + 24; radius: 12
                                color: surface; borderColor: stroke; borderWidth: 1

                                ColumnLayout {
                                    id: monCol
                                    anchors.fill: parent; anchors.margins: 12; spacing: 10
                                    RowLayout {
                                        Layout.fillWidth: true
                                        NexusIcon { name: "display"; size: 17; color: accent }
                                        Text { text: modelData.name; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
                                        Text { Layout.fillWidth: true; text: modelData.width + "x" + modelData.height + "  \u00B7  " + modelData.refresh + "  \u00B7  Scale " + modelData.scale; font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 6
                                        Text { text: "SCALE"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; Layout.rightMargin: 6 }
                                        Repeater {
                                            model: ["1.00", "1.25", "1.50", "2.00"]
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool curScale: parent.parent.parent.modelData.scale === modelData
                                                height: 26; width: 54; radius: 6
                                                color: curScale ? accent : bg
                                                borderColor: curScale ? accent : stroke; borderWidth: 1
                                                Text { anchors.centerIn: parent; text: modelData + "x"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: curScale; color: curScale ? accentFg : fg }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: nexusEngine.applyMonitor(monCol.parent.modelData.name, monCol.parent.modelData.currentMode, modelData)
                                                }
                                            }
                                        }
                                    }

                                    Flow {
                                        Layout.fillWidth: true; spacing: 6
                                        Repeater {
                                            model: modelData.modes
                                            delegate: PxBox {
                                                required property string modelData
                                                readonly property bool curMode: monCol.parent.modelData.currentMode === modelData
                                                height: 26; width: mTxt.implicitWidth + 16; radius: 6
                                                color: curMode ? elevated : bg
                                                borderColor: curMode ? moss : stroke; borderWidth: 1
                                                Text { id: mTxt; anchors.centerIn: parent; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: curMode; color: curMode ? moss : fg }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: nexusEngine.applyMonitor(monCol.parent.modelData.name, modelData, monCol.parent.modelData.scale)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: nlCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1

                            ColumnLayout {
                                id: nlCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 12

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12
                                    Text { Layout.preferredWidth: 100; text: "BRIGHTNESS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    NxSlider {
                                        visible: nexusEngine.brightnessAvailable
                                        Layout.fillWidth: true; from: 5; to: 100; value: nexusEngine.brightness
                                        onMovedValue: function(v) { nexusEngine.setBrightness(v) }
                                    }
                                    Text {
                                        visible: nexusEngine.brightnessAvailable
                                        Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight
                                        text: nexusEngine.brightness + "%"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg
                                    }
                                    Text {
                                        visible: !nexusEngine.brightnessAvailable
                                        Layout.fillWidth: true
                                        text: "Hardware backlight unavailable on virtual/external display."
                                        font.family: "Manrope"; font.pixelSize: 12; color: muted
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12
                                    Text { Layout.preferredWidth: 100; text: "NIGHT LIGHT"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    NxSlider {
                                        Layout.fillWidth: true; from: 2500; to: 6000; value: nexusEngine.nightLightTemp
                                        fillCol: nexusEngine.nightLightActive ? accent : muted
                                        onMovedValue: function(v) { nexusEngine.setNightLight(true, v) }
                                    }
                                    Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: nexusEngine.nightLightTemp + "K"; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    NxToggle {
                                        checked: nexusEngine.nightLightActive
                                        onToggled: function(v) { nexusEngine.setNightLight(v, nexusEngine.nightLightTemp) }
                                    }
                                }
                            }
                        }
                    }

                    // ==================== 5. POWER & BATTERY ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "power"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "POWER PROFILES & BATTERY TELEMETRY"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: ppCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            ColumnLayout {
                                id: ppCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 10
                                Text { text: "PERFORMANCE PROFILE"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: nexusEngine.availableProfiles
                                        delegate: PxBox {
                                            required property string modelData
                                            readonly property bool act: nexusEngine.powerProfile === modelData
                                            Layout.fillWidth: true; Layout.preferredHeight: 54; radius: 9
                                            color: act ? elevated : bg
                                            borderColor: act ? accent : stroke; borderWidth: 1
                                            Column {
                                                anchors.centerIn: parent; spacing: 2
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData === "power-saver" ? "Power Saver" : (modelData === "performance" ? "Performance" : "Balanced")
                                                    font.family: "Manrope"; font.pixelSize: 13; font.bold: true
                                                    color: act ? accent : fg
                                                }
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData
                                                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                                                }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.setPowerProfile(modelData) }
                                        }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; Layout.preferredHeight: 96; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 14; spacing: 14
                                NexusIcon { name: "power"; size: 22; color: nexusEngine.batteryPresent ? moss : muted }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 4
                                    Text {
                                        text: nexusEngine.batteryPresent ? (nexusEngine.batteryPercent + "%  \u00B7  " + nexusEngine.batteryStatus) : nexusEngine.batteryStatus
                                        font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg
                                    }
                                    Text {
                                        text: nexusEngine.batteryPresent
                                              ? ((nexusEngine.batteryWatts.length > 0 ? ("Draw: " + nexusEngine.batteryWatts + "  \u00B7  ") : "") + (nexusEngine.batteryHealth.length > 0 ? nexusEngine.batteryHealth : "Healthy cell telemetry"))
                                              : "Running on desktop/VM AC power without a battery sensor."
                                        font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                                    }
                                    PxBox {
                                        visible: nexusEngine.batteryPresent
                                        Layout.fillWidth: true; height: 6; radius: 3; color: bg; borderColor: stroke; borderWidth: 1
                                        PxBox {
                                            width: parent.width * (nexusEngine.batteryPercent / 100.0)
                                            height: parent.height; radius: 3; borderWidth: 0
                                            color: nexusEngine.batteryPercent <= 20 ? danger : moss
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ==================== 6. SYSTEM & ABOUT ====================
                    ColumnLayout {
                        visible: nexusEngine.activePage === "system"
                        Layout.fillWidth: true; spacing: 12

                        Text { text: "ABOUT PARADOX OS & SHORTCUTS"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: sysCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            ColumnLayout {
                                id: sysCol
                                anchors.fill: parent; anchors.margins: 14; spacing: 8
                                Text { text: nexusEngine.systemInfo.os || "Paradox OS"; font.family: "Manrope"; font.pixelSize: 16; font.bold: true; color: accent }
                                Repeater {
                                    model: [
                                        { k: "KERNEL", v: nexusEngine.systemInfo.kernel || "" },
                                        { k: "COMPOSITOR", v: nexusEngine.systemInfo.compositor || "" },
                                        { k: "PROCESSOR", v: nexusEngine.systemInfo.cpu || "" },
                                        { k: "GRAPHICS", v: nexusEngine.systemInfo.gpu || "" },
                                        { k: "MEMORY", v: nexusEngine.systemInfo.ram || "" }
                                    ]
                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true; spacing: 10
                                        Text { Layout.preferredWidth: 102; text: modelData.k; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                        Text { Layout.fillWidth: true; text: modelData.v; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true; Layout.topMargin: 6; spacing: 8
                                    Repeater {
                                        model: [
                                            { label: "Open Rift", bin: "rift" },
                                            { label: "Open Pulse", bin: "pulse" },
                                            { label: "Open Vault", bin: "vault" }
                                        ]
                                        delegate: PxBox {
                                            required property var modelData
                                            height: 28; width: qlTxt.implicitWidth + 20; radius: 7
                                            color: bg; borderColor: stroke; borderWidth: 1
                                            Text { id: qlTxt; anchors.centerIn: parent; text: modelData.label; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nexusEngine.launchTool(modelData.bin) }
                                        }
                                    }
                                }
                            }
                        }

                        PxBox {
                            Layout.fillWidth: true; implicitHeight: kbCol.implicitHeight + 24; radius: 12
                            color: surface; borderColor: stroke; borderWidth: 1
                            ColumnLayout {
                                id: kbCol
                                anchors.fill: parent; anchors.margins: 12; spacing: 6
                                Text { text: "SYSTEM KEYBINDS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                Repeater {
                                    model: nexusEngine.keybinds
                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true; spacing: 10
                                        PxBox {
                                            Layout.preferredWidth: 176; height: 24; radius: 6
                                            color: bg; borderColor: stroke; borderWidth: 1
                                            Text { anchors.centerIn: parent; text: modelData.keys; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: moss }
                                        }
                                        Text { Layout.fillWidth: true; text: modelData.desc; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                                    }
                                }
                            }
                        }
                    }

                    Item { height: 14 }
                }
            }
        }

        // Status Strip
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: nexusEngine.busy ? "Working..." : ("Nexus  \u00B7  " + nexusEngine.activePage.toUpperCase()); font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: nexusEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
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
