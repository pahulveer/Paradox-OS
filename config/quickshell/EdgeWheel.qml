import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    property bool open: ShellState.wheelOpen
    property int selectedIdx: 0
    property bool armed: false
    property int windowTargetWs: 2
    property int launchSubIdx: 0
    property int sessionSubIdx: 0
    property bool captureFullScreen: false

    // Repurposed Non-Control-Center Crown Modes (Spaces, Focus, Capture, Window, Launch, Session, Media)
    readonly property var modes: [
        { id: "spaces",  num: "01", label: "Spaces",  icon: "spaces",       hint: "Arm & scroll workspaces 1–4" },
        { id: "focus",   num: "02", label: "Focus",   icon: "moon",         hint: "Start/pause flow or tune mins" },
        { id: "capture", num: "03", label: "Capture", icon: "capture",      hint: "Region snip or full screen" },
        { id: "window",  num: "04", label: "Window",  icon: "window",       hint: "Move focused app to space" },
        { id: "launch",  num: "05", label: "Launch",  icon: "paradox-grid", hint: "Apps, Terminal, Files, Settings" },
        { id: "session", num: "06", label: "Session", icon: "power",        hint: "Lock, Suspend or Power guard" },
        { id: "media",   num: "07", label: "Media",   icon: "play",         hint: "Play/pause · Tune for prev/next" }
    ]

    readonly property int curWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property string launchTargetName: ["Search", "Terminal", "Files", "Settings"][launchSubIdx]
    readonly property string sessionTargetName: ["Session", "Lock now", "Suspend", "Settings"][sessionSubIdx]

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "paradox:wheel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: root.open || bezelAnim.running

    IpcHandler {
        target: "wheel"
        function toggle(): void {
            root.armed = false;
            ShellState.toggleWheel();
        }
        function close(): void {
            root.armed = false;
            ShellState.closeWheel();
        }
        function selectIndex(i: int): void {
            root.selectedIdx = Math.max(0, Math.min(root.modes.length - 1, i));
            root.armed = false;
        }
        function setArmed(a: bool): void { root.armed = a; }
        function step(d: int): void { root.stepValue(d); }
    }

    Connections {
        target: ShellState
        function onWheelOpenChanged() {
            if (ShellState.wheelOpen) {
                root.armed = false;
                keyTrap.forceActiveFocus();
                bezelCanvas.requestPaint();
            }
        }
        function onAccentIdChanged() { bezelCanvas.requestPaint(); }
        function onThemeModeChanged() { bezelCanvas.requestPaint(); }
    }

    onArmedChanged: bezelCanvas.requestPaint()
    onSelectedIdxChanged: bezelCanvas.requestPaint()

    function activeReadout() {
        const m = modes[selectedIdx].id;
        if (m === "spaces") {
            const name = ShellState.workspaceNames[curWsId] || "Space";
            return "WS 0" + curWsId + " · " + name;
        }
        if (m === "focus") {
            return ShellState.focusRunning ? (ShellState.focusFormatted + " ACTIVE") : (ShellState.focusDurationMins + " MIN IDLE");
        }
        if (m === "capture") return captureFullScreen ? "Full screen" : "Select region";
        if (m === "window") return "Move → WS 0" + windowTargetWs;
        if (m === "launch") return "Open · " + launchTargetName;
        if (m === "media") return ShellState.mediaTitle;
        return sessionTargetName;
    }

    function activeActionText() {
        const m = modes[selectedIdx].id;
        if (m === "spaces") return root.armed ? "Spaces UI" : "Tune WS";
        if (m === "focus") return ShellState.focusRunning ? "Pause" : "Start";
        if (m === "capture") return "Snap now";
        if (m === "window") return "Move app";
        if (m === "launch") return "Open";
        if (m === "media") return ShellState.hasMediaPlayer ? (ShellState.mediaPlaying ? "Pause" : "Play") : "Idle";
        return "Trigger";
    }

    function stepValue(delta) {
        const m = modes[selectedIdx].id;
        if (m === "spaces") {
            const nextWs = Math.max(1, Math.min(4, curWsId + (delta > 0 ? 1 : -1)));
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + nextWs + " })");
        } else if (m === "focus") {
            const presets = [15, 25, 45, 50, 60, 90];
            let idx = presets.indexOf(ShellState.focusDurationMins);
            if (idx < 0) idx = 3;
            idx = Math.max(0, Math.min(presets.length - 1, idx + (delta > 0 ? 1 : -1)));
            ShellState.setFocusMinutes(presets[idx]);
        } else if (m === "capture") {
            captureFullScreen = !captureFullScreen;
        } else if (m === "window") {
            windowTargetWs = ((windowTargetWs - 1 + (delta > 0 ? 1 : 3)) % 4) + 1;
        } else if (m === "launch") {
            launchSubIdx = (launchSubIdx + (delta > 0 ? 1 : 3)) % 4;
        } else if (m === "media") {
            if (delta > 0) ShellState.mediaNext();
            else ShellState.mediaPrev();
        } else if (m === "session") {
            sessionSubIdx = (sessionSubIdx + (delta > 0 ? 1 : 3)) % 4;
        }
    }

    function executeCurrent() {
        const m = modes[selectedIdx].id;
        if (m === "spaces") {
            if (!root.armed) {
                root.armed = true;
            } else {
                ShellState.closeWheel();
                ShellState.toggleSpaces();
            }
        } else if (m === "focus") {
            ShellState.toggleFocus();
        } else if (m === "capture") {
            ShellState.captureScreenshot(captureFullScreen);
        } else if (m === "window") {
            Hyprland.dispatch("hl.dsp.window.move({ workspace = " + windowTargetWs + " })");
            ShellState.pushNotification("Window", "Moved active window", "Sent to Space 0" + windowTargetWs);
            ShellState.closeWheel();
        } else if (m === "launch") {
            ShellState.closeWheel();
            if (launchSubIdx === 0) ShellState.toggleLauncher("");
            else if (launchSubIdx === 1) Quickshell.execDetached(["foot"]);
            else if (launchSubIdx === 2) ShellState.toggleLauncher("files");
            else ShellState.openSettings("Appearance");
        } else if (m === "media") {
            ShellState.mediaToggle();
        } else if (m === "session") {
            ShellState.closeWheel();
            if (sessionSubIdx === 0) ShellState.toggleSession();
            else if (sessionSubIdx === 1) ShellState.lock();
            else if (sessionSubIdx === 2) Quickshell.execDetached(["systemctl", "suspend"]);
            else ShellState.openSettings("Overview");
        }
    }

    Item {
        id: keyTrap
        anchors.fill: parent
        Keys.onEscapePressed: {
            if (root.armed) root.armed = false;
            else ShellState.closeWheel();
        }
        Keys.onUpPressed: root.armed ? root.stepValue(1) : root.selectedIdx = (root.selectedIdx + root.modes.length - 1) % root.modes.length
        Keys.onDownPressed: root.armed ? root.stepValue(-1) : root.selectedIdx = (root.selectedIdx + 1) % root.modes.length
        Keys.onLeftPressed: root.stepValue(-1)
        Keys.onRightPressed: root.stepValue(1)
        Keys.onReturnPressed: root.executeCurrent()
        Keys.onEnterPressed: root.executeCurrent()
    }

    // Dismiss backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#2010211D" : "#3E08120F"
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Theme.animMid } }
        MouseArea {
            anchors.fill: parent
            onClicked: { root.armed = false; ShellState.closeWheel(); }
        }
    }

    // Right-Edge Side-Popping Vernier Command Crown
    Item {
        id: assembly
        width: 410
        height: 380
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right

        transform: Translate {
            x: root.open ? 0 : 410
            Behavior on x {
                NumberAnimation { id: bezelAnim; duration: Theme.animMid; easing.type: Easing.OutCubic }
            }
        }

        // Scroll anywhere on crown assembly
        WheelHandler {
            onWheel: event => {
                const dir = event.angleDelta.y > 0 ? 1 : -1;
                if (root.armed) {
                    root.stepValue(dir);
                } else {
                    root.selectedIdx = (root.selectedIdx - dir + root.modes.length) % root.modes.length;
                }
            }
        }

        // Rotating Calibrated Moss/Chalk Vernier Crown (pivoted at right edge x=410, cy=190)
        Item {
            id: bezel
            width: 360
            height: 360
            x: 230
            y: 10
            rotation: -root.selectedIdx * 24
            Behavior on rotation {
                NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic }
            }

            Canvas {
                id: bezelCanvas
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const cx = width / 2;
                    const cy = height / 2;

                    // Outer dark moss disc matching Figma panel_7 radial ring
                    ctx.beginPath();
                    ctx.arc(cx, cy, 174, 0, Math.PI * 2);
                    ctx.fillStyle = Theme.isLight ? "rgba(243, 239, 224, 0.96)" : "rgba(27, 48, 40, 0.96)";
                    ctx.fill();
                    ctx.lineWidth = 1.2;
                    ctx.strokeStyle = root.armed
                        ? Theme.accentCoral.toString()
                        : (Theme.isLight ? "rgba(29, 48, 41, 0.22)" : "rgba(234, 230, 210, 0.22)");
                    ctx.stroke();

                    // Outer orbital calibration ring
                    ctx.beginPath();
                    ctx.arc(cx, cy, 154, 0, Math.PI * 2);
                    ctx.lineWidth = 1;
                    ctx.strokeStyle = Theme.isLight ? "rgba(29, 48, 41, 0.14)" : "rgba(234, 230, 210, 0.12)";
                    ctx.stroke();

                    // Active Pistachio/Coral highlighted rim arc near 9-o'clock index needle
                    ctx.beginPath();
                    ctx.arc(cx, cy, 170, Math.PI - 0.34, Math.PI + 0.34);
                    ctx.lineWidth = 3.5;
                    ctx.lineCap = "round";
                    ctx.strokeStyle = root.armed ? Theme.accentCoral.toString() : Theme.accent.toString();
                    ctx.stroke();

                    // Inner ring
                    ctx.beginPath();
                    ctx.arc(cx, cy, 108, 0, Math.PI * 2);
                    ctx.lineWidth = 1;
                    ctx.strokeStyle = Theme.isLight ? "rgba(29, 48, 41, 0.14)" : "rgba(234, 230, 210, 0.14)";
                    ctx.stroke();

                    // Precision vernier ticks (60 around dial)
                    for (let i = 0; i < 60; i++) {
                        const ang = (i * 6) * Math.PI / 180;
                        const major = (i % 5 === 0);
                        const r1 = major ? 136 : 146;
                        const r2 = 162;
                        ctx.beginPath();
                        ctx.moveTo(cx + Math.cos(ang) * r1, cy + Math.sin(ang) * r1);
                        ctx.lineTo(cx + Math.cos(ang) * r2, cy + Math.sin(ang) * r2);
                        ctx.lineWidth = major ? 2 : 0.9;
                        ctx.strokeStyle = major
                            ? (Theme.isLight ? "rgba(29, 48, 41, 0.55)" : "rgba(238, 233, 214, 0.55)")
                            : (Theme.isLight ? "rgba(29, 48, 41, 0.18)" : "rgba(238, 233, 214, 0.18)");
                        ctx.stroke();
                    }

                    // Minimalist Paradox Delta emblem in center-left rim
                    ctx.beginPath();
                    ctx.arc(cx, cy, 56, 0, Math.PI * 2);
                    ctx.fillStyle = Theme.isLight ? "rgba(225, 219, 198, 0.9)" : "rgba(22, 38, 32, 0.92)";
                    ctx.fill();
                    ctx.lineWidth = 1;
                    ctx.strokeStyle = Theme.isLight ? "rgba(29, 48, 41, 0.2)" : "rgba(200, 232, 188, 0.25)";
                    ctx.stroke();
                }
            }
        }

        // Clickable Arc Quick-Pills fanning gently down the left crescent of the crown
        Repeater {
            model: root.modes
            delegate: Rectangle {
                id: arcNode
                required property var modelData
                required property int index
                // Spread from top-left (234°) down to bottom-left (126°) around center (410, 190)
                readonly property real angleRad: (234 - index * 18) * Math.PI / 180
                readonly property real orbitR: 158
                readonly property bool isSelected: root.selectedIdx === index
                x: 410 + Math.cos(angleRad) * orbitR - width / 2
                y: 190 + Math.sin(angleRad) * orbitR - height / 2
                width: 30
                height: 30
                radius: 15
                color: isSelected
                    ? (root.armed ? Theme.accentCoral : Theme.accent)
                    : (arcM.containsMouse ? Theme.bgTileHover : Theme.bgTile)
                border.width: 1
                border.color: isSelected ? "transparent" : Theme.borderHairline
                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                SvgIcon {
                    anchors.centerIn: parent
                    name: arcNode.modelData.id === "media"
                        ? (ShellState.mediaPlaying ? "pause" : "play")
                        : arcNode.modelData.icon
                    size: 13
                    color: arcNode.isSelected ? Theme.textOnAccent : Theme.textSecondary
                }

                MouseArea {
                    id: arcM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.selectedIdx === arcNode.index) {
                            root.executeCurrent();
                        } else {
                            root.selectedIdx = arcNode.index;
                            root.armed = false;
                        }
                    }
                }
            }
        }

        // Fixed 9-o'clock index needle pointing cleanly to the Readout Card
        Rectangle {
            width: 18
            height: 2
            radius: 1
            x: 214
            y: 189
            color: root.armed ? Theme.accentCoral : Theme.accent
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
        }

        // Docked Horizontal Crown Command Card
        Rectangle {
            id: readoutCard
            width: 210
            height: cardCol.implicitHeight + 24
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            radius: Theme.cardRadius
            color: Theme.bgPanelGlass
            border.width: 1
            border.color: root.armed ? Theme.accentCoral : Theme.borderStrong

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: cardCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.modes[root.selectedIdx].num + " · CROWN"
                        color: root.armed ? Theme.accentCoral : Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        font.letterSpacing: 0.9
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        height: 18
                        width: modeTag.implicitWidth + 10
                        radius: 9
                        color: root.armed ? Theme.accentCoralSoft : Theme.bgTile
                        Text {
                            id: modeTag
                            anchors.centerIn: parent
                            text: root.armed ? "TUNING" : "SELECT"
                            color: root.armed ? Theme.accentCoral : Theme.textMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 8
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Text {
                    text: root.modes[root.selectedIdx].label
                    color: Theme.textMuted
                    font.family: Theme.fontUI
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: root.activeReadout()
                    color: Theme.textBone
                    font.family: Theme.fontUI
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: root.modes[root.selectedIdx].hint
                    color: Theme.textDim
                    font.family: Theme.fontUI
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 14
                        color: actBtnM.containsMouse ? Theme.accentSoft : Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: root.activeActionText()
                            color: Theme.textOnAccent
                            font.family: Theme.fontUI
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: actBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.executeCurrent()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 28
                        radius: 14
                        color: armBtnM.containsMouse ? Theme.bgTileHover : Theme.bgTile
                        border.width: 1
                        border.color: root.armed ? Theme.accentCoral : Theme.borderHairline
                        Text {
                            anchors.centerIn: parent
                            text: root.armed ? "Done" : "Tune"
                            color: Theme.textSecondary
                            font.family: Theme.fontUI
                            font.pixelSize: 10
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: armBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.armed = !root.armed
                        }
                    }
                }
            }
        }
    }
}
