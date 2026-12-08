import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

PanelWindow {
    id: root

    property bool open: ShellState.wheelOpen
    property int activeIndex: 0
    property alias selectedIdx: root.activeIndex
    property bool tuning: false
    property alias armed: root.tuning
    property int toolSubIdx: 0
    property real wheelAccum: 0

    readonly property var modes: [
        { id: "audio",   num: "01", label: "AUDIO" },
        { id: "media",   num: "02", label: "MEDIA" },
        { id: "windows", num: "03", label: "WINDOWS" },
        { id: "display", num: "04", label: "DISPLAY" },
        { id: "tools",   num: "05", label: "TOOLS" },
        { id: "world",   num: "06", label: "WORLD" }
    ]

    readonly property var toolNames: ["Screenshot", "Color Picker", "Clipboard"]
    readonly property var worlds: ["Moss", "Chronograph", "Sumi", "Vitreous", "Monolith"]

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volPct: sinkAudio ? Math.round(sinkAudio.volume * 100) : 0
    readonly property bool isMuted: sinkAudio ? sinkAudio.muted : false
    readonly property int curWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    readonly property real activeNormalizedValue: {
        const id = modes[activeIndex].id;
        if (id === "audio") return Math.max(0.0, Math.min(1.0, volPct / 100.0));
        if (id === "media") {
            const p = ShellState.mprisPlayer;
            if (p && p.length > 0) return Math.max(0.0, Math.min(1.0, p.position / p.length));
            return ShellState.mediaPlaying ? 0.5 : 0.0;
        }
        if (id === "windows") return Math.max(0.0, Math.min(1.0, curWsId / 4.0));
        if (id === "display") return Math.max(0.0, Math.min(1.0, ShellState.brightness / 100.0));
        if (id === "tools") return (toolSubIdx + 1) / 3.0;
        const wi = worlds.indexOf(ShellState.selectedWorld);
        return ((wi >= 0 ? wi : 0) + 1) / 5.0;
    }

    function activeReadout() {
        const id = modes[activeIndex].id;
        if (id === "audio") return isMuted ? "Muted" : (volPct + "%");
        if (id === "media") return ShellState.mediaTitle;
        if (id === "windows") return "Space 0" + curWsId + " · " + ShellState.minimizedWindows.length + " min";
        if (id === "display") return ShellState.brightness + "% · " + (ShellState.playMode ? "Calm" : "Focus");
        if (id === "tools") return toolNames[toolSubIdx];
        return ShellState.selectedWorld;
    }

    function activeHint() {
        const id = modes[activeIndex].id;
        if (tuning) return "Scroll to adjust · Click to lock";
        if (id === "audio") return "Click to tune · Right-click mixer";
        if (id === "media") return "Click to tune · Right-click play";
        if (id === "windows") return "Click to tune · Right-click restore";
        if (id === "display") return "Click to tune · Right-click Calm";
        if (id === "tools") return "Click to run · Right-click picker";
        return "Click to tune · Right-click cycle";
    }

    function stepValue(delta) {
        const step = delta > 0 ? 1 : -1;
        if (!tuning) {
            activeIndex = (activeIndex + step + modes.length) % modes.length;
            return;
        }
        const id = modes[activeIndex].id;
        if (id === "audio") {
            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", step > 0 ? "5%+" : "5%-"]);
        } else if (id === "media") {
            Quickshell.execDetached(["playerctl", step > 0 ? "next" : "previous"]);
        } else if (id === "windows") {
            const nextWs = ((curWsId - 1 + (step > 0 ? 1 : 3)) % 4) + 1;
            Hyprland.dispatch("workspace " + nextWs);
        } else if (id === "display") {
            Quickshell.execDetached(["brightnessctl", "set", step > 0 ? "5%+" : "5%-"]);
            ShellState.setBrightness(ShellState.brightness + step * 5);
        } else if (id === "tools") {
            toolSubIdx = (toolSubIdx + (step > 0 ? 1 : 2)) % 3;
        } else if (id === "world") {
            const wi = worlds.indexOf(ShellState.selectedWorld);
            ShellState.selectedWorld = worlds[((wi >= 0 ? wi : 0) + (step > 0 ? 1 : 4)) % 5];
        }
    }

    function executeTool(idx) {
        ShellState.closeWheel();
        const home = Quickshell.env("HOME");
        if (idx === 0) Quickshell.execDetached([home + "/.local/bin/paradox-shot", "region"]);
        else if (idx === 1) Quickshell.execDetached([home + "/.local/bin/paradox-pick"]);
        else Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggleClipboard"]);
    }

    function triggerPrimary() {
        const id = modes[activeIndex].id;
        if (id === "tools") executeTool(toolSubIdx);
        else tuning = !tuning;
    }

    function triggerSecondary() {
        const id = modes[activeIndex].id;
        if (id === "audio") {
            ShellState.closeWheel();
            Quickshell.execDetached(["pavucontrol"]);
        } else if (id === "media") {
            Quickshell.execDetached(["playerctl", "play-pause"]);
        } else if (id === "windows") {
            ShellState.restoreLastMinimized();
        } else if (id === "display") {
            ShellState.togglePlayMode();
        } else if (id === "tools") {
            executeTool(1);
        } else if (id === "world") {
            const wi = worlds.indexOf(ShellState.selectedWorld);
            ShellState.selectedWorld = worlds[((wi >= 0 ? wi : 0) + 1) % 5];
        }
    }

    function triggerMiddle() {
        const id = modes[activeIndex].id;
        if (id === "audio" && sinkAudio) sinkAudio.muted = !sinkAudio.muted;
        else if (id === "media") Quickshell.execDetached(["playerctl", "play-pause"]);
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "paradox:wheel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: root.open || closeTimer.running

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Timer {
        id: closeTimer
        interval: 190
        repeat: false
    }

    Component.onCompleted: {
        if (root.open) keyTrap.forceActiveFocus();
    }

    Connections {
        target: ShellState
        function onWheelOpenChanged() {
            root.tuning = false;
            root.wheelAccum = 0;
            if (ShellState.wheelOpen) {
                closeTimer.stop();
                keyTrap.forceActiveFocus();
            } else {
                closeTimer.restart();
            }
        }
    }

    // Single polar origin at exact middle of right edge
    readonly property real cx: width
    readonly property real cy: height / 2

    function polarX(r, deg) { return cx + r * Math.cos((180 + deg) * Math.PI / 180); }
    function polarY(r, deg) { return cy + r * Math.sin((180 + deg) * Math.PI / 180); }

    readonly property real rOuter: 184
    readonly property real rGauge: 170
    readonly property real rNodes: 128

    // Soft ambient backdrop + click-outside dismiss
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#1410211D" : "#2608120F"
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: { root.tuning = false; ShellState.closeWheel(); }
        }
    }

    Item {
        id: keyTrap
        focus: true
        Keys.onEscapePressed: { root.tuning = false; ShellState.closeWheel(); }
        Keys.onUpPressed: root.stepValue(-1)
        Keys.onDownPressed: root.stepValue(1)
        Keys.onReturnPressed: root.triggerPrimary()
        Keys.onSpacePressed: root.triggerPrimary()
    }

    WheelHandler {
        onWheel: (wheel) => {
            root.wheelAccum += wheel.angleDelta.y;
            if (Math.abs(root.wheelAccum) >= 120) {
                root.stepValue(root.wheelAccum > 0 ? 1 : -1);
                root.wheelAccum = 0;
            }
        }
    }

    Loader {
        id: crownBodyLoader
        anchors.fill: parent
        active: root.open || closeTimer.running

        sourceComponent: Item {
            anchors.fill: parent
            opacity: root.open ? 1.0 : 0.0

            transform: Translate {
                x: root.open ? 0 : 36
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

            // Outer calm glass dial
            Rectangle {
                x: root.cx - root.rOuter
                y: root.cy - root.rOuter
                width: root.rOuter * 2
                height: root.rOuter * 2
                radius: root.rOuter
                color: Theme.bgDockGlass
                border.width: 1
                border.color: Theme.borderHairline

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) root.triggerSecondary();
                        else if (mouse.button === Qt.MiddleButton) root.triggerMiddle();
                    }
                }
            }

            // Whisper-quiet fine radial ticks (25 ticks across -72..+72 deg)
            Repeater {
                model: 25
                delegate: Rectangle {
                    required property int index
                    readonly property real deg: -72 + index * 6
                    readonly property bool isMajor: index % 4 === 0
                    width: isMajor ? 7 : 3
                    height: 1
                    x: root.polarX(root.rOuter - 8 - width / 2, deg) - width / 2
                    y: root.polarY(root.rOuter - 8 - width / 2, deg) - 0.5
                    rotation: deg
                    color: isMajor ? Theme.textDim : Theme.borderHairline
                }
            }

            // Smooth thin arc gauge
            Shape {
                anchors.fill: parent

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.borderHairline
                    strokeWidth: 2
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: root.cx
                        centerY: root.cy
                        radiusX: root.rGauge
                        radiusY: root.rGauge
                        startAngle: 124
                        sweepAngle: 112
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: root.tuning ? Theme.accent : Theme.textSecondary
                    strokeWidth: 2.5
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: root.cx
                        centerY: root.cy
                        radiusX: root.rGauge
                        radiusY: root.rGauge
                        startAngle: 124
                        sweepAngle: 112 * root.activeNormalizedValue
                    }
                }
            }

            // Inner subtle ring
            Rectangle {
                x: root.cx - 84
                y: root.cy - 84
                width: 168
                height: 168
                radius: 84
                color: "transparent"
                border.width: 1
                border.color: Theme.borderHairline
            }

            // 6 Circular Pill Nodes (matching Bar.qml workspace pills)
            Repeater {
                model: root.modes
                delegate: Rectangle {
                    id: pillNode
                    required property var modelData
                    required property int index
                    readonly property int diff: ((index - root.activeIndex + 9) % 6) - 3
                    readonly property bool isSel: diff === 0
                    property real nodeDeg: diff * 26
                    Behavior on nodeDeg { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                    width: isSel ? 34 : 26
                    height: isSel ? 34 : 26
                    radius: width / 2
                    x: root.polarX(root.rNodes, nodeDeg) - width / 2
                    y: root.polarY(root.rNodes, nodeDeg) - height / 2
                    opacity: Math.abs(diff) >= 3 ? 0.0 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    color: isSel ? (root.tuning ? Theme.accent : Theme.surfaceChalkBright) : Theme.bgTile
                    border.width: 1
                    border.color: isSel ? Theme.accent : Theme.borderHairline

                    Text {
                        anchors.centerIn: parent
                        text: pillNode.modelData.num
                        textFormat: Text.PlainText
                        color: pillNode.isSel ? Theme.textOnChalk : Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: pillNode.isSel ? 11 : 9
                        font.weight: pillNode.isSel ? Font.DemiBold : Font.Medium
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                root.activeIndex = pillNode.index;
                                root.triggerSecondary();
                            } else if (mouse.button === Qt.MiddleButton) {
                                root.activeIndex = pillNode.index;
                                root.triggerMiddle();
                            } else if (pillNode.isSel) {
                                root.triggerPrimary();
                            } else {
                                root.activeIndex = pillNode.index;
                                root.tuning = false;
                            }
                        }
                    }
                }
            }

            // Whisper-quiet hairline connector to HUD card
            readonly property real hudRightEdge: root.polarX(root.rOuter, 0) - 18
            Rectangle {
                x: hudRightEdge
                y: root.cy - 0.5
                width: 18
                height: 1
                color: root.tuning ? Theme.accent : Theme.borderSubtle
            }

            // Paradox Glass HUD Card (matching DesktopHome / Launcher cards)
            Rectangle {
                id: hudCard
                width: 224
                height: 112
                x: hudRightEdge - width
                y: root.cy - height / 2
                radius: Theme.cardRadius
                color: Theme.bgPanelGlass
                border.width: 1
                border.color: root.tuning ? Theme.accent : Theme.borderHairline

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: root.tuning ? Theme.accent : Theme.textMuted
                        }
                        Text {
                            text: root.modes[root.activeIndex].num + " · " + root.modes[root.activeIndex].label
                            textFormat: Text.PlainText
                            color: root.tuning ? Theme.accent : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.1
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            visible: root.tuning
                            text: "TUNING"
                            textFormat: Text.PlainText
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.letterSpacing: 0.8
                            renderType: Text.NativeRendering
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.activeReadout()
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textBone
                        font.family: Theme.fontDisplay
                        font.pixelSize: 20
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }

                    // Sleek 3px progress bar
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 3
                        radius: 1.5
                        color: Theme.borderHairline

                        Rectangle {
                            width: parent.width * root.activeNormalizedValue
                            height: parent.height
                            radius: 1.5
                            color: root.tuning ? Theme.accent : Theme.textSecondary
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.activeHint()
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textDim
                        font.family: Theme.fontUI
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) root.triggerSecondary();
                        else if (mouse.button === Qt.MiddleButton) root.triggerMiddle();
                        else root.triggerPrimary();
                    }
                }
            }
        }
    }
}
