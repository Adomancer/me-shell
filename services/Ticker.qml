pragma Singleton

import Quickshell
import QtQuick
import qs.services
import qs.utils

// Apa yang sedang ditampilkan titik-titik jam di tengah bar. Biasanya jam; perubahan volume, kecerahan,
// timer, rekaman, dan lagu baru meminjamnya sebentar lalu jamnya kembali.
Singleton {
    id: root

    // "clock", "volume", "brightness", "focus", "record", "music"
    property string kind: "clock"
    property string title: ""
    // Abaikan perubahan saat startup (Pipewire baru siap, pemutar baru terdeteksi)
    property bool ready: false

    function show(k: string, duration: int): void {
        if (!ready || Session.locked)
            return;
        // Slider di panel Sistem sudah menampilkan nilainya
        if ((k === "volume" || k === "brightness") && DrawerState.active === "system")
            return;
        if (k === "focus" && DrawerState.active === "focus")
            return;
        // Yang sedang diubah pengguna menang atas kabar latar
        if (k === "music" && (kind === "volume" || kind === "brightness" || DrawerState.active === "music"))
            return;
        kind = k;
        back.interval = duration;
        back.restart();
    }

    Timer {
        id: back

        onTriggered: root.kind = "clock"
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.ready = true
    }

    Connections {
        target: Audio

        function onVolumeChanged(): void {
            root.show("volume", 1500);
        }

        function onMutedChanged(): void {
            root.show("volume", 1500);
        }
    }

    // Judul dan status putar datang terpisah, kadang bertahap; tunggu tenang dulu
    readonly property string track: Media.playing ? Media.active?.trackTitle ?? "" : ""

    onTrackChanged: settle.restart()

    Timer {
        id: settle

        interval: 400
        onTriggered: {
            if (root.track === "" || root.track === root.title)
                return;
            root.title = root.track;
            root.show("music", 4000);
        }
    }

    Connections {
        target: Focus

        function onModeChanged(): void {
            if (Focus.mode !== "idle")
                root.show("focus", 4000);
        }

        function onRunningChanged(): void {
            if (Focus.mode !== "idle")
                root.show("focus", 4000);
        }
    }

    // Sepuluh detik terakhir dihitung mundur di jam
    readonly property bool lastSeconds: Focus.countdown && Focus.running && Focus.left <= 10

    onLastSecondsChanged: {
        if (lastSeconds)
            show("focus", 10500);
    }

    Connections {
        target: Recorder

        function onRecordingChanged(): void {
            if (Recorder.recording)
                root.show("record", 4000);
        }
    }
}
