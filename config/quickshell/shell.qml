//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Wallpaper {}
    DesktopHome {}
    Bar {}
    Launcher {}

    property bool spacesKeepAlive: false
    property bool controlKeepAlive: false
    property bool settingsKeepAlive: false
    property bool sessionKeepAlive: false

    Timer { id: spacesUnload; interval: 320; onTriggered: spacesKeepAlive = false }
    Timer { id: controlUnload; interval: 320; onTriggered: controlKeepAlive = false }
    Timer { id: settingsUnload; interval: 320; onTriggered: settingsKeepAlive = false }
    Timer { id: sessionUnload; interval: 320; onTriggered: sessionKeepAlive = false }

    Connections {
        target: ShellState
        function onSpacesOpenChanged() {
            if (ShellState.spacesOpen) { spacesUnload.stop(); spacesKeepAlive = true; }
            else spacesUnload.restart();
        }
        function onControlOpenChanged() {
            if (ShellState.controlOpen) { controlUnload.stop(); controlKeepAlive = true; }
            else controlUnload.restart();
        }
        function onSettingsOpenChanged() {
            if (ShellState.settingsOpen) { settingsUnload.stop(); settingsKeepAlive = true; }
            else settingsUnload.restart();
        }
        function onSessionOpenChanged() {
            if (ShellState.sessionOpen) { sessionUnload.stop(); sessionKeepAlive = true; }
            else sessionUnload.restart();
        }
    }

    Loader { active: ShellState.spacesOpen || spacesKeepAlive; source: "Spaces.qml" }
    Loader { active: ShellState.controlOpen || controlKeepAlive; source: "ControlCenter.qml" }
    Loader { active: ShellState.settingsOpen || settingsKeepAlive; source: "Settings.qml" }
    Loader { active: ShellState.sessionOpen || sessionKeepAlive; source: "SessionOverlay.qml" }

    IpcHandler {
        target: "spaces"
        function toggle(): void { ShellState.toggleSpaces(); }
        function close(): void { ShellState.closeSpaces(); }
    }
    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ShellState.toggleControl(); }
        function close(): void { ShellState.closeControl(); }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { ShellState.toggleSettings(""); }
        function open(cat: string): void { ShellState.openSettings(cat); }
        function close(): void { ShellState.closeSettings(); }
    }
    IpcHandler {
        target: "session"
        function toggle(): void { ShellState.toggleSession(); }
        function close(): void { ShellState.closeSession(); }
        function select(s: string): void { ShellState.sessionSelection = s; }
    }

    Notifications {}
    EdgeWheel {}
    PlayHud {}
    LockScreen {}
}
