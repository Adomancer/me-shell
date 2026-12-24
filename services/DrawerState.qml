pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Drawer mana yang terbuka dan di monitor mana: salah satu dari `panels`, atau "launcher", "session", "settings",
// "cheatsheet", "overview", "popout".
Singleton {
    id: root

    property string active: ""
    property string screen: ""
    // Panel di bawah jam, dan panel yang menempel di pojok kanan atas
    readonly property var centerPanels: ["today", "music", "focus", "usage"]
    readonly property var sidePanels: ["system", "notifs"]
    readonly property var panels: [...centerPanels, ...sidePanels]
    // Teks awal launcher saat dibuka, misalnya ":" untuk mode wallpaper
    property string launcherQuery: ""

    onActiveChanged: {
        if (active !== "launcher")
            launcherQuery = "";
    }

    // true = drawer dibuka dengan hover tepi layar; tertutup lagi saat kursor pergi
    property bool hoverOpened: false

    // Popout bar: nama isi ("network", "audio", ...), titik tengah pemicu, dan monitornya.
    // Muncul saat hover; klik pemicu menyematkannya (active = "popout") supaya bisa diketik.
    property string popout: ""
    property real popoutX: 0
    property string popoutScreen: ""
    readonly property bool popoutPinned: active === "popout"

    function toggleLauncher(query: string): void {
        // Tombol yang sama menutup; tombol mode lain (clipboard, emoji, ...) langsung pindah mode
        if (active === "launcher" && launcherQuery === query) {
            close();
            return;
        }
        launcherQuery = query;
        open("launcher");
    }

    function open(name: string): void {
        screen = Hyprland.focusedMonitor?.name ?? "";
        active = name;
        hoverOpened = false;
        popout = "";
    }

    function close(): void {
        active = "";
        hoverOpened = false;
        popout = "";
    }

    function toggle(name: string): void {
        // Terbuka karena hover: sematkan, bukan tutup
        if (active === name && hoverOpened)
            hoverOpened = false;
        else if (active === name)
            close();
        else
            open(name);
    }

    // Dibuka dari hover tepi layar; tidak menimpa drawer yang dibuka dengan sengaja
    function hoverOpen(name: string, screenName: string): void {
        if (active !== "" && !hoverOpened)
            return;
        screen = screenName;
        active = name;
        popout = "";
        hoverOpened = true;
        hoverClose.stop();
    }

    function hoverLeave(): void {
        if (hoverOpened)
            hoverClose.restart();
    }

    function hoverHold(): void {
        hoverClose.stop();
    }

    function showPopout(name: string, x: real, screenName: string): void {
        // Drawer lain yang dibuka sengaja menang; popout yang disematkan tidak diganti hover
        if ((active !== "" && active !== "popout" && !hoverOpened) || (popoutPinned && popout !== name))
            return;
        if (hoverOpened)
            close();
        popout = name;
        popoutX = x;
        popoutScreen = screenName;
        popoutClose.stop();
    }

    // name = popout yang ditinggalkan; abaikan kalau popout lain sudah keburu muncul (pindah ikon)
    function leavePopout(name: string): void {
        if (!popoutPinned && popout === name)
            popoutClose.restart();
    }

    // Pemicu popout yang ada di bar (PopoutTrigger mendaftar sendiri), supaya keybind bisa membukanya di
    // bawah ikon yang benar
    property var triggers: []

    function register(trigger: var): void {
        triggers.push(trigger);
    }

    function unregister(trigger: var): void {
        triggers = triggers.filter(t => t !== trigger);
    }

    function togglePopout(name: string): void {
        const monitor = Hyprland.focusedMonitor?.name ?? "";
        const found = triggers.filter(t => t.popout === name && t.visible);
        (found.find(t => t.screenName() === monitor) ?? found[0])?.pin();
    }

    function holdPopout(): void {
        popoutClose.stop();
    }

    // Klik pemicu: sematkan (fokus keyboard + klik di luar menutup); klik lagi = tutup
    function pinPopout(name: string, x: real, screenName: string): void {
        if (popoutPinned && popout === name) {
            close();
            return;
        }
        popout = name;
        popoutX = x;
        popoutScreen = screenName;
        screen = screenName;
        active = "popout";
        hoverOpened = false;
        popoutClose.stop();
    }

    Timer {
        id: popoutClose

        interval: 300
        onTriggered: {
            if (!root.popoutPinned)
                root.popout = "";
        }
    }

    Timer {
        id: hoverClose

        interval: 400
        onTriggered: {
            if (root.hoverOpened)
                root.close();
        }
    }

    // Bar disembunyikan pengguna; drawer tetap bisa dibuka lewat keybind
    property bool barHidden: false

    IpcHandler {
        target: "bar"

        function toggle(): void {
            root.barHidden = !root.barHidden;
        }
    }

    IpcHandler {
        target: "drawers"

        function toggle(name: string): void {
            root.toggle(name);
        }

        function open(name: string): void {
            root.open(name);
        }

        function close(): void {
            root.close();
        }

        // Popout bar: "network", "bluetooth", "audio", "battery", "media"
        function popout(name: string): void {
            root.togglePopout(name);
        }

        function launcher(query: string): void {
            root.toggleLauncher(query);
        }

        // Untuk skrip dan debug
        function state(): string {
            return JSON.stringify({
                active: root.active,
                screen: root.screen,
                popout: root.popout,
                pinned: root.popoutPinned,
                hoverOpened: root.hoverOpened
            });
        }
    }
}
