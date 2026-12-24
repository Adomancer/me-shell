pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../utils/DesktopLayout.js" as DesktopLayout

// Widget desktop yang terpasang (config: desktopWidgets, desktopLayout). Aturannya di utils/DesktopLayout.js.
Singleton {
    id: root

    readonly property bool enabled: Config.desktopWidgets
    readonly property var items: DesktopLayout.normalize(Config.desktopLayout)
    // Setting v2.0: jam, visualizer, dan lirik desktop yang terpisah
    readonly property bool legacy: Config.ready && (Config.desktopClock || Config.desktopVisualizer || Config.desktopLyrics)

    function save(list: var): void {
        Config.set("desktopLayout", list);
    }

    // Desktop yang masih kosong langsung diisi gaya "Tenang", supaya menyalakannya terlihat hasilnya
    function setEnabled(on: bool): void {
        if (on && items.length === 0)
            save(DesktopLayout.preset("calm"));
        Config.set("desktopWidgets", on);
    }

    function migrate(): void {
        if (!legacy)
            return;
        if (items.length === 0)
            save(DesktopLayout.fromLegacy({
                clock: Config.desktopClock,
                position: Config.desktopClockPosition,
                visualizer: Config.desktopVisualizer,
                lyrics: Config.desktopLyrics
            }));
        Config.set("desktopWidgets", true);
        Config.set("desktopClock", false);
        Config.set("desktopVisualizer", false);
        Config.set("desktopLyrics", false);
    }

    onLegacyChanged: Qt.callLater(migrate)
    Component.onCompleted: Qt.callLater(migrate)

    IpcHandler {
        target: "widgets"

        // Buka atau tutup editor
        function edit(): void {
            Session.editingDesktop ? Session.editingDesktop = false : Session.editDesktop(0);
        }

        function toggle(): void {
            root.setEnabled(!root.enabled);
        }
    }
}
