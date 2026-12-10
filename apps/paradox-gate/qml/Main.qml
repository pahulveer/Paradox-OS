import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Window
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    visibility: gateEngine.previewMode ? Window.Windowed : Window.FullScreen
    width: 980
    height: 600
    title: "Paradox Gate — " + gateEngine.realmName

    readonly property color bg:       gateEngine.bg
    readonly property color rail:     gateEngine.rail
    readonly property color surface:  gateEngine.surface
    readonly property color elevated: gateEngine.elevated
    readonly property color stroke:   gateEngine.stroke
    readonly property color fg:       gateEngine.fg
    readonly property color muted:    gateEngine.muted
    readonly property color accent:   gateEngine.accent
    readonly property color accentFg: gateEngine.accentFg
    readonly property color moss:     gateEngine.moss
    readonly property color danger:   gateEngine.danger

    color: bg

    Component.onCompleted: passInput.forceActiveFocus()

    Connections {
        target: gateEngine
        function onStateChanged() {
            if (gateEngine.errorText.length > 0) {
                passInput.text = ""
                passInput.forceActiveFocus()
            }
        }
    }

    // Active Realm 1080p Wallpaper + Vignette Scrim
    Image {
        anchors.fill: parent
        visible: gateEngine.wallpaperPath.length > 0
        source: gateEngine.wallpaperPath.length > 0 ? ("file://" + gateEngine.wallpaperPath) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    Rectangle {
        anchors.fill: parent
        color: gateEngine.isLight ? "#F4F2EC" : "#090D0B"
        opacity: gateEngine.isLight ? 0.35 : 0.42
    }

    // Top Telemetry Strip: Realm Badge + Session Selector
    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 24
        spacing: 12

        PxBox {
            height: 32; width: rRow.implicitWidth + 22
            radius: gateEngine.pillRadius
            color: surface; borderColor: stroke; borderWidth: gateEngine.borderWidth

            Row {
                id: rRow; anchors.centerIn: parent; spacing: 8
                PxBox { width: 8; height: 8; radius: gateEngine.pillRadius > 0 ? 4 : 0; color: accent; borderWidth: 0; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: "REALM // " + gateEngine.realmName.toUpperCase()
                    font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: fg
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: "\u00B7  " + gateEngine.realmTagline
                    font.family: "Manrope"; font.pixelSize: 11; color: muted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Session Switcher Pill
        PxBox {
            height: 32; width: sTxt.implicitWidth + 24
            radius: gateEngine.pillRadius
            color: sMa.containsMouse ? elevated : surface
            borderColor: stroke; borderWidth: gateEngine.borderWidth

            Text {
                id: sTxt; anchors.centerIn: parent
                text: gateEngine.sessionNames[gateEngine.sessionIndex]
                font.family: "JetBrains Mono"; font.pixelSize: 10; color: fg
            }
            MouseArea {
                id: sMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: gateEngine.sessionIndex = (gateEngine.sessionIndex + 1) % gateEngine.sessionNames.length
            }
        }
    }

    // Center Hero Clock + Realm-Morphed Auth Card
    Column {
        anchors.centerIn: parent
        spacing: 22

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: gateEngine.timeText
                font.family: "Manrope"; font.pixelSize: 64; font.bold: true; font.letterSpacing: -1.5
                color: fg
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: gateEngine.dateText.toUpperCase()
                font.family: "JetBrains Mono"; font.pixelSize: 11; font.letterSpacing: 2.2
                color: muted
            }
        }

        PxBox {
            width: 370
            height: cardCol.implicitHeight + 36
            radius: gateEngine.cardRadius
            color: surface
            borderColor: gateEngine.errorText.length > 0 ? danger : stroke
            borderWidth: gateEngine.borderWidth

            ColumnLayout {
                id: cardCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Paradox Geometric Emblem + User Identity
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    PxBox {
                        width: 42; height: 42
                        radius: gateEngine.pillRadius
                        color: bg; borderColor: accent; borderWidth: gateEngine.borderWidth

                        Shape {
                            anchors.centerIn: parent
                            width: 22; height: 22
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: accent; strokeWidth: 1.8; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 11 2 L 19 6.5 V 15.5 L 11 20 L 3 15.5 V 6.5 Z M 11 2 L 7.5 11.5 L 14.5 9.5 L 11 20" }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text {
                            text: gateEngine.selectedUser
                            font.family: "Manrope"; font.pixelSize: 15; font.bold: true; color: fg
                        }
                        Text {
                            text: "Paradox OS  \u00B7  Wayland Session"
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss
                        }
                    }

                    // User cycle chip if multiple human users exist
                    PxBox {
                        visible: gateEngine.users.length > 1
                        height: 26; width: 64; radius: gateEngine.pillRadius
                        color: bg; borderColor: stroke; borderWidth: gateEngine.borderWidth
                        Text { anchors.centerIn: parent; text: "Switch"; font.family: "Manrope"; font.pixelSize: 10; color: fg }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                let i = gateEngine.users.indexOf(gateEngine.selectedUser)
                                gateEngine.selectedUser = gateEngine.users[(i + 1) % gateEngine.users.length]
                            }
                        }
                    }
                }

                // Password / PAM Prompt Box
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    PxBox {
                        Layout.fillWidth: true; height: 38
                        radius: gateEngine.pillRadius
                        color: bg
                        borderColor: passInput.activeFocus ? accent : stroke
                        borderWidth: gateEngine.borderWidth

                        TextInput {
                            id: passInput
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: gateEngine.secretInput ? TextInput.Password : TextInput.Normal
                            font.family: "Manrope"; font.pixelSize: 13
                            color: fg; selectionColor: accent; selectedTextColor: accentFg
                            enabled: !gateEngine.busy
                            Keys.onReturnPressed: gateEngine.submitResponse(text)
                            Keys.onEnterPressed: gateEngine.submitResponse(text)
                            Keys.onEscapePressed: { text = ""; gateEngine.resetSession() }

                            Text {
                                anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter
                                text: gateEngine.promptText
                                font.family: "Manrope"; font.pixelSize: 12; color: muted; opacity: 0.65
                                visible: passInput.text.length === 0
                            }
                        }
                    }

                    PxBox {
                        width: 78; height: 38
                        radius: gateEngine.pillRadius
                        color: accent; borderColor: accent; borderWidth: gateEngine.borderWidth
                        opacity: gateEngine.busy ? 0.6 : 1.0

                        Text {
                            anchors.centerIn: parent
                            text: gateEngine.busy ? "..." : "Enter"
                            font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: !gateEngine.busy
                            onClicked: gateEngine.submitResponse(passInput.text)
                        }
                    }
                }

                Text {
                    visible: gateEngine.errorText.length > 0
                    text: gateEngine.errorText
                    font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger
                }

                Text {
                    visible: gateEngine.statusText.length > 0 && gateEngine.errorText.length === 0
                    text: gateEngine.statusText
                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                }
            }
        }
    }

    // Bottom Power Controls
    Row {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 24
        spacing: 8

        Repeater {
            model: [
                { label: "Reboot", dangerBtn: false, act: function() { gateEngine.reboot() } },
                { label: "Power Off", dangerBtn: true, act: function() { gateEngine.poweroff() } }
            ]
            delegate: PxBox {
                required property var modelData
                height: 30; width: pwLbl.implicitWidth + 20
                radius: gateEngine.pillRadius
                color: pwMa.containsMouse ? elevated : surface
                borderColor: modelData.dangerBtn ? danger : stroke
                borderWidth: gateEngine.borderWidth

                Text {
                    id: pwLbl; anchors.centerIn: parent
                    text: modelData.label
                    font.family: "Manrope"; font.pixelSize: 11; font.bold: modelData.dangerBtn
                    color: modelData.dangerBtn ? danger : fg
                }
                MouseArea {
                    id: pwMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.act()
                }
            }
        }
    }
}
