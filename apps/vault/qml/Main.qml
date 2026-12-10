import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0
import QtQuick.Shapes

ApplicationWindow {
    id: win
    visible: true
    width: 940
    height: 580
    minimumWidth: 680
    minimumHeight: 440
    title: "Vault — Disk Utility"

    readonly property bool light: vaultEngine.isLight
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

    property int selectedDiskIdx: 0
    readonly property var activeDisk: (vaultEngine.disks.length > 0 && selectedDiskIdx < vaultEngine.disks.length)
                                      ? vaultEngine.disks[selectedDiskIdx] : null
    property string formatTargetDev: ""
    property string formatFs: "ext4"

    color: bg

    function segColor(idx, fstype) {
        if (fstype === "swap") return slate
        if (fstype === "vfat") return accent
        const palette = [moss, slate, accent, "#A896B8"]
        return palette[idx % palette.length]
    }

    Shortcut { sequence: "F5"; onActivated: vaultEngine.refresh() }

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
                    Item {
                        width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                        Shape {
                            preferredRendererType: Shape.CurveRenderer
                            width: 24; height: 24
                            transform: Scale { xScale: 0.75; yScale: 0.75 }
                            ShapePath {
                                strokeColor: accent; strokeWidth: 1.9; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 3.5 6.5 H 20.5 V 17.5 H 3.5 Z M 3.5 13 H 20.5 M 16 15.2 H 17.5" }
                            }
                        }
                    }
                    Text {
                        text: "VAULT"
                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0
                        color: fg; anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Text {
                    text: "STORAGE & PARTITION UTILITY"
                    font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4; color: muted
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    height: 28; width: 78; radius: 7; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                    Text { anchors.centerIn: parent; text: "Rescan"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: vaultEngine.refresh() }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Body: Left Disk List + Right Partition Inspector
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

            // Left Disk Rail
            Rectangle {
                Layout.preferredWidth: 240; Layout.fillHeight: true; color: rail
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke }

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6

                    Text {
                        text: "DRIVES (" + vaultEngine.disks.length + ")"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted
                        Layout.leftMargin: 6
                    }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                        model: vaultEngine.disks
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool sel: index === selectedDiskIdx
                            width: parent ? parent.width : 220
                            height: 64; radius: 10
                            color: sel ? surface : (dkMa.containsMouse ? elevated : "transparent")
                            antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: sel ? accent : stroke

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 10; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.model; textFormat: Text.PlainText; elide: Text.ElideRight
                                        font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg
                                    }
                                    Rectangle {
                                        height: 17; width: trLbl.implicitWidth + 10; radius: 4
                                        color: modelData.removable ? accent : bg
                                        Text {
                                            id: trLbl; anchors.centerIn: parent
                                            text: modelData.tran
                                            font.family: "JetBrains Mono"; font.pixelSize: 9; font.bold: true
                                            color: modelData.removable ? accentFg : moss
                                        }
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: modelData.path; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                    Item { Layout.fillWidth: true }
                                    Text { text: modelData.sizeText; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                                }
                            }

                            MouseArea {
                                id: dkMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: selectedDiskIdx = index
                            }
                        }
                    }
                }
            }

            // Right Disk Workspace
            ScrollView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true

                ColumnLayout {
                    width: win.width - 268
                    x: 14; y: 14
                    spacing: 14
                    visible: activeDisk !== null

                    // Disk Header + Actions
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 90; radius: 12
                        color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke

                        RowLayout {
                            anchors.fill: parent; anchors.margins: 14; spacing: 12
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                Text {
                                    text: activeDisk ? activeDisk.model : ""
                                    textFormat: Text.PlainText
                                    font.family: "Manrope"; font.pixelSize: 16; font.bold: true; color: fg
                                }
                                Text {
                                    text: activeDisk ? (activeDisk.path + "  \u00B7  " + activeDisk.sizeText + "  \u00B7  " + activeDisk.tran + (activeDisk.isSystemDisk ? "  \u00B7  OS Drive (Protected)" : "")) : ""
                                    font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                                }
                            }

                            Rectangle {
                                height: 30; width: 108; radius: 8; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                                Text { anchors.centerIn: parent; text: "SMART Health"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { vaultEngine.checkSmart(activeDisk.path); smartModal.open() }
                                }
                            }

                            Rectangle {
                                visible: activeDisk ? (activeDisk.removable && !activeDisk.isSystemDisk) : false
                                height: 30; width: 88; radius: 8; color: accent
                                Text { anchors.centerIn: parent; text: "Flash ISO"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { isoInput.text = "~/Downloads/"; isoModal.open(); isoInput.forceActiveFocus() }
                                }
                            }

                            Rectangle {
                                visible: activeDisk ? activeDisk.removable : false
                                height: 30; width: 84; radius: 8; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: danger
                                Text { anchors.centerIn: parent; text: "Safe Eject"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: danger }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: vaultEngine.ejectDisk(activeDisk.path)
                                }
                            }
                        }
                    }

                    // Proportional Partition Visual Bar Map
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 68; radius: 12
                        color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 12; spacing: 6
                            Text { text: "PARTITION MAP"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4; color: muted }
                            PxBar {
                                Layout.fillWidth: true
                                labelColor: accentFg
                                segments: {
                                    if (!activeDisk || !activeDisk.partitions) return []
                                    let out = []
                                    for (let i = 0; i < activeDisk.partitions.length; ++i) {
                                        let pt = activeDisk.partitions[i]
                                        out.push({
                                            weight: pt.share,
                                            color: segColor(i, pt.fstype),
                                            label: pt.fstype,
                                            opacity: pt.mounted ? 0.95 : 0.45
                                        })
                                    }
                                    return out
                                }
                            }
                        }
                    }

                    // Partition Cards
                    Repeater {
                        model: activeDisk ? activeDisk.partitions : []
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true; Layout.preferredHeight: 74; radius: 10
                            color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke

                            RowLayout {
                                anchors.fill: parent; anchors.margins: 12; spacing: 12

                                Rectangle { width: 4; height: 42; radius: 2; color: segColor(index, modelData.fstype) }

                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 3
                                    RowLayout {
                                        spacing: 8
                                        Text { text: modelData.path; font.family: "JetBrains Mono"; font.pixelSize: 13; font.bold: true; color: fg }
                                        Rectangle {
                                            height: 18; width: fsTxt.implicitWidth + 10; radius: 4; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                                            Text { id: fsTxt; anchors.centerIn: parent; text: modelData.fstype; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
                                        }
                                        Text { visible: modelData.label.length > 0; text: "\"" + modelData.label + "\""; font.family: "Manrope"; font.pixelSize: 12; color: accent }
                                    }
                                    Text {
                                        text: (modelData.mounted ? ("Mounted at " + modelData.mountpoint) : "Not mounted") + (modelData.usedText.length > 0 ? ("  \u00B7  " + modelData.usedText) : ("  \u00B7  " + modelData.sizeText))
                                        font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        visible: modelData.usedText.length > 0
                                        Layout.fillWidth: true; height: 3; radius: 1.5; color: bg
                                        Rectangle { width: parent.width * modelData.usedRatio; height: parent.height; radius: 1.5; color: modelData.usedRatio > 0.85 ? danger : moss }
                                    }
                                }

                                Rectangle {
                                    visible: modelData.mounted && modelData.mountpoint !== "[SWAP]"
                                    height: 28; width: 72; radius: 7; color: elevated
                                    Text { anchors.centerIn: parent; text: "Open"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: fg }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: vaultEngine.openInRift(modelData.mountpoint) }
                                }

                                Rectangle {
                                    visible: !modelData.protected && modelData.fstype !== "swap"
                                    height: 28; width: 76; radius: 7; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                                    Text { anchors.centerIn: parent; text: modelData.mounted ? "Unmount" : "Mount"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: modelData.mounted ? vaultEngine.unmountPartition(modelData.path) : vaultEngine.mountPartition(modelData.path)
                                    }
                                }

                                Rectangle {
                                    visible: !modelData.protected && !modelData.mounted
                                    height: 28; width: 72; radius: 7; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: danger
                                    Text { anchors.centerIn: parent; text: "Format"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            formatTargetDev = modelData.path
                                            formatLabelInput.text = modelData.label || "PARADOX_USB"
                                            formatModal.open()
                                        }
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
                Text { text: vaultEngine.busy ? "Working..." : "Ready  \u00B7  USB automounter active"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: vaultEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    // SMART Telemetry Modal
    Popup {
        id: smartModal; anchors.centerIn: parent; width: 520; height: 320; modal: true; padding: 16
        background: Rectangle { color: surface; radius: 12; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: accent }
        ColumnLayout {
            anchors.fill: parent; spacing: 10
            Text { text: "SMART Drive Health"; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            Rectangle {
                Layout.fillWidth: true; Layout.fillHeight: true; radius: 8; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                ScrollView {
                    anchors.fill: parent; anchors.margins: 8; clip: true
                    Text { width: 460; text: vaultEngine.smartOutput; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; font.family: "JetBrains Mono"; font.pixelSize: 11; color: fg }
                }
            }
            Rectangle {
                Layout.alignment: Qt.AlignRight; width: 78; height: 30; radius: 8; color: accent
                Text { anchors.centerIn: parent; text: "Close"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: smartModal.close() }
            }
        }
    }

    // Format Confirmation Modal
    Popup {
        id: formatModal; anchors.centerIn: parent; width: 380; modal: true; padding: 18
        background: Rectangle { color: surface; radius: 12; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: danger }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: "Format " + formatTargetDev; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: danger }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "All data on this partition will be permanently erased. Polkit authorization will be requested."; font.family: "Manrope"; font.pixelSize: 12; color: muted }
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: ["ext4", "exfat", "vfat", "btrfs"]
                    delegate: Rectangle {
                        required property string modelData
                        Layout.fillWidth: true; height: 28; radius: 7
                        color: formatFs === modelData ? accent : bg
                        antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: formatFs === modelData ? accent : stroke
                        Text { anchors.centerIn: parent; text: modelData; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: formatFs === modelData ? accentFg : fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: formatFs = modelData }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 8; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                TextInput {
                    id: formatLabelInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter; font.family: "Manrope"; font.pixelSize: 13; color: fg; selectByMouse: true
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 78; height: 30; radius: 8; color: elevated
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: formatModal.close() }
                }
                Rectangle {
                    width: 96; height: 30; radius: 8; color: danger
                    Text { anchors.centerIn: parent; text: "Format"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { formatModal.close(); vaultEngine.formatPartition(formatTargetDev, formatFs, formatLabelInput.text) }
                    }
                }
            }
        }
    }

    // ISO Flash Modal (USB only)
    Popup {
        id: isoModal; anchors.centerIn: parent; width: 420; modal: true; padding: 18
        background: Rectangle { color: surface; radius: 12; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: accent }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: "Flash ISO to " + (activeDisk ? activeDisk.path : ""); font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Enter the path to a bootable .iso image. A confirmation terminal will show live dd progress."; font.family: "Manrope"; font.pixelSize: 12; color: muted }
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 8; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                TextInput {
                    id: isoInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter; font.family: "JetBrains Mono"; font.pixelSize: 12; color: fg; selectByMouse: true
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 78; height: 30; radius: 8; color: elevated
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: isoModal.close() }
                }
                Rectangle {
                    width: 102; height: 30; radius: 8; color: accent
                    Text { anchors.centerIn: parent; text: "Launch Flash"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { isoModal.close(); if (activeDisk) vaultEngine.flashIsoToUsb(activeDisk.path, isoInput.text) }
                    }
                }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
