import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Item {
    id: root

    property bool revealPassword: false
    property bool verifying: false
    property string errorText: ""
    property string pendingPassword: ""
    property string typedPassword: ""
    property bool showPowerSheet: false
    property string keyboardLayout: "US keyboard"

    IpcHandler {
        target: "lockscreen"
        function demoError(msg: string): void { root.errorText = msg; }
        function setText(t: string): void { root.typedPassword = t; }
        function reveal(v: bool): void { root.revealPassword = v; }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    PamContext {
        id: pam
        config: "paradox-lock"
        user: Quickshell.env("USER") || "creberus"

        onResponseRequiredChanged: {
            if (pam.responseRequired) {
                const pw = root.pendingPassword;
                root.pendingPassword = "";
                pam.respond(pw);
            }
        }

        onCompleted: result => {
            root.verifying = false;
            root.pendingPassword = "";
            if (result === PamResult.Success) {
                root.errorText = "";
                root.typedPassword = "";
                root.showPowerSheet = false;
                sessionLock.locked = false;
                ShellState.unlock();
            } else {
                root.errorText = "Incorrect password. Try again.";
            }
        }

        onError: err => {
            root.verifying = false;
            root.pendingPassword = "";
            root.errorText = "Authentication unavailable (" + PamError.toString(err) + ").";
        }
    }

    function attemptUnlock() {
        if (root.verifying) return;
        const pw = root.typedPassword;
        if (!pw || pw.length === 0) {
            root.errorText = "Enter your password.";
            return;
        }
        root.errorText = "";
        root.verifying = true;
        root.pendingPassword = pw;
        if (pam.active) pam.abort();
        const started = pam.start();
        if (!started) {
            root.verifying = false;
            root.pendingPassword = "";
            root.errorText = "Unable to start authentication.";
        }
    }

    Connections {
        target: ShellState
        function onLockedChanged() {
            sessionLock.locked = ShellState.locked;
            if (ShellState.locked) {
                root.errorText = "";
                root.verifying = false;
                root.pendingPassword = "";
                root.showPowerSheet = false;
                root.revealPassword = false;
                root.typedPassword = "";
            }
        }
    }

    // Real Wayland ext-session-lock-v1 Lock (WlSessionLock + WlSessionLockSurface per screen)
    WlSessionLock {
        id: sessionLock
        locked: false

        WlSessionLockSurface {
            Rectangle {
                anchors.fill: parent
                color: Theme.bgVoid

                Image {
                    anchors.fill: parent
                    source: Theme.isLight
                        ? Qt.resolvedUrl("assets/wallpaper_chalk.png")
                        : Qt.resolvedUrl("assets/wallpaper_moss.png")
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.isLight ? "#22EDE8D6" : "#2E0C1915"
                }

                // Top Chrome Strip
                Item {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 46

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: "paradox"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        font.letterSpacing: 3.0
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        height: 28
                        width: lockTopClk.implicitWidth + 24
                        radius: Math.min(14, Theme.capsuleRadius)
                        color: Theme.bgDockGlass
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        Text {
                            id: lockTopClk
                            anchors.centerIn: parent
                            text: Qt.formatDateTime(clock.date, "ddd, dd MMM   HH:mm")
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        height: 28
                        width: stLockRow.implicitWidth + 22
                        radius: Math.min(14, Theme.capsuleRadius)
                        color: Theme.bgDockGlass
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
                        RowLayout {
                            id: stLockRow
                            anchors.centerIn: parent
                            spacing: 8
                            SvgIcon {
                                name: ShellState.netType === "ethernet"
                                    ? "ethernet"
                                    : (ShellState.wifiOn ? "wifi" : "wifi-off")
                                size: 13
                                color: Theme.textBone
                            }
                            SvgIcon { visible: ShellState.hasBattery; name: "battery"; size: 13; color: Theme.textBone }
                            Text { visible: ShellState.hasBattery; text: ShellState.batteryPercent + "%"; color: Theme.textBone; font.family: Theme.fontMono; font.pixelSize: 11 }
                        }
                    }
                }

                // Center-Left Editorial Login Column
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 140
                    spacing: 10

                    Text {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.textBone
                        font.family: Theme.fontDisplay
                        font.pixelSize: 72
                        font.weight: Font.Light
                        font.letterSpacing: -1.5
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, dd MMMM")
                        color: Theme.textSecondary
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.preferredHeight: 16 }

                    Text {
                        text: "Welcome back, " + (Quickshell.env("USER") || "creberus")
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Password"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }

                    Rectangle {
                        Layout.preferredWidth: 288
                        Layout.preferredHeight: 42
                        radius: Math.min(21, Theme.capsuleRadius)
                        color: Theme.surfaceChalkBright
                        border.width: root.errorText.length > 0 ? 2 : 1
                        border.color: root.errorText.length > 0 ? Theme.accentCoral : Theme.borderSubtle

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 6
                            spacing: 8

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.verifying ? "Verifying..." : "Enter password"
                                    color: Theme.textMutedOnChalk
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    visible: passInput.text.length === 0
                                    renderType: Text.NativeRendering
                                }

                                TextInput {
                                    id: passInput
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.textOnChalk
                                    font.family: Theme.fontUI
                                    font.pixelSize: 13
                                    echoMode: root.revealPassword ? TextInput.Normal : TextInput.Password
                                    enabled: !root.verifying
                                    selectByMouse: true
                                    clip: true
                                    text: root.typedPassword
                                    onTextEdited: root.typedPassword = text
                                    Component.onCompleted: passInput.forceActiveFocus()

                                    Keys.onReturnPressed: root.attemptUnlock()
                                    Keys.onEnterPressed: root.attemptUnlock()
                                    Keys.onEscapePressed: {
                                        root.typedPassword = "";
                                        root.errorText = "";
                                    }
                                }
                            }

                            Rectangle {
                                width: 28; height: 28; radius: Math.min(14, Theme.capsuleRadius)
                                color: eyeM.containsMouse ? "#161D3029" : "transparent"
                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: root.revealPassword ? "eye-off" : "eye"
                                    size: 14
                                    color: Theme.textMutedOnChalk
                                }
                                MouseArea {
                                    id: eyeM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.revealPassword = !root.revealPassword;
                                        passInput.forceActiveFocus();
                                    }
                                }
                            }

                            Rectangle {
                                width: 30; height: 30; radius: Math.min(15, Theme.capsuleRadius)
                                color: subM.containsMouse ? Theme.accentSoft : Theme.accent
                                Text {
                                    anchors.centerIn: parent
                                    text: root.verifying ? "…" : "→"
                                    color: Theme.textOnAccent
                                    font.family: Theme.fontUI
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }
                                MouseArea {
                                    id: subM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.attemptUnlock()
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.errorText.length > 0
                        text: root.errorText
                        color: Theme.accentCoral
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "Enter to unlock · Esc to clear"
                        color: Theme.textDim
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }

                // Bottom Utility Footer
                Item {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 48

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 42
                        anchors.verticalCenter: parent.verticalCenter
                        text: "PARADOX / LOCKED"
                        color: Theme.textDim
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }

                    RowLayout {
                        anchors.right: parent.right
                        anchors.rightMargin: 28
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Rectangle {
                            height: 28
                            width: a11yTxt.implicitWidth + 20
                            radius: 8
                            color: ShellState.reduceMotion ? Theme.accent : Theme.bgTile
                            Text {
                                id: a11yTxt
                                anchors.centerIn: parent
                                text: "Accessibility"
                                color: ShellState.reduceMotion ? Theme.textOnAccent : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.reduceMotion = !ShellState.reduceMotion
                            }
                        }

                        Rectangle {
                            height: 28
                            width: kbdTxt.implicitWidth + 20
                            radius: 8
                            color: Theme.bgTile
                            Text {
                                id: kbdTxt
                                anchors.centerIn: parent
                                text: root.keyboardLayout
                                color: Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.keyboardLayout = (root.keyboardLayout === "US keyboard" ? "UK keyboard" : "US keyboard");
                                    Quickshell.execDetached(["setxkbmap", root.keyboardLayout === "US keyboard" ? "us" : "gb"]);
                                }
                            }
                        }

                        Rectangle {
                            height: 28
                            width: pwrTxt.implicitWidth + 20
                            radius: 8
                            color: root.showPowerSheet ? Theme.accentCoral : Theme.bgTile
                            Text {
                                id: pwrTxt
                                anchors.centerIn: parent
                                text: "Power"
                                color: root.showPowerSheet ? Theme.textOnCoral : Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showPowerSheet = !root.showPowerSheet
                            }
                        }
                    }
                }

                // Lockscreen Power Sheet Popover
                Rectangle {
                    visible: root.showPowerSheet
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 28
                    anchors.bottomMargin: 54
                    width: 210
                    height: pwrList.implicitHeight + 16
                    radius: Theme.cardRadius
                    color: Theme.bgPanelGlass
                    border.width: Theme.borderWidth
                    border.color: Theme.borderHairline

                    ColumnLayout {
                        id: pwrList
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 8
                        spacing: 4

                        Repeater {
                            model: [
                                { label: "Suspend",   cmd: ["systemctl", "suspend"] },
                                { label: "Restart",   cmd: ["systemctl", "reboot"] },
                                { label: "Shut down", cmd: ["systemctl", "poweroff"] }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: 8
                                color: lPM.containsMouse ? Theme.bgTileHover : "transparent"
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    text: modelData.label
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: lPM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(modelData.cmd)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
