import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Item {
    id: root

    readonly property bool open: ShellState.notificationsOpen

    IpcHandler {
        target: "notifications"
        function toggle(): void { ShellState.toggleNotifications(); }
        function close(): void { ShellState.closeNotifications(); }
    }

    // 1. Live Toast Popup (shown briefly when drawer is closed and DND is off)
    PanelWindow {
        id: toastWin
        anchors {
            top: true
            right: true
        }
        margins {
            top: 52
            right: 16
        }
        implicitWidth: 320
        implicitHeight: toastCol.implicitHeight + 24
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: ShellState.activeToast !== null && !root.open && !ShellState.notificationsMuted && !ShellState.locked
        WlrLayershell.namespace: "paradox:toast"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            radius: Theme.cardRadius
            color: Theme.bgPanelGlass
            border.width: 1
            border.color: Theme.borderStrong

            ColumnLayout {
                id: toastCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 12
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: (ShellState.activeToast && ShellState.activeToast.appName && ShellState.activeToast.appName.length > 0)
                            ? ShellState.activeToast.appName
                            : "System"
                        textFormat: Text.PlainText
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "×"
                        color: Theme.textMuted
                        font.pixelSize: 14
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.activeToast = null
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: ShellState.activeToast ? (ShellState.activeToast.summary || "Notification") : ""
                    textFormat: Text.PlainText
                    color: Theme.textBone
                    font.family: Theme.fontUI
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: ShellState.activeToast ? (ShellState.activeToast.body || "") : ""
                    textFormat: Text.PlainText
                    color: Theme.textSecondary
                    font.family: Theme.fontUI
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
            }

            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: ShellState.toggleNotifications()
            }
        }
    }

    // 2. Side-Docked Notifications & Calendar Drawer (matches PDF panel_4)
    PanelWindow {
        id: drawerWin
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "paradox:notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        visible: root.open || notifAnim.running

        onVisibleChanged: {
            if (visible && root.open) notifKeys.forceActiveFocus();
        }

        Item {
            id: notifKeys
            anchors.fill: parent
            Keys.onEscapePressed: ShellState.closeNotifications()
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.isLight ? "#2010211D" : "#4408120F"
            opacity: root.open ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: Theme.animMid } }
            MouseArea {
                anchors.fill: parent
                onClicked: ShellState.closeNotifications()
            }
        }

        Rectangle {
            id: drawer
            width: 348
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                topMargin: 52
                bottomMargin: 36
                rightMargin: 14
            }
            radius: Theme.panelRadius
            color: Theme.bgPanelGlass
            border.width: 1
            border.color: Theme.borderHairline

            transform: Translate {
                x: root.open ? 0 : 378
                Behavior on x {
                    NumberAnimation { id: notifAnim; duration: Theme.animMid; easing.type: Easing.OutCubic }
                }
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // Header: Notifications + Close
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Notifications"
                        color: Theme.textBone
                        font.family: Theme.fontUI
                        font.pixelSize: 17
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        width: 24; height: 24; radius: 12
                        color: closeNM.containsMouse ? Theme.bgTileHover : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.textSecondary
                            font.pixelSize: 15
                        }
                        MouseArea {
                            id: closeNM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeNotifications()
                        }
                    }
                }

                // Do not disturb toggle card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 10
                    color: Theme.bgTile
                    border.width: 1
                    border.color: Theme.borderHairline

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12

                        Text {
                            text: "Do not disturb"
                            color: Theme.textBone
                            font.family: Theme.fontUI
                            font.pixelSize: 12
                            renderType: Text.NativeRendering
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 34; height: 20; radius: 10
                            color: ShellState.doNotDisturb ? Theme.accent : Theme.bgTileHover
                            Rectangle {
                                width: 14; height: 14; radius: 7
                                anchors.verticalCenter: parent.verticalCenter
                                x: ShellState.doNotDisturb ? 17 : 3
                                color: ShellState.doNotDisturb ? Theme.textOnAccent : Theme.surfaceChalkBright
                                Behavior on x { NumberAnimation { duration: Theme.animFast } }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.doNotDisturb = !ShellState.doNotDisturb
                    }
                }

                // Count + Clear all
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: ShellState.notificationCount + " recent"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "Clear all"
                        visible: ShellState.notificationCount > 0
                        color: clrMouse.containsMouse ? Theme.textBone : Theme.textSecondary
                        font.family: Theme.fontUI
                        font.pixelSize: 11
                        renderType: Text.NativeRendering
                        MouseArea {
                            id: clrMouse
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.clearAllNotifications()
                        }
                    }
                }

                // Notifications List
                ListView {
                    id: notifList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: ShellState.trackedNotifications
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: nCard
                        required property var modelData
                        width: notifList.width
                        height: cardCol.implicitHeight + 22
                        radius: Theme.tileRadius
                        color: Theme.bgTile
                        border.width: 1
                        border.color: Theme.borderHairline

                        ColumnLayout {
                            id: cardCol
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 12
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: (nCard.modelData && nCard.modelData.appName && nCard.modelData.appName.length > 0)
                                        ? nCard.modelData.appName
                                        : "System"
                                    textFormat: Text.PlainText
                                    color: Theme.textMuted
                                    font.family: Theme.fontUI
                                    font.pixelSize: 10
                                    renderType: Text.NativeRendering
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: ShellState.notificationTime(nCard.modelData ? nCard.modelData.id : 0)
                                    color: Theme.textDim
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    text: "×"
                                    color: disM.containsMouse ? Theme.textBone : Theme.textMuted
                                    font.pixelSize: 13
                                    Layout.leftMargin: 6
                                    MouseArea {
                                        id: disM
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (nCard.modelData) nCard.modelData.dismiss();
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: nCard.modelData ? (nCard.modelData.summary || "Notification") : ""
                                textFormat: Text.PlainText
                                color: Theme.textBone
                                font.family: Theme.fontUI
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                wrapMode: Text.WordWrap
                                renderType: Text.NativeRendering
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: nCard.modelData ? (nCard.modelData.body || "") : ""
                                textFormat: Text.PlainText
                                color: Theme.textSecondary
                                font.family: Theme.fontUI
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                renderType: Text.NativeRendering
                            }

                            Flow {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                spacing: 6
                                visible: nCard.modelData && nCard.modelData.actions && nCard.modelData.actions.length > 0

                                Repeater {
                                    model: nCard.modelData ? nCard.modelData.actions : []
                                    delegate: Rectangle {
                                        id: actChip
                                        required property var modelData
                                        height: 24
                                        width: actLbl.implicitWidth + 18
                                        radius: 12
                                        color: actM.containsMouse ? Theme.bgTileHover : Theme.bgTileAlt
                                        border.width: 1
                                        border.color: Theme.borderHairline
                                        Text {
                                            id: actLbl
                                            anchors.centerIn: parent
                                            text: (actChip.modelData ? (actChip.modelData.text || "Open") : "Open") + "  →"
                                            textFormat: Text.PlainText
                                            color: Theme.textBone
                                            font.family: Theme.fontUI
                                            font.pixelSize: 10
                                            renderType: Text.NativeRendering
                                        }
                                        MouseArea {
                                            id: actM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (actChip.modelData) actChip.modelData.invoke();
                                                ShellState.closeNotifications();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: ShellState.notificationCount === 0
                        text: "No recent notifications"
                        color: Theme.textMuted
                        font.family: Theme.fontUI
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                }

                // Bottom Expandable Date / Calendar Card (matches PDF collapsed/expandable calendar)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: ShellState.calendarExpanded ? 210 : 54
                    radius: Theme.tileRadius
                    color: Theme.bgTile
                    border.width: 1
                    border.color: Theme.borderHairline
                    clip: true
                    Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.animMid; easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34

                            RowLayout {
                                anchors.fill: parent
                                ColumnLayout {
                                    spacing: 1
                                    Text {
                                        text: Qt.formatDateTime(new Date(), "dddd, dd MMMM")
                                        color: Theme.textBone
                                        font.family: Theme.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: ShellState.calendarExpanded ? "Hide calendar" : "View calendar"
                                        color: Theme.textMuted
                                        font.family: Theme.fontUI
                                        font.pixelSize: 10
                                        renderType: Text.NativeRendering
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: ShellState.calendarExpanded ? "⌃" : "⌄"
                                    color: Theme.textSecondary
                                    font.pixelSize: 14
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.calendarExpanded = !ShellState.calendarExpanded
                            }
                        }

                        // Compact Monthly Grid when Expanded
                        GridLayout {
                            visible: ShellState.calendarExpanded
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 4
                            columnSpacing: 2

                            readonly property int todayDate: new Date().getDate()
                            readonly property int startOffset: {
                                const d = new Date();
                                const first = new Date(d.getFullYear(), d.getMonth(), 1).getDay();
                                return (first + 6) % 7; // Mon = 0
                            }
                            readonly property int daysInMonth: {
                                const d = new Date();
                                return new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
                            }

                            Repeater {
                                model: ["M", "T", "W", "T", "F", "S", "S"]
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: Theme.textDim
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                }
                            }

                            Repeater {
                                model: 35
                                delegate: Rectangle {
                                    required property int index
                                    readonly property int dayNum: index - parent.startOffset + 1
                                    readonly property bool valid: dayNum >= 1 && dayNum <= parent.daysInMonth
                                    readonly property bool isToday: valid && dayNum === parent.todayDate
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 19
                                    radius: 9.5
                                    color: isToday ? Theme.accent : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.valid ? parent.dayNum : ""
                                        color: parent.isToday ? Theme.textOnAccent : Theme.textSecondary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.weight: parent.isToday ? Font.Bold : Font.Normal
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
