import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
    }

    margins {
        top: 52
        bottom: 38
        left: 82
    }

    implicitWidth: 736
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "paradox:home"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int activeWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property bool hasWindowOnActiveWs: {
        const vals = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : [];
        for (let i = 0; i < vals.length; i++) {
            const tl = vals[i];
            if (!tl) continue;
            const wsId = tl.workspace ? tl.workspace.id : -1;
            if (wsId === root.activeWsId) return true;
        }
        return false;
    }

    readonly property bool overlayCoveringHome: ShellState.launcherOpen || ShellState.spacesOpen || ShellState.settingsOpen || ShellState.sessionOpen
    visible: !ShellState.playMode && !ShellState.locked && ShellState.widgetsVisible && !overlayCoveringHome && !hasWindowOnActiveWs

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Trigger CPU gauge repaint when cpuPercent changes
    Connections {
        target: ShellState
        function onCpuPercentChanged() { cpuGauge.requestPaint(); }
        function onFocusSecondsLeftChanged() { focusGauge.requestPaint(); }
        function onAccentIdChanged() { cpuGauge.requestPaint(); focusGauge.requestPaint(); }
        function onThemeModeChanged() { cpuGauge.requestPaint(); focusGauge.requestPaint(); }
    }

    // Editorial Clock & Mantra Block
    ColumnLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 68
        anchors.leftMargin: 6
        spacing: 6

        Text {
            text: Qt.formatDateTime(clock.date, "dddd, dd MMMM")
            color: Theme.textSecondary
            font.family: Theme.fontUI
            font.pixelSize: 13
            font.weight: Font.Normal
            renderType: Text.NativeRendering
        }

        Text {
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.textBone
            font.family: Theme.fontDisplay
            font.pixelSize: 68
            font.weight: Font.Light
            font.letterSpacing: -1.5
            renderType: Text.NativeRendering
        }

        Text {
            text: "A little order. A little paradox."
            color: Theme.textMuted
            font.family: Theme.fontUI
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }
    }

    // Bottom-Left 3-Card Home Strip (Media Chalk Card + Focus Session Card + System Pulse Card)
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.bottomMargin: 4
        anchors.leftMargin: 6
        spacing: 12

        // Card 1: Active Media (Primary Warm Chalk Light Surface)
        Rectangle {
            Layout.preferredWidth: 266
            Layout.preferredHeight: 144
            radius: Theme.cardRadius
            color: Theme.surfaceChalk
            border.width: Theme.borderWidth
            border.color: Theme.borderHairline

            Rectangle {
                visible: Theme.specularRim
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: Theme.cardRadius; anchors.rightMargin: Theme.cardRadius
                height: 1; color: Theme.specularColor
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "IN THE FLOW"
                        color: Theme.textMutedOnChalk
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1.0
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: ShellState.hasMediaPlayer ? (ShellState.mediaPlaying ? "Playing" : "Paused") : "Idle"
                        color: Theme.textMutedOnChalk
                        font.family: Theme.fontUI
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }

                // Artwork + Title/Artist
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 8
                        clip: true
                        color: "#1B3028"
                        Image {
                            anchors.fill: parent
                            source: ShellState.mediaArtSource
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: ShellState.mediaTitle
                            color: Theme.textOnChalk
                            font.family: Theme.fontUI
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                        Text {
                            Layout.fillWidth: true
                            text: ShellState.mediaArtist
                            color: Theme.textMutedOnChalk
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                // Time + Explicit Playback Controls
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: ShellState.formatDuration(ShellState.mediaElapsedSec) + " / " + ShellState.formatDuration(ShellState.mediaLengthSec)
                        color: Theme.textMutedOnChalk
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 24; height: 24; radius: Math.min(12, Theme.capsuleRadius)
                        opacity: ShellState.mediaCanPrev ? 1.0 : 0.4
                        color: prevM.containsMouse && ShellState.mediaCanPrev ? "#181D3029" : "transparent"
                        SvgIcon { anchors.centerIn: parent; name: "prev"; size: 12; color: Theme.textOnChalk }
                        MouseArea { id: prevM; anchors.fill: parent; hoverEnabled: true; enabled: ShellState.mediaCanPrev; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: ShellState.mediaPrev() }
                    }

                    Rectangle {
                        width: 28; height: 28; radius: Math.min(14, Theme.capsuleRadius)
                        opacity: ShellState.mediaCanToggle ? 1.0 : 0.45
                        color: playM.containsMouse && ShellState.mediaCanToggle ? "#241D3029" : "#121D3029"
                        border.width: Theme.borderWidth
                        border.color: "#441D3029"
                        SvgIcon { anchors.centerIn: parent; name: ShellState.mediaPlaying ? "pause" : "play"; size: 12; color: Theme.textOnChalk }
                        MouseArea { id: playM; anchors.fill: parent; hoverEnabled: true; enabled: ShellState.mediaCanToggle; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: ShellState.mediaToggle() }
                    }

                    Rectangle {
                        width: 24; height: 24; radius: Math.min(12, Theme.capsuleRadius)
                        opacity: ShellState.mediaCanNext ? 1.0 : 0.4
                        color: nextM.containsMouse && ShellState.mediaCanNext ? "#181D3029" : "transparent"
                        SvgIcon { anchors.centerIn: parent; name: "next"; size: 12; color: Theme.textOnChalk }
                        MouseArea { id: nextM; anchors.fill: parent; hoverEnabled: true; enabled: ShellState.mediaCanNext; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: ShellState.mediaNext() }
                    }
                }
            }
        }

        // Card 2: Focus Session Card (Moss Surface + 50m Dial + Pistachio CTA)
        Rectangle {
            Layout.preferredWidth: 214
            Layout.preferredHeight: 144
            radius: Theme.cardRadius
            color: Theme.bgDockGlass
            border.width: Theme.borderWidth
            border.color: ShellState.focusRunning ? Theme.accent : Theme.borderHairline

            Rectangle {
                visible: Theme.specularRim
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: Theme.cardRadius; anchors.rightMargin: Theme.cardRadius
                height: 1; color: Theme.specularColor
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    spacing: 6
                    SvgIcon { name: "moon"; size: 12; color: ShellState.focusRunning ? Theme.accent : Theme.textMuted }
                    Text {
                        text: ShellState.focusRunning ? "FOCUS ACTIVE" : "FOCUS SESSION"
                        color: ShellState.focusRunning ? Theme.accent : Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 0.9
                        renderType: Text.NativeRendering
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: ShellState.focusRunning ? ShellState.focusFormatted : "Make room\nfor one thing."
                        color: Theme.textBone
                        font.family: ShellState.focusRunning ? Theme.fontMono : Theme.fontUI
                        font.pixelSize: ShellState.focusRunning ? 22 : 14
                        font.weight: Font.Medium
                        lineHeight: 1.15
                        renderType: Text.NativeRendering
                    }

                    // Mini ticked countdown ring
                    Item {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44

                        Canvas {
                            id: focusGauge
                            anchors.fill: parent
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const cx = width / 2, cy = height / 2, r = 19;
                                for (let i = 0; i < 20; i++) {
                                    const a = (i * 18 - 90) * Math.PI / 180;
                                    ctx.beginPath();
                                    ctx.moveTo(cx + Math.cos(a) * (r - 2.5), cy + Math.sin(a) * (r - 2.5));
                                    ctx.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                                    ctx.lineWidth = (i % 5 === 0) ? 1.4 : 0.9;
                                    ctx.strokeStyle = Theme.isLight ? "rgba(29,48,41,0.3)" : "rgba(238,233,214,0.28)";
                                    ctx.stroke();
                                }
                                if (ShellState.focusRunning) {
                                    const total = Math.max(1, ShellState.focusDurationMins * 60);
                                    const pct = ShellState.focusSecondsLeft / total;
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r - 4.5, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * pct);
                                    ctx.strokeStyle = Theme.accent;
                                    ctx.lineWidth = 2.2;
                                    ctx.lineCap = "round";
                                    ctx.stroke();
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: ShellState.focusRunning ? Math.ceil(ShellState.focusSecondsLeft / 60) : ShellState.focusDurationMins
                            color: Theme.textBone
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: Math.min(15, Theme.capsuleRadius)
                        color: ShellState.focusRunning
                            ? (focusCtaMouse.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt)
                            : (focusCtaMouse.containsMouse ? Theme.accentSoft : Theme.accent)
                        border.width: ShellState.focusRunning ? 1 : 0
                        border.color: Theme.accent
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        Text {
                            anchors.centerIn: parent
                            text: ShellState.focusRunning ? "Pause session" : ("Start " + ShellState.focusDurationMins + " minutes  →")
                            color: ShellState.focusRunning ? Theme.textBone : Theme.textOnAccent
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: focusCtaMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleFocus()
                        }
                    }

                    Rectangle {
                        visible: ShellState.focusRunning || ShellState.focusSecondsLeft < ShellState.focusDurationMins * 60
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: Math.min(15, Theme.capsuleRadius)
                        color: resetMouse.containsMouse ? Theme.bgTileHover : Theme.bgTile
                        SvgIcon { anchors.centerIn: parent; name: "restart"; size: 13; color: Theme.textSecondary }
                        MouseArea { id: resetMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetFocus() }
                    }
                }
            }
        }

        // Card 3: System Pulse (CPU + RAM + Radial Gauge + Host Spec)
        Rectangle {
            Layout.preferredWidth: 214
            Layout.preferredHeight: 144
            radius: Theme.cardRadius
            color: Theme.bgDockGlass
            border.width: Theme.borderWidth
            border.color: Theme.borderHairline

            Rectangle {
                visible: Theme.specularRim
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: Theme.cardRadius; anchors.rightMargin: Theme.cardRadius
                height: 1; color: Theme.specularColor
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                Text {
                    text: "SYSTEM PULSE"
                    color: Theme.textMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.letterSpacing: 0.9
                    renderType: Text.NativeRendering
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.preferredWidth: 56
                        spacing: 1
                        Text {
                            text: Math.round(ShellState.cpuPercent) + "%"
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 20
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                        Text {
                            text: "CPU"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            renderType: Text.NativeRendering
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 88
                        spacing: 1
                        Text {
                            text: ShellState.ramUsedGb
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 20
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                        Text {
                            text: "RAM"
                            color: Theme.textDim
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            renderType: Text.NativeRendering
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Circular Radial Gauge
                    Item {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44

                        Canvas {
                            id: cpuGauge
                            anchors.fill: parent
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const cx = width / 2, cy = height / 2, r = 19;
                                for (let i = 0; i < 24; i++) {
                                    const a = (i * 15 - 90) * Math.PI / 180;
                                    ctx.beginPath();
                                    ctx.moveTo(cx + Math.cos(a) * (r - 2), cy + Math.sin(a) * (r - 2));
                                    ctx.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                                    ctx.lineWidth = (i % 6 === 0) ? 1.4 : 0.8;
                                    ctx.strokeStyle = Theme.isLight ? "rgba(29,48,41,0.28)" : "rgba(238,233,214,0.26)";
                                    ctx.stroke();
                                }
                                const frac = Math.max(0.06, Math.min(1.0, ShellState.cpuPercent / 100.0));
                                ctx.beginPath();
                                ctx.arc(cx, cy, r - 4.5, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * frac);
                                ctx.strokeStyle = Theme.accentCoral;
                                ctx.lineWidth = 2.4;
                                ctx.lineCap = "round";
                                ctx.stroke();
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "CPU"
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: 8
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    spacing: 6
                    Rectangle { width: 6; height: 6; radius: 3; color: Theme.accent }
                    Text {
                        text: "Hyprland / Fedora 45"
                        color: Theme.textSecondary
                        font.family: Theme.fontUI
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.openSettings("Overview")
            }
        }
    }
}
