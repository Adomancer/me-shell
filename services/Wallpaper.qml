pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

// Wallpaper aktif disimpan di ~/.local/state/me-shell/wallpaper.json.
// Setiap ganti wallpaper, warna digenerate ulang lewat matugen.
Singleton {
    id: root

    readonly property string current: adapter.path
    // Warna terminal (kitty, starship) belum pernah dibuat, misalnya setelah update dari versi lama
    property bool termColorsMissing: false
    readonly property bool regenTerm: termColorsMissing && current !== ""

    function generate(p: string): void {
        Quickshell.execDetached(["sh", `${Paths.shell}/scripts/gen-colors.sh`, p, Config.colorMode]);
    }

    function set(path: string): void {
        const p = Paths.expand(path);
        adapter.path = p;
        file.writeAdapter();
        generate(p);
        Toaster.show("wallpaper", I18n.tr("Wallpaper diganti"), p.split("/").pop(), p);
    }

    onRegenTermChanged: {
        if (regenTerm)
            Qt.callLater(() => {
                termColorsMissing = false;
                generate(current);
            });
    }

    FileView {
        path: `${Paths.state}/kitty-colors.conf`
        onLoadFailed: root.termColorsMissing = true
    }

    FileView {
        id: file

        path: `${Paths.state}/wallpaper.json`
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter

            property string path: ""
        }
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): void {
            root.set(path);
        }

        // Buka atau tutup pemilihnya
        function pick(): void {
            Session.pickingWallpaper ? Session.pickingWallpaper = false : Session.pickWallpaper();
        }

        function get(): string {
            return root.current;
        }
    }
}
