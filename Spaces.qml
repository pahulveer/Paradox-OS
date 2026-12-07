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

    // Reactive live list bound directly to Hyprland.toplevels + lastIpcObject metadata
    readonly property var liveToplevels: {
        const vals = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : [];
        const out = [];
        for (let i = 0; i < vals.length; i++) {
            const tl = vals[i];
            if (!tl) continue;
            const ipc = tl.lastIpcObject || {};
            const wsId = tl.workspace ? tl.workspace.id : (ipc.workspace && ipc.workspace.id ? ipc.workspace.id : 1);
            out.push({
                address: tl.address || ipc.address || "",
                title: tl.title || ipc.title || ipc.initialTitle || "",
                appClass: ipc["class"] || ipc.initialClass || tl.title || "",
                wsId: wsId,
                floating: !!ipc.floating,
                pid: ipc.pid || 0
            });
        }
        return out;
    }

    readonly property var clientsInActiveWs: {
        return liveToplevels.filter(w => w.wsId === root.activeWsId);
    }

    readonly property var displayWindows: {
        if (clientsInActiveWs.length > 0) return clientsInActiveWs;
        return liveToplevels;
    }

    function clientsForSpace(wsId) {
        return liveToplevels.filter(w => w.wsId === wsId);
    }

    Connections {
        target: ShellState
        function onSpacesOpenChanged() {
            if (ShellState.spacesOpen) {
                root.moveTargetWindowIdx = -1;
                Hyprland.refreshToplevels();
                Hyprland.refreshWorkspaces();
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

    // Centered Spaces Overview Container rendering all 4 workspaces (01..04) cleanly in 1280x720
    Item {
        width: 1040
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
                        text: "4 workspaces  ·  " + root.liveToplevels.length + " open windows"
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

            // Equal 4-Column RowLayout for Workspaces 01..04
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 240
                spacing: 12

                Repeater {
                    model: [1, 2, 3, 4]

                    delegate: ColumnLayout {
                        id: wsCol
                        required property int modelData
                        readonly property int wsId: modelData
                        readonly property string wsName: ShellState.workspaceNames[wsId] || ("Space " + wsId)
                        readonly property bool isCurrent: root.activeWsId === wsId
                        readonly property var wins: root.clientsForSpace(wsId)

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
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

                            // Live Hyprland Toplevel Previews inside Space
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 7
                                visible: wsCol.wins.length > 0

                                Repeater {
                                    model: Math.min(2, wsCol.wins.length)
                                    delegate: Rectangle {
                                        id: winBox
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
                                            anchors.margins: 10
                                            spacing: 4

                                            RowLayout {
                                                spacing: 6
                                                SvgIcon {
                                                    name: (winBox.win.appClass || "").toLowerCase().includes("foot") ? "terminal" : "window"
                                                    size: 12
                                                    color: Theme.textSecondary
                                                }
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: winBox.win.appClass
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
                                                text: winBox.win.title
                                                color: Theme.textBone
                                                font.family: Theme.fontUI
                                                font.pixelSize: 11
                                                font.weight: Font.Medium
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                                renderType: Text.NativeRendering
                                            }

                                            Item { Layout.fillHeight: true }

                                            Text {
                                                text: (winBox.win.floating ? "Floating" : "Tiled") + (winBox.win.pid > 0 ? (" · " + winBox.win.pid) : "")
                                                color: Theme.textDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                renderType: Text.NativeRendering
                                            }
                                        }
                                    }
                                }
                            }

                            // Clean empty space state
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                visible: wsCol.wins.length === 0
                                SvgIcon {
                                    Layout.alignment: Qt.AlignHCenter
                                    name: "spaces"
                                    size: 20
                                    color: Theme.textDim
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: wsCol.wsName + " is clear"
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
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
                            Layout.leftMargin: 3
                            Layout.rightMargin: 3
                            Text {
                                text: wsCol.isCurrent ? ("0" + wsCol.wsId + " · Current") : ("0" + wsCol.wsId)
                                color: wsCol.isCurrent ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 11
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
                                text: "" + wsCol.wins.length
                                color: Theme.textDim
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }
            }

            // Section Title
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
                    font.pixelSize: 11
                    renderType: Text.NativeRendering
                }
            }

            // Live Open Windows Strip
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
                        width: 514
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
                                    name: (wPill.modelData.appClass || "").toLowerCase().includes("foot") ? "terminal" : "window"
                                    size: 16
                                    color: Theme.textSecondary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: wPill.modelData.appClass
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: wPill.modelData.title + " · WS 0" + wPill.modelData.wsId
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }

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
                                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wPill.modelData.wsId + " })");
                                        if (wPill.modelData.address) {
                                            Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + wPill.modelData.address]);
                                        }
                                        ShellState.closeSpaces();
                                    }
                                }
                            }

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

                            RowLayout {
                                visible: wPill.pickingMove
                                spacing: 4
                                Repeater {
                                    model: [1, 2, 3, 4]
                                    Rectangle {
                                        id: destPill
                                        required property int modelData
                                        readonly property int targetWs: modelData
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
                                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wPill.modelData.wsId + " })");
                                                Hyprland.dispatch("hl.dsp.window.move({ workspace = " + destPill.targetWs + " })");
                                                root.moveTargetWindowIdx = -1;
                                                Hyprland.refreshToplevels();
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

                // Empty State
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
                        Text { text: "+  Space 04"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12 }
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
