//@ pragma UseQApplication
//@ pragma IconTheme Adwaita

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.modules.background
import qs.modules.desktop
import qs.modules.drawers
import qs.modules.lock
import qs.modules.picker
import qs.modules.polkit
import qs.modules.wallpaper

ShellRoot {
    Component.onCompleted: {
        Keybinds.ensureFiles();
        // Singleton baru dibuat saat pertama disentuh; service latar ini harus jalan sejak start
        Idle.inhibited;
        Clipboard.watching;
        Keyboard.layout;
        Updates.count;
        Todo.pending;
        Usage.ready;
        Ticker.ready;
    }

    IpcHandler {
        target: "shell"

        // Muat ulang seluruh shell tanpa mematikan prosesnya
        function reload(): void {
            Quickshell.reload(true);
        }
    }

    Background {}

    Desktop {}

    DesktopEditor {}

    Lock {}

    LockEditor {}

    Picker {}

    WallpaperPicker {}

    PolkitPrompt {}

    // Bar + drawer untuk setiap monitor
    Variants {
        model: Quickshell.screens

        Drawers {}
    }
}
