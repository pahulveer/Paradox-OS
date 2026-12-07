import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.spacesOpen || spAnim.running

    WlrLayershell.namespace: "paradox:spaces"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.spacesOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "spaces"
        function toggle(): void { ShellState.toggleSpaces(); }
        function close(): void { ShellState.closeSpaces(); }
    }

    readonly property int activeWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    property int moveTargetWindowIdx: -1

    readonly property var clientsInActiveWs: {
        const list = ShellState.clientsList || [];
        return list.filter(c => c.workspace && c.workspace.id === root.activeWsId);
    }

    readonly property var displayWindows: {
        if (clientsInActiveWs.length > 0) return clientsInActiveWs;
        return ShellState.clientsList || [];
    }

    function clientsForSpace(wsId) {
        return (ShellState.clientsList || []).filter(c => c.workspace && c.workspace.id === wsId);
    }

    function totalWindowCount() {
        return (ShellState.clientsList || []).length;
    }

    Connections {
        target: ShellState
        function onSpacesOpenChanged() {
            if (ShellState.spacesOpen) {
                root.moveTargetWindowIdx = -1;
                ShellState.refreshHyprland();
                spKeys.forceActiveFocus();
            }
        }
    }

    Item {
        id: spKeys
        anchors.fill: parent
        Keys.onEscapePressed: ShellState.closeSpaces()
        Keys.onPressed: event => {
            if (event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
                const ws = (event.key - Qt.Key_1) + 1;
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })");
                ShellState.closeSpaces();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2A10211D" : "#5808120F"
        opacity: ShellState.spacesOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { id: spAnim; duration: Theme.animMid; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeSpaces()
        }
    }

    // Centered Spaces Overview Container (matches PDF panel_3, sized cleanly for 1280x720)
    Item {
        width: 960
        height: 520
        anchors.centerIn: parent
        opacity: ShellState.spacesOpen ? 1.0 : 0.0
        scale: ShellState.spacesOpen ? 1.0 : 0.97
        Behavior on opacity { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 14

            // Header row
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "Your spaces"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 22
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                    Text {
                        text: "4 workspaces  ·  " + root.totalWindowCount() + " open windows"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    height: 26
                    width: 82
                    radius: 7
                    color: Theme.bgTile
                    border.width: 1
                    border.color: Theme.borderHairline
                    Text {
                        anchors.centerIn: parent
                        text: "SUPER + W"
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeSpaces() }
                }
            }

            // Horizontal Row of Workspace Cards
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 248
                spacing: 12

                Repeater {
                    model: 3

                    delegate: ColumnLayout {
                        id: wsCol
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property string wsName: ShellState.workspaceNames[wsId] || ("Space " + wsId)
                        readonly property bool isCurrent: root.activeWsId === wsId
                        readonly property var wins: root.clientsForSpace(wsId)
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.panelRadius
                            color: wsCardM.containsMouse ? Theme.bgTileAlt : Theme.bgPanelGlass
                            border.width: wsCol.isCurrent ? 2 : 1
                            border.color: wsCol.isCurrent ? Theme.accent : Theme.borderHairline
                            clip: true

                            // Mini Windows inside Space
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8
                                visible: wsCol.wins.length > 0

                                Repeater {
                                    model: Math.min(2, wsCol.wins.length)
                                    delegate: Rectangle {
                                        required property int index
                                        readonly property var win: wsCol.wins[index]
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 10
                                        color: index === 0 ? "#13221C" : Theme.bgTile
                                        border.width: 1
                                        border.color: Theme.borderHairline

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 6

                                            RowLayout {
                                                spacing: 6
                                                SvgIcon {
                                                    name: (win.class || "").toLowerCase().includes("foot") ? "terminal" : "window"
                                                    size: 13
                                                    color: Theme.textSecondary
                                                }
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: win.class || "Window"
                                                    color: Theme.textSecondary
                                                    font.family: Theme.fontUI
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                    elide: Text.ElideRight
                                                    renderType: Text.NativeRendering
                                                }
                                            }

                                            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderHairline }

                                            Text {
                                                Layout.fillWidth: true
                                                text: win.title || win.initialTitle || "Active window"
                                                color: Theme.textBone
                                                font.family: Theme.fontUI
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                                renderType: Text.NativeRendering
                                            }

                                            Item { Layout.fillHeight: true }

                                            Text {
                                                text: (win.floating ? "Floating" : "Tiled") + " · " + (win.pid || "")
                                                color: Theme.textDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                renderType: Text.NativeRendering
                                            }
                                        }
                                    }
                                }
                            }

                            // Clean empty space placeholder
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                visible: wsCol.wins.length === 0
                                SvgIcon {
                                    Layout.alignment: Qt.AlignHCenter
                                    name: "spaces"
                                    size: 22
                                    color: Theme.textDim
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: wsCol.wsName + " is clear"
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                            }

                            MouseArea {
                                id: wsCardM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsCol.wsId + " })");
                                    ShellState.closeSpaces();
                                }
                            }
                        }

                        // Workspace Label Footer Row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            Text {
                                text: wsCol.isCurrent ? ("0" + wsCol.wsId + " · Current") : ("0" + wsCol.wsId)
                                color: wsCol.isCurrent ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: wsCol.isCurrent ? Font.Medium : Font.Normal
                                renderType: Text.NativeRendering
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: wsCol.wsName
                                color: Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: wsCol.wins.length + (wsCol.wins.length === 1 ? " window" : " windows")
                                color: Theme.textDim
                                font.family: Theme.fontUI
                                font.pixelSize: 11
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }
            }

            // Section Title: WINDOWS IN FOCUS
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.clientsInActiveWs.length > 0 ? "WINDOWS IN FOCUS" : "ALL OPEN WINDOWS"
                    color: Theme.textDim
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.letterSpacing: 1.0
                    renderType: Text.NativeRendering
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "Click Focus to jump or Move to assign workspace"
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    renderType: Text.NativeRendering
                }
            }

            // Open Windows Strip with Focus ↵ & Move... Actions
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 82

                ListView {
                    anchors.fill: parent
                    orientation: ListView.Horizontal
                    spacing: 12
                    clip: true
                    model: root.displayWindows

                    delegate: Rectangle {
                        id: wPill
                        required property var modelData
                        required property int index
                        readonly property bool pickingMove: root.moveTargetWindowIdx === index
                        width: 474
                        height: 80
                        radius: Theme.cardRadius
                        color: Theme.bgPanelGlass
                        border.width: 1
                        border.color: pickingMove ? Theme.accent : Theme.borderHairline

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 10
                                color: Theme.bgTileAlt
                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: (wPill.modelData.class || "").toLowerCase().includes("foot") ? "terminal" : "window"
                                    size: 16
                                    color: Theme.textSecondary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: wPill.modelData.class || "Application"
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: (wPill.modelData.title || "") + " · WS 0" + (wPill.modelData.workspace ? wPill.modelData.workspace.id : 1)
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }

                            // Focus CTA (Pistachio)
                            Rectangle {
                                visible: !wPill.pickingMove
                                Layout.preferredHeight: 30
                                Layout.preferredWidth: 78
                                radius: 15
                                color: focM.containsMouse ? Theme.accentSoft : Theme.accent
                                Text {
                                    anchors.centerIn: parent
                                    text: "Focus  ↵"
                                    color: Theme.textOnAccent
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    id: focM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const ws = wPill.modelData.workspace ? wPill.modelData.workspace.id : 1;
                                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })");
                                        if (wPill.modelData.address) {
                                            Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + wPill.modelData.address]);
                                        }
                                        ShellState.closeSpaces();
                                    }
                                }
                            }

                            // Move... Button
                            Rectangle {
                                visible: !wPill.pickingMove
                                Layout.preferredHeight: 30
                                Layout.preferredWidth: 68
                                radius: 15
                                color: mvM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                Text {
                                    anchors.centerIn: parent
                                    text: "Move..."
                                    color: Theme.textSecondary
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    id: mvM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.moveTargetWindowIdx = wPill.index
                                }
                            }

                            // Destination Workspace Selector when Move clicked
                            RowLayout {
                                visible: wPill.pickingMove
                                spacing: 4
                                Repeater {
                                    model: 4
                                    Rectangle {
                                        id: destPill
                                        required property int index
                                        readonly property int targetWs: index + 1
                                        width: 28; height: 28; radius: 14
                                        color: destM.containsMouse ? Theme.accent : Theme.bgTileAlt
                                        Text {
                                            anchors.centerIn: parent
                                            text: destPill.targetWs
                                            color: destM.containsMouse ? Theme.textOnAccent : Theme.textBone
                                            font.family: Theme.fontMono
                                            font.pixelSize: 11
                                        }
                                        MouseArea {
                                            id: destM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + (wPill.modelData.workspace ? wPill.modelData.workspace.id : 1) + " })");
                                                Hyprland.dispatch("hl.dsp.window.move({ workspace = " + destPill.targetWs + " })");
                                                root.moveTargetWindowIdx = -1;
                                                ShellState.refreshHyprland();
                                            }
                                        }
                                    }
                                }
                                Text {
                                    text: "×"
                                    color: Theme.textMuted
                                    font.pixelSize: 14
                                    Layout.leftMargin: 4
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.moveTargetWindowIdx = -1 }
                                }
                            }
                        }
                    }
                }

                // Calm empty state when no apps are open
                Rectangle {
                    anchors.fill: parent
                    visible: root.displayWindows.length === 0
                    radius: Theme.cardRadius
                    color: Theme.bgPanelGlass
                    border.width: 1
                    border.color: Theme.borderHairline

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12
                        Text {
                            text: "No windows open across spaces right now. Launch Terminal or use Super + Space."
                            color: Theme.textMuted
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            height: 30; width: 128; radius: 15
                            color: openTermM.containsMouse ? Theme.accentSoft : Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "Open Terminal"
                                color: Theme.textOnAccent
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            MouseArea {
                                id: openTermM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { Quickshell.execDetached(["foot"]); ShellState.closeSpaces(); }
                            }
                        }
                    }
                }
            }

            // Bottom Actions & Hints
            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    height: 30
                    width: newWsRow.implicitWidth + 24
                    radius: 15
                    color: newWsM.containsMouse ? Theme.bgTileHover : Theme.bgTile
                    border.width: 1
                    border.color: Theme.borderHairline
                    RowLayout {
                        id: newWsRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "+  New workspace"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: newWsM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Hyprland.dispatch("hl.dsp.focus({ workspace = 4 })");
                            ShellState.closeSpaces();
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "Super + 1–4 Switch   •   Super + Shift + 1–4 Move window"
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
