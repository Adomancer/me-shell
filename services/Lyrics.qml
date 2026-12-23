pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../utils/LyricsText.js" as LyricsText

// Lirik dari lrclib.net (ide dari backend lirik Caelestia), di-cache di ~/.cache/me-shell/lyrics.
// Judul dari YouTube dibersihkan dulu, lalu beberapa tebakan dicoba berurutan (utils/LyricsText.js).
// Hanya diambil selama ada yang menampilkannya (users > 0), misalnya panel Musik.
Singleton {
    id: root

    property int users: 0
    // [{ time (detik), text }] untuk lirik tersinkron; kosong kalau tidak ada
    property var lines: []
    // Baris lirik tanpa waktu; hanya terisi kalau yang tersinkron tidak ada
    property var plain: []
    // "", "loading", "none", "error" (jaringan), "ok"
    property string status: ""
    readonly property bool available: lines.length > 0
    readonly property var track: Media.active ? {
        artist: Media.active.trackArtist ?? "",
        title: Media.active.trackTitle ?? "",
        length: Media.length > 0 ? Math.max(1, Math.round(Media.length)) : 0
    } : null
    readonly property string key: track && track.title ? `${track.artist}|${track.title}|${track.length}` : ""
    property string loadedKey: ""
    // Lagu yang liriknya sedang tampil
    property string song: ""
    // Geseran untuk lagu ini dalam detik, positif = lirik tampil lebih lambat. Video klip sering punya pembuka.
    readonly property real offset: adapter.offsets[Qt.md5(Media.song)] ?? 0
    // Baris yang sedang dinyanyikan (sedikit lebih awal supaya tidak terasa telat)
    readonly property int index: available ? LyricsText.indexAt(lines, Media.position - offset + 0.15) : -1
    readonly property string current: lines[index]?.text ?? ""

    property var queue: []
    property var query: null
    property bool failed: false

    function nudge(delta: real): void {
        // Posisinya sendiri masih perkiraan: yang digeser jamnya, bukan lirik lagu ini
        if (Media.estimated) {
            Media.anchor(Media.position - delta);
            return;
        }
        const all = Object.assign({}, adapter.offsets);
        const next = Math.round((offset + delta) * 10) / 10;
        if (next === 0)
            delete all[Qt.md5(Media.song)];
        else
            all[Qt.md5(Media.song)] = next;
        adapter.offsets = all;
        offsets.writeAdapter();
    }

    // Lompat ke baris n. Kalau pemutarnya tidak menurut, jamnya tetap disamakan dengan baris yang diklik.
    function seek(n: int): void {
        if (lines[n])
            Media.seek(Math.max(0, lines[n].time + offset));
    }

    function show(found: var): void {
        lines = found ? LyricsText.parse(found.synced) : [];
        plain = found && lines.length === 0 ? found.plain.split(/\r?\n/) : [];
        status = found ? "ok" : failed ? "error" : "none";
        // Gagal karena jaringan: dicoba lagi saat dibuka berikutnya
        if (status === "error")
            loadedKey = "";
    }

    function clear(): void {
        lines = [];
        plain = [];
        status = "";
    }

    function cacheFile(): string {
        return `${Paths.cache}/lyrics/${Qt.md5(loadedKey)}.json`;
    }

    function fetch(): void {
        // Selesai mengambil lagu sebelumnya akan memanggil ini lagi
        if (!Config.lyricsEnabled || users <= 0 || key === "" || key === loadedKey || proc.running)
            return;
        loadedKey = key;
        failed = false;
        if (track.length > LyricsText.MAX_LENGTH) {
            clear();
            status = "none";
            return;
        }
        if (!available)
            status = "loading";
        queue = LyricsText.queries(track.artist, track.title);
        query = null;
        proc.command = ["cat", cacheFile()];
        proc.running = true;
    }

    function searchNext(): void {
        if (queue.length === 0) {
            show(null);
            return;
        }
        query = queue[0];
        queue = queue.slice(1);
        const args = query.loose ? [`q=${query.q}`] : [`artist_name=${query.artist}`, `track_name=${query.title}`];
        proc.command = ["curl", "-fsS", "--max-time", "10", "-G", "https://lrclib.net/api/search", "-H", "User-Agent: me-shell (https://github.com/Adomancer/me-shell)"].concat(...args.map(a => ["--data-urlencode", a]));
        proc.running = true;
    }

    onKeyChanged: {
        // Jangan tampilkan lirik lagu sebelumnya. Kalau hanya durasinya yang baru diketahui, liriknya tetap tampil
        // sampai hasil yang lebih cocok datang.
        if (Media.song !== song) {
            song = Media.song;
            clear();
        }
        debounce.restart();
    }
    onUsersChanged: debounce.restart()

    Timer {
        id: debounce

        interval: 600
        onTriggered: root.fetch()
    }

    Process {
        id: proc

        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            // Lagunya sudah ganti selama mengambil
            if (root.loadedKey !== root.key || root.key === "") {
                root.loadedKey = "";
                debounce.restart();
                return;
            }
            let data = null;
            try {
                data = JSON.parse(out.text);
            } catch (e) {}
            if (root.query === null) {
                // Dari cache
                data ? root.show(data) : root.searchNext();
                return;
            }
            if (code !== 0)
                root.failed = true;
            const found = LyricsText.pick(data, root.query, root.track.length);
            if (!found) {
                root.searchNext();
                return;
            }
            root.show(found);
            Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1.tmp" && mv "$1.tmp" "$1"', "sh", root.cacheFile(), JSON.stringify(found)]);
        }
    }

    FileView {
        id: offsets

        path: `${Paths.state}/lyric-offsets.json`
        printErrors: false

        JsonAdapter {
            id: adapter

            property var offsets: ({})
        }
    }
}
