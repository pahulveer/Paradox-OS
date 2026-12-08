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
    property int selectedIdx: 0
    property bool armed: false
    property int toolSubIdx: 0

    readonly property var modes: [
        { id: "audio",   num: "01", label: "AUDIO",   hint: "Scroll vol · R-click mixer · M-click mute" },
        { id: "media",   num: "02", label: "MEDIA",   hint: "Click play/pause · Arm+scroll prev/next" },
        { id: "windows", num: "03", label: "WINDOWS", hint: "Arm+scroll WS 1–4 · R-click restore last" },
        { id: "display", num: "04", label: "DISPLAY", hint: "Arm+scroll brightness · R-click Play Mode" },
        { id: "tools",   num: "05", label: "TOOLS",   hint: "Click run · Arm+scroll Shot / Pick / Clip" },
        { id: "world",   num: "06", label: "WORLD",   hint: "Click or arm+scroll 5 Paradox Worlds" }
    ]

    readonly property var toolLabels: ["Region Shot", "Color Pick", "Clipboard"]
    readonly property var worlds: ["Moss", "Chronograph", "Sumi", "Vitreous", "Monolith"]

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volPct: sinkAudio ? Math.round(sinkAudio.volume * 100) : 0
    readonly property bool isMuted: sinkAudio ? sinkAudio.muted : false
    readonly property int curWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    readonly property real activeProgress: {
        const id = modes[selectedIdx].id;
        if (id === "audio") return Math.max(0.0, Math.min(1.0, volPct / 100.0));
        if (id === "media") {
            const p = ShellState.mprisPlayer;
            if (p && p.length > 0) return Math.max(0.0, Math.min(1.0, p.position / p.length));
            return ShellState.mediaPlaying ? 0.5 : 0.0;
        }
        if (id === "windows") return curWsId / 4.0;
        if (id === "display") return Math.max(0.0, Math.min(1.0, ShellState.brightness / 100.0));
        if (id === "tools") return (toolSubIdx + 1) / 3.0;
        const wi = worlds.indexOf(ShellState.selectedWorld);
        return ((wi >= 0 ? wi : 0) + 1) / 5.0;
    }

    function activeReadout() {
        const id = modes[selectedIdx].id;
        if (id === "audio") return isMuted ? "MUTED" : (volPct + "% VOL");
        if (id === "media") return ShellState.mediaTitle;
        if (id === "windows") return "WS 0" + curWsId + " · " + ShellState.minimizedWindows.length + " MIN";
        if (id === "display") return ShellState.brightness + "% · " + (ShellState.playMode ? "CALM" : "WORK");
        if (id === "tools") return toolLabels[toolSubIdx];
        return ShellState.selectedWorld;
    }

    function stepValue(delta) {
        if (!armed) {
            selectedIdx = (selectedIdx + (delta > 0 ? 1 : modes.length - 1)) % modes.length;
            return;
        }
        const id = modes[selectedIdx].id;
        if (id === "audio" && sinkAudio) {
            sinkAudio.volume = Math.max(0.0, Math.min(1.5, sinkAudio.volume + (delta > 0 ? 0.05 : -0.05)));
        } else if (id === "media") {
            if (delta > 0) ShellState.mediaNext();
            else ShellState.mediaPrev();
        } else if (id === "windows") {
            const nextWs = ((curWsId - 1 + (delta > 0 ? 1 : 3)) % 4) + 1;
            Hyprland.dispatch("workspace " + nextWs);
        } else if (id === "display") {
            ShellState.setBrightness(ShellState.brightness + (delta > 0 ? 5 : -5));
        } else if (id === "tools") {
            toolSubIdx = (toolSubIdx + (delta > 0 ? 1 : 2)) % 3;
        } else if (id === "world") {
            const wi = worlds.indexOf(ShellState.selectedWorld);
            const nextWi = ((wi >= 0 ? wi : 0) + (delta > 0 ? 1 : 4)) % 5;
            ShellState.selectedWorld = worlds[nextWi];
        }
    }

    function triggerPrimary() {
        const id = modes[selectedIdx].id;
        if (id === "media") {
            ShellState.mediaToggle();
        } else if (id === "tools") {
            ShellState.closeWheel();
            const home = Quickshell.env("HOME");
            if (toolSubIdx === 0) Quickshell.execDetached([home + "/.local/bin/paradox-shot", "region"]);
            else if (toolSubIdx === 1) Quickshell.execDetached([home + "/.local/bin/paradox-pick"]);
            else Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggleClipboard"]);
        } else if (id === "world") {
            const wi = worlds.indexOf(ShellState.selectedWorld);
            ShellState.selectedWorld = worlds[((wi >= 0 ? wi : 0) + 1) % 5];
        } else {
            armed = !armed;
        }
    }

    function triggerSecondary() {
        const id = modes[selectedIdx].id;
        if (id === "audio") {
            ShellState.closeWheel();
            Quickshell.execDetached(["pavucontrol"]);
        } else if (id === "windows") {
            ShellState.restoreLastMinimized();
        } else if (id === "display") {
            ShellState.togglePlayMode();
        } else {
            armed = !armed;
        }
    }

    function triggerMiddle() {
        const id = modes[selectedIdx].id;
        if (id === "audio" && sinkAudio) {
            sinkAudio.muted = !sinkAudio.muted;
        }
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "paradox:wheel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: root.open || slideAnim.running

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Connections {
        target: ShellState
        function onWheelOpenChanged() {
            if (ShellState.wheelOpen) {
                root.armed = false;
                keyTrap.forceActiveFocus();
            }
        }
    }

    // Backdrop dismiss
    Rectangle {
        anchors.fill: parent
        color: Theme.isLight ? "#1810211D" : "#3008120F"
        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: { root.armed = false; ShellState.closeWheel(); }
        }
    }

    // Right-Edge Architectural Command Crown
    Item {
        id: crownRoot
        width: 440
        height: 460
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        opacity: root.open ? 1.0 : 0.0

        transform: Translate {
            x: root.open ? 0 : 280
            Behavior on x {
                NumberAnimation { id: slideAnim; duration: 190; easing.type: Easing.OutCubic }
            }
        }
        Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

        Item {
            id: keyTrap
            focus: true
            Keys.onEscapePressed: { root.armed = false; ShellState.closeWheel(); }
            Keys.onUpPressed: root.stepValue(-1)
            Keys.onDownPressed: root.stepValue(1)
            Keys.onReturnPressed: root.triggerPrimary()
            Keys.onSpacePressed: root.triggerPrimary()
        }

        // Hub center at right edge: (width, height / 2)
        readonly property real hubX: width
        readonly property real hubY: height / 2
        readonly property real outerR: 204
        readonly property real midR: 152

        // Layer 1: Outer Calibration Ring (72 precision ticks + degree labels + segmented progress arc)
        Rectangle {
            x: crownRoot.hubX - crownRoot.outerR
            y: crownRoot.hubY - crownRoot.outerR
            width: crownRoot.outerR * 2
            height: crownRoot.outerR * 2
            radius: crownRoot.outerR
            color: Theme.bgDockGlass
            border.width: 1
            border.color: Theme.borderHairline
        }

        // 72 precision ticks across the 180-deg left semicircle (90..270 deg)
        Repeater {
            model: 72
            delegate: Item {
                required property int index
                readonly property real deg: 90 + (index * (180 / 71))
                readonly property bool isMajor: index % 6 === 0
                readonly property bool isMid: index % 3 === 0
                x: crownRoot.hubX
                y: crownRoot.hubY
                transform: Rotation { angle: deg }

                Rectangle {
                    x: 0
                    y: -(crownRoot.outerR - (isMajor ? 12 : (isMid ? 8 : 5)))
                    width: isMajor ? 1.5 : 1
                    height: isMajor ? 10 : (isMid ? 6 : 4)
                    color: isMajor ? Theme.textMuted : Theme.borderSubtle
                }
            }
        }

        // Subtle engraved degree labels
        Repeater {
            model: [
                { deg: -60, label: "+60°" },
                { deg: -30, label: "+30°" },
                { deg:   0, label: "00°" },
                { deg:  30, label: "-30°" },
                { deg:  60, label: "-60°" }
            ]
            delegate: Text {
                required property var modelData
                readonly property real rad: (180 + modelData.deg) * Math.PI / 180
                readonly property real lr: crownRoot.outerR - 24
                x: crownRoot.hubX + Math.cos(rad) * lr - implicitWidth / 2
                y: crownRoot.hubY + Math.sin(rad) * lr - implicitHeight / 2
                text: modelData.label
                textFormat: Text.PlainText
                color: modelData.deg === 0 ? Theme.accent : Theme.textDim
                font.family: Theme.fontMono
                font.pixelSize: 9
                renderType: Text.NativeRendering
            }
        }

        // Live segmented arc progress indicator along outer rim (QtQuick.Shapes)
        Shape {
            anchors.fill: parent
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.borderHairline
                strokeWidth: 2
                PathAngleArc {
                    centerX: crownRoot.hubX
                    centerY: crownRoot.hubY
                    radiusX: crownRoot.outerR - 2
                    radiusY: crownRoot.outerR - 2
                    startAngle: 120
                    sweepAngle: 120
                }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: root.armed ? Theme.accent : Theme.textBone
                strokeWidth: 3
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: crownRoot.hubX
                    centerY: crownRoot.hubY
                    radiusX: crownRoot.outerR - 2
                    radiusY: crownRoot.outerR - 2
                    startAngle: 120
                    sweepAngle: 120 * root.activeProgress
                }
            }
        }

        // Layer 2: Middle Orbital Mode Ring + 9-o'clock crosshair
        Rectangle {
            x: crownRoot.hubX - crownRoot.midR
            y: crownRoot.hubY - crownRoot.midR
            width: crownRoot.midR * 2
            height: crownRoot.midR * 2
            radius: crownRoot.midR
            color: "transparent"
            border.width: 1
            border.color: root.armed ? Theme.accent : Theme.borderSubtle
        }

        // 9-o'clock vector crosshair
        Rectangle {
            x: crownRoot.hubX - crownRoot.outerR - 6
            y: crownRoot.hubY - 1
            width: 16
            height: 2
            radius: 1
            color: Theme.accent
        }

        // 6 geometric detent nodes spaced radially around the semicircle
        Repeater {
            model: root.modes
            delegate: Rectangle {
                id: detentNode
                required property var modelData
                required property int index
                readonly property bool isSel: root.selectedIdx === index
                readonly property real relDeg: (index - root.selectedIdx) * 22
                readonly property real rad: (180 + relDeg) * Math.PI / 180
                x: crownRoot.hubX + Math.cos(rad) * crownRoot.midR - width / 2
                y: crownRoot.hubY + Math.sin(rad) * crownRoot.midR - height / 2
                width: isSel ? 34 : 26
                height: isSel ? 34 : 26
                radius: isSel ? 17 : 13
                color: isSel ? (root.armed ? Theme.accent : Theme.surfaceChalkBright) : Theme.bgTile
                border.width: 1
                border.color: isSel ? Theme.accent : Theme.borderHairline
                visible: Math.abs(relDeg) <= 78

                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Text {
                    anchors.centerIn: parent
                    text: detentNode.modelData.num
                    textFormat: Text.PlainText
                    color: detentNode.isSel ? Theme.textOnChalk : Theme.textMuted
                    font.family: Theme.fontMono
                    font.pixelSize: detentNode.isSel ? 11 : 9
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedIdx = detentNode.index;
                        root.armed = false;
                    }
                }
            }
        }

        // Layer 3: Inner Chamfered Geometric HUD Card docked to 9-o'clock
        Rectangle {
            id: hudCard
            x: crownRoot.hubX - crownRoot.outerR - 216
            y: crownRoot.hubY - 62
            width: 198
            height: 124
            radius: Theme.cardRadius
            color: Theme.bgPanelGlass
            border.width: 1
            border.color: root.armed ? Theme.accent : Theme.borderSubtle

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle {
                        width: 6; height: 6; radius: 3
                        color: root.armed ? Theme.accent : Theme.textMuted
                    }
                    Text {
                        text: root.modes[root.selectedIdx].num + " · " + root.modes[root.selectedIdx].label
                        textFormat: Text.PlainText
                        color: root.armed ? Theme.accent : Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1.0
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: root.armed
                        text: "ARMED"
                        textFormat: Text.PlainText
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        renderType: Text.NativeRendering
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.activeReadout()
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.textBone
                    font.family: Theme.fontUI
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: root.modes[root.selectedIdx].hint
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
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
                onWheel: (wheel) => {
                    root.stepValue(wheel.angleDelta.y > 0 ? 1 : -1);
                }
            }
        }

        // Scroll anywhere on the Crown ring
        MouseArea {
            x: crownRoot.hubX - crownRoot.outerR
            y: crownRoot.hubY - crownRoot.outerR
            width: crownRoot.outerR
            height: crownRoot.outerR * 2
            z: -1
            onWheel: (wheel) => {
                root.stepValue(wheel.angleDelta.y > 0 ? 1 : -1);
            }
        }
    }
}
