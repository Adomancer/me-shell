pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils
import "../utils/LyricsText.js" as LyricsText
import "../utils/Romanize.js" as Romanize

// Lirik tersinkron, di-cache di ~/.cache/me-shell/lyrics.
//
// 1. lrclib.net (ide dari backend lirik Caelestia) punya banyak rekaman per lagu; yang durasinya paling cocok dengan
//    yang diputar langsung ditampilkan. Judul dari YouTube dibersihkan dulu, lalu beberapa tebakan dicoba berurutan.
// 2. NetEase (ide dari serpantinum) punya waktu per kata, tapi untuk rekaman albumnya. Waktunya disamakan dengan lirik
//    dari langkah 1, jadi kata-katanya tetap pas di video klip. Kalau lrclib kosong, lirik NetEase dipakai langsung.
//
// 3. Aksara selain latin ditulis cara bacanya (MeCab dan ICU, utils/Romanize.js). Pencocokan di atas tetap memakai
//    teks aslinya (source); lines dan plain adalah yang ditampilkan.
//
// Aturan pencocokannya di utils/LyricsText.js. Hanya diambil selama ada yang menampilkannya (users > 0).
Singleton {
    id: root

    property int users: 0
    // [{ time (detik), text, end?, words? }] untuk lirik tersinkron; kosong kalau tidak ada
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
    // Baris yang sedang dinyanyikan, -1 = belum mulai. Berganti sedikit lebih awal supaya tidak terasa telat.
    property int index: -1
    readonly property real lead: 0.15
    readonly property string current: lines[index]?.text ?? ""

    // Lirik asli { lines, plain }, dan bacaan latinnya { teks: bacaan }
    property var source: ({
            lines: [],
            plain: []
        })
    readonly property bool timed: source.lines.length > 0
    property var roman: ({})
    // Permintaan yang belum dijawab, dan lagu yang sedang ditanyakan
    property var chunks: []
    property string romanSong: ""
    // Argumen store() terakhir untuk lagu ini; null = belum disimpan
    property var stored: null

    property var queue: []
    // Pencarian lrclib yang sedang berjalan, dan hasil yang cocok
    property var query: null
    property var match: null
    property bool failed: false
    // Dipanggil dengan (data JSON atau null) setelah proc selesai
    property var next: null

    // Posisi lagu menurut waktu lirik, untuk mewarnai kata. Bukan untuk binding.
    function clock(): real {
        return Media.exact() - offset;
    }

    // Tentukan barisnya, lalu tidur sampai tepat saat baris berikutnya mulai
    function sync(): void {
        const t = clock() + lead;
        index = available ? LyricsText.indexAt(lines, t) : -1;
        const upcoming = lines[index + 1];
        if (upcoming && Media.playing && users > 0) {
            wake.interval = Math.max(1, Math.ceil((upcoming.time - t) * 1000));
            wake.restart();
        } else {
            wake.stop();
        }
    }

    function nudge(delta: real): void {
        // Posisinya sendiri masih perkiraan: yang digeser jamnya, bukan lirik lagu ini
        if (Media.estimated) {
            Media.anchor(Media.exact() - delta);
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

    // { lines, plain }; keduanya kosong = tidak ada lirik
    function show(result: var): void {
        source = {
            lines: result.lines,
            plain: result.lines.length > 0 ? [] : result.plain
        };
        romanize();
        status = timed || source.plain.length > 0 ? "ok" : failed ? "error" : "none";
        // Gagal karena jaringan: dicoba lagi saat dibuka berikutnya
        if (status === "error")
            loadedKey = "";
    }

    // Selama bacaannya ditanyakan, yang sedang tampil dibiarkan. Kalau programnya tidak ada, teks aslinya yang tampil.
    function romanize(): void {
        if (romanizer.running)
            return;
        chunks = Config.lyricsRomanize ? Romanize.missing(source, roman) : [];
        romanSong = song;
        askNext();
    }

    function askNext(): void {
        if (chunks.length > 0) {
            romanizer.command = Romanize.command(chunks[0]);
            romanizer.running = true;
            return;
        }
        const shown = Config.lyricsRomanize ? Romanize.convert(source, roman) : source;
        lines = shown.lines;
        plain = shown.plain;
    }

    function clear(): void {
        source = {
            lines: [],
            plain: []
        };
        roman = {};
        stored = null;
        lines = [];
        plain = [];
        status = "";
    }

    function run(command: var, then: var): void {
        next = then;
        proc.command = command;
        proc.running = true;
    }

    // words = NetEase sudah ditanya, jadi tidak perlu dicari lagi saat cache ini dibaca
    function store(words: bool): void {
        stored = words;
        const data = JSON.stringify({
            version: 2,
            words,
            length: match?.length ?? 0,
            artist: match?.artist ?? "",
            title: match?.title ?? "",
            lines: source.lines,
            plain: source.plain,
            roman
        });
        const file = `${Paths.cache}/lyrics/${Qt.md5(loadedKey)}.json`;
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1.tmp" && mv "$1.tmp" "$1"', "sh", file, data]);
    }

    function fetch(): void {
        // Selesai mengambil lagu sebelumnya akan memanggil ini lagi
        if (!Config.lyricsEnabled || users <= 0 || key === "" || key === loadedKey || proc.running)
            return;
        loadedKey = key;
        failed = false;
        match = null;
        if (track.length > LyricsText.MAX_LENGTH) {
            clear();
            status = "none";
            return;
        }
        if (!available)
            status = "loading";
        queue = LyricsText.queries(track.artist, track.title);
        run(["cat", `${Paths.cache}/lyrics/${Qt.md5(loadedKey)}.json`], data => {
            if (data?.version !== 2) {
                searchNext();
                return;
            }
            match = data;
            stored = data.words;
            roman = data.roman ?? {};
            show(data);
            if (!data.words)
                searchWords();
        });
    }

    function searchNext(): void {
        if (queue.length === 0) {
            searchWords();
            return;
        }
        query = queue[0];
        queue = queue.slice(1);
        const args = query.loose ? [`q=${query.q}`] : [`artist_name=${query.artist}`, `track_name=${query.title}`];
        run(["curl", "-fsS", "--max-time", "10", "-G", "https://lrclib.net/api/search", "-H", "User-Agent: me-shell (https://github.com/Adomancer/me-shell)"].concat(...args.map(a => ["--data-urlencode", a])), data => {
            const found = LyricsText.pick(data, query, track.length);
            if (!found) {
                searchNext();
                return;
            }
            match = found;
            show({
                lines: LyricsText.parse(found.synced),
                plain: found.synced ? [] : found.plain.split(/\r?\n/)
            });
            store(false);
            searchWords();
        });
    }

    function netease(path: string, args: var, then: var): void {
        run(["curl", "-fsS", "--max-time", "8", "-G", `https://music.163.com/api/${path}`, "-A", "Mozilla/5.0", "-H", "Referer: https://music.163.com"].concat(...args.map(a => ["--data-urlencode", a])), then);
    }

    // Langkah 2. Yang sudah tampil tidak pernah hilang karena langkah ini gagal.
    function searchWords(): void {
        // Sudah punya waktu per kata dari lrclib
        const done = source.lines.some(l => l.words);
        // Judul di lrclib kadang judul videonya, jadi tebakan dari pemutar ikut dicoba
        const guesses = LyricsText.queries(track.artist, track.title).filter(q => !q.loose);
        if (match && !guesses.some(q => q.artist === match.artist && q.title === match.title))
            guesses.unshift(match);
        if (!Config.lyricsWords || done || guesses.length === 0) {
            if (!match)
                show({
                    lines: [],
                    plain: []
                });
            else if (done)
                store(true);
            return;
        }
        const seen = failed;
        failed = false;
        findSong(guesses.slice(0, 3), seen);
    }

    function findSong(guesses: var, seen: bool): void {
        const guess = guesses[0];
        netease("cloudsearch/pc", [`s=${guess.artist} ${guess.title}`, "type=1", "limit=10"], data => {
            const song = LyricsText.pickSong(data?.result?.songs, guess.artist, guess.title, track.length || match?.length || 0, timed);
            if (!song) {
                guesses.length > 1 ? findSong(guesses.slice(1), seen) : finish(null, seen);
                return;
            }
            netease("song/lyric/v1", [`id=${song.id}`, "lv=0", "yv=0", "tv=0", "kv=0", "rv=0"], d => {
                const words = LyricsText.parseYrc(d?.yrc?.lyric);
                const theirs = song.dt / 1000;
                if (timed && words.length > 0) {
                    // Durasi NetEase sama cocoknya dengan rekaman yang diputar: waktunya lebih teliti daripada lrclib
                    const keep = track.length > 0 && Math.abs(theirs - track.length) <= Math.min(2, Math.abs((match.length || Infinity) - track.length) + 1);
                    finish(LyricsText.align(words, source.lines, keep), seen);
                } else if (!timed) {
                    finish(words.length > 0 ? LyricsText.withBreaks(words) : LyricsText.parse(d?.lrc?.lyric).filter(l => !LyricsText.isCredit(l.text)), seen);
                } else {
                    finish(null, seen);
                }
            });
        });
    }

    function finish(better: var, lrclibFailed: bool): void {
        const offline = failed;
        failed = offline || lrclibFailed;
        if (better?.length > 0)
            show({
                lines: better,
                plain: []
            });
        else if (!match)
            show({
                lines: [],
                plain: []
            });
        // Tanpa jaringan hasilnya belum pasti; yang dari lrclib sudah disimpan
        if (status === "ok" && !offline)
            store(true);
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
    onUsersChanged: {
        debounce.restart();
        sync();
    }
    onLinesChanged: sync()
    onOffsetChanged: sync()

    Connections {
        target: Media

        function onAnchored(): void {
            root.sync();
        }
    }

    Connections {
        target: Config

        function onLyricsRomanizeChanged(): void {
            root.romanize();
        }
    }

    Timer {
        id: wake

        onTriggered: root.sync()
    }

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
            // "cat" gagal hanya berarti belum ada di cache
            if (code !== 0 && command[0] === "curl")
                root.failed = true;
            root.next(data);
        }
    }

    Process {
        id: romanizer

        stdout: StdioCollector {
            id: romanOut
        }
        onExited: () => {
            // Lagunya sudah ganti selama bertanya
            if (root.romanSong !== root.song) {
                root.romanize();
                return;
            }
            const chunk = root.chunks[0];
            const found = Romanize.answer(chunk, romanOut.text);
            root.chunks = root.chunks.slice(1);
            if (found)
                root.roman = Object.assign({}, root.roman, found);
            if (root.chunks.length > 0) {
                root.askNext();
                return;
            }
            // Sementara bertanya, liriknya bisa sudah diganti dengan yang punya waktu per kata
            const left = found && Config.lyricsRomanize ? Romanize.missing(root.source, root.roman) : [];
            if (left.length > 0 && left.every(c => c.items.every(i => !chunk.items.includes(i))))
                root.chunks = left;
            root.askNext();
            if (found && root.stored !== null && root.loadedKey !== "")
                root.store(root.stored);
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
