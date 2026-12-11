pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

Singleton {
    id: root

    // --- Overlay & Shell Visibility States ---
    property bool playMode: false
    property bool launcherOpen: false
    property string launcherFilter: "all" // "all" | "apps" | "files" | "actions"
    property string launcherQuery: ""
    property bool controlOpen: false
    property bool notificationsOpen: false
    property bool spacesOpen: false
    property bool settingsOpen: false
    property string settingsCategory: "Appearance"
    property bool sessionOpen: false
    property string sessionSelection: "" // "" | "restart" | "shutdown"
    property bool wheelOpen: false
    // --- Shell UI States ---
    property bool locked: false
    property bool calendarExpanded: false

    // --- Persisted Theme & Preference States (via FileView + JsonAdapter) ---
    readonly property string realmBin: (Quickshell.env("HOME") || "/home/creberus") + "/.local/bin/paradox-realm"
    readonly property string soundBin: (Quickshell.env("HOME") || "/home/creberus") + "/.local/bin/paradox-sound"
    property bool soundEnabled: true

    function playSound(event): void {
        if (root.soundEnabled) Quickshell.execDetached([soundBin, "play", event || "tick"]);
    }
    function toggleSound(): void {
        Quickshell.execDetached([soundBin, "toggle"]);
    }

    FileView {
        id: soundStateFile
        path: (Quickshell.env("HOME") || "/home/creberus") + "/.config/paradox/sound.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (d.enabled !== undefined) root.soundEnabled = !!d.enabled;
            } catch (e) {}
        }
    }
    property string realmId: "moss"
    property string realmName: "Moss"
    property string realmTagline: "Organic Sanctuary"
    property bool realmLight: false
    property int realmCardRadius: 12
    property int realmPillRadius: 8
    property int realmBorderWidth: 1
    property bool realmSpecularRim: false
    property string realmWallpaper: ""
    property var realmPalette: ({
        bg: "#0D1210",
        rail: "#111715",
        surface: "#161E1B",
        elevated: "#1E2824",
        stroke: "#222E29",
        fg: "#ECEAE4",
        muted: "#7F8E87",
        accent: "#EFA27A",
        accentFg: "#0D1210",
        moss: "#8FB89F",
        slate: "#86AAB8",
        danger: "#D47A6A"
    })

    function setRealm(id): void {
        if (!id) return;
        Quickshell.execDetached([realmBin, "set", String(id).toLowerCase()]);
    }
    function nextRealm(): void {
        Quickshell.execDetached([realmBin, "next"]);
    }
    function prevRealm(): void {
        Quickshell.execDetached([realmBin, "prev"]);
    }
    function togglePolarity(): void {
        Quickshell.execDetached([realmBin, "polarity", "toggle"]);
    }

    FileView {
        id: realmStateFile
        path: (Quickshell.env("HOME") || "/home/creberus") + "/.config/paradox/realm.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (d.id) root.realmId = d.id;
                if (d.name) {
                    root.realmName = d.name;
                    root.selectedWorld = d.name;
                }
                if (d.tagline) root.realmTagline = d.tagline;
                root.realmLight = !!d.light;
                if (d.cardRadius !== undefined) root.realmCardRadius = d.cardRadius;
                if (d.pillRadius !== undefined) root.realmPillRadius = d.pillRadius;
                if (d.borderWidth !== undefined) root.realmBorderWidth = d.borderWidth;
                root.realmSpecularRim = !!d.specularRim;
                if (d.wallpaper) root.realmWallpaper = d.wallpaper;
                if (d.palette) root.realmPalette = d.palette;
            } catch (e) {}
        }
    }

    property alias themeMode: prefsAdapter.themeMode           // "moss" | "chalk"
    onThemeModeChanged: if (root._prefsLoaded) root.applyThemeSync()

    function applyThemeSync() {
        const isLightTheme = (root.themeMode === "chalk");
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/paradox-theme-sync", isLightTheme ? "light" : "dark"]);
    }
    property alias accentId: prefsAdapter.accentId             // "pistachio" | "terracotta" | "mist" | "orchid" | "chalk"
    property string selectedWorld: "Moss"
    property alias scalePreset: prefsAdapter.scalePreset       // "compact" | "comfortable" | "spacious"
    property alias cornerRadius: prefsAdapter.cornerRadius     // 8 | 12 | 16 | 24
    property alias reduceMotion: prefsAdapter.reduceMotion
    property alias doNotDisturb: prefsAdapter.doNotDisturb
    property alias nightLight: prefsAdapter.nightLight
    property alias widgetsVisible: prefsAdapter.widgetsVisible
    property alias brightnessVal: prefsAdapter.brightnessVal
    property alias focusDurationMins: prefsAdapter.focusDurationMins
    property bool notificationsMuted: doNotDisturb || playMode
    property bool highContrast: false
    property bool _prefsLoaded: false
    property bool _reloadingFromDisk: false

    // --- Hardware & System Telemetry ---
    property real cpuPercent: 12
    property real _prevCpuTotal: -1
    property real _prevCpuIdle: -1
    property string ramUsedGb: "4.2 GB"
    property string ramTotalGb: "8.0 GB"
    property int batteryPercent: 0
    property bool hasBattery: false
    property string batteryDetail: "AC"
    property bool wifiOn: true
    property string netType: "wifi" // "ethernet" | "wifi"
    property string netLabel: netType === "ethernet" ? "Ethernet" : "Wi-Fi"
    property string wifiDetail: "Connected"
    property bool netConnected: true
    property bool btOn: false
    property string btDetail: "Off"
    property string powerMode: "Balanced" // "Balanced" | "Performance" | "Power saver"
    property bool hasBacklight: false
    property string audioSinkLabel: "Built-in Audio"

    // --- Focus Session 50m Timer ---
    property int focusSecondsLeft: 50 * 60
    property bool focusRunning: false
    readonly property string focusFormatted: {
        const m = Math.floor(focusSecondsLeft / 60);
        const s = focusSecondsLeft % 60;
        return (m < 10 ? "0" + m : "" + m) + ":" + (s < 10 ? "0" + s : "" + s);
    }

    // --- Shutter Screenshot & Recording State ---
    readonly property string shutterBin: Quickshell.env("HOME") + "/.local/bin/paradox-shutter"
    property bool isRecording: false
    property int recordingStartedAt: 0
    property string recordingElapsed: "00:00"
    property string recordingMode: ""

    function stopRecording(): void {
        Quickshell.execDetached([shutterBin, "stop"]);
    }

    function updateRecordingElapsed(): void {
        if (!isRecording || recordingStartedAt <= 0) {
            recordingElapsed = "00:00";
            return;
        }
        const secs = Math.max(0, Math.floor(Date.now() / 1000) - recordingStartedAt);
        const m = Math.floor(secs / 60);
        const s = secs % 60;
        recordingElapsed = (m < 10 ? "0" + m : "" + m) + ":" + (s < 10 ? "0" + s : "" + s);
    }

    Timer {
        id: recElapsedTimer
        interval: 1000
        repeat: true
        running: root.isRecording
        triggeredOnStart: true
        onTriggered: root.updateRecordingElapsed()
    }

    FileView {
        id: shutterStateFile
        path: (Quickshell.env("HOME") || "/home/creberus") + "/.config/paradox/shutter-state.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.isRecording = !!d.recording;
                root.recordingMode = d.mode || "";
                root.recordingStartedAt = d.startedAt ? parseInt(d.startedAt, 10) : 0;
                root.updateRecordingElapsed();
            } catch (e) {
                root.isRecording = false;
                root.recordingStartedAt = 0;
                root.recordingMode = "";
                root.recordingElapsed = "00:00";
            }
        }
        onLoadFailed: {
            root.isRecording = false;
            root.recordingStartedAt = 0;
            root.recordingMode = "";
            root.recordingElapsed = "00:00";
        }
    }

    // --- Hyprland Workspaces & Windows Cache ---
    readonly property string wsBin: Quickshell.env("HOME") + "/.local/bin/paradox-ws"
    property var workspaceNames: ({ 1: "Focus", 2: "Build", 3: "Explore", 4: "System" })
    property var workspaces: [{ id: 1, index: 1, active: true, windows: 0 }]
    readonly property int activeWorkspaceId: {
        const ws = root.workspaces || [];
        for (let i = 0; i < ws.length; i++) {
            if (ws[i] && ws[i].active) return ws[i].id;
        }
        return Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1;
    }
    readonly property int activeWorkspaceIndex: {
        const ws = root.workspaces || [];
        for (let i = 0; i < ws.length; i++) {
            if (ws[i] && ws[i].active) return ws[i].index;
        }
        return 1;
    }
    property bool anyWindowExpanded: false
    property var clientsList: []

    // --- Hyprland Active & Minimized Windows (chronological via hyprctl clients -j) ---
    readonly property string winctlBin: Quickshell.env("HOME") + "/.local/bin/paradox-winctl"
    property var minimizedOrder: []
    property var activeWindow: null
    property var minimizedWindows: []
    property var leftMinimized: []
    property var rightMinimized: []
    property int leftMinimizedOverflow: 0
    property int rightMinimizedOverflow: 0

    Timer {
        id: hyprRefreshDebounce
        interval: 40
        repeat: false
        onTriggered: {
            root.refreshWorkspaces();
            root.refreshHyprland();
        }
    }

    Timer {
        id: wsRefreshDebounce
        interval: 60
        repeat: false
        onTriggered: {
            root.refreshWorkspaces();
            root.refreshHyprland();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" ||
                n === "activewindow" || n === "activewindowv2" || n === "workspace" || n === "workspacev2" ||
                n === "createworkspace" || n === "destroyworkspace" ||
                n === "fullscreen" || n === "changefloatingmode") {
                hyprRefreshDebounce.restart();
            }
        }
    }

    function newWorkspace() {
        Quickshell.execDetached([wsBin, "new"]);
        wsRefreshDebounce.restart();
    }

    function switchWorkspace(id) {
        if (!id) return;
        Quickshell.execDetached([wsBin, "switch", "" + id]);
        wsRefreshDebounce.restart();
    }

    function closeWorkspace(id) {
        if (!id) return;
        Quickshell.execDetached([wsBin, "close", "" + id]);
        wsRefreshDebounce.restart();
    }

    function nextWorkspace() {
        Quickshell.execDetached([wsBin, "next"]);
        wsRefreshDebounce.restart();
    }

    function prevWorkspace() {
        Quickshell.execDetached([wsBin, "prev"]);
        wsRefreshDebounce.restart();
    }

    function minimizeActiveWindow() {
        Quickshell.execDetached([winctlBin, "minimize"]);
    }

    function restoreWindow(addr) {
        if (!addr) return;
        Quickshell.execDetached([winctlBin, "restore", "" + addr]);
    }

    function restoreLastMinimized() {
        Quickshell.execDetached([winctlBin, "restore-last"]);
    }

    function closeWindow(addr) {
        if (!addr) return;
        Quickshell.execDetached([winctlBin, "close", "" + addr]);
    }

    function toggleMaximizeActive() {
        Quickshell.execDetached([winctlBin, "expand"]);
    }

    function closeActiveWindow() {
        Quickshell.execDetached([winctlBin, "close"]);
    }

    function _findMatchingClient(appClassRegex) {
        const list = root.clientsList || [];
        let rx;
        try {
            rx = new RegExp(appClassRegex, "i");
        } catch (e) {
            return null;
        }
        for (let i = 0; i < list.length; i++) {
            const c = list[i];
            if (!c) continue;
            const cls = c["class"] || "";
            const initCls = c.initialClass || "";
            if (rx.test(cls) || rx.test(initCls)) return c;
        }
        return null;
    }

    function hasMatchingWindow(appClassRegex) {
        return _findMatchingClient(appClassRegex) !== null;
    }

    function launchOrFocus(appClassRegex, execPath) {
        const match = _findMatchingClient(appClassRegex);
        if (match && match.address) {
            const wsName = match.workspace ? (match.workspace.name || "") : "";
            if (wsName === "special:minimized") {
                Quickshell.execDetached([winctlBin, "restore", "" + match.address]);
            } else {
                Quickshell.execDetached(["/usr/bin/hyprctl", "dispatch", "hl.dsp.focus({ window = 'address:" + match.address + "' })"]);
            }
            return;
        }
        launchApp(execPath);
    }

    function launchApp(execPath) {
        if (!execPath) return;
        Quickshell.execDetached(["/usr/bin/sh", "-c", execPath + " >/dev/null 2>&1 &"]);
    }

    // --- Real App Manager Backend (paradox-appctl) ---
    readonly property string appctlBin: Quickshell.env("HOME") + "/.local/bin/paradox-appctl"
    property var pinnedApps: []

    function normAppId(desktopId) {
        const s = (desktopId || "").trim();
        return s.endsWith(".desktop") ? s.slice(0, -8) : s;
    }

    function isPinned(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return false;
        const list = root.pinnedApps || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] && normAppId(list[i].id) === aid) return true;
        }
        return false;
    }

    function refreshPinnedApps() {
        if (!pinsProc.running) pinsProc.running = true;
    }

    function pinApp(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        pinMutateProc.running = false;
        pinMutateProc.command = [root.appctlBin, "pin", aid];
        pinMutateProc.running = true;
    }

    function unpinApp(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        pinMutateProc.running = false;
        pinMutateProc.command = [root.appctlBin, "unpin", aid];
        pinMutateProc.running = true;
    }

    function movePinnedApp(desktopId, direction) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        pinMutateProc.running = false;
        pinMutateProc.command = [root.appctlBin, "move-pin", aid, direction || "down"];
        pinMutateProc.running = true;
    }

    function launchDesktopApp(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        Quickshell.execDetached([root.appctlBin, "launch", aid]);
    }

    function openAppLocation(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        Quickshell.execDetached([root.appctlBin, "open-location", aid]);
    }

    function uninstallDesktopApp(desktopId) {
        const aid = normAppId(desktopId);
        if (!aid) return;
        Quickshell.execDetached([root.appctlBin, "uninstall", aid]);
    }
    property var recentFiles: []
    property var clipboardItems: []

    // --- Real Notifications Server (org.freedesktop.Notifications) ---
    readonly property alias notificationServer: notifServer
    readonly property var trackedNotifications: notifServer.trackedNotifications
    readonly property int notificationCount: (notifServer.trackedNotifications && notifServer.trackedNotifications.values)
        ? notifServer.trackedNotifications.values.length
        : 0
    property var _notifTimestamps: ({})
    property var activeToast: null

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            const times = Object.assign({}, root._notifTimestamps);
            times[notification.id] = Qt.formatDateTime(new Date(), "HH:mm");
            root._notifTimestamps = times;

            notification.closed.connect(() => {
                if (root.activeToast === notification) {
                    root.activeToast = null;
                }
                const nextTimes = Object.assign({}, root._notifTimestamps);
                delete nextTimes[notification.id];
                root._notifTimestamps = nextTimes;
            });

            if (!root.notificationsMuted && !root.notificationsOpen && !root.locked) {
                root.activeToast = notification;
                toastClearTimer.restart();
            }
            if (!root.notificationsMuted && !root.locked && notification.appName !== "Shutter") {
                root.playSound("notify");
            }
        }
    }

    function notificationTime(id) {
        return (_notifTimestamps && _notifTimestamps[id]) ? _notifTimestamps[id] : "Now";
    }

    // --- Live MPRIS Media Service ---
    readonly property var mprisPlayer: {
        if (!Mpris.players || !Mpris.players.values) return null;
        const vals = Mpris.players.values;
        for (let i = 0; i < vals.length; i++) {
            if (vals[i] && vals[i].playbackState === MprisPlaybackState.Playing) return vals[i];
        }
        return vals.length > 0 ? vals[0] : null;
    }

    readonly property bool hasMediaPlayer: mprisPlayer !== null
    readonly property bool mediaPlaying: mprisPlayer ? mprisPlayer.isPlaying : false
    readonly property bool mediaCanToggle: mprisPlayer !== null && mprisPlayer.canTogglePlaying
    readonly property bool mediaCanNext: mprisPlayer !== null && mprisPlayer.canGoNext
    readonly property bool mediaCanPrev: mprisPlayer !== null && mprisPlayer.canGoPrevious
    readonly property string mediaTitle: mprisPlayer ? ((mprisPlayer.trackTitle || "").length > 0 ? mprisPlayer.trackTitle : (mprisPlayer.identity || "Unknown track")) : "Nothing playing"
    readonly property string mediaArtist: mprisPlayer ? ((mprisPlayer.trackArtist || "").length > 0 ? mprisPlayer.trackArtist : (mprisPlayer.identity || "Media")) : "No active player"
    readonly property string mediaSubLabel: mprisPlayer ? (mprisPlayer.identity || (mprisPlayer.isPlaying ? "Playing" : "Paused")) : "Idle"
    readonly property int mediaElapsedSec: mprisPlayer ? Math.max(0, Math.floor(mprisPlayer.position || 0)) : 0
    readonly property int mediaLengthSec: mprisPlayer ? Math.max(0, Math.floor(mprisPlayer.length || 0)) : 0
    readonly property real mediaProgress: mediaLengthSec > 0 ? Math.max(0, Math.min(1, mediaElapsedSec / mediaLengthSec)) : 0
    readonly property string mediaArtSource: (mprisPlayer && mprisPlayer.trackArtUrl && mprisPlayer.trackArtUrl.length > 0) ? mprisPlayer.trackArtUrl : Qt.resolvedUrl("assets/album_sculpture.png")

    function formatDuration(sec) {
        const sTotal = Math.max(0, Math.floor(sec));
        const m = Math.floor(sTotal / 60);
        const s = sTotal % 60;
        return (m < 10 ? "0" + m : "" + m) + ":" + (s < 10 ? "0" + s : "" + s);
    }

    function mediaToggle() {
        if (mprisPlayer && mprisPlayer.canTogglePlaying) {
            mprisPlayer.togglePlaying();
        }
    }

    function mediaNext() {
        if (mprisPlayer && mprisPlayer.canGoNext) {
            mprisPlayer.next();
        }
    }

    function mediaPrev() {
        if (mprisPlayer && mprisPlayer.canGoPrevious) {
            mprisPlayer.previous();
        }
    }

    // --- Focus Timer Logic ---
    function toggleFocus() {
        if (focusRunning) {
            focusRunning = false;
        } else {
            if (focusSecondsLeft <= 0) {
                focusSecondsLeft = focusDurationMins * 60;
            }
            focusRunning = true;
            pushNotification("Focus", "Focus session started", focusDurationMins + " minutes of uninterrupted flow.");
        }
    }

    function resetFocus() {
        focusRunning = false;
        focusSecondsLeft = focusDurationMins * 60;
    }

    function setFocusMinutes(mins) {
        const clamped = Math.max(5, Math.min(120, mins));
        focusDurationMins = clamped;
        if (!focusRunning) {
            focusSecondsLeft = clamped * 60;
        }
    }

    // --- Focus & Overlay Mutual Exclusion ---
    function closeAll(except) {
        if (except !== "launcher") launcherOpen = false;
        if (except !== "control") controlOpen = false;
        if (except !== "notifications") notificationsOpen = false;
        if (except !== "spaces") spacesOpen = false;
        if (except !== "settings") settingsOpen = false;
        if (except !== "session") {
            sessionOpen = false;
            sessionSelection = "";
        }
        if (except !== "wheel") wheelOpen = false;
    }

    function toggleLauncher(filter) {
        if (locked) return;
        const f = filter || "all";
        if (launcherOpen && launcherFilter === f) {
            launcherOpen = false;
            return;
        }
        launcherFilter = f;
        closeAll("launcher");
        launcherOpen = true;
        refreshFiles();
    }

    function closeLauncher() {
        launcherOpen = false;
    }

    function toggleControl() {
        if (locked) return;
        const next = !controlOpen;
        closeAll(next ? "control" : "");
        controlOpen = next;
        if (next) refreshTelemetry();
    }

    function closeControl() {
        controlOpen = false;
    }

    function toggleNotifications() {
        if (locked) return;
        const next = !notificationsOpen;
        closeAll(next ? "notifications" : "");
        if (next) activeToast = null;
        notificationsOpen = next;
    }

    function closeNotifications() {
        notificationsOpen = false;
    }

    function toggleSpaces() {
        if (locked) return;
        const next = !spacesOpen;
        closeAll(next ? "spaces" : "");
        if (next) refreshHyprland();
        spacesOpen = next;
    }

    function closeSpaces() {
        spacesOpen = false;
    }

    function openSettings(category) {
        if (locked) return;
        if (category && category.length > 0) settingsCategory = category;
        closeAll("settings");
        settingsOpen = true;
    }

    function toggleSettings(category) {
        if (locked) return;
        if (settingsOpen && (!category || settingsCategory === category)) {
            settingsOpen = false;
        } else {
            openSettings(category || settingsCategory);
        }
    }

    function closeSettings() {
        settingsOpen = false;
    }

    function toggleSession() {
        const next = !sessionOpen;
        closeAll(next ? "session" : "");
        sessionSelection = "";
        sessionOpen = next;
    }

    function closeSession() {
        sessionOpen = false;
        sessionSelection = "";
    }

    function toggleWheel() {
        if (locked) return;
        const next = !wheelOpen;
        closeAll(next ? "wheel" : "");
        wheelOpen = next;
    }

    function closeWheel() {
        wheelOpen = false;
    }

    function togglePlayMode() {
        const next = !playMode;
        playMode = next;
        if (next) {
            closeAll("");
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ decoration = { blur = { enabled = false } }, animations = { enabled = false } })"
            ]);
            pushNotification("Play Mode", "Calm surface paused", "Notifications muted while Play Mode is active.");
        } else {
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ decoration = { blur = { enabled = true } }, animations = { enabled = true } })"
            ]);
        }
    }

    function lock() {
        closeAll("");
        locked = true;
    }

    function unlock() {
        locked = false;
    }

    // --- Notifications Helpers ---
    function pushNotification(source, title, body, actionLabel, actionTarget, liveNotifObj) {
        Quickshell.execDetached([
            "notify-send",
            "-a", source || "Paradox",
            title || "Notification",
            body || ""
        ]);
    }

    function clearAllNotifications() {
        const vals = (notifServer.trackedNotifications && notifServer.trackedNotifications.values)
            ? notifServer.trackedNotifications.values.slice()
            : [];
        for (let i = 0; i < vals.length; i++) {
            if (vals[i]) vals[i].dismiss();
        }
        activeToast = null;
    }

    // --- System Actions (Capture, Night Light, Brightness, Power Mode) ---
    function applyNightLight() {
        if (nightLight) {
            Quickshell.execDetached(["sh", "-c", "pkill wlsunset 2>/dev/null; wlsunset -t 4200 -T 6500 -S 07:00 -s 19:00 >/dev/null 2>&1 &"]);
        } else {
            Quickshell.execDetached(["sh", "-c", "pkill wlsunset 2>/dev/null || true"]);
        }
    }

    function toggleNightLight() {
        nightLight = !nightLight;
    }

    function setBrightness(val) {
        if (!isFinite(val)) return;
        const clamped = Math.round(Math.max(10, Math.min(100, val)));
        brightnessVal = clamped;
        if (hasBacklight) {
            Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", clamped + "%"]);
        }
    }

    function setPowerMode(mode) {
        const modes = ["Balanced", "Performance", "Power saver"];
        if (modes.indexOf(mode) < 0) return;
        powerMode = mode;
        const profile = mode === "Performance" ? "performance" : (mode === "Power saver" ? "power-saver" : "balanced");
        Quickshell.execDetached(["sh", "-c", "powerprofilesctl set " + profile + " 2>/dev/null || true"]);
    }

    function cyclePowerMode() {
        const modes = ["Balanced", "Performance", "Power saver"];
        const idx = modes.indexOf(powerMode);
        setPowerMode(modes[(idx + 1) % modes.length]);
    }

    function captureScreenshot(fullScreen) {
        closeAll("");
        const cmd = fullScreen
            ? "mkdir -p ~/Pictures && f=~/Pictures/paradox-$(date +%Y%m%d-%H%M%S).png && sleep 0.25 && grim \"$f\" && wl-copy < \"$f\" && echo \"$f\""
            : "mkdir -p ~/Pictures && f=~/Pictures/paradox-$(date +%Y%m%d-%H%M%S).png && geom=$(slurp 2>/dev/null) && [ -n \"$geom\" ] && grim -g \"$geom\" \"$f\" && wl-copy < \"$f\" && echo \"$f\"";
        captureProc.command = ["sh", "-c", cmd];
        captureProc.running = true;
    }

    // --- Preferences Persistence (FileView + JsonAdapter) ---
    function applyHyprRounding() {
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ decoration = { rounding = " + cornerRadius + " } })"]);
    }

    onCornerRadiusChanged: {
        if (_prefsLoaded) applyHyprRounding();
    }
    onNightLightChanged: {
        if (_prefsLoaded) applyNightLight();
    }
    onFocusDurationMinsChanged: {
        if (!focusRunning) focusSecondsLeft = focusDurationMins * 60;
    }

    FileView {
        id: prefsFile
        path: (Quickshell.env("HOME") || "/home/creberus") + "/.config/paradox/state.json"
        watchChanges: true
        printErrors: false

        JsonAdapter {
            id: prefsAdapter
            property string themeMode: "moss"
            property string accentId: "pistachio"
            property string scalePreset: "comfortable"
            property int cornerRadius: 16
            property bool reduceMotion: false
            property bool doNotDisturb: false
            property bool nightLight: false
            property bool widgetsVisible: true
            property int brightnessVal: 80
            property int focusDurationMins: 50
        }

        onFileChanged: {
            root._reloadingFromDisk = true;
            reload();
        }

        onLoaded: {
            root._reloadingFromDisk = false;
            root._prefsLoaded = true;
            if (!root.focusRunning) {
                root.focusSecondsLeft = root.focusDurationMins * 60;
            }
            root.applyHyprRounding();
            root.applyNightLight();
            root.applyThemeSync();
        }

        onLoadFailed: error => {
            root._reloadingFromDisk = false;
            root._prefsLoaded = true;
            if (error === FileViewError.FileNotFound) {
                writeAdapter();
            }
            root.applyThemeSync();
        }

        onAdapterUpdated: {
            if (!root._prefsLoaded || root._reloadingFromDisk) return;
            saveDebounce.restart();
        }
    }

    Timer {
        id: saveDebounce
        interval: 100
        repeat: false
        onTriggered: prefsFile.writeAdapter()
    }

    Component.onCompleted: {
        refreshTelemetry();
        refreshPinnedApps();
        refreshWorkspaces();
        refreshHyprland();
        refreshFiles();
    }

    // --- Timers & Background Collectors ---
    Timer {
        id: toastClearTimer
        interval: 4200
        onTriggered: root.activeToast = null
    }

    Timer {
        interval: 1000
        running: root.focusRunning
        repeat: true
        onTriggered: {
            if (root.focusSecondsLeft > 0) {
                root.focusSecondsLeft -= 1;
            }
            if (root.focusSecondsLeft <= 0) {
                root.focusRunning = false;
                root.pushNotification("Focus", "Focus session finished", root.focusDurationMins + " minutes of uninterrupted flow.");
            }
        }
    }

    Timer {
        interval: 1000
        running: root.mprisPlayer !== null && root.mprisPlayer.isPlaying
        repeat: true
        onTriggered: {
            if (root.mprisPlayer) {
                root.mprisPlayer.positionChanged();
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.refreshTelemetry()
    }

    Timer {
        interval: 1800
        running: root.spacesOpen || root.wheelOpen
        repeat: true
        onTriggered: root.refreshHyprland()
    }

    function refreshTelemetry() {
        if (!telemetryProc.running) telemetryProc.running = true;
    }

    function refreshWorkspaces() {
        if (!wsProc.running) wsProc.running = true;
    }

    function refreshHyprland() {
        if (!hyprProc.running) hyprProc.running = true;
    }

    function refreshFiles() {
        if (!filesProc.running) filesProc.running = true;
    }

    Process {
        id: telemetryProc
        command: [
            "sh", "-c",
            "awk '/^cpu / {print \"CPU=\" $2+$3+$4+$5+$6+$7+$8, $5+$6; exit}' /proc/stat; " +
            "awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {if (t>0) printf \"RAM=%.1f/%.1f\\n\", (t-a)/1048576, t/1048576; else print \"RAM=4.2/8.0\"}' /proc/meminfo; " +
            "if ls /sys/class/power_supply/BAT*/capacity >/dev/null 2>&1; then " +
            "  b=$(cat /sys/class/power_supply/BAT*/capacity | head -n 1); " +
            "  st=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n 1); " +
            "  echo \"BAT=1|$b|$st\"; " +
            "else " +
            "  echo \"BAT=0|0|AC\"; " +
            "fi; " +
            "w=$(nmcli radio wifi 2>/dev/null || echo disabled); " +
            "con=$(nmcli -t -f TYPE,NAME connection show --active 2>/dev/null | grep -v '^loopback:' | head -n 1); " +
            "echo \"WIFI=$w|$con\"; " +
            "bt=$(timeout 1 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off); " +
            "echo \"BT=$bt\"; " +
            "bl=$(brightnessctl -c backlight -m 2>/dev/null | head -n 1 | cut -d, -f4 | tr -d '%'); " +
            "echo \"BL=$bl\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line.startsWith("CPU=")) {
                        const pts = line.substring(4).split(/\s+/);
                        if (pts.length >= 2) {
                            const total = Number(pts[0]);
                            const idle = Number(pts[1]);
                            if (root._prevCpuTotal >= 0 && total > root._prevCpuTotal) {
                                const dt = total - root._prevCpuTotal;
                                const di = idle - root._prevCpuIdle;
                                root.cpuPercent = Math.max(1, Math.min(100, Math.round(((dt - di) / dt) * 100)));
                            }
                            root._prevCpuTotal = total;
                            root._prevCpuIdle = idle;
                        }
                    } else if (line.startsWith("RAM=")) {
                        const r = line.substring(4).split("/");
                        if (r.length === 2) {
                            root.ramUsedGb = r[0] + " GB";
                            root.ramTotalGb = r[1] + " GB";
                        }
                    } else if (line.startsWith("BAT=")) {
                        const bp = line.substring(4).split("|");
                        if (bp.length >= 3) {
                            root.hasBattery = bp[0] === "1";
                            const pct = parseInt(bp[1], 10);
                            if (!isNaN(pct)) root.batteryPercent = Math.max(0, Math.min(100, pct));
                            root.batteryDetail = root.hasBattery
                                ? (root.batteryPercent + "% · " + (bp[2] || "Battery"))
                                : "AC";
                            if (!root.hasBattery) root.batteryPercent = 0;
                        }
                    } else if (line.startsWith("WIFI=")) {
                        const rest = line.substring(5);
                        const sep = rest.indexOf("|");
                        const radio = (sep >= 0 ? rest.substring(0, sep) : rest).trim();
                        const con = (sep >= 0 ? rest.substring(sep + 1) : "").trim();
                        const cSep = con.indexOf(":");
                        const conType = cSep >= 0 ? con.substring(0, cSep).trim() : "";
                        const conName = cSep >= 0 ? con.substring(cSep + 1).trim() : con;
                        const enabled = radio === "enabled";
                        const isEth = conType === "802-3-ethernet" || conName.toLowerCase().includes("wired") || conName.toLowerCase().includes("ethernet");
                        root.netType = isEth ? "ethernet" : "wifi";
                        root.netConnected = conName.length > 0;
                        root.wifiOn = enabled;
                        root.wifiDetail = conName.length > 0 ? conName : (enabled ? "Ready" : "Off");
                    } else if (line.startsWith("BT=")) {
                        const on = line.substring(3).trim() === "on";
                        root.btOn = on;
                        root.btDetail = on ? "Powered" : "Not connected";
                    } else if (line.startsWith("BL=")) {
                        const blVal = parseInt(line.substring(3).trim(), 10);
                        if (!isNaN(blVal)) {
                            root.hasBacklight = true;
                            root.brightnessVal = Math.max(5, Math.min(100, blVal));
                        } else {
                            root.hasBacklight = false;
                        }
                    }
                }
            }
        }
    }

    Process {
        id: pinsProc
        command: [root.appctlBin, "pins-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim() || "[]");
                    if (Array.isArray(arr)) root.pinnedApps = arr;
                } catch (e) {}
            }
        }
    }

    Process {
        id: pinMutateProc
        command: [root.appctlBin, "pins-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim() || "[]");
                    if (Array.isArray(arr)) root.pinnedApps = arr;
                } catch (e) {}
            }
        }
    }

    Process {
        id: wsProc
        command: [root.wsBin, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim() || "[]");
                    if (Array.isArray(arr) && arr.length > 0) {
                        root.workspaces = arr;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: hyprProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(this.text.trim() || "[]");
                    const list = Array.isArray(arr) ? arr : [];
                    root.clientsList = list;

                    let active = null;
                    let expanded = false;
                    const activeWs = root.activeWorkspaceId;
                    const byAddr = {};
                    const minAddrs = [];
                    for (let i = 0; i < list.length; i++) {
                        const c = list[i];
                        if (!c) continue;
                        const wsName = c.workspace ? (c.workspace.name || "") : "";
                        const wsId = c.workspace ? (c.workspace.id || -1) : -1;
                        if (wsName === "special:minimized") {
                            if (c.address) {
                                byAddr[c.address] = c;
                                minAddrs.push(c.address);
                            }
                        } else {
                            if (wsId === activeWs && ((c.fullscreen || 0) > 0 || (c.fullscreenClient || 0) > 0)) {
                                expanded = true;
                            }
                            if (c.focusHistoryID === 0) {
                                active = c;
                            }
                        }
                    }
                    root.anyWindowExpanded = expanded;

                    root.activeWindow = active ? {
                        address: "" + (active.address || ""),
                        title: active.title || active.class || "Window",
                        appClass: active.class || active.initialClass || active.title || "Window",
                        fullscreen: active.fullscreen || 0,
                        floating: !!active.floating
                    } : null;

                    const nextOrder = [];
                    const prev = root.minimizedOrder || [];
                    for (let i = 0; i < prev.length; i++) {
                        if (byAddr[prev[i]]) nextOrder.push(prev[i]);
                    }
                    for (let i = 0; i < minAddrs.length; i++) {
                        if (nextOrder.indexOf(minAddrs[i]) === -1) nextOrder.push(minAddrs[i]);
                    }
                    root.minimizedOrder = nextOrder;

                    const ordered = [];
                    for (let i = 0; i < nextOrder.length; i++) {
                        const c = byAddr[nextOrder[i]];
                        const cls = c.class || c.initialClass || "";
                        ordered.push({
                            address: "" + c.address,
                            title: c.title || cls || "App",
                            appClass: cls || c.title || "App",
                            workspaceName: "special:minimized"
                        });
                    }
                    root.minimizedWindows = ordered;

                    const evens = [];
                    const odds = [];
                    for (let i = 0; i < ordered.length; i++) {
                        if (i % 2 === 0) evens.push(ordered[i]);
                        else odds.push(ordered[i]);
                    }
                    root.leftMinimizedOverflow = Math.max(0, evens.length - 3);
                    root.rightMinimizedOverflow = Math.max(0, odds.length - 3);
                    root.leftMinimized = evens.slice(0, 3).reverse();
                    root.rightMinimized = odds.slice(0, 3);
                } catch (e) {
                    root.anyWindowExpanded = false;
                    root.clientsList = [];
                    root.activeWindow = null;
                    root.minimizedWindows = [];
                    root.leftMinimized = [];
                    root.rightMinimized = [];
                    root.leftMinimizedOverflow = 0;
                    root.rightMinimizedOverflow = 0;
                }
            }
        }
    }

    Process {
        id: filesProc
        command: [
            "sh", "-c",
            "find ~/Documents ~/Downloads ~/.config/quickshell -maxdepth 2 -type f 2>/dev/null | head -n 18"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n").filter(s => s.trim().length > 0);
                root.recentFiles = lines;
            }
        }
    }

    Process {
        id: captureProc
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim();
                if (p.length > 0) {
                    const base = p.split("/").pop();
                    root.pushNotification("Capture", "Screenshot saved", base + " · Copied to clipboard", "Open folder", "pictures");
                }
            }
        }
    }

    IpcHandler {
        target: "paradox"
        function togglePlayMode(): void { root.togglePlayMode(); }
        function setPlayMode(v: bool): void { if (root.playMode !== v) root.togglePlayMode(); }
        function toggleFocus(): void { root.toggleFocus(); }
        function resetFocus(): void { root.resetFocus(); }
        function setTheme(m: string): void { if (m === "moss" || m === "chalk") root.themeMode = m; }
        function setAccent(a: string): void { root.accentId = a; }
        function setCalendar(v: bool): void { root.calendarExpanded = v; }
        function setNightLight(v: bool): void { if (root.nightLight !== v) root.toggleNightLight(); }
        function setBrightness(v: int): void { root.setBrightness(v); }
        function setPowerMode(m: string): void { root.setPowerMode(m); }
        function notify(src: string, title: string, body: string): void { root.pushNotification(src, title, body, "", "", null); }
        function toggleLauncher(): void { root.toggleLauncher(""); }
        function toggleControl(): void { root.toggleControl(); }
        function toggleSpaces(): void { root.toggleSpaces(); }
        function toggleNotifications(): void { root.toggleNotifications(); }
        function toggleSettings(): void { root.toggleSettings(""); }
        function toggleSession(): void { root.toggleSession(); }
        function toggleWheel(): void { root.toggleWheel(); }
        function captureRegion(): void { root.captureScreenshot(false); }
        function captureScreen(): void { root.captureScreenshot(true); }
        function minimizeActive(): void { root.minimizeActiveWindow(); }
        function toggleMaximizeActive(): void { root.toggleMaximizeActive(); }
        function closeActive(): void { root.closeActiveWindow(); }
        function lock(): void { root.lock(); }
        function unlock(): void { root.unlock(); }
    }
}
