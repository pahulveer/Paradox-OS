import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: dualPane ? 1120 : 940
    height: 580
    minimumWidth: 660
    minimumHeight: 430
    title: "Rift — " + activeEng.folderLabel(activeEng.currentPath)

    readonly property bool light: PxTheme.isLight
    readonly property color bg:       PxTheme.bg
    readonly property color rail:     PxTheme.rail
    readonly property color surface:  PxTheme.surface
    readonly property color elevated: PxTheme.elevated
    readonly property color stroke:   PxTheme.stroke
    readonly property color fg:       PxTheme.fg
    readonly property color muted:    PxTheme.muted
    readonly property color accent:   PxTheme.accent
    readonly property color accentFg: PxTheme.accentFg
    readonly property color moss:     PxTheme.moss
    readonly property color slate:    PxTheme.slate
    readonly property color danger:   PxTheme.danger

    property bool dualPane: false
    property int activePane: 0 // 0: Left (fileEngine), 1: Right (rightEngine)
    readonly property var activeEng: (dualPane && activePane === 1) ? rightEngine : fileEngine
    readonly property var targetEng: (dualPane && activePane === 1) ? fileEngine : rightEngine

    property bool gridMode: false
    property bool showInspector: true
    property bool editingPath: false
    property var inspected: ({})
    property string ctxPath: ""
    property bool ctxIsDir: false
    property string modalMode: ""
    property string authError: ""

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
        activePane = 0
        let p = targetPath || fileEngine.currentPath
        let copy = tabs.slice()
        copy.push({ path: p, label: fileEngine.folderLabel(p) })
        tabs = copy
        activeTab = copy.length - 1
        fileEngine.navigate(p, false)
    }

    function switchTab(idx) {
        if (idx < 0 || idx >= tabs.length) return
        activePane = 0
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

    function selectInPane(paneIdx, path) {
        activePane = paneIdx
        let eng = paneIdx === 1 ? rightEngine : fileEngine
        eng.selectedPath = path
        inspected = path.length > 0 ? eng.inspectFile(path) : ({})
    }

    function crossPaneTransfer(moveItem) {
        if (!dualPane) return
        let src = activeEng.selectedPath
        if (!src || src.length === 0) return
        if (activeEng.transferToDir(src, targetEng.currentPath, moveItem)) {
            targetEng.refresh()
            if (moveItem) inspected = ({})
        }
    }

    function swapPanes() {
        if (!dualPane) return
        let lp = fileEngine.currentPath
        let rp = rightEngine.currentPath
        fileEngine.navigate(rp, true)
        rightEngine.navigate(lp, true)
    }

    function stepSelection(delta) {
        if (activeEng.itemCount <= 0) return
        let cur = activeEng.indexOfPath(activeEng.selectedPath)
        let next = cur < 0 ? 0 : Math.max(0, Math.min(activeEng.itemCount - 1, cur + delta))
        let p = activeEng.pathAt(next)
        if (p.length > 0) selectInPane(activePane, p)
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

    function openContextMenu(px, py, paneIdx, path, isDir) {
        activePane = paneIdx
        ctxPath = path
        ctxIsDir = isDir
        if (path.length > 0) selectInPane(paneIdx, path)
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
            if (activePane === 0) {
                inspected = fileEngine.selectedPath.length > 0 ? fileEngine.inspectFile(fileEngine.selectedPath) : ({})
            }
        }
        function onCurrentPathChanged() {
            if (activePane === 0) inspected = ({})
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

    Connections {
        target: rightEngine
        function onSelectedPathChanged() {
            if (activePane === 1) {
                inspected = rightEngine.selectedPath.length > 0 ? rightEngine.inspectFile(rightEngine.selectedPath) : ({})
            }
        }
        function onCurrentPathChanged() {
            if (activePane === 1) inspected = ({})
            editingPath = false
        }
    }

    // Shortcuts (including F3 Dual-Pane, Tab pane switch, F5 Copy across, F6 Move across)
    Shortcut { sequence: "F3"; onActivated: { dualPane = !dualPane; if (!dualPane) activePane = 0 } }
    Shortcut { sequence: "Tab"; onActivated: if (dualPane && !editingPath && !filterInput.activeFocus && !promptModal.opened && !authModal.opened) { activePane = (activePane === 0 ? 1 : 0); inspected = activeEng.selectedPath.length > 0 ? activeEng.inspectFile(activeEng.selectedPath) : ({}) } }
    Shortcut { sequence: "F5"; onActivated: dualPane ? crossPaneTransfer(false) : activeEng.refresh() }
    Shortcut { sequence: "F6"; onActivated: if (dualPane) crossPaneTransfer(true) }
    Shortcut { sequence: "Alt+Left"; onActivated: activeEng.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: activeEng.goForward() }
    Shortcut { sequence: "Alt+Up"; onActivated: activeEng.goUp() }
    Shortcut { sequence: "Ctrl+L"; onActivated: { editingPath = true; pathEdit.text = activeEng.currentPath; pathEdit.forceActiveFocus(); pathEdit.selectAll() } }
    Shortcut { sequence: "Ctrl+T"; onActivated: openTab(fileEngine.currentPath) }
    Shortcut { sequence: "Ctrl+W"; onActivated: if (tabs.length > 1) closeTab(activeTab) }
    Shortcut { sequence: "Ctrl+H"; onActivated: requestToggleHidden() }
    Shortcut { sequence: "Ctrl+F"; onActivated: { filterInput.forceActiveFocus(); filterInput.selectAll() } }
    Shortcut { sequence: "/"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened) filterInput.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: openPrompt("mkdir", "New Folder") }
    Shortcut { sequence: "F2"; onActivated: if (activeEng.selectedPath.length > 0 && !editingPath) openPrompt("rename", inspected.name || "") }
    Shortcut { sequence: "Ctrl+C"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && activeEng.selectedPath.length > 0) activeEng.copyFile(activeEng.selectedPath, false) }
    Shortcut { sequence: "Ctrl+X"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && activeEng.selectedPath.length > 0) activeEng.copyFile(activeEng.selectedPath, true) }
    Shortcut { sequence: "Ctrl+V"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened) activeEng.pasteHere() }
    Shortcut { sequence: "Delete"; onActivated: if (!filterInput.activeFocus && !editingPath && !promptModal.opened && !authModal.opened && activeEng.selectedPath.length > 0) activeEng.trashPath(activeEng.selectedPath) }

    // Reusable File Pane Component (used for Left & Right Commander Panes)
    component FilePaneView: Item {
        id: paneRoot
        required property int paneIndex
        required property var eng
        required property var mdl
        readonly property bool isActivePane: !dualPane || activePane === paneIndex

        PxBox {
            anchors.fill: parent
            radius: dualPane ? 8 : 0
            color: "transparent"
            borderColor: (dualPane && isActivePane) ? accent : (dualPane ? stroke : "transparent")
            borderWidth: dualPane ? 1 : 0
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: dualPane ? 4 : 0
            spacing: 0

            // Mini Pane Header in Dual-Pane Mode
            Rectangle {
                visible: dualPane
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                color: isActivePane ? surface : rail

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 6
                    PxBox {
                        width: 7; height: 7; radius: 3.5; borderWidth: 0
                        color: isActivePane ? accent : muted
                    }
                    Text {
                        Layout.fillWidth: true
                        text: eng.currentPath
                        textFormat: Text.PlainText; elide: Text.ElideMiddle
                        font.family: "JetBrains Mono"; font.pixelSize: 10
                        font.bold: isActivePane
                        color: isActivePane ? fg : muted
                    }
                    Text {
                        text: eng.itemCount + " items"
                        font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        activePane = paneIndex
                        inspected = eng.selectedPath.length > 0 ? eng.inspectFile(eng.selectedPath) : ({})
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
                    onClicked: function(m) {
                        canvasFocus.forceActiveFocus()
                        activePane = paneIndex
                        if (m.button === Qt.BackButton) { eng.goBack(); return }
                        if (m.button === Qt.ForwardButton) { eng.goForward(); return }
                        if (m.button === Qt.RightButton) {
                            let pt = mapToItem(win.contentItem, m.x, m.y)
                            openContextMenu(pt.x, pt.y, paneIndex, "", false)
                        } else {
                            selectInPane(paneIndex, "")
                        }
                    }
                }

                // LIST VIEW
                ListView {
                    id: pList
                    anchors.fill: parent
                    anchors.margins: 6
                    visible: !gridMode && !(paneIndex === 0 && fileEngine.inTrash)
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: mdl

                    delegate: PxBox {
                        required property string name
                        required property string path
                        required property string ext
                        required property string iconType
                        required property string sizeText
                        required property string modified
                        required property bool isDir
                        required property bool isHidden

                        readonly property bool isSelected: eng.selectedPath === path
                        width: pList.width - 6
                        height: 35
                        radius: 7
                        color: isSelected ? surface : (rMa.containsMouse ? rail : "transparent")
                        borderColor: isSelected ? (isActivePane ? accent : stroke) : "transparent"
                        borderWidth: isSelected ? 1 : 0

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                            RiftIcon { name: iconType; size: 16; color: iconTone(iconType); opacity: isHidden ? 0.55 : 1.0 }
                            Text {
                                Layout.fillWidth: true
                                text: name; textFormat: Text.PlainText; elide: Text.ElideRight
                                font.family: "Manrope"; font.pixelSize: 12; font.bold: isDir || isSelected
                                color: fg; opacity: isHidden ? 0.58 : 1.0
                            }
                            Text {
                                visible: !dualPane && !isDir
                                text: ext; font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted; opacity: 0.65
                            }
                            Text {
                                Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight
                                text: sizeText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                            }
                            Text {
                                visible: !dualPane
                                Layout.preferredWidth: 98; horizontalAlignment: Text.AlignRight
                                text: modified; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; opacity: 0.8
                            }
                        }

                        MouseArea {
                            id: rMa; anchors.fill: parent; hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(m) {
                                canvasFocus.forceActiveFocus()
                                if (m.button === Qt.BackButton) { eng.goBack(); return }
                                if (m.button === Qt.ForwardButton) { eng.goForward(); return }
                                if (m.button === Qt.MiddleButton && isDir) { openTab(path); return }
                                selectInPane(paneIndex, path)
                                if (m.button === Qt.RightButton) {
                                    let pt = mapToItem(win.contentItem, m.x, m.y)
                                    openContextMenu(pt.x, pt.y, paneIndex, path, isDir)
                                }
                            }
                            onDoubleClicked: { activePane = paneIndex; eng.openPath(path) }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded; width: 6
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: stroke }
                        background: Item {}
                    }
                }

                // GRID VIEW
                GridView {
                    id: pGrid
                    anchors.fill: parent
                    anchors.margins: 8
                    visible: gridMode && !(paneIndex === 0 && fileEngine.inTrash)
                    clip: true
                    cellWidth: 120; cellHeight: 112
                    boundsBehavior: Flickable.StopAtBounds
                    model: mdl

                    delegate: Item {
                        required property string name
                        required property string path
                        required property string iconType
                        required property bool isDir
                        required property bool isImage
                        required property bool isHidden

                        width: pGrid.cellWidth; height: pGrid.cellHeight

                        PxBox {
                            readonly property bool isSelected: eng.selectedPath === path
                            anchors.fill: parent; anchors.margins: 4; radius: 9
                            color: isSelected ? surface : (gMa.containsMouse ? rail : "transparent")
                            borderColor: isSelected ? (isActivePane ? accent : stroke) : "transparent"
                            borderWidth: isSelected ? 1 : 0

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 7; spacing: 5
                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true; color: isImage ? surface : "transparent"; clip: true
                                    Image {
                                        anchors.fill: parent; visible: isImage
                                        source: isImage ? ("file://" + path) : ""
                                        sourceSize.width: 130; sourceSize.height: 96
                                        fillMode: Image.PreserveAspectCrop; asynchronous: true
                                    }
                                    RiftIcon {
                                        anchors.centerIn: parent; visible: !isImage
                                        name: iconType; size: 28; color: iconTone(iconType); opacity: isHidden ? 0.55 : 1.0
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                    text: name; textFormat: Text.PlainText; elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 11; color: fg; opacity: isHidden ? 0.58 : 1.0
                                }
                            }

                            MouseArea {
                                id: gMa; anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    canvasFocus.forceActiveFocus()
                                    if (m.button === Qt.BackButton) { eng.goBack(); return }
                                    if (m.button === Qt.ForwardButton) { eng.goForward(); return }
                                    if (m.button === Qt.MiddleButton && isDir) { openTab(path); return }
                                    selectInPane(paneIndex, path)
                                    if (m.button === Qt.RightButton) {
                                        let pt = mapToItem(win.contentItem, m.x, m.y)
                                        openContextMenu(pt.x, pt.y, paneIndex, path, isDir)
                                    }
                                }
                                onDoubleClicked: { activePane = paneIndex; eng.openPath(path) }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !(paneIndex === 0 && fileEngine.inTrash) && eng.itemCount === 0
                    text: eng.filterText.length > 0 ? "No matches for \"" + eng.filterText + "\"" : "Empty folder"
                    textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 12; color: muted
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ROW 1: Brand + Tabs + Split Dual-Pane & View Actions
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 42; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8

                Row {
                    spacing: 7; Layout.rightMargin: 4
                    RiftIcon { name: "rift"; size: 17; color: accent; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "RIFT"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                Flickable {
                    Layout.fillWidth: true; Layout.preferredHeight: 30
                    contentWidth: tabRow.implicitWidth; contentHeight: 30; clip: true
                    Row {
                        id: tabRow; spacing: 4; height: 30
                        Repeater {
                            model: tabs
                            delegate: PxBox {
                                required property var modelData
                                required property int index
                                readonly property bool isCur: index === activeTab
                                height: 28; width: Math.min(168, Math.max(92, tabTitle.implicitWidth + (tabs.length > 1 ? 38 : 24))); radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                color: isCur ? surface : (tMa.containsMouse ? elevated : "transparent")
                                borderColor: isCur ? stroke : "transparent"; borderWidth: isCur ? 1 : 0
                                MouseArea {
                                    id: tMa; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
                                    onClicked: function(m) { if (m.button === Qt.MiddleButton) closeTab(index); else switchTab(index) }
                                }
                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6; spacing: 6
                                    Text { id: tabTitle; Layout.fillWidth: true; text: modelData.label; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: isCur; color: isCur ? fg : muted }
                                    Rectangle {
                                        visible: tabs.length > 1 && (isCur || tMa.containsMouse)
                                        width: 16; height: 16; color: "transparent"
                                        RiftIcon { anchors.centerIn: parent; name: "close"; size: 10; color: muted }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: closeTab(index) }
                                    }
                                }
                            }
                        }
                        PxBox {
                            width: 26; height: 26; radius: 7; anchors.verticalCenter: parent.verticalCenter
                            color: ntMa.containsMouse ? elevated : "transparent"; borderColor: "transparent"; borderWidth: 0
                            RiftIcon { anchors.centerIn: parent; name: "plus"; size: 13; color: muted }
                            MouseArea { id: ntMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: openTab(fileEngine.currentPath) }
                        }
                    }
                }

                Repeater {
                    model: [
                        { icon: "split", active: dualPane, tip: "Split Dual-Pane (F3)", act: function() { dualPane = !dualPane; if (!dualPane) activePane = 0 } },
                        { icon: "folder-plus", active: false, tip: "New Folder (Ctrl+Shift+N)", act: function() { openPrompt("mkdir", "New Folder") } },
                        { icon: gridMode ? "list" : "grid", active: gridMode, tip: gridMode ? "Switch to List" : "Switch to Grid", act: function() { gridMode = !gridMode } },
                        { icon: "terminal", active: false, tip: "Open Terminal Here", act: function() { activeEng.openInTerminal(activeEng.currentPath) } },
                        { icon: "panel", active: showInspector, tip: "Toggle Inspector", act: function() { showInspector = !showInspector } }
                    ]
                    delegate: PxBox {
                        required property var modelData
                        width: 30; height: 28; radius: 7
                        color: modelData.active ? elevated : (tbMa.containsMouse ? surface : "transparent")
                        borderColor: modelData.active ? accent : "transparent"; borderWidth: modelData.active ? 1 : 0
                        RiftIcon { anchors.centerIn: parent; name: modelData.icon; size: 15; color: modelData.active ? accent : (tbMa.containsMouse ? fg : muted) }
                        ToolTip.visible: tbMa.containsMouse; ToolTip.delay: 400; ToolTip.text: modelData.tip
                        MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
        }

        // ROW 2: Navigation + Active Pane Breadcrumbs + Filter
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 42; color: bg
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 6

                Repeater {
                    model: [
                        { icon: "back", enabled: activeEng.canGoBack, act: function() { activeEng.goBack() } },
                        { icon: "forward", enabled: activeEng.canGoForward, act: function() { activeEng.goForward() } },
                        { icon: "up", enabled: true, act: function() { activeEng.goUp() } }
                    ]
                    delegate: PxBox {
                        required property var modelData
                        width: 28; height: 28; radius: 7
                        color: nMa.containsMouse && modelData.enabled ? surface : "transparent"
                        borderColor: "transparent"; borderWidth: 0
                        RiftIcon { anchors.centerIn: parent; name: modelData.icon; size: 15; color: modelData.enabled ? fg : muted; opacity: modelData.enabled ? 0.9 : 0.3 }
                        MouseArea { id: nMa; anchors.fill: parent; hoverEnabled: true; cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (modelData.enabled) modelData.act() }
                    }
                }

                PxBox {
                    Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                    color: surface; borderColor: editingPath ? accent : stroke; borderWidth: 1

                    MouseArea {
                        anchors.fill: parent; visible: !editingPath; cursorShape: Qt.IBeamCursor
                        onClicked: { editingPath = true; pathEdit.text = activeEng.currentPath; pathEdit.forceActiveFocus(); pathEdit.selectAll() }
                    }

                    Flickable {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; visible: !editingPath
                        contentWidth: crumbRow.implicitWidth; contentHeight: height; clip: true
                        Row {
                            id: crumbRow; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                            Repeater {
                                model: activeEng.breadcrumbs
                                delegate: Row {
                                    required property var modelData
                                    required property int index
                                    spacing: 2
                                    Text { visible: index > 0; text: "\u203A"; color: muted; opacity: 0.55; font.family: "Manrope"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                    PxBox {
                                        height: 22; width: cTxt.implicitWidth + 12; radius: 5
                                        color: cMa.containsMouse ? elevated : "transparent"; borderColor: "transparent"; borderWidth: 0
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text { id: cTxt; anchors.centerIn: parent; text: modelData.label; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 12; font.bold: index === activeEng.breadcrumbs.length - 1; color: index === activeEng.breadcrumbs.length - 1 ? fg : muted }
                                        MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: activeEng.navigate(modelData.path) }
                                    }
                                }
                            }
                        }
                    }

                    TextInput {
                        id: pathEdit; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; visible: editingPath
                        verticalAlignment: TextInput.AlignVCenter; font.family: "JetBrains Mono"; font.pixelSize: 12; color: fg; selectByMouse: true
                        onAccepted: if (activeEng.navigate(text)) editingPath = false
                        Keys.onEscapePressed: { editingPath = false; canvasFocus.forceActiveFocus() }
                        onActiveFocusChanged: if (!activeFocus) editingPath = false
                    }
                }

                PxBox {
                    Layout.preferredWidth: 190; Layout.preferredHeight: 30; radius: 8
                    color: surface; borderColor: filterInput.activeFocus ? accent : stroke; borderWidth: 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 8; spacing: 6
                        RiftIcon { name: "search"; size: 13; color: muted }
                        TextInput {
                            id: filterInput; Layout.fillWidth: true; verticalAlignment: TextInput.AlignVCenter
                            font.family: "Manrope"; font.pixelSize: 12; color: fg; selectByMouse: true
                            text: activeEng.filterText
                            onTextChanged: activeEng.filterText = text
                            Keys.onEscapePressed: { text = ""; canvasFocus.forceActiveFocus() }
                            Text { anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter; text: "Filter..."; font.family: "Manrope"; font.pixelSize: 12; color: muted; opacity: 0.65; visible: filterInput.text.length === 0 }
                        }
                    }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
        }

        // ROW 3: Left Places Rail + Single/Dual File Panes + Inspector
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0

            // Left Navigation Rail
            Rectangle {
                Layout.preferredWidth: 192; Layout.fillHeight: true; color: rail
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: stroke; opacity: 0.7 }

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 4

                    Text { text: "PLACES"; font.family: "JetBrains Mono"; font.pixelSize: 9; font.letterSpacing: 1.6; color: muted; opacity: 0.75; Layout.leftMargin: 8; Layout.bottomMargin: 2 }

                    Repeater {
                        model: fileEngine.places
                        delegate: PxBox {
                            required property var modelData
                            readonly property bool isCur: activeEng.currentPath === modelData.path
                            Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                            color: isCur ? surface : (pMa.containsMouse ? elevated : "transparent")
                            borderColor: "transparent"; borderWidth: 0

                            PxBox { visible: isCur; width: 2.5; height: 14; radius: 1.25; color: accent; borderWidth: 0; anchors.left: parent.left; anchors.leftMargin: 3; anchors.verticalCenter: parent.verticalCenter }

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 9
                                RiftIcon { name: modelData.icon; size: 15; color: isCur ? accent : muted }
                                Text { Layout.fillWidth: true; text: modelData.label; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: isCur; color: isCur ? fg : muted }
                            }
                            MouseArea {
                                id: pMa; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    if (m.button === Qt.MiddleButton) openTab(modelData.path)
                                    else activeEng.navigate(modelData.path)
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: stroke; opacity: 0.6; Layout.topMargin: 6; Layout.bottomMargin: 4 }
                    Text { text: "STORAGE"; font.family: "JetBrains Mono"; font.pixelSize: 9; font.letterSpacing: 1.6; color: muted; opacity: 0.75; Layout.leftMargin: 8; Layout.bottomMargin: 2 }

                    Repeater {
                        model: fileEngine.drives
                        delegate: PxBox {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 8
                            color: dMa.containsMouse ? surface : "transparent"; borderColor: "transparent"; borderWidth: 0
                            ColumnLayout {
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 6; anchors.bottomMargin: 6; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    RiftIcon { name: "drive"; size: 13; color: muted }
                                    Text { text: modelData.label; textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { text: modelData.detail; font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted }
                                }
                                PxBox {
                                    Layout.fillWidth: true; height: 3; radius: 1.5; color: elevated; borderWidth: 0
                                    PxBox { width: parent.width * modelData.ratio; height: parent.height; radius: 1.5; borderWidth: 0; color: modelData.ratio > 0.85 ? danger : moss }
                                }
                            }
                            MouseArea { id: dMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: activeEng.navigate(modelData.path) }
                        }
                    }

                    // Trash Vault Entry
                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8
                        color: fileEngine.inTrash ? surface : (trMa.containsMouse ? elevated : "transparent")
                        borderColor: "transparent"; borderWidth: 0
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 9
                            RiftIcon { name: "trash"; size: 15; color: fileEngine.inTrash ? danger : muted }
                            Text { Layout.fillWidth: true; text: "Trash Vault"; font.family: "Manrope"; font.pixelSize: 12; font.bold: fileEngine.inTrash; color: fileEngine.inTrash ? fg : muted }
                            PxBox {
                                visible: fileEngine.trashCount > 0
                                height: 18; width: Math.max(20, trCnt.implicitWidth + 10); radius: 9
                                color: fileEngine.inTrash ? danger : elevated; borderWidth: 0
                                Text { id: trCnt; anchors.centerIn: parent; text: fileEngine.trashCount; font.family: "JetBrains Mono"; font.pixelSize: 9; font.bold: true; color: fileEngine.inTrash ? accentFg : fg }
                            }
                        }
                        MouseArea { id: trMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { dualPane = false; activePane = 0; fileEngine.openTrash() } }
                    }

                    Item { Layout.fillHeight: true }

                    // Password-Protected Hidden Files Toggle
                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8
                        color: fileEngine.showHidden ? surface : (hMa.containsMouse ? surface : "transparent")
                        borderColor: fileEngine.showHidden ? accent : stroke; borderWidth: 1
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                            RiftIcon { name: fileEngine.showHidden ? "unlock" : "lock"; size: 14; color: fileEngine.showHidden ? accent : muted }
                            Text { Layout.fillWidth: true; text: fileEngine.showHidden ? "Hidden Unlocked" : "Unlock Hidden"; font.family: "Manrope"; font.pixelSize: 11; font.bold: fileEngine.showHidden; color: fileEngine.showHidden ? accent : muted }
                        }
                        MouseArea { id: hMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: requestToggleHidden() }
                    }
                }
            }

            // Center Single / Dual-Pane FocusScope
            FocusScope {
                id: canvasFocus
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: true

                Keys.onUpPressed: stepSelection(-1)
                Keys.onDownPressed: stepSelection(1)
                Keys.onReturnPressed: if (activeEng.selectedPath.length > 0) activeEng.openPath(activeEng.selectedPath)
                Keys.onEnterPressed: if (activeEng.selectedPath.length > 0) activeEng.openPath(activeEng.selectedPath)
                Keys.onPressed: function(ev) {
                    if (ev.key === Qt.Key_Backspace) { activeEng.goUp(); ev.accepted = true }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    // Split Panes Container
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        anchors.margins: dualPane ? 6 : 0
                        spacing: dualPane ? 6 : 0

                        FilePaneView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            paneIndex: 0
                            eng: fileEngine
                            mdl: fileModel
                        }

                        FilePaneView {
                            visible: dualPane
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            paneIndex: 1
                            eng: rightEngine
                            mdl: rightModel
                        }
                    }

                    // Dual-Pane Commander Action Strip (F5 Copy / F6 Move / Swap)
                    Rectangle {
                        visible: dualPane
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        color: surface
                        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                            Text {
                                text: "ACTIVE: " + (activePane === 0 ? "LEFT" : "RIGHT") + "  \u00B7  TARGET: " + targetEng.folderLabel(targetEng.currentPath)
                                font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                                Layout.fillWidth: true
                            }
                            PxBox {
                                height: 24; width: 64; radius: 6; color: bg; borderColor: stroke; borderWidth: 1
                                Text { anchors.centerIn: parent; text: "Swap"; font.family: "Manrope"; font.pixelSize: 10; color: fg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: swapPanes() }
                            }
                            PxBox {
                                height: 24; width: 96; radius: 6; color: elevated; borderColor: moss; borderWidth: 1
                                opacity: activeEng.selectedPath.length > 0 ? 1.0 : 0.45
                                Text { anchors.centerIn: parent; text: "F5  Copy \u2192"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: moss }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: crossPaneTransfer(false) }
                            }
                            PxBox {
                                height: 24; width: 96; radius: 6; color: accent; borderColor: accent; borderWidth: 1
                                opacity: activeEng.selectedPath.length > 0 ? 1.0 : 0.45
                                Text { anchors.centerIn: parent; text: "F6  Move \u2192"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: accentFg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: crossPaneTransfer(true) }
                            }
                        }
                    }
                }

                // TRASH VAULT OVERLAY
                ColumnLayout {
                    anchors.fill: parent
                    visible: fileEngine.inTrash
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 44; color: surface
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                            RiftIcon { name: "trash"; size: 16; color: danger }
                            Text { text: "TRASH VAULT  \u00B7  " + fileEngine.trashCount + " items"; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: fg }
                            Item { Layout.fillWidth: true }
                            PxBox {
                                height: 26; width: 92; radius: 7; color: bg; borderColor: stroke; borderWidth: 1
                                Text { anchors.centerIn: parent; text: "Back to Files"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.closeTrash() }
                            }
                            PxBox {
                                visible: fileEngine.trashCount > 0
                                height: 26; width: 96; radius: 7; color: danger; borderColor: danger; borderWidth: 1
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
                            width: parent ? parent.width : 500; height: 48
                            color: tiMa.containsMouse ? rail : "transparent"
                            MouseArea { id: tiMa; anchors.fill: parent; hoverEnabled: true }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                                RiftIcon { name: modelData.iconType; size: 17; color: iconTone(modelData.iconType) }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg }
                                    Text { Layout.fillWidth: true; text: modelData.origPath; textFormat: Text.PlainText; elide: Text.ElideMiddle; font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted }
                                }
                                Text { text: modelData.sizeText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                PxBox {
                                    height: 24; width: 64; radius: 6; color: surface; borderColor: moss; borderWidth: 1
                                    Text { anchors.centerIn: parent; text: "Restore"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: moss }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.restoreTrashItem(modelData.trashName) }
                                }
                                PxBox {
                                    height: 24; width: 58; radius: 6; color: surface; borderColor: danger; borderWidth: 1
                                    Text { anchors.centerIn: parent; text: "Delete"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.deleteTrashItem(modelData.trashName) }
                                }
                            }
                        }
                    }
                }
            }

            // Right Inspector Drawer
            Rectangle {
                visible: showInspector
                Layout.preferredWidth: 256; Layout.fillHeight: true; color: rail
                Rectangle { anchors.left: parent.left; width: 1; height: parent.height; color: stroke; opacity: 0.7 }

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                    Text { text: "INSPECTOR"; font.family: "JetBrains Mono"; font.pixelSize: 9; font.letterSpacing: 1.6; color: muted; opacity: 0.75 }

                    PxBox {
                        Layout.fillWidth: true; Layout.preferredHeight: 160; radius: 10; color: bg; borderColor: stroke; borderWidth: 1
                        Image {
                            anchors.fill: parent; anchors.margins: 6; visible: Boolean(inspected.isImage)
                            source: inspected.isImage ? ("file://" + inspected.path) : ""
                            sourceSize.width: 320; fillMode: Image.PreserveAspectFit; asynchronous: true
                        }
                        ScrollView {
                            anchors.fill: parent; anchors.margins: 8; visible: Boolean(inspected.isText); clip: true
                            Text { width: 208; text: inspected.textPreview || ""; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; font.family: "JetBrains Mono"; font.pixelSize: 10; color: fg }
                        }
                        Column {
                            anchors.centerIn: parent; spacing: 8; visible: !inspected.isImage && !inspected.isText
                            RiftIcon { anchors.horizontalCenter: parent.horizontalCenter; name: inspected.iconType || "rift"; size: 32; color: inspected.iconType ? iconTone(inspected.iconType) : muted; opacity: inspected.name ? 1.0 : 0.45 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: inspected.name ? (inspected.sizeText || "") : "Select an item"; font.family: "Manrope"; font.pixelSize: 11; color: muted }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; visible: Boolean(inspected.name); spacing: 4
                        Text { Layout.fillWidth: true; text: inspected.name || ""; textFormat: Text.PlainText; elide: Text.ElideMiddle; font.family: "Manrope"; font.pixelSize: 13; font.bold: true; color: fg }
                        Text { text: (inspected.ext || "") + "  \u00B7  " + (inspected.sizeText || "") + (inspected.imageDims ? ("  \u00B7  " + inspected.imageDims) : ""); font.family: "JetBrains Mono"; font.pixelSize: 10; color: accent }
                        Text { text: inspected.modified || ""; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                        Text { text: "Mode  " + (inspected.perms || ""); font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted; opacity: 0.8 }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; visible: Boolean(inspected.path); spacing: 8
                        PxBox {
                            Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8; color: accent; borderColor: accent; borderWidth: 1
                            Text { anchors.centerIn: parent; text: inspected.isDir ? "Open Folder" : "Open"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: activeEng.openPath(inspected.path) }
                        }
                        PxBox {
                            visible: Boolean(inspected.isArchive)
                            Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8; color: surface; borderColor: moss; borderWidth: 1
                            Text { anchors.centerIn: parent; text: activeEng.archiveBusy ? "Extracting..." : "Extract Archive"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: moss }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: activeEng.extractArchive(inspected.path, true) }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: [
                                    { icon: "code", tip: "Open in VS Code", danger: false, act: function() { activeEng.openInCode(inspected.path) } },
                                    { icon: "terminal", tip: "Terminal Here", danger: false, act: function() { activeEng.openInTerminal(inspected.path) } },
                                    { icon: "copy", tip: "Copy Path", danger: false, act: function() { activeEng.copyTextToClipboard(inspected.path) } },
                                    { icon: "edit", tip: "Rename (F2)", danger: false, act: function() { openPrompt("rename", inspected.name) } },
                                    { icon: "trash", tip: "Move to Trash", danger: true, act: function() { activeEng.trashPath(inspected.path) } }
                                ]
                                delegate: PxBox {
                                    required property var modelData
                                    Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 7
                                    color: iaMa.containsMouse ? elevated : surface; borderColor: "transparent"; borderWidth: 0
                                    RiftIcon { anchors.centerIn: parent; name: modelData.icon; size: 14; color: modelData.danger ? danger : (iaMa.containsMouse ? fg : muted) }
                                    ToolTip.visible: iaMa.containsMouse; ToolTip.delay: 400; ToolTip.text: modelData.tip
                                    MouseArea { id: iaMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Status Strip
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke; opacity: 0.7 }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: activeEng.itemCount + " items  \u00B7  F3 Split Dual-Pane"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: activeEng.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    // Context Menu
    Popup {
        id: ctxMenu; width: 196; padding: 6
        background: PxBox { color: surface; radius: 10; borderColor: stroke; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 2
            Repeater {
                model: ctxPath.length > 0 ? [
                    { label: "Open", act: function() { activeEng.openPath(ctxPath) } },
                    { label: "Open in New Tab", act: function() { openTab(ctxPath) } },
                    { label: "Copy", act: function() { activeEng.copyFile(ctxPath, false) } },
                    { label: "Cut", act: function() { activeEng.copyFile(ctxPath, true) } },
                    { label: activeEng.isArchivePath(ctxPath) ? "Extract to Folder" : "Compress (.zip)", act: function() { if (activeEng.isArchivePath(ctxPath)) activeEng.extractArchive(ctxPath, true); else activeEng.compressPath(ctxPath, "zip") } },
                    { label: "Rename  (F2)", act: function() { openPrompt("rename", inspected.name || "") } },
                    { label: "Copy Path", act: function() { activeEng.copyTextToClipboard(ctxPath) } },
                    { label: "Move to Trash", danger: true, act: function() { activeEng.trashPath(ctxPath) } }
                ] : [
                    { label: "New Folder", act: function() { openPrompt("mkdir", "New Folder") } },
                    { label: "New File", act: function() { openPrompt("mkfile", "untitled.txt") } },
                    { label: "Paste Here", act: function() { activeEng.pasteHere() } },
                    { label: "Open Terminal Here", act: function() { activeEng.openInTerminal(activeEng.currentPath) } },
                    { label: "Refresh", act: function() { activeEng.refresh() } }
                ]
                delegate: PxBox {
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 6
                    color: cmMa.containsMouse ? elevated : "transparent"; borderColor: "transparent"; borderWidth: 0
                    Text { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 10; text: modelData.label; font.family: "Manrope"; font.pixelSize: 12; color: modelData.danger ? danger : fg }
                    MouseArea { id: cmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ctxMenu.close(); modelData.act() } }
                }
            }
        }
    }

    // Password Authentication Modal for Hidden Files
    Popup {
        id: authModal; anchors.centerIn: parent; width: 348; modal: true; padding: 18
        background: PxBox { color: surface; radius: 12; borderColor: accent; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 10
            RowLayout { spacing: 8; RiftIcon { name: "lock"; size: 17; color: accent } Text { text: "Unlock Hidden Files"; font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg } }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Enter your account password to reveal dotfiles and hidden system items."; font.family: "Manrope"; font.pixelSize: 11; color: muted }
            PxBox {
                Layout.fillWidth: true; Layout.preferredHeight: 36; radius: 8; color: bg; borderColor: authError.length > 0 ? danger : stroke; borderWidth: 1
                TextInput {
                    id: authInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter; echoMode: TextInput.Password
                    font.family: "Manrope"; font.pixelSize: 13; color: fg; enabled: !fileEngine.authBusy
                    Keys.onReturnPressed: fileEngine.requestUnlockHidden(authInput.text)
                    Keys.onEscapePressed: authModal.close()
                }
            }
            Text { visible: authError.length > 0; text: authError; font.family: "Manrope"; font.pixelSize: 11; color: danger }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                PxBox { width: 76; height: 30; radius: 8; color: elevated; borderColor: stroke; borderWidth: 1; Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: authModal.close() } }
                PxBox { width: 96; height: 30; radius: 8; color: accent; borderColor: accent; borderWidth: 1; Text { anchors.centerIn: parent; text: fileEngine.authBusy ? "Checking..." : "Unlock"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fileEngine.requestUnlockHidden(authInput.text) } }
            }
        }
    }

    // Create / Rename Modal
    Popup {
        id: promptModal; anchors.centerIn: parent; width: 340; modal: true; padding: 16
        background: PxBox { color: surface; radius: 12; borderColor: accent; borderWidth: 1 }
        ColumnLayout {
            width: parent.width; spacing: 10
            Text { text: modalMode === "mkdir" ? "New Folder" : (modalMode === "mkfile" ? "New File" : "Rename Item"); font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg }
            PxBox {
                Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8; color: bg; borderColor: stroke; borderWidth: 1
                TextInput {
                    id: modalInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                    font.family: "Manrope"; font.pixelSize: 13; color: fg; selectByMouse: true
                    Keys.onReturnPressed: confirmBtn.trigger()
                    Keys.onEscapePressed: promptModal.close()
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                PxBox { width: 76; height: 30; radius: 8; color: elevated; borderColor: stroke; borderWidth: 1; Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Manrope"; font.pixelSize: 12; color: fg } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: promptModal.close() } }
                PxBox {
                    id: confirmBtn; width: 86; height: 30; radius: 8; color: accent; borderColor: accent; borderWidth: 1
                    function trigger() {
                        if (modalMode === "mkdir") activeEng.createFolder(modalInput.text)
                        else if (modalMode === "mkfile") activeEng.createFile(modalInput.text)
                        else if (modalMode === "rename") activeEng.renamePath(activeEng.selectedPath, modalInput.text)
                        promptModal.close()
                    }
                    Text { anchors.centerIn: parent; text: "Confirm"; font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: accentFg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: confirmBtn.trigger() }
                }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
