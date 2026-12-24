// Lirik: menebak penyanyi dan judul dari metadata pemutar, memilih hasil lrclib dan NetEase yang cocok, membaca
// format LRC dan YRC (waktu per kata), dan menyamakan waktu keduanya.
//
// Baris = { time (detik), text } dan, kalau waktu per katanya ada, { end, words: [{ time, end, text }] }.
// Spasi antar kata ikut di text katanya.
// Murni JS supaya bisa dites dengan node (tests/lyrics-text.test.cjs).

// Lebih panjang dari ini berarti kumpulan lagu atau podcast; liriknya tidak akan ada
const MAX_LENGTH = 900;
// Beda durasi (detik) yang masih dianggap rekaman yang sama. Video klip biasanya punya pembuka dan penutup.
const TOLERANCE = 30;
const TOLERANCE_LOOSE = 4;
const TOLERANCE_CHECKED = 150;

// Embel-embel yang bukan bagian judul
const NOISE = /\b(official|officiel|video|videoclip|clip|lyrics?|lirik|audio|visuali[sz]er|mv|m\/v|hd|hq|4k|uhd|remaster(ed)?|explicit|karaoke|teks|sub indo|terjemahan|color coded|premiere|full version)\b/i;

function squash(s) {
    return s.replace(/\s+/g, " ").trim();
}

function cleanTitle(title) {
    let s = String(title || "").replace(/（/g, "(").replace(/）/g, ")");
    // Tanda kurung yang isinya embel-embel atau penyanyi tamu
    s = s.replace(/[(\[【「『][^()\[\]【】「」『』]*[)\]】」』]/g, m => NOISE.test(m) || /\b(feat|ft|featuring|prod)\b/i.test(m) ? " " : m);
    s = s.replace(/\s(feat|ft|featuring)\.?\s.*?(?=\s[-–—]\s|$)/i, " ");
    // "Judul | nama kanal", "Judul // live session"
    s = s.split(/\s+(?:\||\/\/|•)\s*/)[0];
    // "Judul - Remastered 2011", "Penyanyi - Judul Official Video"
    const parts = s.split(/\s[-–—]\s/);
    while (parts.length > 1 && /^(\d{4}\s)?(official|remaster(ed)?|lyrics?|lirik|audio|video|radio edit|single version|live)\b/i.test(parts[parts.length - 1].trim()))
        parts.pop();
    s = parts.join(" - ");
    s = s.replace(/\s(official\s+)?(music\s+|lyrics?\s+)?(video|audio|mv)(\s+(clip|hd|hq|4k))*\s*$/i, " ");
    s = s.replace(/\s(official|lyrics?|lirik|hd|hq|4k)\s*$/i, " ");
    // Emoji
    s = s.replace(/[\u2600-\u27bf\ufe0f\u200d]|[\ud83c-\ud83e][\udc00-\udfff]/g, " ");
    s = squash(s.replace(/^["'“”]+|["'“”]+$/g, ""));
    return s || squash(String(title || ""));
}

function cleanArtist(artist) {
    // Nama anggota dalam kurung ikut dibuang; "(G)I-DLE" yang diawali kurung tidak
    const s = String(artist || "").replace(/（/g, "(").replace(/）/g, ")").replace(/(\S)\s*\([^()]*\)/g, "$1 ").replace(/\s[-–—]\sTopic$/i, "").replace(/\s*VEVO$/i, "").replace(/\s+(official|channel|music|tv)(\s+(channel|music|tv))?$/i, "");
    // "A, B & C": lrclib biasanya hanya memakai yang pertama
    return squash(s.split(/\s*(?:,|;|×|\sfeat\.?\s|\sft\.?\s)\s*/i)[0]) || squash(String(artist || ""));
}

// Urutan pencarian, dari yang paling mungkin: { artist, title } atau { q, title, loose: true }
function queries(artist, title) {
    let t = cleanTitle(title);
    const a = cleanArtist(artist);
    // "Judul / X": X nama kanalnya sendiri (THE FIRST TAKE) atau penyanyinya, kebiasaan judul Jepang
    const slash = t.match(/^(.+?)\s+\/\s+([^\/]+)$/);
    const tail = slash ? slash[2].trim() : "";
    const channel = tail !== "" && key(tail) === key(artist);
    if (channel)
        t = slash[1].trim();
    const out = [];
    const add = (x, y) => {
        if (x && y && !out.some(o => o.artist === x && o.title === y))
            out.push({ artist: x, title: y });
    };
    const cut = t.search(/\s[-–—]\s/);
    // Kanal Jepang: "Penyanyi「Judul」"
    const quoted = t.match(/^([^「『]*)[「『]([^」』]+)[」』]/);
    if (quoted)
        add(cleanArtist(quoted[1].trim() || artist), quoted[2].trim());
    if (cut > 0) {
        const left = t.slice(0, cut).trim();
        const right = cleanTitle(t.slice(cut + 3));
        // Judul yang diawali nama penyanyinya sendiri tidak perlu dicoba terbalik
        const own = key(left) === key(a);
        // Kanal seperti THE FIRST TAKE merekam ulang lagunya: rekaman itu dicari lebih dulu. Pencarian bebas, karena
        // nama lagunya di lrclib bermacam-macam ("Judul - Revenge THE FIRST TAKE"); durasinya harus pas.
        if (channel)
            out.push({ q: `${cleanArtist(left)} ${right} ${tail}`, title: right, loose: true });
        add(cleanArtist(left), right);
        if (!own)
            add(cleanArtist(right), left);
    } else {
        if (tail && !channel)
            add(cleanArtist(tail), slash[1].trim());
        add(a, t);
    }
    if (t)
        out.push({ q: t, title: cut > 0 ? "" : t, loose: true });
    return out;
}

// Untuk membandingkan judul: tanpa huruf besar, aksen, spasi, dan tanda baca
function key(s) {
    return String(s || "").normalize("NFKD").toLowerCase().replace(/[\u0300-\u036f]/g, "").replace(/[\s!-\/:-@\[-`{-~\u2010-\u201f\u2026\u00b4]+/g, "");
}

function sameTitle(a, b) {
    const x = key(a);
    const y = key(b);
    if (!x || !y)
        return false;
    return x === y || (Math.min(x.length, y.length) >= 4 && (x.includes(y) || y.includes(x)));
}

// Lirik terbaik dari hasil pencarian: { synced, plain }, atau null kalau tidak ada yang cocok
function pick(results, query, length) {
    const limit = query.loose ? TOLERANCE_LOOSE : TOLERANCE;
    // Pencarian bebas tanpa durasi tidak bisa dipastikan lagunya sama
    if (!Array.isArray(results) || (query.loose && !(length > 0)))
        return null;
    const off = r => length > 0 ? Math.abs((r.duration || 0) - length) : 0;
    const fit = results.filter(r => r && (query.title ? sameTitle(r.trackName, query.title) : key(query.q).includes(key(r.trackName)) && key(query.q).includes(key(r.artistName))) && off(r) <= limit).sort((a, b) => off(a) - off(b) || a.id - b.id);
    const synced = fit.find(r => r.syncedLyrics);
    if (synced)
        return found(synced, synced.syncedLyrics, "");
    const plain = fit.find(r => r.plainLyrics);
    return plain ? found(plain, "", plain.plainLyrics) : null;
}

function found(r, synced, plain) {
    return { synced, plain, artist: r.artistName || "", title: r.trackName || "", length: r.duration || 0 };
}

// Lagu NetEase yang sama persis, atau null. Pencariannya longgar dan penuh cover, jadi judul dan penyanyinya harus sama.
// length 0 = durasi tidak diketahui. checked = isinya nanti dicocokkan dengan lirik lain (align), jadi video klip yang
// jauh lebih panjang dari albumnya tetap boleh.
function pickSong(songs, artist, title, length, checked) {
    if (!Array.isArray(songs))
        return null;
    const want = key(cleanTitle(title));
    const by = key(cleanArtist(artist));
    const off = s => length > 0 ? Math.abs((s.dt || 0) / 1000 - length) : 0;
    const sings = s => (s.ar || []).some(a => key(a.name) === by || (a.alias || []).some(n => key(n) === by));
    const fit = songs.filter(s => s && want && by && key(cleanTitle(s.name)) === want && sings(s) && off(s) <= (checked ? TOLERANCE_CHECKED : TOLERANCE));
    return fit.sort((a, b) => off(a) - off(b))[0] || null;
}

// LRC -> [{ time (detik), text }], urut waktu
function parse(lrc) {
    const out = [];
    let shift = 0;
    for (const raw of String(lrc || "").split(/\r?\n/)) {
        const offset = raw.match(/^\s*\[offset:\s*([+-]?\d+)\s*\]/i);
        if (offset) {
            // Positif = lirik tampil lebih awal
            shift = Number(offset[1]) / 1000;
            continue;
        }
        const head = raw.match(/^\s*((?:\[\d+:\d+(?:[.:]\d+)?\]\s*)+)(.*)$/);
        if (!head)
            continue;
        const text = squash(head[2].replace(/<\d+:\d+(?:\.\d+)?>/g, ""));
        const words = stamped(head[2]);
        // Mesin JS Qt tidak punya matchAll
        const stamp = /\[(\d+):(\d+)(?:[.:](\d+))?\]/g;
        let m;
        while ((m = stamp.exec(head[1])) !== null)
            out.push({ time: Number(m[1]) * 60 + Number(m[2]) + Number("0." + (m[3] || "0")), text, words });
    }
    return out.sort((a, b) => a.time - b.time).map((l, i) => {
        const line = { time: Math.max(0, l.time - shift), text: l.text };
        // Baris yang diulang dengan beberapa waktu tidak bisa memakai waktu kata yang sama
        if (l.words.length === 0 || Math.abs(l.words[0].time - l.time) > 3)
            return line;
        const next = i + 1 < out.length ? out[i + 1].time : Infinity;
        const last = l.words[l.words.length - 1];
        last.end = Math.max(last.time, Math.min(next, last.time + 1));
        return moved(Object.assign(line, { time: l.time, end: last.end, words: l.words }), -shift);
    });
}

// "<00:12.00> satu <00:12.50> dua" -> kata; end kata terakhir belum diketahui
function stamped(s) {
    const stamp = /<(\d+):(\d+(?:\.\d+)?)>([^<]*)/g;
    const out = [];
    let m;
    while ((m = stamp.exec(s)) !== null) {
        const time = Number(m[1]) * 60 + Number(m[2]);
        if (out.length > 0 && out[out.length - 1].end < 0)
            out[out.length - 1].end = time;
        const text = squash(m[3]);
        if (text)
            out.push({ time, end: -1, text });
    }
    return out.map((w, i) => ({ time: w.time, end: w.end, text: i + 1 < out.length ? w.text + " " : w.text }));
}

function moved(line, by) {
    const at = t => Math.max(0, t + by);
    return {
        time: at(line.time),
        text: line.text,
        end: at(line.end),
        words: line.words.map(w => ({ time: at(w.time), end: at(w.end), text: w.text }))
    };
}

// YRC dari NetEase: [awal,lama](awal,lama,0)kata (awal,lama,0)kata, dalam milidetik sejak awal lagu
function parseYrc(yrc) {
    const out = [];
    for (const raw of String(yrc || "").split(/\r?\n/)) {
        const head = raw.match(/^\s*\[(\d+),(\d+)\](.*)$/);
        if (!head)
            continue;
        const words = [];
        // Kata boleh berisi tanda kurung; yang memisahkan hanya kurung berisi tiga angka
        const parts = head[3].split(/\((\d+),(\d+),\d+\)/);
        for (let i = 1; i + 2 < parts.length; i += 3) {
            const time = Number(parts[i]) / 1000;
            const text = parts[i + 2].replace(/\s+/g, " ");
            if (text.trim())
                words.push({ time, end: time + Number(parts[i + 1]) / 1000, text });
            else if (words.length > 0 && text)
                words[words.length - 1].text = words[words.length - 1].text.trim() + " ";
        }
        if (words.length === 0)
            continue;
        words[words.length - 1].text = words[words.length - 1].text.trim();
        words[0].text = words[0].text.replace(/^\s+/, "");
        const text = words.map(w => w.text).join("");
        const start = Math.min(Number(head[1]) / 1000, words[0].time);
        if (!isCredit(text))
            out.push({ time: start, text, end: Math.max(...words.map(w => w.end)), words });
    }
    return out.sort((a, b) => a.time - b.time);
}

// "作词 : Nama", "Produced by: Nama": bukan bagian lagu
function isCredit(text) {
    return /^[^:：]{0,12}[词詞曲编編制製混录錄母][^:：]{0,8}\s*[:：]/.test(text) || /^(written|composed|lyrics|music|produced|arranged|mixed|mastered)( by)?\s*[:：]/i.test(text);
}

function median(list) {
    const s = list.slice().sort((a, b) => a - b);
    return s.length > 0 ? s[s.length >> 1] : 0;
}

// Jeda musik di antara dua baris yang tidak ditandai: beri baris kosong, supaya baris lama tidak menyala terus
function withBreaks(lines) {
    const out = [];
    lines.forEach((l, i) => {
        out.push(l);
        if (l.words && l.text && i + 1 < lines.length && lines[i + 1].time - l.end > 6)
            out.push({ time: l.end + 1, text: "" });
    });
    return out;
}

// Baris dengan waktu per kata (worded), digeser supaya cocok dengan waktu lirik lain dari lagu yang sama (lines).
// keep = waktu worded sudah cocok dengan rekaman yang diputar, jadi hanya diperiksa. null = liriknya ternyata berbeda.
// Geserannya dihitung per bagian, jadi rekaman dengan jeda tambahan di tengah tetap pas.
function align(worded, lines, keep) {
    const near = [];
    let from = 0;
    const theirs = lines.map(l => key(l.text));
    worded.forEach((w, i) => {
        const k = key(w.text);
        if (!k)
            return;
        for (let j = from; j < theirs.length && j < from + 8; j++) {
            const o = theirs[j];
            if (o === k || (Math.min(o.length, k.length) >= 6 && (o.startsWith(k) || k.startsWith(o)))) {
                near.push({ i, by: lines[j].time - w.time });
                from = j + 1;
                break;
            }
        }
    });
    const filled = theirs.filter(k => k).length;
    if (near.length < Math.max(3, 0.4 * Math.min(worded.length, filled)))
        return null;
    if (keep)
        return withBreaks(worded);
    // Median beberapa baris di sekitarnya: satu baris yang waktunya meleset tidak ikut menggeser kata
    const local = near.map((_, n) => median(near.slice(Math.max(0, n - 3), n + 4).map(o => o.by)));
    if (median(near.map((o, n) => Math.abs(o.by - local[n]))) > 0.6)
        return null;
    let n = 0;
    const out = worded.map((w, i) => {
        while (n + 1 < near.length && Math.abs(near[n + 1].i - i) <= Math.abs(near[n].i - i))
            n++;
        return moved(w, local[n]);
    });
    return withBreaks(out.sort((a, b) => a.time - b.time));
}

// Bagian kata yang sudah dinyanyikan pada detik t, 0..1
function sung(word, t) {
    return word.end > word.time ? Math.max(0, Math.min(1, (t - word.time) / (word.end - word.time))) : t >= word.time ? 1 : 0;
}

// Indeks baris yang sedang dinyanyikan pada detik t, -1 = belum mulai
function indexAt(lines, t) {
    let lo = 0;
    let hi = lines.length;
    while (lo < hi) {
        const mid = (lo + hi) >> 1;
        if (lines[mid].time <= t)
            lo = mid + 1;
        else
            hi = mid;
    }
    return lo - 1;
}
