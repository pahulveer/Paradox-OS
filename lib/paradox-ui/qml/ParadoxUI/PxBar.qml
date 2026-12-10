import QtQuick
import QtQuick.Layouts

Rectangle {
    id: barRoot
    property var segments: []
    property color labelColor: "#0D1210"
    property int barRadius: 5
    property int minSegmentWidth: 22

    height: 22
    radius: barRadius
    color: "transparent"
    clip: true
    antialiasing: true

    RowLayout {
        anchors.fill: parent
        spacing: 3

        Repeater {
            model: barRoot.segments
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: barRoot.minSegmentWidth
                Layout.preferredWidth: Math.max(1, Math.round((modelData.weight || 0.05) * 1000))
                radius: barRoot.barRadius
                color: modelData.color || "#8FB89F"
                opacity: modelData.opacity !== undefined ? modelData.opacity : 1.0
                antialiasing: true
                clip: true

                Text {
                    anchors.centerIn: parent
                    visible: parent.width >= 48 && Boolean(modelData.label)
                    text: modelData.label || ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    width: Math.max(0, parent.width - 10)
                    horizontalAlignment: Text.AlignHCenter
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    font.bold: true
                    color: barRoot.labelColor
                }
            }
        }
    }
}
