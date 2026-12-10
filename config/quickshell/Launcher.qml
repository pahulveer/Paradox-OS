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
    property string rightPaneMode: "actions" // "actions" | "props" | "uninstall"
    property var appPropsData: null
    property var ctxApp: null
    property real ctxMenuX: 0
    property real ctxMenuY: 0

    function fetchAppProps(appId, mode) {
        if (!appId) return;
        root.rightPaneMode = mode || "props";
        root.appPropsData = null;
        appPropsProc.running = false;
        appPropsProc.command = [ShellState.appctlBin, "props", appId];
        appPropsProc.running = true;
    }

    function openAppContextMenu(appItem, lx, ly) {
        if (!appItem) return;
        root.ctxApp = appItem;
        root.ctxMenuX = Math.max(12, Math.min(card.width - 196, lx));
        root.ctxMenuY = Math.max(54, Math.min(card.height - 178, ly));
    }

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
        root.rightPaneMode = "actions";
        root.refreshClipPreview();
    }

    onActiveTabChanged: {
        root.confirmWipe = false;
        root.ctxApp = null;
        root.rightPaneMode = "actions";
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
        id: appPropsProc
        command: [ShellState.appctlBin, "props", ""]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.appPropsData = JSON.parse(this.text.trim() || "null");
                } catch (e) {
                    root.appPropsData = null;
                }
            }
        }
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
                        appId: ShellState.normAppId(app.id || nm),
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
                root.ctxApp = null;
                root.rightPaneMode = "actions";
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
        border.width: Theme.borderWidth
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

                            onTextChanged: { root.selectedIndex = 0; root.ctxApp = null; }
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
                            Keys.onEscapePressed: {
                                if (root.ctxApp !== null) root.ctxApp = null;
                                else if (root.rightPaneMode !== "actions") root.rightPaneMode = "actions";
                                else ShellState.closeLauncher();
                            }
                        }
                    }

                    Rectangle {
                        width: 34; height: 22; radius: 6
                        color: Theme.bgTile
                        border.width: Theme.borderWidth; border.color: Theme.borderHairline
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
                                border.width: Theme.borderWidth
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
                                id: moreBtn
                                visible: rowCard.modelData.kind === "app" && (rowMouse.containsMouse || moreMouse.containsMouse || rowCard.selected)
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                radius: 6
                                color: moreMouse.containsMouse
                                    ? (rowCard.selected ? "#331D3029" : Theme.bgTileHover)
                                    : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "⋯"
                                    color: rowCard.selected ? Theme.textOnChalk : Theme.textSecondary
                                    font.family: Theme.fontUI
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    renderType: Text.NativeRendering
                                }
                                MouseArea {
                                    id: moreMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedIndex = rowCard.index;
                                        const pt = moreBtn.mapToItem(card, 0, moreBtn.height + 4);
                                        root.openAppContextMenu(rowCard.modelData, pt.x - 160, pt.y);
                                    }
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
                            z: -1
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = rowCard.index
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton && rowCard.modelData.kind === "app") {
                                    root.selectedIndex = rowCard.index;
                                    const pt = rowCard.mapToItem(card, mouse.x, mouse.y);
                                    root.openAppContextMenu(rowCard.modelData, pt.x, pt.y);
                                } else {
                                    root.ctxApp = null;
                                    root.executePrimary(rowCard.modelData);
                                }
                            }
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
                    border.width: Theme.borderWidth
                    border.color: Theme.borderHairline
                    visible: root.selectedItem !== null

                    // Standard Actions Pane
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 5
                        visible: root.activeTab !== "clipboard" && root.rightPaneMode === "actions"

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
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
                            Layout.topMargin: 2
                            text: (root.activeTab === "actions" || (root.selectedItem && root.selectedItem.kind === "action")) ? "ACTION DETAILS" : "APP ACTIONS"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.0
                            renderType: Text.NativeRendering
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            radius: 9
                            color: act1Mouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: root.selectedItem ? (root.selectedItem.kind === "app" ? "Open" : (root.selectedItem.act1 || "Open")) : "Open"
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
                            Layout.preferredHeight: 30
                            radius: 9
                            color: act2Mouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                Text {
                                    text: (root.selectedItem && root.selectedItem.kind === "app")
                                        ? (ShellState.isPinned(root.selectedItem.appId) ? "Unpin from sidebar" : "Pin to sidebar")
                                        : (root.selectedItem ? (root.selectedItem.act2 || "Options") : "Options")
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
                                onClicked: {
                                    if (root.selectedItem && root.selectedItem.kind === "app") {
                                        if (ShellState.isPinned(root.selectedItem.appId)) ShellState.unpinApp(root.selectedItem.appId);
                                        else ShellState.pinApp(root.selectedItem.appId);
                                    } else {
                                        root.executeSecondary(root.selectedItem);
                                    }
                                }
                            }
                        }

                        // Extra real app actions (Open file location, Properties, Uninstall)
                        Rectangle {
                            visible: !!(root.selectedItem && root.selectedItem.kind === "app")
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 9
                            color: actLocMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                Text { text: "Open file location"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; renderType: Text.NativeRendering }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: Theme.textSecondary; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: actLocMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { ShellState.openAppLocation(root.selectedItem.appId); ShellState.closeLauncher(); }
                            }
                        }

                        Rectangle {
                            visible: !!(root.selectedItem && root.selectedItem.kind === "app")
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 9
                            color: actPropsMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                Text { text: "Properties"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12; renderType: Text.NativeRendering }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: Theme.textSecondary; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: actPropsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.fetchAppProps(root.selectedItem.appId, "props")
                            }
                        }

                        Rectangle {
                            visible: !!(root.selectedItem && root.selectedItem.kind === "app")
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 9
                            color: actUninstMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth
                            border.color: Theme.borderHairline
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                Text { text: "Uninstall"; color: Theme.accentCoral; font.family: Theme.fontUI; font.pixelSize: 12; renderType: Text.NativeRendering }
                                Item { Layout.fillWidth: true }
                                Text { text: "→"; color: Theme.accentCoral; font.pixelSize: 12 }
                            }
                            MouseArea {
                                id: actUninstMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.fetchAppProps(root.selectedItem.appId, "uninstall")
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // Real App Properties Pane
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 7
                        visible: root.activeTab !== "clipboard" && root.rightPaneMode === "props"

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "← Back"
                                color: backPropMouse.containsMouse ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontUI; font.pixelSize: 11
                                MouseArea { id: backPropMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.rightPaneMode = "actions" }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: root.appPropsData !== null
                                height: 18; width: srcTxt.implicitWidth + 10; radius: 5
                                color: Theme.bgTileAlt; border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { id: srcTxt; anchors.centerIn: parent; text: root.appPropsData ? root.appPropsData.source : ""; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 9 }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.appPropsData ? root.appPropsData.name : "Loading properties..."
                            textFormat: Text.PlainText
                            color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 15; font.weight: Font.Medium
                            elide: Text.ElideRight; renderType: Text.NativeRendering
                        }

                        Repeater {
                            model: root.appPropsData ? [
                                { k: "Package", v: root.appPropsData.package },
                                { k: "Version", v: root.appPropsData.version },
                                { k: "Size",    v: root.appPropsData.size },
                                { k: "ID",      v: root.appPropsData.id },
                                { k: "Binary",  v: root.appPropsData.binary || "—" },
                                { k: "Desktop", v: root.appPropsData.desktopPath || "—" }
                            ] : []
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 1
                                Text { text: modelData.k.toUpperCase(); color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 9 }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.v
                                    textFormat: Text.PlainText
                                    color: Theme.textSecondary; font.family: Theme.fontMono; font.pixelSize: 10
                                    elide: Text.ElideMiddle; renderType: Text.NativeRendering
                                }
                            }
                        }

                        Rectangle {
                            visible: root.appPropsData !== null
                            Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 8
                            color: copyPathMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                            border.width: Theme.borderWidth; border.color: Theme.borderHairline
                            Text { anchors.centerIn: parent; text: "Copy Path"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 11 }
                            MouseArea {
                                id: copyPathMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const tgt = root.appPropsData.binary || root.appPropsData.desktopPath || "";
                                    if (tgt) Quickshell.execDetached(["wl-copy", tgt]);
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            visible: root.appPropsData !== null
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 8
                                color: pOpenM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { anchors.centerIn: parent; text: "Folder"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 11 }
                                MouseArea { id: pOpenM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.openAppLocation(root.appPropsData.id); ShellState.closeLauncher(); } }
                            }

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 8
                                color: pPinM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { anchors.centerIn: parent; text: ShellState.isPinned(root.appPropsData ? root.appPropsData.id : "") ? "Unpin" : "Pin"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 11 }
                                MouseArea {
                                    id: pPinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (ShellState.isPinned(root.appPropsData.id)) ShellState.unpinApp(root.appPropsData.id);
                                        else ShellState.pinApp(root.appPropsData.id);
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 8
                                color: pUnM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { anchors.centerIn: parent; text: "Uninstall"; color: Theme.accentCoral; font.family: Theme.fontUI; font.pixelSize: 11 }
                                MouseArea { id: pUnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.rightPaneMode = "uninstall" }
                            }
                        }
                    }

                    // Confirm Uninstall Pane
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10
                        visible: root.activeTab !== "clipboard" && root.rightPaneMode === "uninstall"

                        Text {
                            text: "UNINSTALL APPLICATION"
                            color: Theme.accentCoral
                            font.family: Theme.fontMono; font.pixelSize: 10; font.letterSpacing: 1.0
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: !root.appPropsData
                                ? "Inspecting package..."
                                : (!root.appPropsData.removable
                                    ? (root.appPropsData.protectReason || "Protected package cannot be uninstalled.")
                                    : ("Remove \"" + root.appPropsData.name + "\"?\nPackage: " + root.appPropsData.package + " (" + root.appPropsData.version + " · " + root.appPropsData.size + ")"))
                            textFormat: Text.PlainText
                            color: Theme.textBone
                            font.family: Theme.fontUI; font.pixelSize: 12
                            renderType: Text.NativeRendering
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            visible: root.appPropsData !== null && !root.appPropsData.removable
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10
                                color: disM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { anchors.centerIn: parent; text: "Dismiss"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12 }
                                MouseArea { id: disM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.rightPaneMode = "actions" }
                            }
                        }

                        RowLayout {
                            visible: root.appPropsData !== null && !!root.appPropsData.removable
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10
                                color: cancelUnM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                border.width: Theme.borderWidth; border.color: Theme.borderHairline
                                Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.textBone; font.family: Theme.fontUI; font.pixelSize: 12 }
                                MouseArea { id: cancelUnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.rightPaneMode = "actions" }
                            }

                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10
                                color: doUnM.containsMouse ? Theme.accentCoralDark : Theme.accentCoral
                                Text { anchors.centerIn: parent; text: "Uninstall"; color: Theme.textOnCoral; font.family: Theme.fontUI; font.pixelSize: 12; font.weight: Font.Medium }
                                MouseArea {
                                    id: doUnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const id = root.appPropsData.id;
                                        ShellState.closeLauncher();
                                        ShellState.uninstallDesktopApp(id);
                                    }
                                }
                            }
                        }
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
                            border.width: Theme.borderWidth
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
                            border.width: Theme.borderWidth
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
                            border.width: Theme.borderWidth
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
                            border.width: Theme.borderWidth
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

        // Click-outside dismiss for Launcher context menu
        MouseArea {
            anchors.fill: parent
            z: 40
            visible: root.ctxApp !== null
            onClicked: root.ctxApp = null
        }

        // Windows 11-style App Context Menu
        Rectangle {
            id: appContextMenu
            z: 50
            visible: root.ctxApp !== null
            x: root.ctxMenuX
            y: root.ctxMenuY
            width: 184
            height: ctxCol.implicitHeight + 12
            radius: Theme.cardRadius
            color: Theme.bgPanel
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: ctxCol
                anchors.fill: parent
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: {
                        const a = root.ctxApp;
                        if (!a) return [];
                        const pinned = ShellState.isPinned(a.appId);
                        return [
                            { id: "open",  label: "Open",                                      danger: false },
                            { id: "pin",   label: pinned ? "Unpin from sidebar" : "Pin to sidebar", danger: false },
                            { id: "loc",   label: "Open file location",                        danger: false },
                            { id: "props", label: "Properties",                                danger: false },
                            { id: "un",    label: "Uninstall",                                 danger: true }
                        ];
                    }

                    delegate: Rectangle {
                        id: ctxRow
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 8
                        color: ctxRowM.containsMouse ? Theme.bgTileHover : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: ctxRow.modelData.label
                            color: ctxRow.modelData.danger ? Theme.accentCoral : Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: ctxRowM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = root.ctxApp;
                                root.ctxApp = null;
                                if (!a) return;
                                if (ctxRow.modelData.id === "open") {
                                    root.executePrimary(a);
                                } else if (ctxRow.modelData.id === "pin") {
                                    if (ShellState.isPinned(a.appId)) ShellState.unpinApp(a.appId);
                                    else ShellState.pinApp(a.appId);
                                } else if (ctxRow.modelData.id === "loc") {
                                    ShellState.openAppLocation(a.appId);
                                    ShellState.closeLauncher();
                                } else if (ctxRow.modelData.id === "props") {
                                    root.fetchAppProps(a.appId, "props");
                                } else if (ctxRow.modelData.id === "un") {
                                    root.fetchAppProps(a.appId, "uninstall");
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
