import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import QtMultimedia
import ParadoxUI 1.0

ApplicationWindow {
    id: win
    visible: true
    width: miniMode ? 460 : 900
    height: miniMode ? 148 : 560
    minimumWidth: 420
    minimumHeight: 140
    title: "Echo — " + echoEngine.trackTitle

    readonly property bool light: echoEngine.isLight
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

    property bool miniMode: false
    property real rate: 1.0
    color: bg

    MediaPlayer {
        id: player
        source: echoEngine.currentUrl
        audioOutput: AudioOutput { id: audioOut; volume: 0.85 }
        videoOutput: videoOut
        playbackRate: win.rate
        onSourceChanged: if (source.toString().length > 0) play()
    }

    Shortcut { sequence: "Space"; onActivated: player.playbackState === MediaPlayer.PlayingState ? player.pause() : player.play() }
    Shortcut { sequence: "Left"; onActivated: player.position = Math.max(0, player.position - 5000) }
    Shortcut { sequence: "Right"; onActivated: player.position = Math.min(player.duration, player.position + 5000) }
    Shortcut { sequence: "M"; onActivated: audioOut.muted = !audioOut.muted }
    Shortcut { sequence: "Ctrl+O"; onActivated: echoEngine.openFileDialog() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 42; color: rail
            MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                Row {
                    spacing: 7
                    Item {
                        width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter
                        Shape {
                            width: 24; height: 24; preferredRendererType: Shape.CurveRenderer
                            transform: Scale { xScale: 0.67; yScale: 0.67 }
                            ShapePath {
                                strokeColor: accent; strokeWidth: 2.0; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 5 10 V 14 M 9 7 V 17 M 13 4 V 20 M 17 8 V 16 M 21 11 V 13" }
                            }
                        }
                    }
                    Text { text: "ECHO"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; font.letterSpacing: 2.0; color: fg; anchors.verticalCenter: parent.verticalCenter }
                }

                Text {
                    Layout.fillWidth: true
                    text: echoEngine.trackTitle
                    textFormat: Text.PlainText; elide: Text.ElideRight
                    font.family: "Manrope"; font.pixelSize: 12; font.bold: true; color: fg
                }

                PxBox {
                    height: 26; width: 52; radius: 6; color: surface; borderColor: stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: win.rate.toFixed(2) + "x"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: moss }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: win.rate = win.rate >= 2.0 ? 0.75 : (win.rate + 0.25)
                    }
                }

                PxBox {
                    height: 26; width: 58; radius: 6; color: miniMode ? accent : surface; borderColor: miniMode ? accent : stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Mini"; font.family: "Manrope"; font.pixelSize: 11; font.bold: miniMode; color: miniMode ? accentFg : fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: miniMode = !miniMode }
                }

                PxBox {
                    height: 26; width: 64; radius: 6; color: surface; borderColor: stroke; borderWidth: 1
                    Text { anchors.centerIn: parent; text: "Open"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: echoEngine.openFileDialog() }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: stroke }
        }

        // Video / Audio Stage
        Item {
            visible: !miniMode
            Layout.fillWidth: true; Layout.fillHeight: true

            VideoOutput {
                id: videoOut
                anchors.fill: parent
                visible: !echoEngine.isAudioOnly && echoEngine.currentUrl.length > 0
            }

            Column {
                anchors.centerIn: parent; spacing: 10
                visible: echoEngine.isAudioOnly || echoEngine.currentUrl.length === 0
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: echoEngine.currentUrl.length === 0 ? "ECHO MEDIA ENGINE" : echoEngine.trackTitle
                    font.family: "Manrope"; font.pixelSize: 16; font.bold: true; color: fg
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: echoEngine.currentUrl.length === 0 ? "Press Ctrl+O to play audio or video" : ("Track " + (echoEngine.currentIndex + 1) + " of " + echoEngine.playlist.length)
                    font.family: "JetBrains Mono"; font.pixelSize: 11; color: muted
                }
            }
        }

        // Transport Controls & Seek Bar
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 68; color: rail
            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: stroke }

            ColumnLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; anchors.topMargin: 8; anchors.bottomMargin: 8; spacing: 6

                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Text { text: echoEngine.formatMs(player.position); font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                    Item {
                        Layout.fillWidth: true; height: 18
                        readonly property real ratio: player.duration > 0 ? Math.max(0, Math.min(1, player.position / player.duration)) : 0
                        PxBox { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 5; radius: 2.5; color: bg; borderColor: stroke; borderWidth: 1 }
                        PxBox { anchors.verticalCenter: parent.verticalCenter; width: Math.max(5, parent.width * parent.ratio); height: 5; radius: 2.5; color: accent; borderWidth: 0 }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: function(m) {
                                if (player.duration > 0)
                                    player.position = Math.round((m.x / Math.max(1, width)) * player.duration)
                            }
                        }
                    }
                    Text { text: echoEngine.formatMs(player.duration); font.family: "JetBrains Mono"; font.pixelSize: 10; color: muted }
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    PxBox {
                        width: 48; height: 26; radius: 6; color: surface; borderColor: stroke; borderWidth: 1
                        Text { anchors.centerIn: parent; text: "Prev"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: echoEngine.prevTrack() }
                    }
                    PxBox {
                        width: 68; height: 26; radius: 6; color: accent; borderColor: accent; borderWidth: 1
                        Text { anchors.centerIn: parent; text: player.playbackState === MediaPlayer.PlayingState ? "Pause" : "Play"; font.family: "Manrope"; font.pixelSize: 11; font.bold: true; color: accentFg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: player.playbackState === MediaPlayer.PlayingState ? player.pause() : player.play() }
                    }
                    PxBox {
                        width: 48; height: 26; radius: 6; color: surface; borderColor: stroke; borderWidth: 1
                        Text { anchors.centerIn: parent; text: "Next"; font.family: "Manrope"; font.pixelSize: 11; color: fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: echoEngine.nextTrack() }
                    }

                    Item { Layout.fillWidth: true }

                    PxBox {
                        width: 56; height: 26; radius: 6; color: audioOut.muted ? surface : bg; borderColor: stroke; borderWidth: 1
                        Text { anchors.centerIn: parent; text: audioOut.muted ? "Muted" : Math.round(audioOut.volume * 100) + "%"; font.family: "JetBrains Mono"; font.pixelSize: 10; color: fg }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: audioOut.muted = !audioOut.muted
                            onWheel: function(w) { audioOut.volume = Math.max(0, Math.min(1, audioOut.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))) }
                        }
                    }
                }
            }
        }
    }

    PxWindowHandles { targetWindow: win }
}
