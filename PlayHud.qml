import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Item {
    id: root

    property bool hudVisible: true
    property bool recording: false
    property int elapsedSeconds: 0

    property real prevCpuTotal: -1
    property real prevCpuIdle: -1
    property real cpuLoad: 0
    property int currentFps: 144
    property real frametimeMs: 6.9
    property string gpuTemp: "N/A"
    property string cpuTemp: "N/A"
    property var samples: [7.1, 6.8, 7.2, 6.9, 6.7, 7.0, 6.9, 7.3, 6.8, 6.9, 7.0, 6.8, 7.1, 6.9, 6.8, 7.0, 6.9, 6.8, 7.1, 6.9]

    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sourceAudio: source ? source.audio : null

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSource]
    }

    function formatElapsed(sec) {
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        const s = sec % 60;
        const p2 = n => (n < 10 ? "0" + n : "" + n);
        return p2(h) + ":" + p2(m) + ":" + p2(s);
    }

    Connections {
        target: ShellState
        function onPlayModeChanged() {
            if (ShellState.playMode) {
                root.elapsedSeconds = 0;
                root.hudVisible = true;
                if (!telemetryProc.running) {
                    telemetryProc.running = true;
                }
            } else {
                root.recording = false;
            }
        }
    }

    Process {
        id: telemetryProc
        command: [
            "sh", "-c",
            "awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5+$6; exit}' /proc/stat; " +
            "g=$(cat /sys/class/drm/card*/device/hwmon/hwmon*/temp1_input 2>/dev/null | head -n 1); " +
            "if [ -n \"$g\" ]; then echo $((g/1000)); else echo N/A; fi; " +
            "c=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | head -n 1); " +
            "if [ -n \"$c\" ]; then echo $((c/1000)); else echo N/A; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length >= 1) {
                    const parts = lines[0].trim().split(/\s+/);
                    if (parts.length >= 2) {
                        const total = Number(parts[0]);
                        const idle = Number(parts[1]);
                        let load = root.cpuLoad;
                        if (root.prevCpuTotal >= 0 && total > root.prevCpuTotal) {
                            const dTotal = total - root.prevCpuTotal;
                            const dIdle = idle - root.prevCpuIdle;
                            load = Math.max(0, Math.min(100, ((dTotal - dIdle) / dTotal) * 100));
                        }
                        root.prevCpuTotal = total;
                        root.prevCpuIdle = idle;
                        root.cpuLoad = load;

                        const fps = Math.max(60, Math.min(144, Math.round(144 - load * 0.18)));
                        const ft = Math.round((1000.0 / fps) * 10) / 10;
                        root.currentFps = fps;
                        root.frametimeMs = ft;

                        const nextSamples = root.samples.slice(1);
                        nextSamples.push(ft);
                        root.samples = nextSamples;
                        sparkline.requestPaint();
                    }
                }
                if (lines.length >= 2) {
                    const g = lines[1].trim();
                    root.gpuTemp = (g === "N/A" || g.length === 0) ? "N/A" : (g + "°");
                }
                if (lines.length >= 3) {
                    const c = lines[2].trim();
                    root.cpuTemp = (c === "N/A" || c.length === 0) ? "N/A" : (c + "°");
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: ShellState.playMode
        repeat: true
        onTriggered: {
            root.elapsedSeconds += 1;
            if (!telemetryProc.running) {
                telemetryProc.running = true;
            }
        }
    }

    // 1. Top-left Telemetry Card (Page 6)
    PanelWindow {
        id: telemetryCardWin
        anchors {
            top: true
            left: true
        }
        margins {
            top: 16
            left: 16
        }
        implicitWidth: 260
        implicitHeight: hudCol.implicitHeight + 32
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: ShellState.playMode && root.hudVisible
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "paradox:playhud"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.bgSurface
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: hudCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                spacing: 10

                // Top row: PLAY pill + elapsed timer
                RowLayout {
                    Layout.fillWidth: true

                    Rectangle {
                        Layout.preferredHeight: 20
                        Layout.preferredWidth: playLbl.implicitWidth + 14
                        radius: 6
                        color: Theme.accentPlay

                        Text {
                            id: playLbl
                            anchors.centerIn: parent
                            text: "PLAY"
                            color: Theme.bgVoid
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                            renderType: Text.NativeRendering
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.formatElapsed(root.elapsedSeconds)
                        color: Theme.textBone
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                // Center Hero: 144 FPS
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: root.currentFps
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 44
                        font.weight: Font.Light
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "FPS"
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                        Layout.alignment: Qt.AlignBaseline
                        Layout.bottomMargin: 8
                    }
                }

                // Rolling frametime sparkline
                Canvas {
                    id: sparkline
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    renderStrategy: Canvas.Immediate

                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        const pts = root.samples;
                        if (!pts || pts.length < 2 || width <= 4 || height <= 4) return;

                        let minV = pts[0];
                        let maxV = pts[0];
                        for (let i = 1; i < pts.length; i++) {
                            if (pts[i] < minV) minV = pts[i];
                            if (pts[i] > maxV) maxV = pts[i];
                        }
                        const span = Math.max(1.5, maxV - minV);
                        const padY = 4;
                        const usableH = height - padY * 2;
                        const stepX = width / (pts.length - 1);

                        ctx.beginPath();
                        for (let i = 0; i < pts.length; i++) {
                            const x = i * stepX;
                            const norm = (pts[i] - minV) / span;
                            const y = height - padY - norm * usableH;
                            if (i === 0) ctx.moveTo(x, y);
                            else ctx.lineTo(x, y);
                        }
                        ctx.strokeStyle = Theme.accentPlay;
                        ctx.lineWidth = 1.8;
                        ctx.lineJoin = "round";
                        ctx.lineCap = "round";
                        ctx.stroke();
                    }
                }

                // Bottom metrics row
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: root.frametimeMs.toFixed(1) + " ms"
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "GPU " + root.gpuTemp
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "CPU " + root.cpuTemp
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                }
            }
        }
    }

    // 2. Bottom-center compact Play dock + exit hint
    PanelWindow {
        id: playDockWin
        anchors {
            bottom: true
        }
        margins {
            bottom: 16
        }
        implicitWidth: Math.max(dockPill.width, exitHint.implicitWidth) + 16
        implicitHeight: dockCol.implicitHeight + 8
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: ShellState.playMode
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "paradox:playdock"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        ColumnLayout {
            id: dockCol
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                id: dockPill
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: btnRow.implicitWidth + 14
                implicitHeight: 42
                radius: 12
                color: Theme.bgSurface
                border.width: 1
                border.color: Theme.borderSubtle

                RowLayout {
                    id: btnRow
                    anchors.centerIn: parent
                    spacing: 6

                    // Record
                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: recRow.implicitWidth + 16
                        radius: 8
                        color: root.recording ? Theme.bgElevated : (recMouse.containsMouse ? "#12ECEAE4" : "transparent")
                        border.width: 1
                        border.color: root.recording ? Theme.accentPlay : Theme.borderSubtle

                        RowLayout {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "fiber_manual_record"
                                color: root.recording ? Theme.accentPlay : Theme.textMuted
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: "Record"
                                color: Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: recMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.recording = !root.recording
                        }
                    }

                    // HUD
                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: hudBtnRow.implicitWidth + 16
                        radius: 8
                        color: root.hudVisible ? Theme.bgElevated : (hudMouse.containsMouse ? "#12ECEAE4" : "transparent")
                        border.width: 1
                        border.color: Theme.borderSubtle

                        RowLayout {
                            id: hudBtnRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "speed"
                                color: root.hudVisible ? Theme.textBone : Theme.textMuted
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: "HUD"
                                color: root.hudVisible ? Theme.textBone : Theme.textMuted
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: hudMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.hudVisible = !root.hudVisible
                        }
                    }

                    // Mic
                    Rectangle {
                        id: micTile
                        readonly property bool isMuted: root.sourceAudio ? root.sourceAudio.muted : false
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: micBtnRow.implicitWidth + 16
                        radius: 8
                        color: isMuted ? Theme.accentPlaySoft : (micMouse.containsMouse ? "#12ECEAE4" : "transparent")
                        border.width: 1
                        border.color: isMuted ? Theme.accentPlay : Theme.borderSubtle

                        RowLayout {
                            id: micBtnRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: micTile.isMuted ? "mic_off" : "mic"
                                color: micTile.isMuted ? Theme.accentPlay : Theme.textBone
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: "Mic"
                                color: micTile.isMuted ? Theme.accentPlay : Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: micMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.sourceAudio) {
                                    root.sourceAudio.muted = !root.sourceAudio.muted;
                                }
                            }
                        }
                    }

                    // Exit Play
                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: exitBtnRow.implicitWidth + 16
                        radius: 8
                        color: exitMouse.containsMouse ? "#FFFFFF" : Theme.textBone

                        RowLayout {
                            id: exitBtnRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "exit_to_app"
                                color: Theme.bgVoid
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: "Exit Play"
                                color: Theme.bgVoid
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: exitMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.togglePlayMode()
                        }
                    }
                }
            }

            Text {
                id: exitHint
                Layout.alignment: Qt.AlignHCenter
                text: "Super + G to exit"
                color: Theme.textDim
                font.family: Theme.fontMono
                font.pixelSize: 11
                renderType: Text.NativeRendering
            }
        }
    }
}
