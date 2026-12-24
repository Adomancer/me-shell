pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.services
import qs.utils

// Rekam layar lewat wf-recorder. Berhenti = SIGINT supaya file video ditutup dengan benar.
Singleton {
    id: root

    property bool available: false
    readonly property bool recording: proc.running
    property int elapsed: 0
    readonly property string elapsedText: `${Math.floor(elapsed / 60)}:${String(elapsed % 60).padStart(2, "0")}`

    function toggle(): void {
        if (recording)
            stop();
        else
            screen();
    }

    // Seluruh monitor yang sedang fokus
    function screen(): void {
        start(["-o", Hyprland.focusedMonitor?.name ?? ""]);
    }

    function region(x: real, y: real, w: real, h: real): void {
        start(["-g", `${Math.round(x)},${Math.round(y)} ${Math.round(w)}x${Math.round(h)}`]);
    }

    function start(args: var): void {
        if (recording)
            return;
        if (!available) {
            Toaster.show("error", I18n.tr("wf-recorder tidak ada"), I18n.tr("Install wf-recorder untuk merekam layar"), "");
            return;
        }
        DrawerState.close();
        const file = `${Config.recordingDir}/Recording_${Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh-mm-ss")}.mp4`;
        proc.file = file;
        proc.command = ["setpriv", "--pdeathsig", "TERM", "sh", "-c", 'f="$1"; shift; mkdir -p "$(dirname "$f")" && exec wf-recorder -f "$f" "$@"', "sh", file, ...args, ...(Config.recordAudio ? ["-a"] : [])];
        // Tunggu drawer/picker hilang supaya tidak ikut terekam
        startDelay.restart();
    }

    function stop(): void {
        if (recording)
            proc.signal(2);
    }

    Process {
        command: ["sh", "-c", "command -v wf-recorder"]
        running: true
        onExited: code => root.available = code === 0
    }

    Timer {
        id: startDelay

        interval: 300
        onTriggered: proc.running = true
    }

    Process {
        id: proc

        property string file

        onRunningChanged: {
            if (running) {
                root.elapsed = 0;
                Toaster.show("screen_record", I18n.tr("Merekam layar"), I18n.tr("Klik indikator di bar untuk berhenti"), "");
            }
        }
        onExited: code => {
            // SIGINT membuat wf-recorder keluar dengan 0 setelah menutup file
            if (code === 0 || root.elapsed > 0)
                Toaster.show("video_file", I18n.tr("Rekaman disimpan"), file.split("/").pop(), "");
            else
                Toaster.show("error", I18n.tr("Rekaman gagal"), I18n.tr("wf-recorder keluar dengan kode %1", code), "");
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed++
    }

    IpcHandler {
        target: "recorder"

        function toggle(): void {
            root.toggle();
        }

        // Untuk keybind: berhenti kalau sedang merekam, kalau tidak buka picker
        function region(): void {
            root.recording ? root.stop() : Screenshot.openPicker("record");
        }

        function isRecording(): bool {
            return root.recording;
        }
    }
}
