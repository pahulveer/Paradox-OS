import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.sessionOpen || sesAnim.running

    WlrLayershell.namespace: "paradox:session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.sessionOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "session"
        function toggle(): void { ShellState.toggleSession(); }
        function close(): void { ShellState.closeSession(); }
        function select(s: string): void { ShellState.sessionSelection = s; }
    }

    // Cancel gets primary safe focus when confirmation card is open (per PDF critique: "Cancel focused")
    property int focusedAction: 0 // 0=Lock, 1=Suspend, 2=Restart, 3=Shutdown
    property bool cancelFocused: true

    Connections {
        target: ShellState
        function onSessionOpenChanged() {
            if (ShellState.sessionOpen) {
                root.cancelFocused = true;
                sesKeys.forceActiveFocus();
            }
        }
        function onSessionSelectionChanged() {
            if (ShellState.sessionSelection.length > 0) {
                root.cancelFocused = true;
            }
        }
    }

    function executeSelected() {
        if (ShellState.sessionSelection === "restart") {
            Quickshell.execDetached(["systemctl", "reboot"]);
        } else if (ShellState.sessionSelection === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }

    Item {
        id: sesKeys
        anchors.fill: parent
        Keys.onEscapePressed: {
            if (ShellState.sessionSelection.length > 0) {
                ShellState.sessionSelection = "";
            } else {
                ShellState.closeSession();
            }
        }
        Keys.onTabPressed: {
            if (ShellState.sessionSelection.length > 0) root.cancelFocused = !root.cancelFocused;
        }
        Keys.onLeftPressed: {
            if (ShellState.sessionSelection.length > 0) root.cancelFocused = true;
            else root.focusedAction = (root.focusedAction + 3) % 4;
        }
        Keys.onRightPressed: {
            if (ShellState.sessionSelection.length > 0) root.cancelFocused = false;
            else root.focusedAction = (root.focusedAction + 1) % 4;
        }
        Keys.onReturnPressed: {
            if (ShellState.sessionSelection.length > 0) {
                if (root.cancelFocused) ShellState.sessionSelection = "";
                else root.executeSelected();
            } else {
                if (root.focusedAction === 0) ShellState.lock();
                else if (root.focusedAction === 1) Quickshell.execDetached(["systemctl", "suspend"]);
                else if (root.focusedAction === 2) ShellState.sessionSelection = "restart";
                else ShellState.sessionSelection = "shutdown";
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2810211D" : "#5208120F"
        opacity: ShellState.sessionOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { id: sesAnim; duration: Theme.animMid; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeSession()
        }
    }

    // Session Card (positioned cleanly left/center matching PDF panel_7 bottom-left without covering top/dock chrome)
    Rectangle {
        id: card
        width: 318
        height: cardCol.implicitHeight + 36
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 88
        anchors.bottomMargin: 52
        radius: Theme.panelRadius
        color: Theme.bgPanelGlass
        border.width: 1
        border.color: Theme.borderHairline
        opacity: ShellState.sessionOpen ? 1.0 : 0.0
        transform: Translate {
            y: ShellState.sessionOpen ? 0 : 18
            Behavior on y { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: Theme.animMid } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: cardCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Session"
                    color: Theme.textBone
                    font.family: Theme.fontUI
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "PARADOX / COMMAND"
                    color: Theme.textDim
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    renderType: Text.NativeRendering
                }
            }

            // 2x2 Neutral Selection Grid (matches PDF Critique: neutral selection, explicit ✓ Selected)
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: [
                        { id: "lock",     label: "Lock",      sub: "Lock now",     icon: "lock" },
                        { id: "suspend",  label: "Suspend",   sub: "Sleep now",    icon: "moon" },
                        { id: "restart",  label: "Restart",   sub: "Confirm next", icon: "restart" },
                        { id: "shutdown", label: "Shut down", sub: "Confirm next", icon: "power" }
                    ]

                    delegate: Rectangle {
                        id: sTile
                        required property var modelData
                        required property int index
                        readonly property bool isSelected: ShellState.sessionSelection === modelData.id
                        readonly property bool isFocused: root.focusedAction === index && ShellState.sessionSelection === ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: 82
                        radius: Theme.tileRadius
                        color: isSelected ? Theme.bgTileAlt : (sM.containsMouse ? Theme.bgTileHover : Theme.bgTile)
                        border.width: (isSelected || isFocused) ? 2 : 1
                        border.color: isSelected ? Theme.accent : (isFocused ? Theme.borderStrong : Theme.borderHairline)
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            SvgIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: sTile.modelData.icon
                                size: 17
                                color: sTile.isSelected ? Theme.accent : Theme.textBone
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: sTile.modelData.label
                                color: Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: sTile.isSelected ? "✓ Selected" : sTile.modelData.sub
                                color: sTile.isSelected ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 10
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: sM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.focusedAction = sTile.index;
                                const id = sTile.modelData.id;
                                if (id === "lock") ShellState.lock();
                                else if (id === "suspend") { ShellState.closeSession(); Quickshell.execDetached(["systemctl", "suspend"]); }
                                else ShellState.sessionSelection = id;
                            }
                        }
                    }
                }
            }

            // Explicit Safety Confirmation Block when Restart or Shut down is selected
            Rectangle {
                Layout.fillWidth: true
                visible: ShellState.sessionSelection.length > 0
                Layout.preferredHeight: confirmCol.implicitHeight + 22
                radius: Theme.tileRadius
                color: Theme.bgTile
                border.width: 1
                border.color: Theme.borderHairline

                ColumnLayout {
                    id: confirmCol
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: ShellState.sessionSelection === "restart" ? "Before you restart" : "Before you shut down"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Your apps will close. Unsaved changes may be lost."
                        color: Theme.textSecondary
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                        renderType: Text.NativeRendering
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 10

                        // Cancel button (visibly focused by default)
                        Rectangle {
                            Layout.preferredWidth: 88
                            Layout.preferredHeight: 34
                            radius: 17
                            color: canM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: root.cancelFocused ? 2 : 1
                            border.color: root.cancelFocused ? Theme.surfaceChalkBright : Theme.borderHairline

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: canM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.sessionSelection = ""
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Coral Destructive Confirm CTA
                        Rectangle {
                            Layout.preferredWidth: 122
                            Layout.preferredHeight: 34
                            radius: 17
                            color: execM.containsMouse ? Theme.accentCoralDark : Theme.accentCoral
                            border.width: !root.cancelFocused ? 2 : 0
                            border.color: Theme.surfaceChalkBright

                            Text {
                                anchors.centerIn: parent
                                text: (ShellState.sessionSelection === "restart" ? "Restart" : "Shut down") + "  →"
                                color: Theme.textOnCoral
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: execM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.executeSelected()
                            }
                        }
                    }
                }
            }
        }
    }
}
