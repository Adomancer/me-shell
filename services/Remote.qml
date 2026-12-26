pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

// me-mote: laptop dikendalikan dari HP. Daemonnya menulis keadaan ke me-mote.json; perubahan dikirim lewat perintah `control`.
Singleton {
    id: root

    readonly property string cli: `${Paths.home}/.local/bin/control`
    property bool available: false
    // Daemon jalan
    property bool running: false
    // HP boleh menyambung
    readonly property bool enabled: running && adapter.remote
    // Pilihan siaga; hanya berlaku selama HP boleh menyambung
    readonly property bool standby: adapter.standby
    // Halaman Claude Code tampil di HP; mati secara bawaan
    readonly property bool claude: adapter.claude
    // Suspend sedang ditahan
    readonly property bool holding: running && adapter.holding
    readonly property var phones: running ? adapter.phones : []

    function setEnabled(on: bool): void {
        Quickshell.execDetached([cli, on ? "on" : "off"]);
        Toaster.show(on ? "smartphone" : "mobile_off", on ? I18n.tr("Remote HP menyala") : I18n.tr("Remote HP mati"), on ? "" : I18n.tr("HP tidak bisa menyambung sampai dinyalakan lagi"), "");
    }

    function setStandby(on: bool): void {
        Quickshell.execDetached([cli, "standby", on ? "on" : "off"]);
        Toaster.show("bedtime_off", on ? I18n.tr("Siaga menyala") : I18n.tr("Siaga mati"), on ? I18n.tr("Laptop tidak akan suspend, juga saat ditutup") : I18n.tr("Laptop bisa suspend lagi"), "");
    }

    function setClaude(on: bool): void {
        Quickshell.execDetached([cli, "claude", on ? "on" : "off"]);
    }

    Process {
        id: check

        command: ["sh", "-c", "test -x \"$1\" && systemctl --user cat control-daemon", "sh", root.cli]
        running: true
        onExited: code => root.available = code === 0
    }

    FileView {
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/me-mote.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.running = true;
            // Baru dipasang selagi shell jalan
            if (!root.available)
                check.running = true;
        }
        onLoadFailed: root.running = false

        JsonAdapter {
            id: adapter

            property bool remote: false
            property bool standby: false
            property bool claude: false
            property bool holding: false
            property var phones: []
        }
    }
}
