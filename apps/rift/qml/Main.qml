import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: 920
    height: 560
    minimumWidth: 640
    minimumHeight: 420
    title: "Rift — " + fileEngine.folderLabel(fileEngine.currentPath)

    // Live Moss-Dark / Chalk-Light design tokens
    readonly property bool light: fileEngine.isLight
    readonly property color bg:        light ? "#F4F2EC" : "#0D1210"
    readonly property color rail:      light ? "#ECE9E1" : "#111715"
    readonly property color surface:   light ? "#E6E3DA" : "#161E1B"
    readonly property color elevated:  light ? "#DDD9CE" : "#1E2824"
    readonly property color stroke:    light ? "#D4CFC2" : "#222E29"
    readonly property color fg:        light ? "#141917" : "#ECEAE4"
    readonly property color muted:     light ? "#636D68" : "#7F8E87"
    readonly property color accent:    light ? "#C96A44" : "#EFA27A"
    readonly property color accentFg:  light ? "#F4F2EC" : "#0D1210"
    readonly property color moss:      light ? "#35634E" : "#8FB89F"
    readonly property color slate:     light ? "#3A6478" : "#86AAB8"
    readonly property color danger:    light ? "#B34C3B" : "#D47A6A"

    property bool gridMode: false
    property bool showInspector: true
    property bool editingPath: false
    property var inspected: ({})
    property string ctxPath: ""
    property bool ctxIsDir: false
    property string modalMode: ""
    property string authError: ""

    // Multi-tab state
    property var tabs: [{ path: fileEngine.currentPath, label: fileEngine.folderLabel(fileEngine.currentPath) }]
    property int activeTab: 0

    color: bg

    function iconTone(type) {
        switch (type) {
            case "folder":  return accent
            case "code":    return moss
            case "script":  return moss
            case "image":   return slate
            case "video":   return slate
            case "audio":   return accent
            case "archive": return muted
            case "pdf":     return danger
            default:        return muted
        }
    }

    function syncActiveTabPath() {
        if (activeTab < 0 || activeTab >= tabs.length) return
        let copy = tabs.slice()
        copy[activeTab] = { path: fileEngine.currentPath, label: fileEngine.folderLabel(fileEngine.currentPath) }
        tabs = copy
    }

    function openTab(targetPath) {
        let p = targetPath || fileEngine.currentPath
        let copy = tabs.slice()
        copy.push({ path: p, label: fileEngine.folderLabel(p) })
        tabs = copy
        activeTab = copy.length - 1
        fileEngine.navigate(p, false)
    }

    function switchTab(idx) {
        if (idx < 0 || idx >= tabs.length) return
        activeTab = idx
        fileEngine.navigate(tabs[idx].path, false)
    }

    function closeTab(idx) {
        if (tabs.length <= 1) return
        let copy = tabs.slice()
        copy.splice(idx, 1)
        tabs = copy
        if (activeTab >= copy.length) activeTab = copy.length - 1
        fileEngine.navigate(tabs[activeTab].path, false)
    }

    function selectAndInspect(path) {
        fileEngine.selectedPath = path
        inspected = path.length > 0 ? fileEngine.inspectFile(path) : ({})
    }

    function stepSelection(delta) {
        if (fileEngine.itemCount <= 0) return
        let cur = fileEngine.indexOfPath(fileEngine.selectedPath)
        let next = cur < 0 ? 0 : Math.max(0, Math.min(fileEngine.itemCount - 1, cur + delta))
        let p = fileEngine.pathAt(next)
        if (p.length > 0) selectAndInspect(p)
    }

    function requestToggleHidden() {
        if (fileEngine.showHidden) {
            fileEngine.lockHidden()
        } else {
            authError = ""
            authInput.text = ""
            authModal.open()
            authInput.forceActiveFocus()
        }
    }

    function openContextMenu(px, py, path, isDir) {
        ctxPath = path
        ctxIsDir = isDir
        if (path.length > 0) selectAndInspect(path)
        ctxMenu.x = Math.max(8, Math.min(px, win.width - ctxMenu.width - 12))
        ctxMenu.y = Math.max(8, Math.min(py, win.height - ctxMenu.implicitHeight - 12))
        ctxMenu.open()
    }

    function openPrompt(mode, initialText) {
        modalMode = mode
        modalInput.text = initialText
        promptModal.open()
        modalInput.forceActiveFocus()
        modalInput.selectAll()
    }

    Connections {
        target: fileEngine
        function onSelectedPathChanged() {
            inspected = fileEngine.selectedPath.length > 0 ? fileEngine.inspectFile(fileEngine.selectedPath) : ({})
            let idx = fileEngine.indexOfPath(fileEngine.selectedPath)
            if (idx >= 0) {
                if (gridMode) fileGrid.positionViewAtIndex(idx, GridView.Contain)
                else fileList.positionViewAtIndex(idx, ListView.Contain)
            }
        }
        function onCurrentPathChanged() {
            inspected = ({})
            editingPath = false
            syncActiveTabPath()
        }
        function onUnlockResult(success, message) {
            if (success) {
                authError = ""
                authInput.text = ""
                authModal.close()
            } else {
                authError = message
                authInput.selectAll()
                authInput.forceActiveFocus()
            }
        }
    }

    // Keyboard shortcuts
    Shortcut { sequence: "Alt+Left"; onActivated: fileEngine.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: fileEngine.goForward() }
    Shortcut { sequence: "Alt+Up"; onActivated: fileEngine.goUp() }
    Shortcut { sequence: "Ctrl+L"; onActivated: { editingPath = true; pathEdit.text = fileEngine.currentPath; pathEdit.forceActiveFocus(); pathEdit.selectAll() } }
    Shortcut { sequence: "Ctrl+T"; onActivated: openTab(fileEngine.currentPath) }
    Shortcut { sequence: "Ctrl+W"; onActivated: if (tabs.length > 1) closeTab(activeTab) }
    Shortcut { sequence: "Ctrl+H"; onActivated: requestToggleHidden() }
    Shortcut { sequence: "Ctrl+F"; onActivated: { filterInput.forceActiveFocus(); filterInput.selectAll() } }
    Shortcut { sequence: "/"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened) filterInput.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: openPrompt("mkdir", "New Folder") }
    Shortcut { sequence: "F5"; onActivated: fileEngine.refresh() }
    Shortcut { sequence: "F2"; onActivated: if (fileEngine.selectedPath.length > 0 && !editingPath) openPrompt("rename", inspected.name || "") }
    Shortcut { sequence: "Ctrl+C"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && fileEngine.selectedPath.length > 0) fileEngine.copyFile(fileEngine.selectedPath, false) }
    Shortcut { sequence: "Ctrl+X"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && fileEngine.selectedPath.length > 0) fileEngine.copyFile(fileEngine.selectedPath, true) }
    Shortcut { sequence: "Ctrl+V"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened) fileEngine.pasteHere() }
    Shortcut { sequence: "Delete"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && fileEngine.selectedPath.length > 0) fileEngine.trashPath(fileEngine.selectedPath) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ROW 1: Sleek Brand + Multi-Tab Strip + Minimal Icon Actions
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            color: rail


        MouseArea {
            anchors.fill: parent
            onPressed: win.startSystemMove()
        }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 8

                // Rift brand mark
                Row {
                    spacing: 7
                    Layout.rightMargin: 4
                    RiftIcon { name: "rift"; size: 17; color: accent; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: "RIFT"
                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0
                        color: fg
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Tabs
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    contentWidth: tabRow.implicitWidth
                    contentHeight: 30
                    clip: true

                    Row {
                        id: tabRow
                        spacing: 4
                        height: 30

                        Repeater {
                            model: tabs
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isCur: index === activeTab
                                height: 28
                                width: Math.min(168, Math.max(92, tabTitle.implicitWidth + (tabs.length > 1 ? 38 : 24)))
                                radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                color: isCur ? surface : (tMa.containsMouse ? elevated : "transparent")
                                antialiasing: true; border.pixelAligned: false; border.width: isCur ? 1 : 0
                                border.color: stroke

                                MouseArea {
                                    id: tMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(m) {
                                        if (m.button === Qt.MiddleButton) closeTab(index)
                                        else switchTab(index)
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 6
                                    spacing: 6

                                    Text {
                                        id: tabTitle
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.family: "Manrope"; font.pixelSize: 12
                                        font.bold: isCur
                                        color: isCur ? fg : muted
                                    }

                                    Rectangle {
                                        visible: tabs.length > 1 && (isCur || tMa.containsMouse)
                                        width: 16; height: 16; radius: 4
                                        color: tcMa.containsMouse ? elevated : "transparent"
                                        RiftIcon { anchors.centerIn: parent; name: "close"; size: 10; color: muted }
                                        MouseArea {
                                            id: tcMa; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: closeTab(index)
                                        }
                                    }
                                }
                            }
                        }

                        // Add Tab (+)
                        Rectangle {
                            width: 26; height: 26; radius: 7
                            anchors.verticalCenter: parent.verticalCenter
                            color: ntMa.containsMouse ? elevated : "transparent"
                            RiftIcon { anchors.centerIn: parent; name: "plus"; size: 13; color: muted }
                            MouseArea {
                                id: ntMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: openTab(fileEngine.currentPath)
                            }
                        }
                    }
                }

                // Minimal borderless icon actions
                Repeater {
                    model: [
                        { icon: "folder-plus", active: false, tip: "New Folder (Ctrl+Shift+N)", act: function() { openPrompt("mkdir", "New Folder") } },
                        { icon: gridMode ? "list" : "grid", active: gridMode, tip: gridMode ? "Switch to List" : "Switch to Grid", act: function() { gridMode = !gridMode } },
                        { icon: "terminal", active: false, tip: "Open Terminal Here", act: function() { fileEngine.openInTerminal(fileEngine.currentPath) } },
                        { icon: "panel", active: showInspector, tip: "Toggle Inspector", act: function() { showInspector = !showInspector } }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: 30; height: 28; radius: 7
                        color: modelData.active ? elevated : (tbMa.containsMouse ? surface : "transparent")
                        RiftIcon {
                            anchors.centerIn: parent
                            name: modelData.icon
                            size: 15
                            color: modelData.active ? accent : (tbMa.containsMouse ? fg : muted)
                        }
                        ToolTip.visible: tbMa.containsMouse
                        ToolTip.delay: 450
                        ToolTip.text: modelData.tip
                        MouseArea {
                            id: tbMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.act()
                        }
                    }
                }
            }

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
        }

        // ROW 2: Sleek Navigation + Click-to-Edit Path Bar + Filter
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            color: bg

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                spacing: 6

                Repeater {
                    model: [
                        { icon: "back", enabled: fileEngine.canGoBack, act: function() { fileEngine.goBack() } },
                        { icon: "forward", enabled: fileEngine.canGoForward, act: function() { fileEngine.goForward() } },
                        { icon: "up", enabled: true, act: function() { fileEngine.goUp() } }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: 28; height: 28; radius: 7
                        color: nMa.containsMouse && modelData.enabled ? surface : "transparent"
                        RiftIcon {
                            anchors.centerIn: parent
                            name: modelData.icon; size: 15
                            color: modelData.enabled ? fg : muted
                            opacity: modelData.enabled ? 0.9 : 0.3
                        }
                        MouseArea {
                            id: nMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (modelData.enabled) modelData.act()
                        }
                    }
                }

                // Breadcrumbs / Direct Editable Path Bar (click empty space or Ctrl+L)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    radius: 8
                    color: surface
                    antialiasing: true; border.pixelAligned: false; border.width: 1
                    border.color: editingPath ? accent : stroke
                    clip: true

                    // Click empty area to edit path directly
                    MouseArea {
                        anchors.fill: parent
                        visible: !editingPath
                        cursorShape: Qt.IBeamCursor
                        onClicked: {
                            editingPath = true
                            pathEdit.text = fileEngine.currentPath
                            pathEdit.forceActiveFocus()
                            pathEdit.selectAll()
                        }
                    }

                    Flickable {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        visible: !editingPath
                        contentWidth: crumbRow.implicitWidth
                        contentHeight: height
                        clip: true

                        Row {
                            id: crumbRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Repeater {
                                model: fileEngine.breadcrumbs
                                delegate: Row {
                                    required property var modelData
                                    required property int index
                                    spacing: 2
                                    Text {
                                        visible: index > 0
                                        text: "›"
                                        color: muted; opacity: 0.55
                                        font.family: "Manrope"; font.pixelSize: 13
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Rectangle {
                                        height: 22; width: cTxt.implicitWidth + 12; radius: 5
                                        color: cMa.containsMouse ? elevated : "transparent"
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            id: cTxt
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            textFormat: Text.PlainText
                                            font.family: "Manrope"; font.pixelSize: 12
                                            font.bold: index === fileEngine.breadcrumbs.length - 1
                                            color: index === fileEngine.breadcrumbs.length - 1 ? fg : muted
                                        }
                                        MouseArea {
                                            id: cMa; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: fileEngine.navigate(modelData.path)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    TextInput {
                        id: pathEdit
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        visible: editingPath
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: "JetBrains Mono"; font.pixelSize: 12
                        color: fg; selectionColor: accent; selectedTextColor: accentFg
                        selectByMouse: true
                        onAccepted: {
                            if (fileEngine.navigate(text)) editingPath = false
                        }
                        Keys.onEscapePressed: { editingPath = false; canvasFocus.forceActiveFocus() }
                        onActiveFocusChanged: if (!activeFocus) editingPath = false
                    }
                }

                // Sleek Inline Filter
                Rectangle {
                    Layout.preferredWidth: 196
                    Layout.preferredHeight: 30
                    radius: 8
                    color: surface
                    antialiasing: true; border.pixelAligned: false; border.width: 1
                    border.color: filterInput.activeFocus ? accent : stroke

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9; anchors.rightMargin: 8
                        spacing: 6

                        RiftIcon { name: "search"; size: 13; color: muted }

                        TextInput {
                            id: filterInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: "Manrope"; font.pixelSize: 12
                            color: fg; selectionColor: accent; selectedTextColor: accentFg
                            selectByMouse: true
                            text: fileEngine.filterText
                            onTextChanged: fileEngine.filterText = text
                            Keys.onEscapePressed: { text = ""; canvasFocus.forceActiveFocus() }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                text: "Filter..."
                                font.family: "Manrope"; font.pixelSize: 12
                                color: muted; opacity: 0.65
                                visible: filterInput.text.length === 0
                            }
                        }

                        RiftIcon {
                            visible: filterInput.text.length > 0
                            name: "close"; size: 11; color: muted
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { filterInput.text = ""; canvasFocus.forceActiveFocus() }
                            }
                        }
                    }
                }
            }

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
        }

        // ROW 3: 3-Zone Workspace
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Left Navigation Rail
            Rectangle {
                Layout.preferredWidth: 198
                Layout.fillHeight: true
                color: rail

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Text {
                        text: "PLACES"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.6
                        color: muted; opacity: 0.75
                        Layout.leftMargin: 8; Layout.bottomMargin: 2
                    }

                    Repeater {
                        model: fileEngine.places
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCur: fileEngine.currentPath === modelData.path
                            Layout.fillWidth: true; Layout.preferredHeight: 31; radius: 8
                            color: isCur ? surface : (pMa.containsMouse ? elevated : "transparent")

                            Rectangle {
                                visible: isCur
                                width: 2.5; height: 14; radius: 1.25; color: accent
                                anchors.left: parent.left; anchors.leftMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 8
                                spacing: 9
                                RiftIcon { name: modelData.icon; size: 15; color: isCur ? accent : muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 12
                                    font.bold: isCur
                                    color: isCur ? fg : muted
                                }
                            }

                            MouseArea {
                                id: pMa; anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    if (m.button === Qt.MiddleButton) openTab(modelData.path)
                                    else fileEngine.navigate(modelData.path)
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: stroke; opacity: 0.6; Layout.topMargin: 8; Layout.bottomMargin: 6 }

                    Text {
                        text: "STORAGE"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.6
                        color: muted; opacity: 0.75
                        Layout.leftMargin: 8; Layout.bottomMargin: 2
                    }

                    Repeater {
                        model: fileEngine.drives
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 8
                            color: dMa.containsMouse ? surface : "transparent"

                            ColumnLayout {
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 7; anchors.bottomMargin: 7; spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    RiftIcon { name: "drive"; size: 13; color: muted }
                                    Text {
                                        text: modelData.label
                                        textFormat: Text.PlainText
                                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true
                                        color: fg; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.detail
                                        font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 3; radius: 1.5; color: elevated
                                    Rectangle {
                                        width: parent.width * modelData.ratio
                                        height: parent.height; radius: 1.5
                                        color: modelData.ratio > 0.85 ? danger : moss
                                    }
                                }
                            }
                            MouseArea {
                                id: dMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: fileEngine.navigate(modelData.path)
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }


                    // Trash Vault Entry
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8
                        color: fileEngine.inTrash ? surface : (trMa.containsMouse ? elevated : "transparent")

                        Rectangle {
                            visible: fileEngine.inTrash
                            width: 2.5; height: 14; radius: 1.25; color: danger
                            anchors.left: parent.left; anchors.leftMargin: 3
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 9
                            RiftIcon { name: "trash"; size: 15; color: fileEngine.inTrash ? danger : muted }
                            Text {
                                Layout.fillWidth: true
                                text: "Trash Vault"
                                font.family: "Manrope"; font.pixelSize: 12; font.bold: fileEngine.inTrash
                                color: fileEngine.inTrash ? fg : muted
                            }
                            Rectangle {
                                visible: fileEngine.trashCount > 0
                                height: 18; width: Math.max(20, trCnt.implicitWidth + 10); radius: 9
                                color: fileEngine.inTrash ? danger : elevated
                                Text {
                                    id: trCnt; anchors.centerIn: parent
                                    text: fileEngine.trashCount
                                    font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true
                                    color: fileEngine.inTrash ? accentFg : fg
                                }
                            }
                        }

                        MouseArea {
                            id: trMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: fileEngine.openTrash()
                        }
                    }

                    // Password-Protected Hidden Files Lock Button
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8
                        color: fileEngine.showHidden ? surface : (hMa.containsMouse ? surface : "transparent")
                        antialiasing: true; border.pixelAligned: false; border.width: 1
                        border.color: fileEngine.showHidden ? accent : stroke

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10; anchors.rightMargin: 10
                            spacing: 8
                            RiftIcon {
                                name: fileEngine.showHidden ? "unlock" : "lock"
                                size: 14
                                color: fileEngine.showHidden ? accent : muted
                            }
                            Text {
                                Layout.fillWidth: true
                                text: fileEngine.showHidden ? "Hidden Unlocked" : "Unlock Hidden"
                                font.family: "Manrope"; font.pixelSize: 12
                                font.bold: fileEngine.showHidden
                                color: fileEngine.showHidden ? accent : muted
                            }
                        }

                        MouseArea {
                            id: hMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: requestToggleHidden()
                        }
                    }
                }

                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke; opacity: 0.7 }
            }

            // Center File Canvas (Keyboard + Mouse Side-Button Navigation)
            FocusScope {
                id: canvasFocus
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: true

                Keys.onUpPressed: stepSelection(gridMode ? -Math.max(1, Math.floor(fileGrid.width / fileGrid.cellWidth)) : -1)
                Keys.onDownPressed: stepSelection(gridMode ? Math.max(1, Math.floor(fileGrid.width / fileGrid.cellWidth)) : 1)
                Keys.onLeftPressed: if (gridMode) stepSelection(-1)
                Keys.onRightPressed: if (gridMode) stepSelection(1)
                Keys.onReturnPressed: if (fileEngine.selectedPath.length > 0) fileEngine.openPath(fileEngine.selectedPath)
                Keys.onEnterPressed: if (fileEngine.selectedPath.length > 0) fileEngine.openPath(fileEngine.selectedPath)
                Keys.onPressed: function(ev) {
                    if (ev.key === Qt.Key_Backspace) {
                        fileEngine.goUp()
                        ev.accepted = true
                    }
                }

                // Empty space + Mouse Back/Forward buttons
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
                    onClicked: function(m) {
                        canvasFocus.forceActiveFocus()
                        if (m.button === Qt.BackButton) { fileEngine.goBack(); return }
                        if (m.button === Qt.ForwardButton) { fileEngine.goForward(); return }
                        if (m.button === Qt.RightButton) {
                            let pt = mapToItem(win.contentItem, m.x, m.y)
                            openContextMenu(pt.x, pt.y, "", false)
                        } else {
                            selectAndInspect("")
                        }
                    }
                }

                // SLEEK LIST VIEW
                ListView {
                    id: fileList
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 8; anchors.bottomMargin: 8
                    visible: !gridMode && !fileEngine.inTrash
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: fileModel

                    delegate: Rectangle {
                        required property string name
                        required property string path
                        required property string ext
                        required property string iconType
                        required property string sizeText
                        required property string modified
                        required property bool isDir
                        required property bool isHidden

                        readonly property bool isSelected: fileEngine.selectedPath === path
                        width: fileList.width - 8
                        height: 36
                        radius: 8
                        color: isSelected ? surface : (rowMa.containsMouse ? rail : "transparent")
                        antialiasing: true; border.pixelAligned: false; border.width: isSelected ? 1 : 0
                        border.color: accent

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            spacing: 12

                            RiftIcon {
                                name: iconType
                                size: 17
                                color: iconTone(iconType)
                                opacity: isHidden ? 0.55 : 1.0
                            }

                            Text {
                                Layout.fillWidth: true
                                text: name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: "Manrope"; font.pixelSize: 13
                                font.bold: isDir || isSelected
                                color: fg
                                opacity: isHidden ? 0.58 : 1.0
                            }

                            Text {
                                visible: !isDir
                                text: ext
                                font.family: "JetBrains Mono"; font.pixelSize: 10
                                color: muted; opacity: 0.65
                            }

                            Text {
                                Layout.preferredWidth: 68
                                horizontalAlignment: Text.AlignRight
                                text: sizeText
                                font.family: "JetBrains Mono"; font.pixelSize: 11
                                color: muted
                            }

                            Text {
                                Layout.preferredWidth: 100
                                horizontalAlignment: Text.AlignRight
                                text: modified
                                font.family: "JetBrains Mono"; font.pixelSize: 11
                                color: muted; opacity: 0.8
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(m) {
                                canvasFocus.forceActiveFocus()
                                if (m.button === Qt.BackButton) { fileEngine.goBack(); return }
                                if (m.button === Qt.ForwardButton) { fileEngine.goForward(); return }
                                if (m.button === Qt.MiddleButton && isDir) { openTab(path); return }
                                selectAndInspect(path)
                                if (m.button === Qt.RightButton) {
                                    let pt = mapToItem(win.contentItem, m.x, m.y)
                                    openContextMenu(pt.x, pt.y, path, isDir)
                                }
                            }
                            onDoubleClicked: fileEngine.openPath(path)
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 6
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: stroke }
                        background: Item {}
                    }
                }

                // SLEEK GRID VIEW
                GridView {
                    id: fileGrid
                    anchors.fill: parent
                    anchors.margins: 10
                    visible: gridMode && !fileEngine.inTrash
                    clip: true
                    cellWidth: 126
                    cellHeight: 116
                    boundsBehavior: Flickable.StopAtBounds
                    model: fileModel

                    delegate: Item {
                        required property string name
                        required property string path
                        required property string iconType
                        required property bool isDir
                        required property bool isImage
                        required property bool isHidden

                        width: fileGrid.cellWidth
                        height: fileGrid.cellHeight

                        Rectangle {
                            readonly property bool isSelected: fileEngine.selectedPath === path
                            anchors.fill: parent; anchors.margins: 4
                            radius: 10
                            color: isSelected ? surface : (gMa.containsMouse ? rail : "transparent")
                            antialiasing: true; border.pixelAligned: false; border.width: isSelected ? 1 : 0
                            border.color: accent

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                                    color: isImage ? surface : "transparent"
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        visible: isImage
                                        source: isImage ? ("file://" + path) : ""
                                        sourceSize.width: 140; sourceSize.height: 100
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }

                                    RiftIcon {
                                        anchors.centerIn: parent
                                        visible: !isImage
                                        name: iconType; size: 30
                                        color: iconTone(iconType)
                                        opacity: isHidden ? 0.55 : 1.0
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 12
                                    color: fg
                                    opacity: isHidden ? 0.58 : 1.0
                                }
                            }

                            MouseArea {
                                id: gMa
                                anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    canvasFocus.forceActiveFocus()
                                    if (m.button === Qt.BackButton) { fileEngine.goBack(); return }
                                    if (m.button === Qt.ForwardButton) { fileEngine.goForward(); return }
                                    if (m.button === Qt.MiddleButton && isDir) { openTab(path); return }
                                    selectAndInspect(path)
                                    if (m.button === Qt.RightButton) {
                                        let pt = mapToItem(win.contentItem, m.x, m.y)
                                        openContextMenu(pt.x, pt.y, path, isDir)
                                    }
                                }
                                onDoubleClicked: fileEngine.openPath(path)
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 6
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: stroke }
                        background: Item {}
                    }
                }

                
                // TRASH VAULT VIEW
                ColumnLayout {
                    anchors.fill: parent
                    visible: fileEngine.inTrash
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 44; color: surface
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                            RiftIcon { name: "trash"; size: 16; color: danger }
                            Text {
                                text: "TRASH VAULT  \u00B7  " + fileEngine.trashCount + " items"
                                font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                height: 26; width: 92; radius: 7; color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                                Text { anchors.centerIn: parent; text: "Back to Files"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.closeTrash() }
                            }
                            Rectangle {
                                visible: fileEngine.trashCount > 0
                                height: 26; width: 96; radius: 7; color: danger
                                Text { anchors.centerIn: parent; text: "Empty Trash"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.emptyTrash() }
                            }
                        }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
                    }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        model: fileEngine.trashItems
                        delegate: Rectangle {
                            required property var modelData
                            width: parent ? parent.width : 500
                            height: 48
                            color: tiMa.containsMouse ? rail : "transparent"
                            MouseArea { id: tiMa; anchors.fill: parent; hoverEnabled: true }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                                RiftIcon { name: modelData.iconType; size: 17; color: iconTone(modelData.iconType) }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg }
                                    Text { Layout.fillWidth: true; text: modelData.origPath; textFormat: Text.PlainText; elide: Text.ElideMiddle; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                }
                                Text { text: modelData.sizeText; font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted }
                                Text { text: modelData.deletedAt; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                Rectangle {
                                    height: 24; width: 64; radius: 6; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: moss
                                    Text { anchors.centerIn: parent; text: "Restore"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: moss }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.restoreTrashItem(modelData.trashName) }
                                }
                                Rectangle {
                                    height: 24; width: 58; radius: 6; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: danger
                                    Text { anchors.centerIn: parent; text: "Delete"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.deleteTrashItem(modelData.trashName) }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignCenter
                        Layout.fillHeight: true
                        verticalAlignment: Text.AlignVCenter
                        visible: fileEngine.trashCount === 0
                        text: "Trash Vault is empty"
                        font.family: "Manrope"; font.pixelSize: 13; color: muted
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !fileEngine.inTrash && fileEngine.itemCount === 0
                    text: fileEngine.filterText.length > 0 ? "No matches for \"" + fileEngine.filterText + "\"" : "Empty folder"
                    textFormat: Text.PlainText
                    font.family: "Manrope"; font.pixelSize: 13; color: muted
                }
            }

            // Right Sleek Inspector Drawer
            Rectangle {
                visible: showInspector
                Layout.preferredWidth: 264
                Layout.fillHeight: true
                color: rail

                Rectangle { anchors.left: parent.left; width: 1; height: parent.height; color: stroke; opacity: 0.7 }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Text {
                        text: "INSPECTOR"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.6
                        color: muted; opacity: 0.75
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 164
                        radius: 10
                        color: bg
                        antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                        clip: true

                        Image {
                            anchors.fill: parent; anchors.margins: 6
                            visible: Boolean(inspected.isImage)
                            source: inspected.isImage ? ("file://" + inspected.path) : ""
                            sourceSize.width: 320
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }

                        ScrollView {
                            anchors.fill: parent; anchors.margins: 8
                            visible: Boolean(inspected.isText)
                            clip: true
                            Text {
                                width: 216
                                text: inspected.textPreview || ""
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAnywhere
                                font.family: "JetBrains Mono"; font.pixelSize: 10
                                color: fg
                            }
                        }

                        Column {
                            anchors.centerIn: parent; spacing: 8
                            visible: !inspected.isImage && !inspected.isText
                            RiftIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                name: inspected.iconType || "rift"
                                size: 32
                                color: inspected.iconType ? iconTone(inspected.iconType) : muted
                                opacity: inspected.name ? 1.0 : 0.45
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: inspected.name ? (inspected.sizeText || "") : "Select an item"
                                font.family: "Manrope"; font.pixelSize: 11; color: muted
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: Boolean(inspected.name)
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: inspected.name || ""
                            textFormat: Text.PlainText
                            elide: Text.ElideMiddle
                            font.family: "Manrope"; font.pixelSize: 14; font.bold: true
                            color: fg
                        }

                        Text {
                            text: (inspected.ext || "") + "  \u00B7  " + (inspected.sizeText || "") + (inspected.imageDims ? ("  \u00B7  " + inspected.imageDims) : "")
                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: accent
                        }

                        Text {
                            text: inspected.modified || ""
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                        }

                        Text {
                            text: "Mode  " + (inspected.perms || "")
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; opacity: 0.8
                        }
                    }

                    // Primary Open Button + Compact Icon Action Strip
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: Boolean(inspected.path)
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8
                            color: accent
                            Text {
                                anchors.centerIn: parent
                                text: inspected.isDir ? "Open Folder" : "Open"
                                font.family: "Manrope"; font.pixelSize: 12; font.bold: true
                                color: accentFg
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: fileEngine.openPath(inspected.path)
                            }
                        }

                        
                        Rectangle {
                            visible: Boolean(inspected.isArchive)
                            Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                            color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: moss
                            Text {
                                anchors.centerIn: parent
                                text: fileEngine.archiveBusy ? "Extracting..." : "Extract Archive"
                                font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: moss
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                enabled: !fileEngine.archiveBusy
                                onClicked: fileEngine.extractArchive(inspected.path, true)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: [
                                    { icon: "code", tip: "Open in VS Code", danger: false, act: function() { fileEngine.openInCode(inspected.path) } },
                                    { icon: "terminal", tip: "Terminal Here", danger: false, act: function() { fileEngine.openInTerminal(inspected.path) } },
                                    { icon: "copy", tip: "Copy Path", danger: false, act: function() { fileEngine.copyTextToClipboard(inspected.path) } },
                                    { icon: "edit", tip: "Rename (F2)", danger: false, act: function() { openPrompt("rename", inspected.name) } },
                                    { icon: "trash", tip: "Move to Trash", danger: true, act: function() { fileEngine.trashPath(inspected.path) } }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 7
                                    color: iaMa.containsMouse ? elevated : surface
                                    RiftIcon {
                                        anchors.centerIn: parent
                                        name: modelData.icon; size: 14
                                        color: modelData.danger ? danger : (iaMa.containsMouse ? fg : muted)
                                    }
                                    ToolTip.visible: iaMa.containsMouse
                                    ToolTip.delay: 400
                                    ToolTip.text: modelData.tip
                                    MouseArea {
                                        id: iaMa; anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modelData.act()
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Minimal Status Strip
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text {
                    text: fileEngine.itemCount + " items" + (fileEngine.hasClipboard ? (fileEngine.clipboardIsCut ? "  \u00B7  Cut ready" : "  \u00B7  Copy ready") : "")
                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: fileEngine.statusText
                    textFormat: Text.PlainText
                    font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss
                }
            }
        }
    }

    // Context Menu
    Popup {
        id: ctxMenu
        width: 192; padding: 6
        background: Rectangle { color: surface; radius: 10; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke }

        ColumnLayout {
            width: parent.width; spacing: 2
            Repeater {
                model: ctxPath.length > 0 ? (ctxIsDir ? [
                    { label: "Open", act: function() { fileEngine.openPath(ctxPath) } },
                    { label: "Open in New Tab", act: function() { openTab(ctxPath) } },
                    { label: "Open in Terminal", act: function() { fileEngine.openInTerminal(ctxPath) } },
                    { label: "Open in VS Code", act: function() { fileEngine.openInCode(ctxPath) } },
                    { label: "Copy", act: function() { fileEngine.copyFile(ctxPath, false) } },
                    { label: "Cut", act: function() { fileEngine.copyFile(ctxPath, true) } },
                    { label: "Rename  (F2)", act: function() { openPrompt("rename", inspected.name || "") } },
                    { label: "Compress (.zip)", act: function() { fileEngine.compressPath(ctxPath, "zip") } },
                    { label: "Compress (.tar.gz)", act: function() { fileEngine.compressPath(ctxPath, "tar.gz") } },
                    { label: fileEngine.isArchivePath(ctxPath) ? "Extract to Folder" : "Compress (.zip)", act: function() { if (fileEngine.isArchivePath(ctxPath)) fileEngine.extractArchive(ctxPath, true); else fileEngine.compressPath(ctxPath, "zip") } },
                    { label: fileEngine.isArchivePath(ctxPath) ? "Extract Here" : "Compress (.tar.gz)", act: function() { if (fileEngine.isArchivePath(ctxPath)) fileEngine.extractArchive(ctxPath, false); else fileEngine.compressPath(ctxPath, "tar.gz") } },
                    { label: "Copy Path", act: function() { fileEngine.copyTextToClipboard(ctxPath) } },
                    { label: "Move to Trash", danger: true, act: function() { fileEngine.trashPath(ctxPath) } }
                ] : [
                    { label: "Open", act: function() { fileEngine.openPath(ctxPath) } },
                    { label: "Open in VS Code", act: function() { fileEngine.openInCode(ctxPath) } },
                    { label: "Copy", act: function() { fileEngine.copyFile(ctxPath, false) } },
                    { label: "Cut", act: function() { fileEngine.copyFile(ctxPath, true) } },
                    { label: "Rename  (F2)", act: function() { openPrompt("rename", inspected.name || "") } },
                    { label: "Copy Path", act: function() { fileEngine.copyTextToClipboard(ctxPath) } },
                    { label: "Move to Trash", danger: true, act: function() { fileEngine.trashPath(ctxPath) } }
                ]) : [
                    { label: "New Folder", act: function() { openPrompt("mkdir", "New Folder") } },
                    { label: "New File", act: function() { openPrompt("mkfile", "untitled.txt") } },
                    { label: "Paste Here", act: function() { fileEngine.pasteHere() } },
                    { label: "Open Terminal Here", act: function() { fileEngine.openInTerminal(fileEngine.currentPath) } },
                    { label: "Refresh", act: function() { fileEngine.refresh() } }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 6
                    color: cmMa.containsMouse ? elevated : "transparent"
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left; anchors.leftMargin: 10
                        text: modelData.label
                        font.family: "Manrope"; font.pixelSize: 12
                        color: modelData.danger ? danger : fg
                    }
                    MouseArea {
                        id: cmMa; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { ctxMenu.close(); modelData.act() }
                    }
                }
            }
        }
    }

    // Password Authentication Modal for Hidden Files
    Popup {
        id: authModal
        anchors.centerIn: parent
        width: 348
        modal: true
        padding: 18
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: surface; radius: 12
            antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: accent
        }

        ColumnLayout {
            width: parent.width; spacing: 10

            RowLayout {
                spacing: 8
                RiftIcon { name: "lock"; size: 17; color: accent }
                Text {
                    text: "Unlock Hidden Files"
                    font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg
                }
            }

            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Enter your account password to reveal dotfiles and hidden system items."
                font.family: "Manrope"; font.pixelSize: 12; color: muted
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 36; radius: 8
                color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: authError.length > 0 ? danger : stroke
                TextInput {
                    id: authInput
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    font.family: "Manrope"; font.pixelSize: 13
                    color: fg; selectionColor: accent; selectedTextColor: accentFg
                    enabled: !fileEngine.authBusy
                    Keys.onReturnPressed: fileEngine.requestUnlockHidden(authInput.text)
                    Keys.onEscapePressed: authModal.close()
                }
            }

            Text {
                visible: authError.length > 0
                text: authError
                font.family: "Manrope"; font.pixelSize: 11; color: danger
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 76; height: 30; radius: 8; color: elevated
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: authModal.close() }
                }
                Rectangle {
                    width: 96; height: 30; radius: 8; color: accent; opacity: fileEngine.authBusy ? 0.6 : 1.0
                    Text {
                        anchors.centerIn: parent
                        text: fileEngine.authBusy ? "Checking..." : "Unlock"
                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        enabled: !fileEngine.authBusy
                        onClicked: fileEngine.requestUnlockHidden(authInput.text)
                    }
                }
            }
        }
    }

    // Create / Rename Modal
    Popup {
        id: promptModal
        anchors.centerIn: parent
        width: 340; modal: true; padding: 16
        background: Rectangle { color: surface; radius: 12; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: accent }

        ColumnLayout {
            width: parent.width; spacing: 10
            Text {
                text: modalMode === "mkdir" ? "New Folder" : (modalMode === "mkfile" ? "New File" : "Rename Item")
                font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8
                color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                TextInput {
                    id: modalInput
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: "Manrope"; font.pixelSize: 13
                    color: fg; selectionColor: accent; selectedTextColor: accentFg
                    selectByMouse: true
                    Keys.onReturnPressed: confirmBtn.trigger()
                    Keys.onEscapePressed: promptModal.close()
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 76; height: 30; radius: 8; color: elevated
                    Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: promptModal.close() }
                }
                Rectangle {
                    id: confirmBtn
                    width: 86; height: 30; radius: 8; color: accent
                    function trigger() {
                        if (modalMode === "mkdir") fileEngine.createFolder(modalInput.text)
                        else if (modalMode === "mkfile") fileEngine.createFile(modalInput.text)
                        else if (modalMode === "rename") fileEngine.renamePath(fileEngine.selectedPath, modalInput.text)
                        promptModal.close()
                    }
                    Text { anchors.centerIn: parent; text: "Confirm"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: confirmBtn.trigger() }
                }
            }
        }
    }

    // Native Wayland edge & corner resize handles
    Item {
        anchors.fill: parent
        z: 999

        MouseArea { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; cursorShape: Qt.SizeHorCursor; onPressed: win.startSystemResize(Qt.LeftEdge) }
        MouseArea { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; cursorShape: Qt.SizeHorCursor; onPressed: win.startSystemResize(Qt.RightEdge) }
        MouseArea { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 5; cursorShape: Qt.SizeVerCursor; onPressed: win.startSystemResize(Qt.TopEdge) }
        MouseArea { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 5; cursorShape: Qt.SizeVerCursor; onPressed: win.startSystemResize(Qt.BottomEdge) }

        MouseArea { anchors.left: parent.left; anchors.top: parent.top; width: 10; height: 10; cursorShape: Qt.SizeFDiagCursor; onPressed: win.startSystemResize(Qt.LeftEdge | Qt.TopEdge) }
        MouseArea { anchors.right: parent.right; anchors.top: parent.top; width: 10; height: 10; cursorShape: Qt.SizeBDiagCursor; onPressed: win.startSystemResize(Qt.RightEdge | Qt.TopEdge) }
        MouseArea { anchors.left: parent.left; anchors.bottom: parent.bottom; width: 10; height: 10; cursorShape: Qt.SizeBDiagCursor; onPressed: win.startSystemResize(Qt.LeftEdge | Qt.BottomEdge) }
        MouseArea { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 10; height: 10; cursorShape: Qt.SizeFDiagCursor; onPressed: win.startSystemResize(Qt.RightEdge | Qt.BottomEdge) }
    }
}
