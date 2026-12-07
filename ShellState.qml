pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool playMode: false
    property bool notificationsMuted: false
    property bool launcherOpen: false
    property bool controlOpen: false
    property bool locked: false
    property var recentNotifications: [
        {
            title: "Paradox OS",
            body: "Void / Bone workspace ready.",
            time: Qt.formatDateTime(new Date(), "HH:mm")
        }
    ]

    function togglePlayMode() {
        const next = !root.playMode;
        root.playMode = next;
        root.notificationsMuted = next;

        if (next) {
            root.launcherOpen = false;
            root.controlOpen = false;
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ decoration = { blur = { enabled = false } }, animations = { enabled = false } })"
            ]);
            const entry = {
                title: "Play mode",
                body: "Notifications muted until you switch back.",
                time: Qt.formatDateTime(new Date(), "HH:mm")
            };
            const updated = [entry].concat(root.recentNotifications || []);
            if (updated.length > 5) updated.length = 5;
            root.recentNotifications = updated;
        } else {
            Quickshell.execDetached([
                "hyprctl", "eval",
                "hl.config({ decoration = { blur = { enabled = true } }, animations = { enabled = true } })"
            ]);
        }
    }

    function toggleLauncher() {
        if (root.locked) return;
        root.controlOpen = false;
        root.launcherOpen = !root.launcherOpen;
    }

    function closeLauncher() {
        root.launcherOpen = false;
    }

    function toggleControl() {
        if (root.locked) return;
        root.launcherOpen = false;
        root.controlOpen = !root.controlOpen;
    }

    function closeControl() {
        root.controlOpen = false;
    }

    function lock() {
        root.launcherOpen = false;
        root.controlOpen = false;
        root.locked = true;
    }

    function unlock() {
        root.locked = false;
    }

    IpcHandler {
        target: "paradox"
        function togglePlayMode(): void {
            root.togglePlayMode();
        }
        function toggleLauncher(): void {
            root.toggleLauncher();
        }
        function toggleControl(): void {
            root.toggleControl();
        }
        function lock(): void {
            root.lock();
        }
        function unlock(): void {
            root.unlock();
        }
    }
}
