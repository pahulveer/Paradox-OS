import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: ShellState.launcherOpen || modalAnim.running

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paradox:launcher"
    WlrLayershell.keyboardFocus: ShellState.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "launcher"
        function toggle(): void { ShellState.toggleLauncher(""); }
        function close(): void { ShellState.closeLauncher(); }
        function setTab(t: string): void {
            root.activeTab = t;
            root.selectedIndex = 0;
            root.confirmWipe = false;
            if (t === "clipboard") root.loadClipboard();
        }
        function setQuery(q: string): void { searchInput.text = q; root.selectedIndex = 0; }
        function move(delta: int): void { root.moveSelection(delta); }
        function toggleClipboard(): void {
            if (ShellState.launcherOpen && root.activeTab === "clipboard") {
                ShellState.closeLauncher();
            } else {
                root.openClipboardTab();
            }
        }
        function openClipboard(): void {
            root.openClipboardTab();
        }
    }

    property int selectedIndex: 0
    property string activeTab: ShellState.launcherFilter || "all" // "all" | "apps" | "files" | "actions" | "clipboard"
    property var clipboardItems: []
    property string clipPreviewText: ""
    property string clipPreviewImagePath: ""
    property bool confirmWipe: false
    property string _pendingPreviewId: ""
    readonly property string paradoxClipBin: Quickshell.env("HOME") + "/.local/bin/paradox-clip"

    function openClipboardTab() {
        if (ShellState.locked) return;
        ShellState.launcherFilter = "clipboard";
        ShellState.closeAll("launcher");
        ShellState.launcherOpen = true;
        root.activeTab = "clipboard";
        searchInput.text = "";
        root.selectedIndex = 0;
        root.confirmWipe = false;
        searchInput.forceActiveFocus();
        root.loadClipboard();
    }

    function loadClipboard() {
        clipListProc.running = false;
        clipListProc.running = true;
    }

    function refreshClipPreview() {
        const item = root.selectedItem;
        if (root.activeTab !== "clipboard" || !item || item.kind !== "clipboard") {
            root.clipPreviewText = "";
            root.clipPreviewImagePath = "";
            root._pendingPreviewId = "";
            return;
        }
        root._pendingPreviewId = item.id;
        clipPreviewProc.running = false;
        if (item.isImage) {
            root.clipPreviewText = "";
            clipPreviewProc.command = [root.paradoxClipBin, "image", item.id, item.imageExt || "png"];
        } else {
            root.clipPreviewImagePath = "";
            clipPreviewProc.command = [root.paradoxClipBin, "text", item.id];
        }
        clipPreviewProc.running = true;
    }

    function deleteClipboardItem(item) {
        if (!item || item.kind !== "clipboard") return;
        clipDeleteProc.running = false;
        clipDeleteProc.command = [root.paradoxClipBin, "delete", item.id];
        clipDeleteProc.running = true;
    }

    function wipeClipboard() {
        clipWipeProc.running = false;
        clipWipeProc.running = true;
    }

    onSelectedItemChanged: {
        root.confirmWipe = false;
        root.refreshClipPreview();
    }

    onActiveTabChanged: {
        root.confirmWipe = false;
        if (root.activeTab === "clipboard") {
            root.loadClipboard();
            root.refreshClipPreview();
        } else {
            root.clipPreviewText = "";
            root.clipPreviewImagePath = "";
        }
    }

    Process {
        id: clipListProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                const parsed = [];
                const imgRe = /^\[\[ binary data .*?\b(png|jpe?g|webp|bmp|gif)\b/i;
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line) continue;
                    const tabIdx = line.indexOf("\t");
                    if (tabIdx <= 0) continue;
                    const id = line.slice(0, tabIdx).trim();
                    const preview = line.slice(tabIdx + 1);
                    const m = preview.match(imgRe);
                    const isImage = m !== null;
                    let imageExt = isImage ? m[1].toLowerCase() : "";
                    if (imageExt === "jpeg") imageExt = "jpg";
                    parsed.push({
                        kind: "clipboard",
                        id: id,
                        preview: preview,
                        isImage: isImage,
                        imageExt: imageExt,
                        title: preview,
                        subtitle: isImage ? ("Image · " + imageExt.toUpperCase()) : "Text snippet",
                        categoryLabel: "Clipboard",
                        icon: "clipboard",
                        desktopIcon: ""
                    });
                }
                root.clipboardItems = parsed;
                if (root.selectedIndex >= root.results.length) {
                    root.selectedIndex = Math.max(0, root.results.length - 1);
                }
                root.refreshClipPreview();
            }
        }
    }

    Process {
        id: clipPreviewProc
        command: [root.paradoxClipBin, "text", ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const item = root.selectedItem;
                if (!item || item.kind !== "clipboard" || item.id !== root._pendingPreviewId) return;
                if (item.isImage) {
                    root.clipPreviewImagePath = this.text.trim();
                    root.clipPreviewText = "";
                } else {
                    root.clipPreviewText = this.text;
                    root.clipPreviewImagePath = "";
                }
            }
        }
    }

    Process {
        id: clipDeleteProc
        command: [root.paradoxClipBin, "delete", ""]
        onExited: root.loadClipboard()
    }

    Process {
        id: clipWipeProc
        command: [root.paradoxClipBin, "wipe"]
        onExited: {
            root.clipboardItems = [];
            root.clipPreviewText = "";
            root.clipPreviewImagePath = "";
            root.confirmWipe = false;
            root.selectedIndex = 0;
        }
    }

    readonly property var builtinActions: [
        { kind: "action", icon: "spaces",       title: "Your spaces overview",    subtitle: "Super + W · Switch and move windows", act1: "Open spaces",     act2: "Workspaces prefs", run: () => ShellState.toggleSpaces(), alt: () => ShellState.openSettings("Workspaces") },
        { kind: "action", icon: "crown",        title: "Side command crown",      subtitle: "Alt + E · Quick spaces, timer, capture", act1: "Open crown",    act2: "Control center",   run: () => ShellState.toggleWheel(), alt: () => ShellState.toggleControl() },
        { kind: "action", icon: "moon",         title: ShellState.focusRunning ? "Pause focus session" : "Start focus session", subtitle: ShellState.focusDurationMins + " minutes · Deep work timer", act1: ShellState.focusRunning ? "Pause timer" : "Start timer", act2: "Reset timer", run: () => ShellState.toggleFocus(), alt: () => ShellState.resetFocus() },
        { kind: "action", icon: "capture",      title: "Capture region screenshot", subtitle: "Select area · Copies to clipboard", act1: "Capture area",    act2: "Capture screen",   run: () => ShellState.captureScreenshot(false), alt: () => ShellState.captureScreenshot(true) },
        { kind: "action", icon: "sliders",      title: "Appearance & settings",   subtitle: "Moss / Chalk theme, accents, scale",  act1: "Open settings",   act2: "Toggle Moss/Chalk", run: () => ShellState.openSettings("Appearance"), alt: () => { ShellState.themeMode = (ShellState.themeMode === "moss" ? "chalk" : "moss"); } },
        { kind: "action", icon: "bell",         title: "Notifications & calendar", subtitle: "Recent activity and Do not disturb", act1: "Open drawer",     act2: "Toggle DND",       run: () => ShellState.toggleNotifications(), alt: () => { ShellState.doNotDisturb = !ShellState.doNotDisturb; } },
        { kind: "action", icon: "lock",         title: "Lock workspace",          subtitle: "Super + L · Require password",         act1: "Lock now",        act2: "Session menu",     run: () => ShellState.lock(), alt: () => ShellState.toggleSession() },
        { kind: "action", icon: "terminal",     title: "Terminal (Foot)",         subtitle: "Open a new terminal window",           act1: "New window",      act2: "Shortcuts",        run: () => { Quickshell.execDetached(["foot"]); ShellState.closeLauncher(); }, alt: () => ShellState.openSettings("Keyboard & mouse") }
    ]

    readonly property var results: {
        const q = searchInput.text.trim().toLowerCase();
        const tab = root.activeTab;
        const out = [];

        // 1. Desktop Applications
        if (tab === "all" || tab === "apps") {
            const apps = DesktopEntries.applications.values;
            for (let i = 0; i < apps.length; i++) {
                const app = apps[i];
                if (!app || app.noDisplay) continue;
                const nm = app.name || "";
                const gn = app.genericName || "";
                const cm = app.comment || "";
                if (q.length === 0 || nm.toLowerCase().includes(q) || gn.toLowerCase().includes(q) || cm.toLowerCase().includes(q)) {
                    out.push({
                        kind: "app",
                        title: nm,
                        subtitle: (gn.length > 0 ? gn + " · " : "") + (cm.length > 0 ? cm : "Application"),
                        categoryLabel: "Application",
                        icon: nm.toLowerCase().includes("foot") || nm.toLowerCase().includes("term") ? "terminal" : "paradox-grid",
                        desktopIcon: app.icon || "",
                        entry: app,
                        act1: "New window",
                        act2: "Preferences"
                    });
                }
            }
        }

        // 2. Quick Actions
        if (tab === "all" || tab === "actions") {
            for (let i = 0; i < builtinActions.length; i++) {
                const act = builtinActions[i];
                if (q.length === 0 || act.title.toLowerCase().includes(q) || act.subtitle.toLowerCase().includes(q)) {
                    out.push({
                        kind: "action",
                        title: act.title,
                        subtitle: act.subtitle,
                        categoryLabel: "Action",
                        icon: act.icon,
                        desktopIcon: "",
                        actionObj: act,
                        act1: act.act1,
                        act2: act.act2
                    });
                }
            }
        }

        // 3. Recent Files
        if (tab === "all" || tab === "files") {
            const files = ShellState.recentFiles || [];
            for (let i = 0; i < files.length; i++) {
                const full = files[i];
                const base = full.split("/").pop();
                const parentDir = full.split("/").slice(-2, -1)[0] || "Home";
                if (q.length === 0 || base.toLowerCase().includes(q) || full.toLowerCase().includes(q)) {
                    out.push({
                        kind: "file",
                        title: base,
                        subtitle: parentDir + " / " + base,
                        categoryLabel: "File",
                        icon: "folder",
                        desktopIcon: "",
                        filePath: full,
                        act1: "Open file",
                        act2: "Open folder"
                    });
                }
            }
        }

        // 4. Clipboard History
        if (tab === "clipboard") {
            const clips = root.clipboardItems || [];
            for (let i = 0; i < clips.length; i++) {
                const c = clips[i];
                if (q.length === 0 || c.preview.toLowerCase().includes(q) || (c.isImage && "image".includes(q))) {
                    out.push(c);
                }
            }
        }

        return out;
    }

    readonly property var selectedItem: (selectedIndex >= 0 && selectedIndex < results.length) ? results[selectedIndex] : null

    function executePrimary(item) {
        if (!item) return;
        if (item.kind === "app" && item.entry) {
            if (item.entry.runInTerminal) Quickshell.execDetached(["foot", "-e", ...item.entry.command]);
            else item.entry.execute();
            ShellState.closeLauncher();
        } else if (item.kind === "action" && item.actionObj) {
            item.actionObj.run();
            if (item.actionObj.icon !== "capture") ShellState.closeLauncher();
        } else if (item.kind === "file" && item.filePath) {
            Quickshell.execDetached(["sh", "-c", "xdg-open \"" + item.filePath.replace(/"/g, '\\"') + "\" 2>/dev/null || foot -e less \"" + item.filePath.replace(/"/g, '\\"') + "\""]);
            ShellState.closeLauncher();
        } else if (item.kind === "clipboard" && item.id) {
            ShellState.closeLauncher();
            Quickshell.execDetached([root.paradoxClipBin, "paste", item.id]);
        }
    }

    function executeSecondary(item) {
        if (!item) return;
        if (item.kind === "app") {
            ShellState.openSettings("Overview");
        } else if (item.kind === "action" && item.actionObj && item.actionObj.alt) {
            item.actionObj.alt();
        } else if (item.kind === "file" && item.filePath) {
            const dir = item.filePath.substring(0, item.filePath.lastIndexOf("/"));
            Quickshell.execDetached(["sh", "-c", "foot -D \"" + dir.replace(/"/g, '\\"') + "\""]);
            ShellState.closeLauncher();
        }
    }

    function moveSelection(delta) {
        if (results.length === 0) { selectedIndex = 0; return; }
        selectedIndex = Math.max(0, Math.min(results.length - 1, selectedIndex + delta));
        resultList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    Connections {
        target: ShellState
        function onLauncherOpenChanged() {
            if (ShellState.launcherOpen) {
                root.activeTab = ShellState.launcherFilter || "all";
                searchInput.text = "";
                root.selectedIndex = 0;
                root.confirmWipe = false;
                searchInput.forceActiveFocus();
                if (root.activeTab === "clipboard") root.loadClipboard();
            }
        }
        function onLauncherFilterChanged() {
            root.activeTab = ShellState.launcherFilter || "all";
            root.selectedIndex = 0;
        }
    }

    // Backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2A10211D" : "#5508120F"
        opacity: ShellState.launcherOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { id: modalAnim; duration: Theme.animMid; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.closeLauncher()
        }
    }

    // Centered Modal Card matching PDF panel_2 (760x456 fits cleanly inside 1280x720)
    Rectangle {
        id: card
        width: 760
        height: 456
        anchors.centerIn: parent
        radius: Theme.panelRadius
        color: Theme.bgPanelGlass
        border.width: 1
        border.color: Theme.borderHairline
        opacity: ShellState.launcherOpen ? 1.0 : 0.0
        scale: ShellState.launcherOpen ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Search Bar
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 60

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 22
                    anchors.rightMargin: 20
                    spacing: 12

                    SvgIcon { name: "search"; size: 17; color: Theme.textMuted }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search applications, files, or Paradox actions..."
                            color: Theme.textDim
                            font.family: Theme.fontUI
                            font.pixelSize: 17
                            visible: searchInput.text.length === 0
                            renderType: Text.NativeRendering
                        }

                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 18
                            renderType: Text.NativeRendering
                            clip: true
                            selectByMouse: true

                            onTextChanged: root.selectedIndex = 0
                            Keys.onUpPressed: root.moveSelection(-1)
                            Keys.onDownPressed: root.moveSelection(1)
                            Keys.onTabPressed: {
                                const tabs = ["all", "apps", "files", "actions", "clipboard"];
                                root.activeTab = tabs[(tabs.indexOf(root.activeTab) + 1) % tabs.length];
                                root.selectedIndex = 0;
                            }
                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier)) {
                                    if (root.activeTab === "clipboard" && root.selectedItem && root.selectedItem.kind === "clipboard") {
                                        root.deleteClipboardItem(root.selectedItem);
                                        event.accepted = true;
                                    }
                                }
                            }
                            Keys.onReturnPressed: root.executePrimary(root.selectedItem)
                            Keys.onEnterPressed: root.executePrimary(root.selectedItem)
                            Keys.onEscapePressed: ShellState.closeLauncher()
                        }
                    }

                    Rectangle {
                        width: 34; height: 22; radius: 6
                        color: Theme.bgTile
                        border.width: 1; border.color: Theme.borderHairline
                        Text {
                            anchors.centerIn: parent
                            text: "ESC"
                            color: Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeLauncher() }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.borderHairline }

            // Category Filter Tabs
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 40

                RowLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 22
                    spacing: 20

                    Repeater {
                        model: [
                            { id: "all",       label: "All results" },
                            { id: "apps",      label: "Applications" },
                            { id: "files",     label: "Files" },
                            { id: "actions",   label: "Actions" },
                            { id: "clipboard", label: "Clipboard" }
                        ]
                        delegate: Item {
                            id: tabItem
                            required property var modelData
                            readonly property bool isActive: root.activeTab === modelData.id
                            Layout.preferredWidth: tabTxt.implicitWidth
                            Layout.preferredHeight: 36

                            Text {
                                id: tabTxt
                                anchors.centerIn: parent
                                text: tabItem.modelData.label
                                color: tabItem.isActive ? Theme.textBone : (tabM.containsMouse ? Theme.textSecondary : Theme.textDim)
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: tabItem.isActive ? Font.Medium : Font.Normal
                                renderType: Text.NativeRendering
                            }

                            Rectangle {
                                visible: tabItem.isActive
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                height: 2
                                radius: 1
                                color: Theme.textBone
                            }

                            MouseArea {
                                id: tabM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.activeTab = tabItem.modelData.id; root.selectedIndex = 0; }
                            }
                        }
                    }
                }
            }

            // Two-Column Body (Left results + Right App Actions Context Pane)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 18
                Layout.rightMargin: 18
                Layout.topMargin: 4
                Layout.bottomMargin: 10
                spacing: 14

                // Left Results List
                ListView {
                    id: resultList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: root.results
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: rowCard
                        required property var modelData
                        required property int index
                        readonly property bool selected: root.selectedIndex === index
                        readonly property string deskIconSrc: modelData.desktopIcon ? Quickshell.iconPath(modelData.desktopIcon, true) : ""

                        width: resultList.width
                        height: 62
                        radius: Theme.tileRadius
                        color: selected ? Theme.surfaceChalkBright : (rowMouse.containsMouse ? Theme.bgTile : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 10
                                color: rowCard.selected ? Theme.accent : Theme.bgTileAlt

                                IconImage {
                                    id: appImg
                                    anchors.centerIn: parent
                                    implicitSize: 22
                                    width: 22
                                    height: 22
                                    mipmap: true
                                    source: rowCard.deskIconSrc
                                    visible: rowCard.deskIconSrc.length > 0 && status === Image.Ready
                                }

                                SvgIcon {
                                    anchors.centerIn: parent
                                    visible: !appImg.visible
                                    name: rowCard.modelData.icon || "paradox-grid"
                                    size: 16
                                    color: rowCard.selected ? Theme.textOnAccent : Theme.textSecondary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: rowCard.modelData.title || ""
                                    textFormat: Text.PlainText
                                    maximumLineCount: 1
                                    color: rowCard.selected ? Theme.textOnChalk : Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: rowCard.modelData.subtitle || ""
                                    textFormat: Text.PlainText
                                    maximumLineCount: 1
                                    color: rowCard.selected ? Theme.textMutedOnChalk : Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                visible: rowCard.modelData.kind === "clipboard"
                                Layout.preferredWidth: clipBadgeTxt.implicitWidth + 10
                                Layout.preferredHeight: 18
                                radius: 5
                                color: rowCard.selected ? "#1F1D3029" : Theme.bgTileAlt
                                border.width: 1
                                border.color: rowCard.selected ? "transparent" : Theme.borderHairline
                                Text {
                                    id: clipBadgeTxt
                                    anchors.centerIn: parent
                                    text: rowCard.modelData.isImage ? "IMG" : "TXT"
                                    textFormat: Text.PlainText
                                    color: rowCard.selected ? Theme.textOnChalk : Theme.textMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                visible: rowCard.selected
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                radius: 6
                                color: "#1F1D3029"
                                Text {
                                    anchors.centerIn: parent
                                    text: "↵"
                                    color: Theme.textOnChalk
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = rowCard.index
                            onClicked: root.executePrimary(rowCard.modelData)
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.results.length === 0
                        text: "No matches found"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                    }
                }

                // Right App Actions Context Pane (matches PDF panel_2)
                Rectangle {
                    Layout.preferredWidth: 228
                    Layout.fillHeight: true
                    radius: Theme.cardRadius
                    color: Theme.bgTile
                    border.width: 1
                    border.color: Theme.borderHairline
                    visible: root.selectedItem !== null

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10
                        visible: root.activeTab !== "clipboard"

                        Rectangle {
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            radius: 10
                            color: Theme.accent
                            SvgIcon {
                                anchors.centerIn: parent
                                name: root.selectedItem ? (root.selectedItem.icon || "paradox-grid") : "paradox-grid"
                                size: 17
                                color: Theme.textOnAccent
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.selectedItem ? root.selectedItem.title : ""
                            textFormat: Text.PlainText
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.selectedItem ? ((root.selectedItem.categoryLabel || "Item") + " · " + (root.selectedItem.subtitle || "")) : ""
                            textFormat: Text.PlainText
                            color: Theme.textMuted
                            font.family: Theme.fontUI
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.topMargin: 8
                            text: (root.activeTab === "actions" || (root.selectedItem && root.selectedItem.kind === "action")) ? "ACTION DETAILS" : "APP ACTIONS"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.0
                            renderType: Text.NativeRendering
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: 10
                            color: act1Mouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: 1
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: root.selectedItem ? (root.selectedItem.act1 || "Open") : "Open"
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: Theme.textSecondary; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: act1Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.executePrimary(root.selectedItem)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: 10
                            color: act2Mouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: 1
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: root.selectedItem ? (root.selectedItem.act2 || "Options") : "Options"
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: Theme.textSecondary; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: act2Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.executeSecondary(root.selectedItem)
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // Clipboard Preview & Actions Pane
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 8
                        visible: root.activeTab === "clipboard" && root.selectedItem !== null

                        Text {
                            text: "CLIPBOARD PREVIEW"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.0
                            renderType: Text.NativeRendering
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 10
                            color: Theme.bgTileAlt
                            border.width: 1
                            border.color: Theme.borderHairline
                            clip: true

                            Flickable {
                                anchors.fill: parent
                                anchors.margins: 10
                                visible: root.selectedItem !== null && !root.selectedItem.isImage
                                contentWidth: width
                                contentHeight: clipPreviewTxt.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                Text {
                                    id: clipPreviewTxt
                                    width: parent.width
                                    text: root.clipPreviewText
                                    textFormat: Text.PlainText
                                    wrapMode: Text.WrapAnywhere
                                    color: Theme.textBone
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 8
                                visible: !!(root.selectedItem && root.selectedItem.isImage) && root.clipPreviewImagePath.length > 0
                                source: root.clipPreviewImagePath.length > 0 ? ("file://" + root.clipPreviewImagePath) : ""
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: 10
                            color: clipCopyMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: 1
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: "Paste to active window"
                                    textFormat: Text.PlainText
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: "↵"; color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: 11 }
                            }
                            MouseArea {
                                id: clipCopyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.executePrimary(root.selectedItem)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: 10
                            color: clipDelMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: 1
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: "Delete entry"
                                    textFormat: Text.PlainText
                                    color: Theme.textBone
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: "⇧Del"; color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: 10 }
                            }
                            MouseArea {
                                id: clipDelMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.deleteClipboardItem(root.selectedItem)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: 10
                            color: clipWipeMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: 1
                            border.color: root.confirmWipe ? Theme.accent : Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: root.confirmWipe ? "Confirm clear all?" : "Clear all history"
                                    textFormat: Text.PlainText
                                    color: root.confirmWipe ? Theme.accent : Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: root.confirmWipe ? Theme.accent : Theme.textSecondary; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: clipWipeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.confirmWipe) {
                                        root.wipeClipboard();
                                    } else {
                                        root.confirmWipe = true;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.borderHairline }

            // Footer Hint Row
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 34

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20

                    Text {
                        text: "↑↓ Navigate   ·   Tab Filter"
                        color: Theme.textDim
                        font.family: Theme.fontUI
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "↵ Open"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.results.length + " results"
                        color: Theme.textDim
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }
}
