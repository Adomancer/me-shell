// Lirik beraksara lain (Jepang, Korea, Mandarin, Rusia, Arab, ...) ditulis dengan huruf latin.
//
// Dikerjakan di komputer ini: MeCab memecah kalimat Jepang dan tahu bacaan kanjinya, uconv (ICU) untuk aksara lain.
// Di sini teksnya dipotong menjadi bagian yang perlu ditanyakan, lalu hasilnya disusun kembali. Kata yang sudah latin
// tidak disentuh. Waktu per kata dipindahkan ke kata latinnya.
// Murni JS supaya bisa dites dengan node (tests/romanize.test.cjs).

const LATIN = /[A-Za-z\u00c0-\u024f\u1e00-\u1eff\uff21-\uff3a\uff41-\uff5a]/;
const KANA = /[\u3041-\u3096\u30a1-\u30fa\u30fc\uff66-\uff9d]/;
const HAN = /[\u3400-\u4dbf\u4e00-\u9fff\u3005]/;
const HANGUL = /[\u1100-\u11ff\u3130-\u318f\uac00-\ud7af]/;
// Aksara lain, tanpa tanda baca, simbol, dan emoji
const OTHER = /[\u0370-\u1dff\u2c00-\u2dff\ua000-\uabff]/;

const PUNCT = { "「": "“", "」": "”", "『": "“", "』": "”", "、": ",", "。": ".", "　": " ", "・": " ", "〜": "~", "～": "~" };

function foreign(c) {
    return KANA.test(c) || HAN.test(c) || HANGUL.test(c) || OTHER.test(c);
}

function count(text, re) {
    let n = 0;
    for (const c of text)
        if (re.test(c))
            n++;
    return n;
}

// Bahasa kanji tidak terlihat dari barisnya sendiri, jadi seluruh lagunya ikut dilihat
function isJapanese(text) {
    const kana = count(text, KANA);
    return kana > 0 && kana * 10 >= count(text, HAN);
}

// Potongan berurutan { from, to, foreign }; tanda baca dan angka ikut potongan sebelumnya
function runs(text) {
    const out = [];
    for (let i = 0; i < text.length; i++) {
        const f = foreign(text[i]);
        const last = out[out.length - 1];
        if (!last)
            out.push({ from: i, to: i + 1, foreign: f, known: f || LATIN.test(text[i]) });
        else if ((f || LATIN.test(text[i])) && last.known && last.foreign !== f)
            out.push({ from: i, to: i + 1, foreign: f, known: true });
        else {
            last.to = i + 1;
            if (f || LATIN.test(text[i])) {
                last.known = true;
                last.foreign = f;
            }
        }
    }
    return out;
}

function lineText(line) {
    return line.words && line.words.length > 0 ? line.words.map(w => w.text).join("") : line.text;
}

function texts(source) {
    return source.lines.map(lineText).concat(source.plain);
}

// Yang belum ada di known: [{ lang: "ja" | "other", items: [teks] }]
function missing(source, known) {
    const all = texts(source);
    const japanese = isJapanese(all.join(""));
    const seen = {};
    const items = { ja: [], other: [] };
    for (const text of all) {
        for (const r of runs(text)) {
            const item = text.slice(r.from, r.to).trim();
            if (!r.foreign || seen[item] || known[item] !== undefined)
                continue;
            seen[item] = true;
            items[KANA.test(item) || (japanese && HAN.test(item)) ? "ja" : "other"].push(item);
        }
    }
    return ["ja", "other"].filter(lang => items[lang].length > 0).map(lang => ({ lang, items: items[lang] }));
}

// Kanji puitis yang tidak ada di kamus MeCab, diganti padanan sebunyi yang sama panjangnya
function common(text) {
    return text.replace(/昏(?=[いくかさ])/g, "暗");
}

// Satu teks per baris. -F/-U: kata, jenis, subjenis, pengucapan.
function command(chunk) {
    const run = chunk.lang === "ja" ? "mecab -F '%m\\t%f[0]\\t%f[1]\\t%f[8]\\n' -U '%m\\t%f[0]\\t%f[1]\\t\\n' -E 'EOS\\n'" : "uconv -f utf-8 -t utf-8 -x 'Russian-Latin/BGN; Any-Latin; NFC'";
    return ["sh", "-c", `printf '%s\\n' "$@" | ${run}`, "sh"].concat(chunk.lang === "ja" ? chunk.items.map(common) : chunk.items);
}

// Keluaran program -> { teks: bacaan }, atau null kalau jumlah barisnya tidak cocok.
// Bacaan = teks latin, atau untuk Jepang [[kata latin, awal, akhir]] dengan letaknya di teks asli.
function answer(chunk, output) {
    const ja = chunk.lang === "ja";
    const parts = String(output || "").split(ja ? /^EOS\n/m : "\n");
    if (parts.pop() !== "" || parts.length !== chunk.items.length)
        return null;
    const out = {};
    chunk.items.forEach((item, i) => {
        const value = ja ? japanese(common(item), parts[i]) : tidy(item, parts[i]);
        if (value.length > 0)
            out[item] = value;
    });
    return out;
}

function tidy(item, text) {
    let s = plainPunct(text);
    // Nada pinyin berguna; tanda pada aksara lain hanya menumpuk di atas dan bawah huruf
    if (!HAN.test(item))
        s = s.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    if (HANGUL.test(item))
        s = s.replace(/([a-z])-(?=[a-z])/g, "$1");
    return s.replace(/[\u02b0-\u02ff\u2018\u2019]/g, "").replace(/\s+/g, " ").replace(/\s+([,.!?”])/g, "$1").trim();
}

// Sambungan kata kerja dan akhiran ditulis serangkai: 沈み|出し|た -> shizumidashita, 教え|て -> oshiete
function joins(type, sub, surface, before) {
    const inflected = before.type === "動詞" || before.type === "形容詞" || before.type === "助動詞";
    if (type === "助動詞")
        return inflected && !/^(です|でし|でしょ|だろ|なら)/.test(surface);
    if (type === "助詞")
        return inflected && /^(て|で|ば|たり|だり|ちゃ|じゃ|ちゃっ)$/.test(surface);
    if (type === "動詞")
        return sub === "接尾" || (sub === "非自立" && (before.type === "動詞" || /^(てる|てん|てっ|てれ|とく|ちゃう|ちゃっ|ちまっ)/.test(surface)));
    return type === "名詞" && ((sub === "接尾" && before.type === "名詞") || (sub === "数" && before.sub === "数"));
}

function japanese(item, output) {
    const tokens = [];
    let at = 0;
    for (const row of output.split("\n")) {
        const [surface, type, sub, sound] = row.split("\t");
        if (!surface)
            continue;
        const from = Math.max(at, item.indexOf(surface, at));
        at = from + surface.length;
        const last = tokens[tokens.length - 1];
        // Kamusnya membaca 一人 per huruf ("ichinin")
        if (surface === "人" && last && last.to === from && /^[一二]$/.test(last.surface)) {
            last.sound = last.surface === "一" ? "ヒトリ" : "フタリ";
            last.to = at;
            last.surface += surface;
            continue;
        }
        tokens.push({ surface, type, sub, from, to: at, sound: sound || surface });
    }
    const words = [];
    let open = null;
    let before = { type: "" };
    for (const t of tokens) {
        const last = words[words.length - 1];
        const symbol = t.type === "記号" || !/[^\s!-\/:-@\[-`{-~\u2000-\u303f\uff01-\uff0f\uff1a-\uff20]/.test(t.surface);
        if (symbol) {
            const p = plainPunct(t.surface);
            if (/[「『（(【［〈《“]$/.test(t.surface))
                open = { text: (open ? open.text : "") + p, from: open ? open.from : t.from };
            else if (last && !open)
                last.after += p;
            else
                words.push({ sound: "", before: (open ? open.text : "") + p, after: "", from: open ? open.from : t.from, to: t.to }), open = null;
        } else if (last && !open && !last.after && last.sound && joins(t.type, t.sub, t.surface, before)) {
            last.sound += t.sound;
            last.to = t.to;
        } else {
            words.push({ sound: t.sound, before: open ? open.text : "", after: "", from: open ? open.from : t.from, to: t.to });
            open = null;
        }
        before = symbol ? { type: "" } : t;
    }
    return words.map(w => [w.before + romaji(w.sound) + w.after, w.from, w.to]).filter(w => w[0]);
}

function plainPunct(text) {
    let out = "";
    for (const c of text)
        out += PUNCT[c] || (c >= "\uff01" && c <= "\uff5e" ? String.fromCharCode(c.charCodeAt(0) - 0xfee0) : c);
    return out;
}

function upper(s) {
    return s.replace(/^([^0-9A-Za-z\u00c0-\u024f\u1e00-\u1eff]*)([a-z\u00df-\u024f\u1e00-\u1eff])/, (m, a, b) => a + b.toUpperCase());
}

// { lines, plain } dengan huruf latin. Baris yang bacaannya belum ada tetap seperti aslinya.
function convert(source, known) {
    return {
        lines: source.lines.map(l => convertLine(l, known)),
        plain: source.plain.map(t => convertLine({ time: 0, text: t }, known).text)
    };
}

function convertLine(line, known) {
    const text = lineText(line);
    const parts = runs(text);
    if (!parts.some(r => r.foreign))
        return line;
    const times = line.words && line.words.length > 0 ? charTimes(line.words) : null;
    const words = [];
    for (const r of parts) {
        const raw = text.slice(r.from, r.to);
        const latin = r.foreign ? known[raw.trim()] : plainPunct(raw);
        if (latin === undefined)
            return line;
        const placed = Array.isArray(latin);
        const list = placed ? latin.map(w => w[0]) : latin.split(/\s+/).filter(w => w);
        const skip = raw.length - raw.replace(/^\s+/, "").length;
        const spots = !times ? [] : placed ? latin.map(w => [skip + w[1], skip + w[2]]) : r.foreign ? place(raw, list) : exact(plainPunct(raw), list);
        list.forEach((w, i) => words.push(times ? {
            time: startAt(times, r.from + spots[i][0]),
            end: endAt(times, r.from + spots[i][1]),
            text: w
        } : { text: w }));
    }
    if (words.length === 0)
        return line;
    words[0].text = upper(words[0].text);
    const out = Object.assign({}, line, { text: words.map(w => w.text).join(" ") });
    if (times)
        out.words = words.map((w, i) => Object.assign(w, { text: i + 1 < words.length ? w.text + " " : w.text }));
    return out;
}

// Waktu setiap huruf: [awal, akhir], dibagi rata di dalam katanya
function charTimes(words) {
    const out = [];
    for (const w of words) {
        const bare = Math.max(1, w.text.replace(/\s+$/, "").length);
        const step = (w.end - w.time) / bare;
        for (let i = 0; i < w.text.length; i++)
            out.push([w.time + step * Math.min(i, bare), w.time + step * Math.min(i + 1, bare)]);
    }
    return out;
}

function startAt(times, at) {
    const i = Math.min(times.length - 1, Math.floor(at + 1e-6));
    return times[i][0] + (times[i][1] - times[i][0]) * Math.max(0, Math.min(1, at - i));
}

// Akhir kata tidak ikut melompati jeda sebelum huruf berikutnya
function endAt(times, at) {
    const i = Math.max(0, Math.min(times.length - 1, Math.ceil(at - 1e-6) - 1));
    return times[i][0] + (times[i][1] - times[i][0]) * Math.max(0, Math.min(1, at - i));
}

// Letak kata latin di teks aslinya, dalam huruf: [[awal, akhir]]
function exact(raw, list) {
    let from = 0;
    return list.map(w => {
        const at = Math.max(from, raw.indexOf(w, from));
        from = at + w.length;
        return [at, from];
    });
}

function vowels(word) {
    return (word.normalize("NFD").toLowerCase().replace(/[^a-z ]/g, "").match(/[aeiouy]+/g) || []).length;
}

function place(raw, list) {
    // Aksara dengan spasi: kata per kata
    const theirs = [];
    raw.replace(/\S+/g, (m, at) => theirs.push([at, at + m.length]));
    if (theirs.length === list.length && theirs.length > 1)
        return theirs;
    // Hangul dan hanzi: satu huruf satu suku kata. Selain itu dibagi rata.
    const own = [];
    for (let i = 0; i < raw.length; i++)
        if (foreign(raw[i]))
            own.push(i);
    const sizes = list.map(vowels);
    const total = sizes.reduce((a, b) => a + b, 0) || 1;
    const spot = n => {
        const p = n / total * own.length;
        const i = Math.min(own.length - 1, Math.floor(p));
        return own[i] + (p - i);
    };
    let before = 0;
    return sizes.map(n => {
        const from = Math.min(spot(before), raw.length);
        before += n;
        // Akhir kata dihitung dari huruf terakhirnya, bukan dari huruf berikutnya
        const end = before / total * own.length;
        const last = Math.max(0, Math.ceil(end - 1e-6) - 1);
        return [from, Math.max(from, own[last] + (end - last))];
    });
}


const ROMAJI = (() => {
    const t = {};
    const rows = { "": "アイウエオ", k: "カキクケコ", s: "サシスセソ", t: "タチツテト", n: "ナニヌネノ", h: "ハヒフヘホ", m: "マミムメモ", r: "ラリルレロ", g: "ガギグゲゴ", z: "ザジズゼゾ", d: "ダヂヅデド", b: "バビブベボ", p: "パピプペポ" };
    for (const c in rows)
        rows[c].split("").forEach((k, i) => t[k] = c + "aiueo"[i]);
    return Object.assign(t, { "シ": "shi", "チ": "chi", "ツ": "tsu", "フ": "fu", "ジ": "ji", "ヂ": "ji", "ヅ": "zu", "ヤ": "ya", "ユ": "yu", "ヨ": "yo", "ワ": "wa", "ヰ": "i", "ヱ": "e", "ヲ": "o", "ヴ": "vu", "ヶ": "ka", "ヵ": "ka", "ヮ": "wa" });
})();
const SMALL = { "ャ": "ya", "ュ": "yu", "ョ": "yo", "ァ": "a", "ィ": "i", "ゥ": "u", "ェ": "e", "ォ": "o" };
const LONG = { a: "ā", i: "ī", u: "ū", e: "ē", o: "ō" };

// Kana -> romaji Hepburn. Huruf lain dibiarkan.
function romaji(text) {
    const kana = text.replace(/[\u3041-\u3096]/g, c => String.fromCharCode(c.charCodeAt(0) + 0x60));
    let out = "";
    let double = false;
    for (let i = 0; i < kana.length; i++) {
        const c = kana[i];
        if (c === "ッ") {
            double = true;
            continue;
        }
        let s;
        if (c === "ー") {
            out = out.replace(/[aiueo]$/, v => LONG[v]);
            continue;
        } else if (c === "ン") {
            s = /[アイウエオヤユヨ]/.test(kana[i + 1] || "") ? "n'" : "n";
        } else if (ROMAJI[c]) {
            s = ROMAJI[c];
            const small = SMALL[kana[i + 1]];
            if (small) {
                // キャ -> kya, シャ -> sha, ファ -> fa, ウィ -> wi, ティ -> ti
                const head = c === "ウ" ? "w" : s.slice(0, -1);
                s = small.length === 1 ? head + small : /(sh|ch|j)i$/.test(s) ? head + small.slice(1) : head + small;
                i++;
            }
        } else {
            s = SMALL[c] || plainPunct(c);
        }
        if (double && /^[bcdfghjkpqrstvwz]/.test(s))
            s = (s.startsWith("ch") ? "t" : s[0]) + s;
        double = false;
        out += s;
    }
    return out;
}
