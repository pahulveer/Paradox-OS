import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.launcherOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paradox:launcher"
    WlrLayershell.keyboardFocus: ShellState.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            ShellState.toggleLauncher();
        }
        function close(): void {
            ShellState.closeLauncher();
        }
    }

    property int selectedIndex: 0

    readonly property var filteredApps: {
        const q = searchInput.text.trim().toLowerCase();
        const apps = DesktopEntries.applications.values;
        const list = [];
        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            if (!app || app.noDisplay) continue;
            if (q.length === 0) {
                list.push(app);
            } else {
                const name = (app.name || "").toLowerCase();
                const generic = (app.genericName || "").toLowerCase();
                const comment = (app.comment || "").toLowerCase();
                if (name.includes(q) || generic.includes(q) || comment.includes(q)) {
                    list.push(app);
                }
            }
        }
        list.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return list;
    }

    readonly property var bestMatch: filteredApps.length > 0 ? filteredApps[0] : null
    readonly property var otherMatches: filteredApps.length > 1 ? filteredApps.slice(1) : []

    function launchEntry(entry) {
        if (!entry) return;
        if (entry.runInTerminal) {
            Quickshell.execDetached(["foot", "-e", ...entry.command]);
        } else {
            entry.execute();
        }
        ShellState.closeLauncher();
    }

    function moveSelection(delta) {
        const count = filteredApps.length;
        if (count <= 0) {
            selectedIndex = 0;
            return;
        }
        selectedIndex = Math.max(0, Math.min(count - 1, selectedIndex + delta));
    }

    Connections {
        target: ShellState
        function onLauncherOpenChanged() {
            if (ShellState.launcherOpen) {
                searchInput.text = "";
                root.selectedIndex = 0;
                searchInput.forceActiveFocus();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#66060709"

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeLauncher()
        }
    }

    Rectangle {
        id: card
        width: 520
        implicitHeight: Math.min(460, cardCol.implicitHeight + 28)
        anchors.centerIn: parent
        color: Theme.bgSurface
        radius: 14
        border.width: 1
        border.color: Theme.borderSubtle

        MouseArea {
            anchors.fill: parent
            onClicked: function(mouse) { mouse.accepted = true; }
        }

        ColumnLayout {
            id: cardCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 16
            spacing: 10

            // Search input
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 32

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search applications..."
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 16
                    renderType: Text.NativeRendering
                    visible: searchInput.text.length === 0
                }

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textBone
                    font.family: Theme.fontUI
                    font.pixelSize: 16
                    renderType: Text.NativeRendering
                    clip: true
                    selectByMouse: true

                    onTextChanged: root.selectedIndex = 0
                    Keys.onUpPressed: root.moveSelection(-1)
                    Keys.onDownPressed: root.moveSelection(1)
                    Keys.onReturnPressed: {
                        if (root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length) {
                            root.launchEntry(root.filteredApps[root.selectedIndex]);
                        }
                    }
                    Keys.onEnterPressed: {
                        if (root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length) {
                            root.launchEntry(root.filteredApps[root.selectedIndex]);
                        }
                    }
                    Keys.onEscapePressed: ShellState.closeLauncher()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            // "Best match" header
            Text {
                text: "Best match"
                color: Theme.textMuted
                font.family: Theme.fontUI
                font.pixelSize: 11
                font.weight: Font.Medium
                renderType: Text.NativeRendering
                visible: root.bestMatch !== null
            }

            Rectangle {
                id: bestMatchRow
                readonly property bool isSelected: root.selectedIndex === 0
                readonly property string iconSource: (root.bestMatch && root.bestMatch.icon) ? Quickshell.iconPath(root.bestMatch.icon, true) : ""

                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 10
                visible: root.bestMatch !== null
                color: isSelected ? Theme.textBone : (bestMouse.containsMouse ? Theme.bgElevated : Theme.bgElevated)
                border.width: 1
                border.color: Theme.borderSubtle

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 7
                        color: bestMatchRow.isSelected ? Theme.bgVoid : Theme.bgSurface

                        IconImage {
                            id: bestIcon
                            anchors.centerIn: parent
                            implicitSize: 24
                            width: 24
                            height: 24
                            mipmap: true
                            source: bestMatchRow.iconSource
                            visible: bestMatchRow.iconSource.length > 0 && status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "apps"
                            color: Theme.textBone
                            font.family: Theme.fontIcons
                            font.pixelSize: 16
                            renderType: Text.NativeRendering
                            visible: !bestIcon.visible
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.bestMatch ? (root.bestMatch.name || "") : ""
                        color: bestMatchRow.isSelected ? Theme.bgVoid : Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "Enter"
                        color: bestMatchRow.isSelected ? Theme.textDim : Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: bestMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = 0
                    onClicked: root.launchEntry(root.bestMatch)
                }
            }

            // "Other" header
            Text {
                text: "Other"
                color: Theme.textMuted
                font.family: Theme.fontUI
                font.pixelSize: 11
                font.weight: Font.Medium
                renderType: Text.NativeRendering
                visible: root.otherMatches.length > 0
            }

            ListView {
                id: otherList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(210, root.otherMatches.length * 40)
                clip: true
                spacing: 2
                model: root.otherMatches
                boundsBehavior: Flickable.StopAtBounds
                visible: root.otherMatches.length > 0

                delegate: Rectangle {
                    id: otherRow
                    required property var modelData
                    required property int index

                    readonly property int realIndex: index + 1
                    readonly property bool isSelected: root.selectedIndex === realIndex
                    readonly property string iconSource: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    width: otherList.width
                    height: 38
                    radius: 8
                    color: isSelected ? Theme.bgElevated : (otherMouse.containsMouse ? "#0EECEAE4" : "transparent")
                    border.width: isSelected ? 1 : 0
                    border.color: Theme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            radius: 6
                            color: Theme.bgElevated

                            IconImage {
                                id: otherIcon
                                anchors.centerIn: parent
                                implicitSize: 24
                                width: 24
                                height: 24
                                mipmap: true
                                source: otherRow.iconSource
                                visible: otherRow.iconSource.length > 0 && status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "apps"
                                color: Theme.textMuted
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                                visible: !otherIcon.visible
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: otherRow.modelData.name || ""
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 13
                            renderType: Text.NativeRendering
                            elide: Text.ElideRight
                        }

                        Text {
                            text: otherRow.modelData.runInTerminal ? "Terminal" : "App"
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: otherMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = otherRow.realIndex
                        onClicked: root.launchEntry(otherRow.modelData)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "No matching applications"
                color: Theme.textMuted
                font.family: Theme.fontUI
                font.pixelSize: 12
                renderType: Text.NativeRendering
                visible: root.filteredApps.length === 0
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            Text {
                text: "Up/Down move   ·   Enter open   ·   Tab actions   ·   Esc close"
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
                renderType: Text.NativeRendering
            }
        }
    }
}
