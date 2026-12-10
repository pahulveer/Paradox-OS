import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: win
    visible: true
    width: 960
    height: 600
    minimumWidth: 760
    minimumHeight: 480
    title: "Paradox Files — " + fileEngine.currentPath

    // Live Moss-Dark / Chalk-Light palette synchronized with ~/.config/paradox/theme-mode
    readonly property bool light: fileEngine.isLight
    readonly property color bg:        light ? "#F3F1EB" : "#0F1412"
    readonly property color surface:   light ? "#E8E5DC" : "#151C19"
    readonly property color elevated:  light ? "#DDD9CE" : "#1C2420"
    readonly property color border:    light ? "#CCC7BA" : "#25302B"
    readonly property color fg:        light ? "#141917" : "#ECEAE4"
    readonly property color muted:     light ? "#5C6661" : "#86948D"
    readonly property color accent:    light ? "#C96A44" : "#F0A57E"
    readonly property color accentFg:  light ? "#F3F1EB" : "#0F1412"
    readonly property color moss:      light ? "#35634E" : "#8FB89F"
    readonly property color danger:    light ? "#B34C3B" : "#D47A6A"

    property bool gridMode: false
    property bool showInspector: true
    property var inspected: ({})
    property string ctxPath: ""
    property bool ctxIsDir: false
    property string modalMode: "" // "mkdir" | "mkfile" | "rename"

    color: bg

    function selectAndInspect(path) {
        fileEngine.selectedPath = path
        inspected = path.length > 0 ? fileEngine.inspectFile(path) : ({})
    }

    function openContextMenu(px, py, path, isDir) {
        ctxPath = path
        ctxIsDir = isDir
        if (path.length > 0) selectAndInspect(path)
        ctxMenu.x = Math.min(px, win.width - ctxMenu.width - 12)
        ctxMenu.y = Math.min(py, win.height - ctxMenu.implicitHeight - 12)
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
        }
    }

    // Real keyboard shortcuts
    Shortcut { sequence: "Alt+Left"; onActivated: fileEngine.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: fileEngine.goForward() }
    Shortcut { sequence: "Alt+Up"; onActivated: fileEngine.goUp() }
    Shortcut { sequence: "Ctrl+H"; onActivated: fileEngine.showHidden = !fileEngine.showHidden }
    Shortcut { sequence: "Ctrl+F"; onActivated: { filterInput.forceActiveFocus(); filterInput.selectAll() } }
    Shortcut { sequence: "/"; onActivated: if (!filterInput.activeFocus && !promptModal.opened) filterInput.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: openPrompt("mkdir", "New Folder") }
    Shortcut { sequence: "F5"; onActivated: fileEngine.refresh() }
    Shortcut { sequence: "F2"; onActivated: if (fileEngine.selectedPath.length > 0) openPrompt("rename", inspected.name || "") }
    Shortcut { sequence: "Ctrl+C"; onActivated: if (!filterInput.activeFocus && !promptModal.opened && fileEngine.selectedPath.length > 0) fileEngine.copyFile(fileEngine.selectedPath, false) }
    Shortcut { sequence: "Ctrl+X"; onActivated: if (!filterInput.activeFocus && !promptModal.opened && fileEngine.selectedPath.length > 0) fileEngine.copyFile(fileEngine.selectedPath, true) }
    Shortcut { sequence: "Ctrl+V"; onActivated: if (!filterInput.activeFocus && !promptModal.opened) fileEngine.pasteHere() }
    Shortcut { sequence: "Delete"; onActivated: if (!filterInput.activeFocus && !promptModal.opened && fileEngine.selectedPath.length > 0) fileEngine.trashPath(fileEngine.selectedPath) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top Command & Breadcrumb Header
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            color: surface

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 6

                // Back / Forward / Up
                Repeater {
                    model: [
                        { label: "‹", enabled: fileEngine.canGoBack, act: function() { fileEngine.goBack() } },
                        { label: "›", enabled: fileEngine.canGoForward, act: function() { fileEngine.goForward() } },
                        { label: "↑", enabled: true, act: function() { fileEngine.goUp() } }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: 28; height: 28; radius: 8
                        color: navMa.containsMouse && modelData.enabled ? elevated : "transparent"
                        border.width: 1; border.color: navMa.containsMouse && modelData.enabled ? border : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: "Manrope"; font.pixelSize: 15; font.bold: true
                            color: modelData.enabled ? fg : muted
                            opacity: modelData.enabled ? 1.0 : 0.35
                        }
                        MouseArea {
                            id: navMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: if (modelData.enabled) modelData.act()
                        }
                    }
                }

                // Breadcrumb Path Capsule
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 10
                    color: bg
                    border.width: 1; border.color: border
                    clip: true

                    Flickable {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        contentWidth: crumbRow.implicitWidth
                        contentHeight: height
                        clip: true

                        Row {
                            id: crumbRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            Repeater {
                                model: fileEngine.breadcrumbs
                                delegate: Row {
                                    required property var modelData
                                    required property int index
                                    spacing: 4
                                    Text {
                                        visible: index > 0
                                        text: "/"
                                        color: muted
                                        font.family: "JetBrains Mono"; font.pixelSize: 11
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Rectangle {
                                        height: 22; width: crumbText.implicitWidth + 12; radius: 6
                                        color: cMa.containsMouse ? elevated : "transparent"
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            id: crumbText
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            textFormat: Text.PlainText
                                            font.family: "Manrope"; font.pixelSize: 12
                                            font.bold: index === fileEngine.breadcrumbs.length - 1
                                            color: index === fileEngine.breadcrumbs.length - 1 ? accent : fg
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
                }

                // Instant Filter Box
                Rectangle {
                    Layout.preferredWidth: 190
                    Layout.preferredHeight: 32
                    radius: 10
                    color: bg
                    border.width: 1
                    border.color: filterInput.activeFocus ? accent : border

                    TextInput {
                        id: filterInput
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: "Manrope"; font.pixelSize: 12
                        color: fg; selectionColor: accent; selectedTextColor: accentFg
                        selectByMouse: true
                        text: fileEngine.filterText
                        onTextChanged: fileEngine.filterText = text
                        Keys.onEscapePressed: { text = ""; focus = false }

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Filter  (/)"
                            font.family: "Manrope"; font.pixelSize: 12
                            color: muted; opacity: 0.7
                            visible: filterInput.text.length === 0
                        }
                    }
                }

                // Quick Actions: New Folder, List/Grid, Terminal, Inspector
                Repeater {
                    model: [
                        { label: "+Dir", active: false, tip: "New Folder", act: function() { openPrompt("mkdir", "New Folder") } },
                        { label: gridMode ? "Grid" : "List", active: gridMode, tip: "Toggle View", act: function() { gridMode = !gridMode } },
                        { label: ">_", active: false, tip: "Terminal Here", act: function() { fileEngine.openInTerminal(fileEngine.currentPath) } },
                        { label: "Info", active: showInspector, tip: "Inspector", act: function() { showInspector = !showInspector } }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        height: 30; width: actLbl.implicitWidth + 16; radius: 8
                        color: modelData.active ? accent : (actMa.containsMouse ? elevated : bg)
                        border.width: 1; border.color: modelData.active ? accent : border
                        Text {
                            id: actLbl; anchors.centerIn: parent
                            text: modelData.label
                            font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true
                            color: modelData.active ? accentFg : fg
                        }
                        MouseArea {
                            id: actMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.act()
                        }
                    }
                }
            }

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: border }
        }

        // Main 3-Zone Spatial Body
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Left Rail: Vaults & Storage Drives
            Rectangle {
                Layout.preferredWidth: 196
                Layout.fillHeight: true
                color: surface

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    Text {
                        text: "VAULTS"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4
                        color: muted
                        Layout.leftMargin: 6
                    }

                    Repeater {
                        model: fileEngine.places
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCurrent: fileEngine.currentPath === modelData.path
                            Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                            color: isCurrent ? elevated : (pMa.containsMouse ? bg : "transparent")
                            border.width: 1; border.color: isCurrent ? border : "transparent"

                            Rectangle {
                                visible: isCurrent
                                width: 3; height: 14; radius: 1.5
                                color: accent
                                anchors.left: parent.left; anchors.leftMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left; anchors.leftMargin: 14
                                anchors.right: parent.right; anchors.rightMargin: 8
                                text: modelData.label
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: "Manrope"; font.pixelSize: 12
                                font.bold: isCurrent
                                color: isCurrent ? fg : muted
                            }
                            MouseArea {
                                id: pMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: fileEngine.navigate(modelData.path)
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: border; Layout.topMargin: 6; Layout.bottomMargin: 4 }

                    Text {
                        text: "STORAGE"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4
                        color: muted
                        Layout.leftMargin: 6
                    }

                    Repeater {
                        model: fileEngine.drives
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 8
                            color: dMa.containsMouse ? elevated : bg
                            border.width: 1; border.color: border

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: modelData.label
                                        textFormat: Text.PlainText
                                        font.family: "Manrope"; font.pixelSize: 11; font.bold: true
                                        color: fg; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.detail
                                        font.family: "JetBrains Mono"; font.pixelSize: 9; color: muted
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 4; radius: 2; color: surface
                                    Rectangle {
                                        width: parent.width * modelData.ratio
                                        height: parent.height; radius: 2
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

                    // Hidden files toggle chip
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                        color: fileEngine.showHidden ? elevated : "transparent"
                        border.width: 1; border.color: border
                        Text {
                            anchors.centerIn: parent
                            text: fileEngine.showHidden ? "Hidden: ON  (Ctrl+H)" : "Hidden: OFF (Ctrl+H)"
                            font.family: "JetBrains Mono"; font.pixelSize: 10
                            color: fileEngine.showHidden ? accent : muted
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: fileEngine.showHidden = !fileEngine.showHidden
                        }
                    }
                }

                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: border }
            }

            // Center High-Speed File Canvas
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Right-click empty canvas area
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton | Qt.LeftButton
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            let pt = mapToItem(win.contentItem, mouse.x, mouse.y)
                            openContextMenu(pt.x, pt.y, "", false)
                        } else {
                            selectAndInspect("")
                        }
                    }
                }

                // LIST VIEW
                ListView {
                    id: fileList
                    anchors.fill: parent
                    anchors.margins: 8
                    visible: !gridMode
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: fileModel

                    delegate: Rectangle {
                        required property string name
                        required property string path
                        required property string ext
                        required property string sizeText
                        required property string modified
                        required property bool isDir
                        required property bool isHidden

                        readonly property bool isSelected: fileEngine.selectedPath === path
                        width: fileList.width
                        height: 36
                        radius: 8
                        color: isSelected ? elevated : (rowMa.containsMouse ? surface : "transparent")
                        border.width: 1
                        border.color: isSelected ? accent : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10; anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 42; height: 20; radius: 5
                                color: isDir ? accent : bg
                                border.width: 1; border.color: isDir ? accent : border
                                Text {
                                    anchors.centerIn: parent
                                    text: ext.length > 4 ? ext.slice(0, 4) : ext
                                    textFormat: Text.PlainText
                                    font.family: "JetBrains Mono"; font.pixelSize: 9; font.bold: true
                                    color: isDir ? accentFg : moss
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: "Manrope"; font.pixelSize: 13
                                font.bold: isDir || isSelected
                                color: fg
                                opacity: isHidden ? 0.62 : 1.0
                            }

                            Text {
                                Layout.preferredWidth: 74
                                horizontalAlignment: Text.AlignRight
                                text: sizeText
                                font.family: "JetBrains Mono"; font.pixelSize: 11
                                color: muted
                            }

                            Text {
                                Layout.preferredWidth: 106
                                horizontalAlignment: Text.AlignRight
                                text: modified
                                font.family: "JetBrains Mono"; font.pixelSize: 10
                                color: muted
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                selectAndInspect(path)
                                if (mouse.button === Qt.RightButton) {
                                    let pt = mapToItem(win.contentItem, mouse.x, mouse.y)
                                    openContextMenu(pt.x, pt.y, path, isDir)
                                }
                            }
                            onDoubleClicked: fileEngine.openPath(path)
                        }
                    }

                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                }

                // GRID VIEW (with async image thumbnails)
                GridView {
                    id: fileGrid
                    anchors.fill: parent
                    anchors.margins: 10
                    visible: gridMode
                    clip: true
                    cellWidth: 132
                    cellHeight: 122
                    boundsBehavior: Flickable.StopAtBounds
                    model: fileModel

                    delegate: Item {
                        required property string name
                        required property string path
                        required property string ext
                        required property bool isDir
                        required property bool isImage
                        required property bool isHidden

                        width: fileGrid.cellWidth
                        height: fileGrid.cellHeight

                        Rectangle {
                            readonly property bool isSelected: fileEngine.selectedPath === path
                            anchors.fill: parent
                            anchors.margins: 5
                            radius: 10
                            color: isSelected ? elevated : (gMa.containsMouse ? surface : "transparent")
                            border.width: 1
                            border.color: isSelected ? accent : border

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 7
                                    color: bg; clip: true

                                    Image {
                                        anchors.fill: parent
                                        visible: isImage
                                        source: isImage ? ("file://" + path) : ""
                                        sourceSize.width: 140
                                        sourceSize.height: 100
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: !isImage
                                        text: isDir ? "DIR" : (ext.length > 5 ? ext.slice(0, 5) : ext)
                                        textFormat: Text.PlainText
                                        font.family: "JetBrains Mono"; font.pixelSize: 13; font.bold: true
                                        color: isDir ? accent : moss
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: "Manrope"; font.pixelSize: 11
                                    color: fg
                                    opacity: isHidden ? 0.62 : 1.0
                                }
                            }

                            MouseArea {
                                id: gMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    selectAndInspect(path)
                                    if (mouse.button === Qt.RightButton) {
                                        let pt = mapToItem(win.contentItem, mouse.x, mouse.y)
                                        openContextMenu(pt.x, pt.y, path, isDir)
                                    }
                                }
                                onDoubleClicked: fileEngine.openPath(path)
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                }

                // Empty folder notice
                Text {
                    anchors.centerIn: parent
                    visible: fileEngine.itemCount === 0
                    text: fileEngine.filterText.length > 0 ? "No matches for \"" + fileEngine.filterText + "\"" : "Empty directory"
                    textFormat: Text.PlainText
                    font.family: "Manrope"; font.pixelSize: 13; color: muted
                }
            }

            // Right Live Inspector Drawer
            Rectangle {
                visible: showInspector
                Layout.preferredWidth: 272
                Layout.fillHeight: true
                color: surface

                Rectangle { anchors.left: parent.left; width: 1; height: parent.height; color: border }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Text {
                        text: "LIVE INSPECTOR"
                        font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4
                        color: muted
                    }

                    // Preview Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 168
                        radius: 10
                        color: bg
                        border.width: 1; border.color: border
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
                                width: 224
                                text: inspected.textPreview || ""
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAnywhere
                                font.family: "JetBrains Mono"; font.pixelSize: 10
                                color: fg
                            }
                        }

                        Column {
                            anchors.centerIn: parent; spacing: 4
                            visible: !inspected.isImage && !inspected.isText
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: inspected.ext || "READY"
                                font.family: "JetBrains Mono"; font.pixelSize: 18; font.bold: true
                                color: inspected.isDir ? accent : moss
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: inspected.name ? (inspected.sizeText || "") : "Select any file to inspect"
                                font.family: "Manrope"; font.pixelSize: 11; color: muted
                            }
                        }
                    }

                    // Metadata readout
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: Boolean(inspected.name)
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: inspected.name || ""
                            textFormat: Text.PlainText
                            elide: Text.ElideMiddle
                            font.family: "Manrope"; font.pixelSize: 13; font.bold: true
                            color: fg
                        }

                        Text {
                            text: (inspected.sizeText || "") + (inspected.imageDims ? ("  ·  " + inspected.imageDims) : "")
                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: accent
                        }

                        Text {
                            text: "Modified: " + (inspected.modified || "")
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                        }

                        Text {
                            text: "Perms: " + (inspected.perms || "")
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                        }
                    }

                    // Action Buttons
                    GridLayout {
                        Layout.fillWidth: true
                        visible: Boolean(inspected.path)
                        columns: 2
                        columnSpacing: 6; rowSpacing: 6

                        Repeater {
                            model: [
                                { label: "Open", accentBtn: true, dangerBtn: false, act: function() { fileEngine.openPath(inspected.path) } },
                                { label: "VS Code", accentBtn: false, dangerBtn: false, act: function() { fileEngine.openInCode(inspected.path) } },
                                { label: "Copy Path", accentBtn: false, dangerBtn: false, act: function() { fileEngine.copyTextToClipboard(inspected.path) } },
                                { label: "Rename", accentBtn: false, dangerBtn: false, act: function() { openPrompt("rename", inspected.name) } },
                                { label: "Terminal", accentBtn: false, dangerBtn: false, act: function() { fileEngine.openInTerminal(inspected.path) } },
                                { label: "Trash", accentBtn: false, dangerBtn: true, act: function() { fileEngine.trashPath(inspected.path) } }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                                color: modelData.accentBtn ? accent : (bMa.containsMouse ? elevated : bg)
                                border.width: 1
                                border.color: modelData.accentBtn ? accent : (modelData.dangerBtn ? danger : border)

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "Manrope"; font.pixelSize: 11; font.bold: true
                                    color: modelData.accentBtn ? accentFg : (modelData.dangerBtn ? danger : fg)
                                }
                                MouseArea {
                                    id: bMa; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData.act()
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Bottom Micro-Telemetry Status Bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            color: surface

            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: border }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text {
                    text: fileEngine.itemCount + " items" + (fileEngine.hasClipboard ? (fileEngine.clipboardIsCut ? "  ·  Cut ready (Ctrl+V)" : "  ·  Copy ready (Ctrl+V)") : "")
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

    // Custom Paradox Context Menu
    Popup {
        id: ctxMenu
        width: 190
        padding: 6
        background: Rectangle {
            color: surface; radius: 10
            border.width: 1; border.color: border
        }

        ColumnLayout {
            width: parent.width; spacing: 2

            Repeater {
                model: ctxPath.length > 0 ? [
                    { label: "Open", act: function() { fileEngine.openPath(ctxPath) } },
                    { label: "Open in Terminal", act: function() { fileEngine.openInTerminal(ctxPath) } },
                    { label: "Open in VS Code", act: function() { fileEngine.openInCode(ctxPath) } },
                    { label: "Copy", act: function() { fileEngine.copyFile(ctxPath, false) } },
                    { label: "Cut", act: function() { fileEngine.copyFile(ctxPath, true) } },
                    { label: "Rename  (F2)", act: function() { openPrompt("rename", inspected.name || "") } },
                    { label: "Copy Path", act: function() { fileEngine.copyTextToClipboard(ctxPath) } },
                    { label: "Move to Trash", danger: true, act: function() { fileEngine.trashPath(ctxPath) } }
                ] : [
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

    // Inline Create / Rename Modal
    Popup {
        id: promptModal
        anchors.centerIn: parent
        width: 340
        modal: true
        padding: 16
        background: Rectangle {
            color: surface; radius: 12
            border.width: 1; border.color: accent
        }

        ColumnLayout {
            width: parent.width; spacing: 10
            Text {
                text: modalMode === "mkdir" ? "New Folder" : (modalMode === "mkfile" ? "New File" : "Rename Item")
                font.family: "Manrope"; font.pixelSize: 14; font.bold: true; color: fg
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 8
                color: bg; border.width: 1; border.color: border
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
                    width: 76; height: 30; radius: 8; color: elevated; border.width: 1; border.color: border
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
}
