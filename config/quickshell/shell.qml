//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    Wallpaper {}
    DesktopHome {}
    Bar {}
    Launcher {}

    property bool spacesKeepAlive: false
    property bool controlKeepAlive: false
    property bool settingsKeepAlive: false
    property bool sessionKeepAlive: false
    property bool wheelKeepAlive: false

    Timer { id: spacesUnload; interval: 320; onTriggered: spacesKeepAlive = false }
    Timer { id: controlUnload; interval: 320; onTriggered: controlKeepAlive = false }
    Timer { id: settingsUnload; interval: 320; onTriggered: settingsKeepAlive = false }
    Timer { id: sessionUnload; interval: 320; onTriggered: sessionKeepAlive = false }
    Timer { id: wheelUnload; interval: 320; onTriggered: wheelKeepAlive = false }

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
        function onWheelOpenChanged() {
            if (ShellState.wheelOpen) { wheelUnload.stop(); wheelKeepAlive = true; }
            else wheelUnload.restart();
        }
    }

    Loader { active: ShellState.spacesOpen || spacesKeepAlive; source: "Spaces.qml" }
    Loader { active: ShellState.controlOpen || controlKeepAlive; source: "ControlCenter.qml" }
    Loader { active: ShellState.settingsOpen || settingsKeepAlive; source: "Settings.qml" }
    Loader { active: ShellState.sessionOpen || sessionKeepAlive; source: "SessionOverlay.qml" }
    Loader { id: wheelLoader; active: ShellState.wheelOpen || wheelKeepAlive; source: "EdgeWheel.qml" }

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
    IpcHandler {
        target: "wheel"
        function toggle(): void {
            if (wheelLoader.item) wheelLoader.item.armed = false;
            ShellState.toggleWheel();
        }
        function close(): void {
            if (wheelLoader.item) wheelLoader.item.armed = false;
            ShellState.closeWheel();
        }
        function selectIndex(i: int): void {
            if (!ShellState.wheelOpen) ShellState.toggleWheel();
            if (wheelLoader.item) {
                wheelLoader.item.selectedIdx = Math.max(0, Math.min(wheelLoader.item.modes.length - 1, i));
                wheelLoader.item.armed = false;
            }
        }
        function setArmed(a: bool): void {
            if (wheelLoader.item) wheelLoader.item.armed = a;
        }
        function step(d: int): void {
            if (wheelLoader.item) wheelLoader.item.stepValue(d);
        }
    }

    // Invisible 3px right-edge hot-zone to summon Command Crown on hover or scroll
    PanelWindow {
        anchors { right: true }
        implicitWidth: 3
        implicitHeight: 280
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "paradox:wheel-hotzone"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        visible: !ShellState.playMode && !ShellState.locked && !ShellState.wheelOpen

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!ShellState.wheelOpen) ShellState.toggleWheel();
            }
        }

        WheelHandler {
            onWheel: (event) => {
                if (!ShellState.wheelOpen) ShellState.toggleWheel();
            }
        }
    }

    Notifications {}
    PlayHud {}
    Shutter {}
    LockScreen {}
}
