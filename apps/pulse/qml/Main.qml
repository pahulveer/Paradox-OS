import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ParadoxUI 1.0
import QtQuick.Shapes

ApplicationWindow {
    id: win
    visible: true
    width: 940
    height: 580
    minimumWidth: 680
    minimumHeight: 440
    title: "Pulse — System Monitor"

    readonly property bool light: pulseEngine.isLight
    readonly property color bg:       light ? "#F4F2EC" : "#0D1210"
    readonly property color rail:     light ? "#ECE9E1" : "#111715"
    readonly property color surface:  light ? "#E6E3DA" : "#161E1B"
    readonly property color elevated: light ? "#DDD9CE" : "#1E2824"
    readonly property color stroke:   light ? "#D4CFC2" : "#222E29"
    readonly property color fg:       light ? "#141917" : "#ECEAE4"
    readonly property color muted:    light ? "#636D68" : "#7F8E87"
    readonly property color accent:   light ? "#C96A44" : "#EFA27A"
    readonly property color accentFg: light ? "#F4F2EC" : "#0D1210"
    readonly property color moss:     light ? "#35634E" : "#8FB89F"
    readonly property color slate:    light ? "#3A6478" : "#86AAB8"
    readonly property color danger:   light ? "#B34C3B" : "#D47A6A"

    property int activeTab: 0 // 0: Processes, 1: Telemetry, 2: Ports
    property int selectedPid: -1
    property string selectedName: ""
    property string selectedState: ""
    property string selectedCmd: ""

    color: bg

    Shortcut { sequence: "Ctrl+F"; onActivated: { activeTab = 0; searchInput.forceActiveFocus(); searchInput.selectAll() } }
    Shortcut { sequence: "F5"; onActivated: pulseEngine.refreshNow() }
    Shortcut { sequence: "Ctrl+1"; onActivated: activeTab = 0 }
    Shortcut { sequence: "Ctrl+2"; onActivated: activeTab = 1 }
    Shortcut { sequence: "Ctrl+3"; onActivated: { activeTab = 2; pulseEngine.refreshPorts() } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header Navigation & Live Telemetry Pills
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            color: rail

            MouseArea {
                anchors.fill: parent
                onPressed: win.startSystemMove()
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                // Pulse geometric waveform emblem
                Row {
                    spacing: 8
                    Item {
                        width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                        Shape {
        preferredRendererType: Shape.CurveRenderer
        
                            width: 24; height: 24
                            transform: Scale { xScale: 0.75; yScale: 0.75 }
                            ShapePath {
                                strokeColor: accent; strokeWidth: 2.0; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 2 12 H 6.5 L 9.5 4 L 14.5 20 L 17.5 12 H 22" }
                            }
                        }
                    }
                    Text {
                        text: "PULSE"
                        font.family: "Manrope"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2.0
                        color: fg; anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Segmented Tab Switcher
                Rectangle {
                    height: 30; width: tabRow.implicitWidth + 8; radius: 8
                    color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                    Row {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 2
                        Repeater {
                            model: ["Processes", "Telemetry", "Open Ports"]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                height: 24; width: tTxt.implicitWidth + 20; radius: 6
                                color: activeTab === index ? surface : (tMa.containsMouse ? elevated : "transparent")
                                Text {
                                    id: tTxt; anchors.centerIn: parent
                                    text: modelData
                                    font.family: "Manrope"; font.pixelSize: 12
                                    font.bold: activeTab === index
                                    color: activeTab === index ? accent : muted
                                }
                                MouseArea {
                                    id: tMa; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        activeTab = index
                                        if (index === 2) pulseEngine.refreshPorts()
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Live Compact Stat Badges
                Row {
                    spacing: 8
                    Repeater {
                        model: [
                            { k: "CPU", v: Math.round(pulseEngine.cpuPercent) + "%", c: accent },
                            { k: "RAM", v: pulseEngine.memUsedText, c: moss },
                            { k: "NET", v: "↓ " + pulseEngine.netDownText, c: slate }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            height: 26; width: statRow.implicitWidth + 16; radius: 7
                            color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                            Row {
                                id: statRow; anchors.centerIn: parent; spacing: 6
                                Text { text: modelData.k; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                                Text { text: modelData.v; font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: true; color: modelData.c }
                            }
                        }
                    }
                }
            }

            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // TAB 0: PROCESSES
        ColumnLayout {
            visible: activeTab === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Search + Sort Toolbar
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 44; color: bg
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                        color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1
                        border.color: searchInput.activeFocus ? accent : stroke
                        TextInput {
                            id: searchInput
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: "Manrope"; font.pixelSize: 12
                            color: fg; selectionColor: accent; selectedTextColor: accentFg
                            selectByMouse: true
                            onTextChanged: pulseEngine.searchText = text
                            Keys.onEscapePressed: { text = ""; focus = false }
                            Text {
                                anchors.fill: parent; verticalAlignment: TextInput.AlignVCenter
                                text: "Filter processes by name, command, or PID (Ctrl+F)..."
                                font.family: "Manrope"; font.pixelSize: 12; color: muted; opacity: 0.65
                                visible: searchInput.text.length === 0
                            }
                        }
                    }

                    Repeater {
                        model: [
                            { id: "cpu", label: "CPU" },
                            { id: "mem", label: "Memory" },
                            { id: "name", label: "Name" },
                            { id: "pid", label: "PID" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: pulseEngine.sortBy === modelData.id
                            height: 28; width: sLbl.implicitWidth + 18; radius: 7
                            color: active ? elevated : surface
                            antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: active ? accent : stroke
                            Text {
                                id: sLbl; anchors.centerIn: parent
                                text: modelData.label
                                font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: active
                                color: active ? accent : muted
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: pulseEngine.sortBy = modelData.id
                            }
                        }
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke; opacity: 0.6 }
            }

            // Column Headers
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 26; color: rail
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 22; spacing: 10
                    Text { Layout.fillWidth: true; text: "PROCESS"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Text { Layout.preferredWidth: 74; text: "USER"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Text { Layout.preferredWidth: 56; horizontalAlignment: Text.AlignRight; text: "PID"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Text { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignHCenter; text: "ST"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Text { Layout.preferredWidth: 66; horizontalAlignment: Text.AlignRight; text: "CPU"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Text { Layout.preferredWidth: 78; horizontalAlignment: Text.AlignRight; text: "MEMORY"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
            }

            // Process List
            ListView {
                id: procList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: processModel

                delegate: Rectangle {
                    required property int pid
                    required property string name
                    required property string user
                    required property string state
                    required property double cpu
                    required property string memText
                    required property string cmd

                    readonly property bool isSel: selectedPid === pid
                    width: procList.width
                    height: 34
                    color: isSel ? surface : (pMa.containsMouse ? rail : "transparent")

                    Rectangle {
                        visible: isSel
                        width: 3; height: 18; radius: 1.5; color: accent
                        anchors.left: parent.left; anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 22; spacing: 10

                        Text {
                            Layout.fillWidth: true
                            text: name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: "Manrope"; font.pixelSize: 13; font.bold: isSel || cpu > 5.0
                            color: fg
                        }
                        Text {
                            Layout.preferredWidth: 74
                            text: user; textFormat: Text.PlainText; elide: Text.ElideRight
                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                        }
                        Text {
                            Layout.preferredWidth: 56; horizontalAlignment: Text.AlignRight
                            text: pid; font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                        }
                        Text {
                            Layout.preferredWidth: 42; horizontalAlignment: Text.AlignHCenter
                            text: state === "T" ? "PAUSE" : state
                            font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: state === "T"
                            color: state === "T" ? accent : (state === "R" ? moss : muted)
                        }
                        Text {
                            Layout.preferredWidth: 66; horizontalAlignment: Text.AlignRight
                            text: cpu.toFixed(1) + "%"
                            font.family: "JetBrains Mono"; font.pixelSize: 11; font.bold: cpu >= 5.0
                            color: cpu >= 25.0 ? danger : (cpu >= 5.0 ? accent : fg)
                        }
                        Text {
                            Layout.preferredWidth: 78; horizontalAlignment: Text.AlignRight
                            text: memText
                            font.family: "JetBrains Mono"; font.pixelSize: 11; color: moss
                        }
                    }

                    MouseArea {
                        id: pMa; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            selectedPid = pid
                            selectedName = name
                            selectedState = state
                            selectedCmd = cmd
                        }
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded; width: 6
                    contentItem: Rectangle { implicitWidth: 4; radius: 2; color: stroke }
                    background: Item {}
                }
            }

            // Selected Process Action Bar
            Rectangle {
                visible: selectedPid > 0
                Layout.fillWidth: true; Layout.preferredHeight: 46; color: surface
                Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }

                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text {
                            text: selectedName + "  (PID " + selectedPid + ")"
                            textFormat: Text.PlainText
                            font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg
                        }
                        Text {
                            Layout.fillWidth: true
                            text: selectedCmd
                            textFormat: Text.PlainText; elide: Text.ElideRight
                            font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted
                        }
                    }

                    Repeater {
                        model: [
                            { label: "Copy Cmd", tone: fg, bgCol: elevated, act: function() { pulseEngine.copyText(selectedCmd) } },
                            { label: selectedState === "T" ? "Resume" : "Pause", tone: moss, bgCol: elevated, act: function() { pulseEngine.toggleSuspendPid(selectedPid, selectedState, selectedName) } },
                            { label: "End Task", tone: accent, bgCol: elevated, act: function() { pulseEngine.terminatePid(selectedPid, selectedName) } },
                            { label: "Force Kill", tone: accentFg, bgCol: danger, act: function() { pulseEngine.killPid(selectedPid, selectedName) } }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            height: 28; width: abTxt.implicitWidth + 20; radius: 7
                            color: modelData.bgCol
                            Text {
                                id: abTxt; anchors.centerIn: parent
                                text: modelData.label
                                font.family: "Manrope"; font.pixelSize: 11; font.bold: true
                                color: modelData.tone
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.act()
                            }
                        }
                    }
                }
            }
        }

        // TAB 1: TELEMETRY (60 FPS Stepped Geometric Oscilloscopes)
        ScrollView {
            visible: activeTab === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ColumnLayout {
                width: win.width - 28
                x: 14; y: 14
                spacing: 12

                Repeater {
                    model: [
                        { title: "PROCESSOR", value: Math.round(pulseEngine.cpuPercent) + "%", sub: pulseEngine.coreCount + " logical cores  \u00B7  Load " + pulseEngine.loadText, hist: pulseEngine.cpuHistory, col: accent },
                        { title: "MEMORY", value: pulseEngine.memUsedText + " / " + pulseEngine.memTotalText, sub: Math.round(pulseEngine.memPercent) + "% allocated  \u00B7  Swap " + pulseEngine.swapText, hist: pulseEngine.memHistory, col: moss },
                        { title: "NETWORK I/O", value: "↓ " + pulseEngine.netDownText + "   ↑ " + pulseEngine.netUpText, sub: "Active interfaces (excluding loopback)", hist: pulseEngine.netHistory, col: slate }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredHeight: 144; radius: 12
                        color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 14; spacing: 10
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: modelData.title; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.5; color: muted }
                                Item { Layout.fillWidth: true }
                                Text { text: modelData.value; font.family: "JetBrains Mono"; font.pixelSize: 14; font.bold: true; color: modelData.col }
                            }
                            // 48-column precision stepped bar oscilloscope
                            Rectangle {
                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                                color: bg; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                                Row {
                                    anchors.fill: parent; anchors.margins: 8
                                    spacing: 3
                                    Repeater {
                                        model: modelData.hist
                                        delegate: Item {
                                            required property double modelData
                                            width: Math.max(3, (parent.width - 47 * 3) / 48)
                                            height: parent.height
                                            Rectangle {
                                                anchors.bottom: parent.bottom
                                                width: parent.width
                                                height: Math.max(2, parent.height * modelData)
                                                radius: 1.5
                                                color: parent.parent.parent.parent.parent.modelData.col
                                                opacity: 0.35 + 0.65 * modelData
                                            }
                                        }
                                    }
                                }
                            }
                            Text { text: modelData.sub; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                        }
                    }
                }

                Item { height: 14 }
            }
        }

        // TAB 2: OPEN LISTENING PORTS
        ColumnLayout {
            visible: activeTab === 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 38; color: bg
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    Text { text: "LISTENING TCP & UDP SOCKETS"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.letterSpacing: 1.4; color: muted }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        height: 26; width: 76; radius: 7; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                        Text { anchors.centerIn: parent; text: "Refresh"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pulseEngine.refreshPorts() }
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
            }

            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                model: pulseEngine.ports
                delegate: Rectangle {
                    required property var modelData
                    width: parent ? parent.width : win.width
                    height: 38
                    color: ptMa.containsMouse ? rail : "transparent"

                    MouseArea { id: ptMa; anchors.fill: parent; hoverEnabled: true }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 12
                        Rectangle {
                            width: 44; height: 20; radius: 5; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: stroke
                            Text { anchors.centerIn: parent; text: modelData.proto; font.family: "JetBrains Mono"; font.pixelSize: 10; font.bold: true; color: slate }
                        }
                        Text { Layout.preferredWidth: 74; text: ":" + modelData.port; font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true; color: accent }
                        Text { Layout.preferredWidth: 150; text: modelData.addr; elide: Text.ElideRight; font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted }
                        Text { Layout.fillWidth: true; text: modelData.name + (modelData.pid > 0 ? ("  (PID " + modelData.pid + ")") : ""); textFormat: Text.PlainText; font.family: "Manrope"; font.pixelSize: 12; color: fg }
                        Rectangle {
                            visible: modelData.pid > 0
                            width: 68; height: 24; radius: 6; color: surface; antialiasing: true; border.pixelAligned: false; border.width: 1; border.color: danger
                            Text { anchors.centerIn: parent; text: "Kill"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: danger }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: pulseEngine.terminatePid(modelData.pid, modelData.name)
                            }
                        }
                    }
                }
            }
        }

        // Bottom Status Strip
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 24; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Text { text: pulseEngine.procCount + " processes  \u00B7  Uptime " + pulseEngine.uptimeText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                Item { Layout.fillWidth: true }
                Text { text: pulseEngine.statusText; textFormat: Text.PlainText; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
            }
        }
    }

    // Native Wayland edge & corner resize handles
    Item {
        anchors.fill: parent; z: 999
        MouseArea { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; cursorShape: Qt.SizeHorCursor; onPressed: win.startSystemResize(Qt.LeftEdge) }
        MouseArea { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 5; cursorShape: Qt.SizeHorCursor; onPressed: win.startSystemResize(Qt.RightEdge) }
        MouseArea { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 5; cursorShape: Qt.SizeVerCursor; onPressed: win.startSystemResize(Qt.TopEdge) }
        MouseArea { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 5; cursorShape: Qt.SizeVerCursor; onPressed: win.startSystemResize(Qt.BottomEdge) }
        MouseArea { anchors.left: parent.left; anchors.top: parent.top; width: 10; height: 10; cursorShape: Qt.SizeFDiagCursor; onPressed: win.startSystemResize(Qt.LeftEdge | Qt.TopEdge) }
        MouseArea { anchors.right: parent.right; anchors.top: parent.top; width: 10; height: 10; cursorShape: Qt.SizeBDiagCursor; onPressed: win.startSystemResize(Qt.RightEdge | Qt.TopEdge) }
        MouseArea { anchors.left: parent.left; anchors.bottom: parent.bottom; width: 10; height: 10; cursorShape: Qt.SizeBDiagCursor; onPressed: win.startSystemResize(Qt.LeftEdge | Qt.BottomEdge) }
        MouseArea { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 10; height: 10; cursorShape: Qt.SizeFDiagCursor; onPressed: win.startSystemResize(Qt.RightEdge | Qt.BottomEdge) }
    }
}
