// Lirik: menebak penyanyi dan judul dari metadata pemutar, memilih hasil lrclib yang cocok, dan membaca format LRC.
// Murni JS supaya bisa dites dengan node (tests/lyrics-text.test.cjs).

// Lebih panjang dari ini berarti kumpulan lagu atau podcast; liriknya tidak akan ada
const MAX_LENGTH = 900;
// Beda durasi (detik) yang masih dianggap rekaman yang sama. Video klip biasanya punya pembuka dan penutup.
const TOLERANCE = 30;
const TOLERANCE_LOOSE = 4;

// Embel-embel yang bukan bagian judul
const NOISE = /\b(official|officiel|video|videoclip|clip|lyrics?|lirik|audio|visuali[sz]er|mv|m\/v|hd|hq|4k|uhd|remaster(ed)?|explicit|karaoke|teks|sub indo|terjemahan|color coded|premiere|full version)\b/i;

function squash(s) {
    return s.replace(/\s+/g, " ").trim();
}

function cleanTitle(title) {
    let s = String(title || "");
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
    const s = String(artist || "").replace(/\s[-–—]\sTopic$/i, "").replace(/\s*VEVO$/i, "").replace(/\s+(official|channel|music|tv)(\s+(channel|music|tv))?$/i, "");
    // "A, B & C": lrclib biasanya hanya memakai yang pertama
    return squash(s.split(/\s*(?:,|;|\sfeat\.?\s|\sft\.?\s)\s*/i)[0]) || squash(String(artist || ""));
}

// Urutan pencarian, dari yang paling mungkin: { artist, title } atau { q, title, loose: true }
function queries(artist, title) {
    const t = cleanTitle(title);
    const a = cleanArtist(artist);
    const out = [];
    const add = (x, y) => {
        if (x && y && !out.some(o => o.artist === x && o.title === y))
            out.push({ artist: x, title: y });
    };
    const cut = t.search(/\s[-–—]\s/);
    if (cut > 0) {
        const left = t.slice(0, cut).trim();
        const right = cleanTitle(t.slice(cut + 3));
        // Judul yang diawali nama penyanyinya sendiri tidak perlu dicoba terbalik
        const own = key(left) === key(a);
        add(cleanArtist(left), right);
        if (!own)
            add(cleanArtist(right), left);
    } else {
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
        return { synced: synced.syncedLyrics, plain: "" };
    const plain = fit.find(r => r.plainLyrics);
    return plain ? { synced: "", plain: plain.plainLyrics } : null;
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
        // Mesin JS Qt tidak punya matchAll
        const stamp = /\[(\d+):(\d+)(?:[.:](\d+))?\]/g;
        let m;
        while ((m = stamp.exec(head[1])) !== null)
            out.push({ time: Number(m[1]) * 60 + Number(m[2]) + Number("0." + (m[3] || "0")), text });
    }
    return out.map(l => ({ time: Math.max(0, l.time - shift), text: l.text })).sort((a, b) => a.time - b.time);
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
