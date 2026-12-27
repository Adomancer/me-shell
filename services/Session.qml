pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.services

// Lock & aksi power.
Singleton {
    id: root

    property bool locked: false
    // Editor tata letak lockscreen (modules/lock/LockEditor) sedang terbuka
    property bool editingLock: false
    // Editor widget desktop (modules/desktop/DesktopEditor), dan widget yang langsung dipilih saat dibuka (0 = tidak ada)
    property bool editingDesktop: false
    property int editorWidget: 0
    // Pemilih wallpaper selayar penuh (modules/wallpaper)
    property bool pickingWallpaper: false
    // Monitor tempat editor dibuka; tidak ikut pindah saat mouse pindah monitor
    property string editorScreen: ""

    onLockedChanged: {
        if (locked) {
            editingLock = false;
            editingDesktop = false;
            pickingWallpaper = false;
        }
    }

    function editLock(): void {
        if (locked)
            return;
        DrawerState.close();
        editorScreen = Hyprland.focusedMonitor?.name ?? "";
        editingDesktop = false;
        editingLock = true;
    }

    function editDesktop(uid: int): void {
        if (locked)
            return;
        DrawerState.close();
        editorScreen = Hyprland.focusedMonitor?.name ?? "";
        editorWidget = uid;
        editingLock = false;
        editingDesktop = true;
    }

    function pickWallpaper(): void {
        if (locked)
            return;
        DrawerState.close();
        editorScreen = Hyprland.focusedMonitor?.name ?? "";
        editingLock = false;
        editingDesktop = false;
        pickingWallpaper = true;
    }

    function lock(): void {
        locked = true;
    }

    function logout(): void {
        Hypr.exit();
    }

    function suspend(): void {
        lock();
        // Beri waktu lockscreen muncul sebelum suspend
        suspendTimer.restart();
    }

    function reboot(): void {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroff(): void {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    Timer {
        id: suspendTimer

        interval: 500
        onTriggered: Quickshell.execDetached(["systemctl", "suspend"])
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }

        // Buka atau tutup editor tata letak
        function edit(): void {
            root.editingLock ? root.editingLock = false : root.editLock();
        }

        function isLocked(): bool {
            return root.locked;
        }
    }
}
