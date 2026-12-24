pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import qs.services
import qs.utils

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    // Prioritaskan player yang sedang memutar
    readonly property MprisPlayer active: players.find(p => p.playbackState === MprisPlaybackState.Playing) ?? players[0] ?? null
    readonly property bool playing: active?.playbackState === MprisPlaybackState.Playing
    readonly property string song: active ? `${active.trackArtist ?? ""}|${active.trackTitle ?? ""}` : ""

    // Durasi, 0 = tidak diketahui. Tanpa cek lengthSupported, Quickshell mengisinya dengan posisi yang terus berubah.
    // Firefox kadang berhenti melaporkannya di tengah lagu, jadi nilai terakhir untuk lagu ini dipegang.
    readonly property real reportedLength: active?.lengthSupported ? active.length : 0
    property real heldLength: 0
    readonly property real length: reportedLength || heldLength

    // Jam lagu sendiri: posisi terakhir yang diketahui (base, saat baseTime) ditambah waktu yang lewat sejak itu.
    // Posisi dari Firefox dibulatkan ke detik penuh, dan kadang kosong sama sekali.
    property real base: 0
    property real baseTime: Date.now()
    property real now: Date.now()
    // Belum ada posisi yang teliti untuk lagu ini; jamnya hanya dihitung dari saat lagunya mulai
    property bool estimated: true
    readonly property real clock: base + (playing ? Math.max(0, now - baseTime) / 1000 : 0)
    // Dibatasi durasi: player yang mengulang lagu bisa melaporkan posisi melewati durasi
    readonly property real position: Math.max(0, length > 0 ? Math.min(clock, length) : clock)
    readonly property real progress: length > 0 ? position / length : 0

    // Jamnya baru disetel: lagu digeser, dijeda, dilanjutkan, atau posisinya diukur ulang
    signal anchored

    function anchor(seconds: real): void {
        const t = Date.now();
        baseTime = t;
        now = t;
        base = Math.max(0, seconds);
        anchored();
    }

    // Posisi pada saat ini juga, tanpa menunggu detak jam di bawah. Bukan untuk binding.
    function exact(): real {
        const t = base + (playing ? Math.max(0, Date.now() - baseTime) / 1000 : 0);
        return length > 0 ? Math.min(t, length) : t;
    }

    // Lompat ke detik tertentu
    function seek(seconds: real): void {
        if (active?.canSeek)
            active.position = seconds;
        anchor(seconds);
    }

    onReportedLengthChanged: {
        if (reportedLength > 0)
            heldLength = reportedLength;
    }
    onSongChanged: {
        heldLength = 0;
        estimated = true;
        anchor(0);
        // Setelah semua metadata lagu baru masuk
        Qt.callLater(() => {
            heldLength = reportedLength;
            // Lagunya sudah berjalan atau dijeda sebelum shell menyala
            if (reportedLength > 0 && active.position > 1.5)
                anchor(active.position);
        });
    }
    onPlayingChanged: {
        // clock sudah memakai nilai playing yang baru, jadi waktu yang lewat dihitung di sini
        anchor(playing ? base : base + (Date.now() - baseTime) / 1000);
    }

    // Digeser dari aplikasinya
    Connections {
        target: root.active

        function onPositionChanged(): void {
            const p = root.active?.position ?? 0;
            if (p > 1.5 && Math.abs(p - root.base - (root.playing ? (Date.now() - root.baseTime) / 1000 : 0)) > 1.5)
                root.anchor(p);
        }
    }

    Variants {
        model: root.playing && root.watched ? [root.active.dbusName] : []

        Process {
            required property string modelData

            command: ["setpriv", "--pdeathsig", "TERM", `${Paths.shell}/daemons/playhead.sh`, modelData]
            running: true
            stdout: SplitParser {
                onRead: line => {
                    const [kind, us] = line.split(" ");
                    const p = Number(us) / 1e6;
                    if (kind === "exact") {
                        root.anchor(p);
                        root.estimated = false;
                    } else if (Math.abs(p - root.clock) > 1) {
                        root.anchor(p);
                    }
                }
            }
        }
    }

    // 75 -> "1:15", 3725 -> "1:02:05"
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const h = Math.floor(s / 3600);
        const m = Math.floor(s % 3600 / 60);
        const ss = String(s % 60).padStart(2, "0");
        return h > 0 ? `${h}:${String(m).padStart(2, "0")}:${ss}` : `${m}:${ss}`;
    }

    // Ada yang sedang menampilkan posisi lagu (panel Musik, popout media, lockscreen, lirik)
    readonly property bool watched: DrawerState.active === "music" || DrawerState.popout === "media" || Session.locked || Session.editingLock || users > 0 || Lyrics.users > 0
    // Ditambah/dikurangi oleh widget yang menampilkan progres lagu
    property int users: 0

    // Jam lagu hanya berdetak selama ada yang melihat. Lirik punya pewaktu sendiri (services/Lyrics.qml).
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.playing && root.watched
        onTriggered: root.now = Date.now()
    }

    IpcHandler {
        target: "media"

        function playPause(): void {
            root.active?.togglePlaying();
        }

        function next(): void {
            root.active?.next();
        }

        function previous(): void {
            root.active?.previous();
        }

        function stop(): void {
            root.active?.stop();
        }

        // Posisi, durasi, dan "perkiraan" kalau pemutarnya tidak melaporkan posisi; untuk mengecek sinkronisasi
        function position(): string {
            root.now = Date.now();
            return `${root.position.toFixed(3)} ${root.length} ${root.estimated ? "perkiraan" : "teliti"} ${root.now}`;
        }
    }
}
