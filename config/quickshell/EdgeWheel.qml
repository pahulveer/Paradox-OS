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

    readonly property color accentTone: Theme.isLight
        ? (tuning ? "#284D3C" : "#35634E")
        : (tuning ? "#A8CCB6" : "#8FB89F")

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
        if (id === "audio") return isMuted ? "MUTED" : (volPct + "%");
        if (id === "media") return ShellState.mediaTitle;
        if (id === "windows") return "WS 0" + curWsId + " · " + ShellState.minimizedWindows.length + " MIN";
        if (id === "display") return ShellState.brightness + "%";
        if (id === "tools") return toolNames[toolSubIdx];
        return ShellState.selectedWorld;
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
        if (id === "tools") {
            executeTool(toolSubIdx);
        } else {
            tuning = !tuning;
        }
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
        if (id === "audio" && sinkAudio) {
            sinkAudio.muted = !sinkAudio.muted;
        } else if (id === "media") {
            Quickshell.execDetached(["playerctl", "play-pause"]);
        }
    }

    // Full-height right-anchored PanelWindow
    anchors { top: true; bottom: true; right: true }
    implicitWidth: 580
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

    Component.onCompleted: { if (root.open) keyTrap.forceActiveFocus(); }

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

    readonly property real rChassis: 252
    readonly property real rTicks: 240
    readonly property real rLabels: 212
    readonly property real rGauge: 188
    readonly property real rNodes: 146
    readonly property real rHub: 96

    // Empty space click dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: { root.tuning = false; ShellState.closeWheel(); }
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

    // Single notch-accumulating WheelHandler across the Crown panel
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
                x: root.open ? 0 : 42
                Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

            // 1. R_chassis = 252: Outer 1px hairline arc + matte backdrop disc
            Rectangle {
                x: root.cx - root.rChassis
                y: root.cy - root.rChassis
                width: root.rChassis * 2
                height: root.rChassis * 2
                radius: root.rChassis
                color: Theme.isLight ? "#E6E8E5DC" : "#E6121815"
                border.width: 1
                border.color: Theme.borderHairline

                // Absorb clicks inside the chassis disc so empty-backdrop dismiss doesn't fire
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) root.triggerSecondary();
                        else if (mouse.button === Qt.MiddleButton) root.triggerMiddle();
                    }
                }
            }

            // 2. R_ticks = 240: 37 ticks spanning -90..+90 in 5 deg increments
            Repeater {
                model: 37
                delegate: Rectangle {
                    required property int index
                    readonly property real deg: -90 + index * 5
                    readonly property bool isMajor: index % 3 === 0
                    readonly property real tickLen: isMajor ? 12 : 5
                    readonly property real tickThick: isMajor ? 1.5 : 1
                    width: tickLen
                    height: tickThick
                    x: root.polarX(root.rTicks - tickLen / 2, deg) - width / 2
                    y: root.polarY(root.rTicks - tickLen / 2, deg) - height / 2
                    rotation: deg
                    color: isMajor ? Theme.textMuted : Theme.borderSubtle
                }
            }

            // 3. R_labels = 212: Degree indices
            Repeater {
                model: [
                    { deg: -60, label: "-60°" },
                    { deg: -30, label: "-30°" },
                    { deg:   0, label: "00°" },
                    { deg:  30, label: "+30°" },
                    { deg:  60, label: "+60°" }
                ]
                delegate: Text {
                    required property var modelData
                    x: root.polarX(root.rLabels, modelData.deg) - implicitWidth / 2
                    y: root.polarY(root.rLabels, modelData.deg) - implicitHeight / 2
                    text: modelData.label
                    textFormat: Text.PlainText
                    color: modelData.deg === 0 ? root.accentTone : Theme.textDim
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    renderType: Text.NativeRendering
                }
            }

            // 4. R_gauge = 188: Precision QtQuick.Shapes 120-deg arc gauge
            Shape {
                anchors.fill: parent
                layer.enabled: true
                layer.samples: 4

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.borderHairline
                    strokeWidth: 3
                    capStyle: ShapePath.FlatCap
                    PathAngleArc {
                        centerX: root.cx
                        centerY: root.cy
                        radiusX: root.rGauge
                        radiusY: root.rGauge
                        startAngle: 120
                        sweepAngle: 120
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: root.accentTone
                    strokeWidth: 3
                    capStyle: ShapePath.FlatCap
                    PathAngleArc {
                        centerX: root.cx
                        centerY: root.cy
                        radiusX: root.rGauge
                        radiusY: root.rGauge
                        startAngle: 120
                        sweepAngle: 120 * root.activeNormalizedValue
                    }
                }
            }

            // 5. R_hub = 96: Inner concentric hairline ring + rotating cross-reticle + 12 micro-dots
            Rectangle {
                x: root.cx - root.rHub
                y: root.cy - root.rHub
                width: root.rHub * 2
                height: root.rHub * 2
                radius: root.rHub
                color: "transparent"
                border.width: 1
                border.color: Theme.borderHairline
            }

            Item {
                x: root.cx
                y: root.cy
                rotation: -root.activeIndex * 30
                Behavior on rotation { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                Rectangle { x: -34; y: -0.5; width: 68; height: 1; color: Theme.borderSubtle }
                Rectangle { x: -0.5; y: -34; width: 1; height: 68; color: Theme.borderSubtle }
            }

            Repeater {
                model: 12
                delegate: Rectangle {
                    required property int index
                    readonly property real deg: -82.5 + index * 15
                    width: 2; height: 2; radius: 1
                    x: root.polarX(root.rHub - 8, deg) - 1
                    y: root.polarY(root.rHub - 8, deg) - 1
                    color: Theme.textDim
                }
            }

            // 6. R_nodes = 146: 6 geometric diamond detent nodes with wrapped symmetric offset
            Repeater {
                model: root.modes
                delegate: Item {
                    id: nodeWrap
                    required property var modelData
                    required property int index
                    readonly property int diff: ((index - root.activeIndex + 9) % 6) - 3
                    readonly property bool isSel: diff === 0
                    property real nodeDeg: diff * 26
                    Behavior on nodeDeg { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                    width: 34
                    height: 34
                    x: root.polarX(root.rNodes, nodeDeg) - width / 2
                    y: root.polarY(root.rNodes, nodeDeg) - height / 2
                    opacity: Math.abs(diff) >= 3 ? 0.0 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    // Outer active reticle frame + corner ticks
                    Rectangle {
                        visible: nodeWrap.isSel
                        anchors.centerIn: parent
                        width: 28; height: 28
                        rotation: 45
                        color: "transparent"
                        border.width: 1
                        border.color: root.accentTone
                    }
                    Rectangle { visible: nodeWrap.isSel; x: 1; y: 1; width: 5; height: 1; color: root.accentTone }
                    Rectangle { visible: nodeWrap.isSel; x: 1; y: 1; width: 1; height: 5; color: root.accentTone }
                    Rectangle { visible: nodeWrap.isSel; x: parent.width - 6; y: parent.height - 2; width: 5; height: 1; color: root.accentTone }
                    Rectangle { visible: nodeWrap.isSel; x: parent.width - 2; y: parent.height - 6; width: 1; height: 5; color: root.accentTone }

                    // Core rotated geometric diamond
                    Rectangle {
                        anchors.centerIn: parent
                        width: nodeWrap.isSel ? 22 : 18
                        height: nodeWrap.isSel ? 22 : 18
                        rotation: 45
                        color: nodeWrap.isSel ? root.accentTone : (Theme.isLight ? "#E8E5DC" : "#121815")
                        border.width: 1
                        border.color: nodeWrap.isSel ? root.accentTone : Theme.borderSubtle
                    }

                    // Unrotated monospace index
                    Text {
                        anchors.centerIn: parent
                        text: nodeWrap.modelData.num
                        textFormat: Text.PlainText
                        color: nodeWrap.isSel ? (Theme.isLight ? "#F3F1EB" : "#0F1412") : Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: nodeWrap.isSel ? 10 : 8.5
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                root.activeIndex = nodeWrap.index;
                                root.triggerSecondary();
                            } else if (mouse.button === Qt.MiddleButton) {
                                root.activeIndex = nodeWrap.index;
                                root.triggerMiddle();
                            } else if (nodeWrap.isSel) {
                                root.triggerPrimary();
                            } else {
                                root.activeIndex = nodeWrap.index;
                                root.tuning = false;
                            }
                        }
                    }
                }
            }

            // 7. Vector Leader Bridge (1px horizontal line + diamond joint connecting 00 deg reticle to HUD card)
            readonly property real hudRightEdge: root.polarX(root.rChassis, 0) - 24
            readonly property real reticleLeftEdge: root.polarX(root.rNodes, 0) - 20

            Rectangle {
                x: hudRightEdge
                y: root.cy - 0.5
                width: Math.max(8, reticleLeftEdge - hudRightEdge)
                height: 1
                color: root.accentTone
            }

            Rectangle {
                x: reticleLeftEdge - 3
                y: root.cy - 3
                width: 6
                height: 6
                rotation: 45
                color: root.accentTone
            }

            // 8. Chamfered Architectural HUD Card (256x148)
            Item {
                id: hudCard
                width: 256
                height: 148
                x: hudRightEdge - width
                y: root.cy - height / 2

                Shape {
                    anchors.fill: parent
                    layer.enabled: true
                    layer.samples: 4

                    ShapePath {
                        fillColor: Theme.isLight ? "#F0E8E5DC" : "#F0121815"
                        strokeColor: root.tuning ? root.accentTone : Theme.borderSubtle
                        strokeWidth: 1
                        startX: 12; startY: 0
                        PathLine { x: 254; y: 0 }
                        PathLine { x: 256; y: 2 }
                        PathLine { x: 256; y: 136 }
                        PathLine { x: 244; y: 148 }
                        PathLine { x: 2; y: 148 }
                        PathLine { x: 0; y: 146 }
                        PathLine { x: 0; y: 12 }
                        PathLine { x: 12; y: 0 }
                    }
                }

                // 4 tiny 8px L-shaped corner registration brackets (illuminate in TUNE mode)
                readonly property color bracketCol: root.tuning ? root.accentTone : Theme.borderSubtle
                Rectangle { x: 13; y: 3; width: 8; height: 1; color: hudCard.bracketCol }
                Rectangle { x: 3; y: 13; width: 1; height: 8; color: hudCard.bracketCol }
                Rectangle { x: hudCard.width - 11; y: 3; width: 8; height: 1; color: hudCard.bracketCol }
                Rectangle { x: hudCard.width - 4; y: 3; width: 1; height: 8; color: hudCard.bracketCol }
                Rectangle { x: 3; y: hudCard.height - 4; width: 8; height: 1; color: hudCard.bracketCol }
                Rectangle { x: 3; y: hudCard.height - 11; width: 1; height: 8; color: hudCard.bracketCol }
                Rectangle { x: hudCard.width - 21; y: hudCard.height - 4; width: 8; height: 1; color: hudCard.bracketCol }
                Rectangle { x: hudCard.width - 4; y: hudCard.height - 21; width: 1; height: 8; color: hudCard.bracketCol }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 8

                    // Top strip: 01 // AUDIO + [BROWSE] / [TUNE]
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.modes[root.activeIndex].num + " // " + root.modes[root.activeIndex].label
                            textFormat: Text.PlainText
                            color: root.accentTone
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.0
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: badgeTxt.implicitWidth + 10
                            height: 18
                            color: root.tuning ? root.accentTone : "transparent"
                            border.width: 1
                            border.color: root.tuning ? root.accentTone : Theme.borderSubtle
                            Text {
                                id: badgeTxt
                                anchors.centerIn: parent
                                text: root.tuning ? "[TUNE]" : "[BROWSE]"
                                textFormat: Text.PlainText
                                color: root.tuning ? (Theme.isLight ? "#F3F1EB" : "#0F1412") : Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    // Middle readout: Space Grotesk primary metric + 20-segment bar meter
                    Text {
                        Layout.fillWidth: true
                        text: root.activeReadout()
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textBone
                        font.family: Theme.fontDisplay
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }

                    Row {
                        Layout.fillWidth: true
                        spacing: 3
                        Repeater {
                            model: 20
                            delegate: Rectangle {
                                required property int index
                                readonly property bool filled: (index + 1) / 20.0 <= root.activeNormalizedValue + 0.01
                                width: 6
                                height: 10
                                color: filled ? root.accentTone : Theme.borderHairline
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // Bottom micro-legend
                    Text {
                        Layout.fillWidth: true
                        text: root.tuning
                            ? "SCROLL ADJUST · CLICK LOCK OFF · ESC CLOSE"
                            : "SCROLL MODE · CLICK TUNE · R-CLICK ACTION"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.textDim
                        font.family: Theme.fontMono
                        font.pixelSize: 8.5
                        font.letterSpacing: 0.5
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
