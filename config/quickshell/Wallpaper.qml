import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: Theme.bgVoid
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "paradox:wallpaper"

    readonly property bool hasModalDim: ShellState.launcherOpen || ShellState.spacesOpen || ShellState.settingsOpen || ShellState.sessionOpen

    Image {
        anchors.fill: parent
        source: ShellState.realmWallpaper
            ? ("file://" + ShellState.realmWallpaper)
            : (Theme.isLight
                ? Qt.resolvedUrl("assets/wallpaper_chalk.png")
                : Qt.resolvedUrl("assets/wallpaper_moss.png"))
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
    }

    // Gentle mood dim when focus/modal overlays are open (matches PDF panels 2, 3, 5, 7)
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#30EDE8D5" : "#4A0A1411"
        opacity: root.hasModalDim ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic }
        }
    }

    // Play Mode clean matte dim
    Rectangle {
        anchors.fill: parent
        color: "#6608120F"
        opacity: ShellState.playMode ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic }
        }
    }
}
