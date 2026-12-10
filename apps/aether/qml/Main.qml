import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 600
    minimumWidth: 720
    minimumHeight: 460
    title: "Aether — Software & Package Manager"

    readonly property bool light: aetherEngine.isLight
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

    property int tabIndex: 0 // 0: Discover/Search, 1: Installed, 2: Updates
    color: bg

    Shortcut { sequence: "Ctrl+F"; onActivated: { queryInput.forceActiveFocus(); queryInput.selectAll() } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 48; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12

                Row {
                    spacing: 8
                    Item {
                        width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                        Shape {
                            width: 24; height: 24; preferredRendererType: Shape.CurveRenderer
                            transform: Scale { xScale: 0.75; yScale: 0.75 }
                            ShapePath {
                                strokeColor: accent; strokeWidth: 1.8; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 12 2.5 L 20.5 7.5 L 12 12.5 L 3.5 7.5 Z M 3.5 12.5 L 12 17.5 L 20.5 12.5 M 3.5 17 L 12 22 L 20.5 17" }
                            }
                        }
                    }
                    Text { text: "AETHER"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                PxBox {
                    height: 30; width: tRow.implicitWidth + 8; radius: 8; color: bg; borderColor: stroke; borderWidth: 1
                    Row {
                        id: tRow; anchors.centerIn: parent; spacing: 2
                        Repeater {
                            model: ["Discover", "Installed", "Updates"]
                            delegate: PxBox {
                                required property string modelData
                                required property int index
                                height: 24; width: tLbl.implicitWidth + 20; radius: 6
                                color: tabIndex === index ? surface : (tMa.containsMouse ? elevated : "transparent")
                                borderColor: tabIndex === index ? stroke : "transparent"; borderWidth: tabIndex === index ? 1 : 0
                                Text { id: tLbl; anchors.centerIn: parent; text: modelData; font.family: "Manrope"; font.pixelSize: 12; font.bold: tabIndex === index; color: tabIndex === index ? accent : muted }
                                MouseArea {
                                    id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        tabIndex = index
                                        if (index === 1) aetherEngine.refreshInstalled(queryInput.text)
                                        else if (index === 2) aetherEngine.checkUpdates()
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                PxBox {
                    visible: !aetherEngine.flathubEnabled
                    height: 28; width: 122; radius: 7; color: surface; borderColor: slate; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "+ Enable Flathub"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: slate }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: aetherEngine.enableFlathub() }
                }

                PxBox {
                    height: 28; width: 108; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Upgrade All"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: aetherEngine.upgradeAll() }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Search / Filter Toolbar
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 46; color: bg
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                PxBox {
                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8; color: surface
                    borderColor: queryInput.activeFocus ? accent : stroke; borderWidth: 1
                    TextInput {
                        id: queryInput
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: "Manrope"; font.pixelSize: 13; color: fg; selectByMouse: true
                        onAccepted: {
                            if (tabIndex === 0) aetherEngine.search(text)
                            else if (tabIndex === 1) aetherEngine.refreshInstalled(text)
                        }
                        onTextChanged: if (tabIndex === 1) aetherEngine.refreshInstalled(text)
                        Text {
                            anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter
                            text: tabIndex === 0 ? "Search Fedora RPM & Flathub packages (press Enter)..." : "Filter installed packages..."
                            font.family: "Manrope"; font.pixelSize: 12; color: muted; opacity: 0.65
                            visible: queryInput.text.length === 0
                        }
                    }
                }
                PxBox {
                    height: 32; width: 84; radius: 8; color: accent; borderColor: accent; borderWidth: 1
                    Text { anchors.centerIn: parent; text: aetherEngine.busy ? "..." : "Search"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (tabIndex === 0) aetherEngine.search(queryInput.text)
                            else if (tabIndex === 1) aetherEngine.refreshInstalled(queryInput.text)
                            else aetherEngine.checkUpdates()
                        }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.6 }
        }

        // Package List
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            anchors.margins: 10
            spacing: 6
            model: tabIndex === 0 ? aetherEngine.searchResults : (tabIndex === 1 ? aetherEngine.installedPackages : aetherEngine.updates)

            delegate: PxBox {
                required property var modelData
                width: parent ? parent.width - 20 : win.width - 20
                x: 10
                height: 60; radius: 10
                color: surface; borderColor: stroke; borderWidth: 1

                RowLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        RowLayout {
                            spacing: 8
                            Text { text: modelData.name; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                            PxBox {
                                height: 18; width: srcTxt.implicitWidth + 10; radius: 4; color: bg; borderColor: stroke; borderWidth: 1
                                Text { id: srcTxt; anchors.centerIn: parent; text: modelData.source; font.family: "JetBrains Mono"; font.pixelSize: 9; font.bold: true; color: modelData.source === "FLATPAK" ? slate : moss }
                            }
                            Text { text: modelData.version; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.summary; textFormat: Text.PlainText; elide: Text.ElideRight
                            font.family: "Manrope"; font.pixelSize: 12; color: muted
                        }
                    }

                    PxBox {
                        visible: tabIndex !== 1
                        height: 28; width: 82; radius: 7; color: accent; borderColor: accent; borderWidth: 1
                        Text { anchors.centerIn: parent; text: tabIndex === 2 ? "Update" : "Install"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: aetherEngine.installPackage(modelData.source, modelData.id, modelData.name) }
                    }

                    PxBox {
                        visible: tabIndex === 1
                        height: 28; width: 82; radius: 7; color: bg; borderColor: danger; borderWidth: 1
                        Text { anchors.centerIn: parent; text: "Remove"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: aetherEngine.removePackage(modelData.source, modelData.id, modelData.name) }
                    }
                }
            }
        }

        // Status Strip
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: aetherEngine.busy ? "Querying repositories..." : "Aether  \u00B7  RPM + Flatpak"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: aetherEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
