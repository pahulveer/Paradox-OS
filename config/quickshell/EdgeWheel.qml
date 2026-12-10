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
    property int riftVaultIndex: 0
    property real wheelAccum: 0

    // Motion budget: every animation honours the user's reduce-motion preference
    readonly property int durFast: ShellState.reduceMotion ? 0 : 170
    readonly property int durMid: ShellState.reduceMotion ? 0 : 420
    readonly property int durSlow: ShellState.reduceMotion ? 0 : 900
    readonly property bool anim: root.open && !ShellState.reduceMotion

    readonly property var modes: [
        { id: "audio",   num: "01", label: "AUDIO" },
        { id: "media",   num: "02", label: "MEDIA" },
        { id: "windows", num: "03", label: "WINDOWS" },
        { id: "display", num: "04", label: "DISPLAY" },
        { id: "rift",    num: "05", label: "RIFT" },
        { id: "tools",   num: "06", label: "TOOLS" },
        { id: "world",   num: "07", label: "WORLD" }
    ]

    readonly property var toolNames: ["Screenshot", "Color Picker", "Clipboard"]
    readonly property var riftVaults: [
        { label: "HOME",       path: "~" },
        { label: "PARADOX-OS", path: "~/Paradox-OS" },
        { label: "PROJECTS",   path: "~/Projects" },
        { label: "DOWNLOADS",  path: "~/Downloads" },
        { label: "PICTURES",   path: "~/Pictures" }
    ]

    function launchRift(vaultPath) {
        const target = vaultPath || "~";
        ShellState.closeWheel();
        root.tuning = false;
        Quickshell.execDetached(["/usr/bin/sh", "-c", "$HOME/.local/bin/rift " + target + " >/dev/null 2>&1 &"]);
    }
    readonly property var worlds: ["Moss", "Chronograph", "Sumi", "Vitreous", "Monolith"]

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volPct: sinkAudio ? Math.round(sinkAudio.volume * 100) : 0
    readonly property bool isMuted: sinkAudio ? sinkAudio.muted : false
    readonly property int curWsId: ShellState.activeWorkspaceId
    readonly property int curWsIdx: ShellState.activeWorkspaceIndex
    readonly property int totalWs: Math.max(1, (ShellState.workspaces || []).length)

    readonly property real activeNormalizedValue: {
        const id = modes[activeIndex].id;
        if (id === "audio") return Math.max(0.0, Math.min(1.0, volPct / 100.0));
        if (id === "media") {
            const p = ShellState.mprisPlayer;
            if (p && p.length > 0) return Math.max(0.0, Math.min(1.0, p.position / p.length));
            return ShellState.mediaPlaying ? 0.5 : 0.0;
        }
        if (id === "windows") return Math.max(0.0, Math.min(1.0, curWsIdx / totalWs));
        if (id === "display") return Math.max(0.0, Math.min(1.0, ShellState.brightnessVal / 100.0));
        if (id === "rift") return (riftVaultIndex + 1) / riftVaults.length;
        if (id === "tools") return (toolSubIdx + 1) / 3.0;
        const wi = worlds.indexOf(ShellState.selectedWorld);
        return ((wi >= 0 ? wi : 0) + 1) / 5.0;
    }

    function activeReadout() {
        const id = modes[activeIndex].id;
        if (id === "audio") return isMuted ? "Muted" : (volPct + "%");
        if (id === "media") return ShellState.mediaTitle;
        if (id === "windows") return "WS " + curWsIdx + " / " + totalWs + " · " + ShellState.minimizedWindows.length + " min";
        if (id === "display") return ShellState.hasBacklight
            ? (ShellState.brightnessVal + "% · " + (ShellState.playMode ? "Calm" : "Focus"))
            : "No backlight (VM)";
        if (id === "rift") return riftVaults[riftVaultIndex].label;
        if (id === "tools") return toolNames[toolSubIdx];
        return ShellState.selectedWorld;
    }

    function activeHint() {
        const id = modes[activeIndex].id;
        if (tuning) return id === "rift" ? "Scroll vault · Click to open" : "Scroll to adjust · Click to lock";
        if (id === "audio") return "Click to tune · Right-click mixer";
        if (id === "media") return "Click to tune · Right-click play";
        if (id === "windows") return "Click to tune · Right-click restore";
        if (id === "display") return "Click to tune · Right-click Calm";
        if (id === "rift") return "Click to pick vault · Right-click open";
        if (id === "tools") return "Click to run · Right-click picker";
        return "Click to tune · Right-click cycle";
    }

    // Arrow keys walk the ring (up = previous node, which sits higher on screen),
    // but while tuning they should raise/lower the value naturally (up = increase).
    function keyStep(dir) { return tuning ? -dir : dir; }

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
            if (step > 0) ShellState.nextWorkspace();
            else ShellState.prevWorkspace();
        } else if (id === "display") {
            if (!ShellState.hasBacklight) return;
            Quickshell.execDetached(["brightnessctl", "set", step > 0 ? "5%+" : "5%-"]);
            ShellState.setBrightness(ShellState.brightnessVal + step * 5);
        } else if (id === "rift") {
            riftVaultIndex = (riftVaultIndex + step + riftVaults.length) % riftVaults.length;
        } else if (id === "rift") {
            launchRift(riftVaults[riftVaultIndex].path);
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
        else if (id === "rift") {
            if (tuning) launchRift(riftVaults[riftVaultIndex].path);
            else tuning = true;
        }
        else tuning = !tuning;
    }

    function triggerSecondary() {
        const id = modes[activeIndex].id;
        if (id === "audio") {
            ShellState.closeWheel();
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/nexus", "--page=audio"]);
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
        else if (id === "rift") launchRift("~");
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

    // Edge-anchored polar origin: the dial grows straight out of the right screen side.
    readonly property real cx: width
    readonly property real cy: height / 2

    function polarX(r, deg) { return cx + r * Math.cos((180 + deg) * Math.PI / 180); }
    function polarY(r, deg) { return cy + r * Math.sin((180 + deg) * Math.PI / 180); }

    // Same polar maths, but relative to the dial centre (used inside the `geo` item).
    function localX(r, deg) { return r * Math.cos((180 + deg) * Math.PI / 180); }
    function localY(r, deg) { return r * Math.sin((180 + deg) * Math.PI / 180); }

    readonly property real rOuter: 184
    readonly property real rGauge: 168
    readonly property real rNodes: 126
    readonly property real rInner: 82

    // ============ Ambient field ============
    Rectangle {
        anchors.fill: parent
        color: Theme.bgVoid
        opacity: root.open ? (Theme.isLight ? 0.42 : 0.62) : 0.0
        Behavior on opacity { NumberAnimation { duration: root.durFast; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            onClicked: { root.tuning = false; ShellState.closeWheel(); }
        }
    }

    Item {
        id: keyTrap
        focus: true
        Keys.onEscapePressed: { root.tuning = false; ShellState.closeWheel(); }
        Keys.onUpPressed: root.stepValue(root.keyStep(-1))
        Keys.onDownPressed: root.stepValue(root.keyStep(1))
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
            Behavior on opacity { NumberAnimation { duration: root.durMid; easing.type: Easing.OutCubic } }

            transform: Translate {
                x: root.open ? 0 : 46
                Behavior on x { NumberAnimation { duration: root.durMid; easing.type: Easing.OutBack } }
            }

            // ======== Geometric engine: concentric polar primitives ========
            Item {
                id: geo
                x: root.cx
                y: root.cy
                width: 0
                height: 0
                scale: root.open ? 1.0 : 0.82
                Behavior on scale { NumberAnimation { duration: root.durSlow; easing.type: Easing.OutBack } }

                // --- Ambient halo: three faint concentric orbits hugging the dial ---
                Repeater {
                    model: 3
                    delegate: Rectangle {
                        required property int index
                        readonly property real rr: root.rOuter + 14 + index * 15
                        x: -rr; y: -rr
                        width: rr * 2; height: rr * 2
                        radius: rr
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.borderHairline
                        opacity: 0.20 - index * 0.055
                    }
                }

                // --- Glass dial base ---
                Rectangle {
                    x: -root.rOuter
                    y: -root.rOuter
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

                Rectangle {
                    x: -root.rOuter + 9
                    y: -root.rOuter + 9
                    width: (root.rOuter - 9) * 2
                    height: (root.rOuter - 9) * 2
                    radius: root.rOuter - 9
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.borderSubtle
                    opacity: 0.4
                }

                // --- Rim bevel: crisp highlight so the disc edge reads on any wallpaper ---
                Rectangle {
                    x: -root.rOuter + 1.5
                    y: -root.rOuter + 1.5
                    width: (root.rOuter - 1.5) * 2
                    height: (root.rOuter - 1.5) * 2
                    radius: root.rOuter - 1.5
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.textMuted
                    opacity: 0.18
                }

                // --- Crown: quiet chalk graduation ring around the rim ---
                Repeater {
                    model: 12
                    delegate: Shape {
                        required property int index
                        width: 1; height: 1
                        opacity: 0.5
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: Theme.borderSubtle
                            strokeWidth: 1
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: 0; centerY: 0
                                radiusX: root.rOuter - 4; radiusY: root.rOuter - 4
                                startAngle: index * 30 + 3
                                sweepAngle: 24
                            }
                        }
                    }
                }

                // --- Graduation crown: fine chalk ticks on a slow orbit ---
                Item {
                    id: tickRing
                    RotationAnimation on rotation {
                        running: root.anim
                        from: 0; to: 360
                        duration: 120000
                        loops: Animation.Infinite
                    }
                    Repeater {
                        model: 48
                        delegate: Rectangle {
                            required property int index
                            readonly property real deg: index * 7.5
                            width: 1
                            height: index % 4 === 0 ? 6 : 3
                            x: root.localX(root.rOuter - 16, deg) - width / 2
                            y: root.localY(root.rOuter - 16, deg) - height / 2
                            rotation: 90 + deg
                            color: Theme.borderSubtle
                            opacity: index % 4 === 0 ? 0.55 : 0.28
                        }
                    }
                }

                // --- Inner orbit ring: one continuous hairline, no dashes ---
                Rectangle {
                    x: -root.rGauge - 10; y: -root.rGauge - 10
                    width: (root.rGauge + 10) * 2; height: (root.rGauge + 10) * 2
                    radius: root.rGauge + 10
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.borderHairline
                    opacity: 0.4
                }

                // --- Radial data bus: 12 faint spokes between hub and node band ---
                Repeater {
                    model: 12
                    delegate: Shape {
                        required property int index
                        readonly property real deg: index * 30
                        width: 1; height: 1
                        opacity: 0.3
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: Theme.borderHairline
                            strokeWidth: 1
                            PathMove {
                                x: root.localX(root.rInner + 22, deg)
                                y: root.localY(root.rInner + 22, deg)
                            }
                            PathLine {
                                x: root.localX(root.rNodes + 16, deg)
                                y: root.localY(root.rNodes + 16, deg)
                            }
                        }
                    }
                }

                // --- Dodecagon lattice at the node belt ---
                Shape {
                    width: 1; height: 1
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Theme.borderSubtle
                        strokeWidth: 1
                        PathLine { x: root.localX(root.rNodes + 26, 0);   y: root.localY(root.rNodes + 26, 0) }
                        PathLine { x: root.localX(root.rNodes + 26, 30);  y: root.localY(root.rNodes + 26, 30) }
                        PathLine { x: root.localX(root.rNodes + 26, 60);  y: root.localY(root.rNodes + 26, 60) }
                        PathLine { x: root.localX(root.rNodes + 26, 90);  y: root.localY(root.rNodes + 26, 90) }
                        PathLine { x: root.localX(root.rNodes + 26, 120); y: root.localY(root.rNodes + 26, 120) }
                        PathLine { x: root.localX(root.rNodes + 26, 150); y: root.localY(root.rNodes + 26, 150) }
                        PathLine { x: root.localX(root.rNodes + 26, 180); y: root.localY(root.rNodes + 26, 180) }
                        PathLine { x: root.localX(root.rNodes + 26, 210); y: root.localY(root.rNodes + 26, 210) }
                        PathLine { x: root.localX(root.rNodes + 26, 240); y: root.localY(root.rNodes + 26, 240) }
                        PathLine { x: root.localX(root.rNodes + 26, 270); y: root.localY(root.rNodes + 26, 270) }
                        PathLine { x: root.localX(root.rNodes + 26, 300); y: root.localY(root.rNodes + 26, 300) }
                        PathLine { x: root.localX(root.rNodes + 26, 330); y: root.localY(root.rNodes + 26, 330) }
                        PathLine { x: root.localX(root.rNodes + 26, 0);   y: root.localY(root.rNodes + 26, 0) }
                    }
                }

                // --- Chalk orbit trace (slow drift) ---
                Item {
                    RotationAnimation on rotation {
                        running: root.anim
                        from: 0; to: -360
                        duration: 48000
                        loops: Animation.Infinite
                    }
                    Shape {
                        width: 1; height: 1
                        opacity: 0.5
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: Theme.borderSubtle
                            strokeWidth: 1.5
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: 0; centerY: 0
                                radiusX: root.rInner + 32; radiusY: root.rInner + 32
                                startAngle: 0
                                sweepAngle: 46
                            }
                        }
                    }
                }

                // --- Gauge track + animated value arc ---
                Item {
                    id: gaugeFollower
                    visible: false
                    property real v: root.activeNormalizedValue
                    Behavior on v { NumberAnimation { duration: root.durMid; easing.type: Easing.OutCubic } }
                }
                Shape {
                    width: 1; height: 1
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Theme.borderSubtle
                        strokeWidth: 2
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 0; centerY: 0; radiusX: root.rGauge; radiusY: root.rGauge; startAngle: 124; sweepAngle: 112 }
                    }
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: root.tuning ? Theme.accentCoral : Theme.accent
                        strokeWidth: 2
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 0; centerY: 0; radiusX: root.rGauge; radiusY: root.rGauge
                            startAngle: 124
                            sweepAngle: 112 * gaugeFollower.v
                        }
                    }
                }

                // --- Gauge graduation ticks ---
                Repeater {
                    model: 13
                    delegate: Rectangle {
                        required property int index
                        readonly property real deg: 124 + index * (112 / 12)
                        width: 1; height: 6
                        x: root.localX(root.rGauge + 11, deg) - 0.5
                        y: root.localY(root.rGauge + 11, deg) - 3
                        rotation: 90 + deg
                        color: index <= Math.round(root.activeNormalizedValue * 12) ? Theme.textMuted : Theme.borderHairline
                        opacity: index <= Math.round(root.activeNormalizedValue * 12) ? 0.9 : 0.45
                    }
                }

                // --- Gauge sweep head ---
                Rectangle {
                    property real angle: 124 + 112 * root.activeNormalizedValue
                    Behavior on angle { NumberAnimation { duration: root.durMid; easing.type: Easing.OutCubic } }
                    x: root.localX(root.rGauge, angle) - width / 2
                    y: root.localY(root.rGauge, angle) - height / 2
                    width: 7; height: 7; radius: 3.5
                    color: root.tuning ? Theme.accentCoral : Theme.accent
                }

                // --- Radar sweep across the visible half ---
                // (removed: replaced by the soft inner orbit particle below)

                // --- Inner ring ---
                Rectangle {
                    x: -root.rInner; y: -root.rInner
                    width: root.rInner * 2; height: root.rInner * 2
                    radius: root.rInner
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.borderHairline
                }

                // --- Inner orbit: one chalk particle circling the core ring ---
                Item {
                    RotationAnimation on rotation {
                        running: root.anim
                        from: 0; to: 360
                        duration: 26000
                        loops: Animation.Infinite
                    }
                    Rectangle {
                        x: -2; y: -root.rInner - 2
                        width: 4; height: 4; radius: 2
                        color: root.tuning ? Theme.accent : Theme.textMuted
                        opacity: 0.7
                    }
                }

                // --- Centre hub: two quiet concentric rings around the core dot ---
                Rectangle {
                    x: -18; y: -18
                    width: 36; height: 36
                    radius: 18
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.borderSubtle
                    opacity: 0.5
                }
                Rectangle {
                    x: -11; y: -11
                    width: 22; height: 22
                    radius: 11
                    color: "transparent"
                    border.width: 1
                    border.color: root.tuning ? Theme.accent : Theme.borderHairline
                }

                Rectangle {
                    id: hubPulse
                    x: -3.5; y: -3.5
                    width: 7; height: 7; radius: 3.5
                    color: root.tuning ? Theme.accent : Theme.surfaceChalkBright
                    SequentialAnimation on scale {
                        running: root.anim && !root.tuning
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 1.5; duration: 1400; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: 1.5; to: 1.0; duration: 1400; easing.type: Easing.InOutQuad }
                    }
                }

                // --- Six mode nodes with geometric frames ---
                Repeater {
                    model: root.modes
                    delegate: Item {
                        id: node
                        required property var modelData
                        required property int index
                        readonly property int nModes: root.modes.length
                        readonly property int halfN: Math.floor(nModes / 2)
                        readonly property int diff: ((index - root.activeIndex + nModes + halfN) % nModes) - halfN
                        readonly property bool isSel: diff === 0
                        property real nodeDeg: diff * 26
                        Behavior on nodeDeg { NumberAnimation { duration: root.durMid; easing.type: Easing.OutBack } }

                        x: root.localX(root.rNodes, nodeDeg)
                        y: root.localY(root.rNodes, nodeDeg)

                        // Soft halo ring around the node disc
                        Rectangle {
                            anchors.centerIn: parent
                            width: node.isSel ? 44 : 32
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: node.isSel ? Theme.accent : Theme.borderHairline
                            opacity: node.isSel ? 0.85 : 0.4
                            Behavior on width { NumberAnimation { duration: root.durMid; easing.type: Easing.OutBack } }
                            Behavior on opacity { NumberAnimation { duration: root.durFast; easing.type: Easing.OutCubic } }
                        }

                        // Core disc
                        Rectangle {
                            anchors.centerIn: parent
                            width: node.isSel ? 34 : 26
                            height: width
                            radius: width / 2
                            color: node.isSel ? (root.tuning ? Theme.accent : Theme.surfaceChalkBright) : Theme.bgTile
                            border.width: 1
                            border.color: node.isSel ? Theme.accent : Theme.borderHairline
                            Behavior on width { NumberAnimation { duration: root.durMid; easing.type: Easing.OutBack } }
                            scale: node.isSel && root.tuning ? 1.12 : 1.0
                            Behavior on scale { NumberAnimation { duration: root.durMid; easing.type: Easing.OutElastic } }
                            Text {
                                anchors.centerIn: parent
                                text: node.modelData.num
                                textFormat: Text.PlainText
                                color: node.isSel ? Theme.textOnChalk : Theme.textMuted
                                font.family: Theme.fontMono
                                font.pixelSize: node.isSel ? 11 : 9
                                font.weight: node.isSel ? Font.DemiBold : Font.Medium
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (mouse) => {
                                    if (mouse.button === Qt.RightButton) {
                                        root.activeIndex = node.index;
                                        root.triggerSecondary();
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        root.activeIndex = node.index;
                                        root.triggerMiddle();
                                    } else if (node.isSel) {
                                        root.triggerPrimary();
                                    } else {
                                        root.activeIndex = node.index;
                                        root.tuning = false;
                                    }
                                }
                            }
                        }

                        opacity: Math.abs(diff) > halfN ? 0.0 : 1.0
                        Behavior on opacity { NumberAnimation { duration: root.durFast; easing.type: Easing.OutCubic } }
                    }
                }
            } // geo

            // ---- Connector + HUD instrument card ----
            readonly property real hudRightEdge: root.polarX(root.rOuter, 0) - 18
            Item {
                x: hudRightEdge - 10
                y: root.cy
                width: 28; height: 1
                Rectangle { anchors.fill: parent; color: root.tuning ? Theme.accent : Theme.borderSubtle }
                Rectangle {
                    width: 4; height: 4; radius: 2
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.tuning ? Theme.accent : Theme.textMuted
                }
            }

            Rectangle {
                id: hudCard
                width: 248
                height: 138
                x: hudRightEdge - width - 6
                y: root.cy - height / 2
                radius: Theme.cardRadius
                color: Theme.bgPanelGlass
                border.width: 1
                border.color: root.tuning ? Theme.accent : Theme.borderHairline

                // Corner brackets removed: flat glass card matches the rest of the shell

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        Rectangle {
                            width: 6; height: 6
                            radius: 3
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

                    // Continuous progress track (matches Control Center sliders)
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        Rectangle {
                            id: railTrack
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            color: Theme.bgTileAlt
                            Rectangle {
                                width: Math.max(6, railTrack.width * root.activeNormalizedValue)
                                height: parent.height
                                radius: 3
                                color: root.tuning ? Theme.accent : Theme.textSecondary
                                Behavior on width { NumberAnimation { duration: root.durFast; easing.type: Easing.OutCubic } }
                            }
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

                    // Footer meta row: link state + live value
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "LINK"
                            textFormat: Text.PlainText
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.letterSpacing: 0.8
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: Math.round(root.activeNormalizedValue * 100) + "%"
                            textFormat: Text.PlainText
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.letterSpacing: 0.6
                            renderType: Text.NativeRendering
                        }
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
