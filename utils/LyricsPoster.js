// Susunan satu baris lirik sebagai poster: dipecah menjadi beberapa baris yang masing-masing dibesarkan sampai selebar
// kotaknya. Murni JS supaya bisa dites dengan node (tests/lyrics-poster.test.cjs).

// Tinggi baris terhadap ukuran hurufnya
const LEAD = 1.06;
// Baris pendek tidak boleh lebih dari sekian kali baris terkecil
const CONTRAST = 1.8;
const MAX_ROWS = 5;
// Tanpa waktu per kata: jarak antar kata, dalam detik
const STEP = 0.09;

// Potongan [{ time, end, text }] untuk satu baris lirik. Tanpa waktu per kata, kata-katanya datang beruntun dengan
// cepat di awal baris; waktu aslinya tidak ditebak.
function pieces(line) {
    if (line && line.words && line.words.length > 0)
        return line.words;
    const text = String(line && line.text || "").trim() || "♪";
    // Aksara tanpa spasi dipecah per dua huruf
    const parts = /\s/.test(text) || !/[\u3040-\u30ff\u3400-\u9fff\u0e00-\u0e7f]/.test(text) ? text.match(/\S+\s*/g) : Array.from(text).reduce((out, c, i) => {
        i % 2 ? out[out.length - 1] += c : out.push(c);
        return out;
    }, []);
    const start = line && line.time || 0;
    return parts.map((p, i) => ({ time: start + i * STEP, end: start + (i + 4) * STEP, text: p }));
}

// Kata yang terpotong ("don" + "'t ") tidak boleh dipisah baris; kalau tidak ada spasi sama sekali, boleh di mana saja
function groups(words) {
    const spaced = words.some((w, i) => i < words.length - 1 && /\s$/.test(w.text));
    const out = [];
    words.forEach((w, i) => {
        if (i === 0 || !spaced || /\s$/.test(words[i - 1].text))
            out.push([i]);
        else
            out[out.length - 1].push(i);
    });
    return out;
}

// Pembagian sizes menjadi count bagian berurutan, dengan bagian terlebar sesempit mungkin: indeks awal tiap bagian
function split(sizes, count) {
    const n = sizes.length;
    const sum = [0];
    sizes.forEach(s => sum.push(sum[sum.length - 1] + s));
    let best = sum.map(s => ({ cost: s, cuts: [0] }));
    for (let k = 2; k <= count; k++) {
        const next = [];
        for (let end = k; end <= n; end++) {
            for (let cut = k - 1; cut < end; cut++) {
                const cost = Math.max(best[cut].cost, sum[end] - sum[cut]);
                if (!next[end] || cost < next[end].cost)
                    next[end] = { cost, cuts: best[cut].cuts.concat([cut]) };
            }
        }
        best = next;
    }
    return best[n].cuts;
}

// Letak setiap kata dalam kotak width x height: [{ x, y, width, size, row }], y = atas barisnya.
// measure(teks) = lebar teks pada ukuran huruf 1. align = "left", "center", "right".
function layout(words, measure, width, height, max, align) {
    if (words.length === 0)
        return [];
    const parts = groups(words);
    const wide = parts.map(g => g.reduce((s, i) => s + measure(words[i].text), 0));
    let best = null;
    for (let count = 1; count <= Math.min(MAX_ROWS, parts.length); count++) {
        const cuts = split(wide, count);
        const rows = cuts.map((from, r) => {
            const ids = [].concat(...parts.slice(from, cuts[r + 1]));
            const last = ids[ids.length - 1];
            // Spasi di ujung baris tidak ikut dihitung
            const bare = ids.reduce((s, i) => s + (i === last ? measure(words[i].text.replace(/\s+$/, "")) : measure(words[i].text)), 0);
            return { ids, bare: Math.max(bare, 0.01) };
        });
        const least = Math.min(max, ...rows.map(r => width / r.bare));
        rows.forEach(r => r.size = Math.min(max, width / r.bare, least * CONTRAST));
        const tall = rows.reduce((s, r) => s + r.size * LEAD, 0);
        const fit = Math.min(1, height / tall);
        rows.forEach(r => r.size *= fit);
        const area = rows.reduce((s, r) => s + r.bare * r.size * r.size, 0);
        if (!best || area > best.area)
            best = { rows, area, tall: tall * fit };
    }
    const out = [];
    let y = (height - best.tall) / 2;
    best.rows.forEach((r, row) => {
        const free = width - r.bare * r.size;
        let x = align === "left" ? 0 : align === "right" ? free : free / 2;
        r.ids.forEach(i => {
            out[i] = { x, y, width: measure(words[i].text.replace(/\s+$/, "")) * r.size, size: r.size, row, last: row === best.rows.length - 1 };
            x += measure(words[i].text) * r.size;
        });
        y += r.size * LEAD;
    });
    return out;
}

// Ukuran papan flap [kolom, baris], dari hurufnya yang paling besar
const BOARDS = [[20, 4], [28, 4], [38, 5]];

// Satu baris lirik di papan flap: { cols, rows, cells: [{ glyph, word }] }, word = indeks katanya atau -1.
// Dipakai papan dengan huruf terbesar yang masih muat; lirik yang lebih panjang dari papan terakhir dipotong.
function board(words, align) {
    const parts = groups(words).map(ids => {
        const cells = [];
        ids.forEach(i => Array.from(words[i].text.trim().toUpperCase()).forEach(glyph => cells.push({ glyph, word: i })));
        return cells;
    });
    const spaced = words.some(w => /\s$/.test(w.text));
    let made = null;
    for (const [cols, rows] of BOARDS) {
        const lines = [[]];
        for (const p of parts) {
            const line = lines[lines.length - 1];
            const gap = line.length > 0 && spaced ? 1 : 0;
            if (line.length > 0 && line.length + gap + p.length > cols) {
                lines.push(p.slice());
            } else {
                if (gap)
                    line.push({ glyph: "", word: -1 });
                line.push(...p);
            }
        }
        made = { cols, rows, lines };
        if (lines.length <= rows && lines.every(l => l.length <= cols))
            break;
    }
    const { cols, rows, lines } = made;
    const cells = Array.from({ length: cols * rows }, () => ({ glyph: "", word: -1 }));
    const first = Math.max(0, Math.floor((rows - lines.length) / 2));
    lines.slice(0, rows).forEach((line, r) => {
        const free = Math.max(0, cols - line.length);
        const from = align === "left" ? 0 : align === "right" ? free : Math.floor(free / 2);
        line.slice(0, cols).forEach((c, i) => cells[(first + r) * cols + from + i] = c);
    });
    return { cols, rows, cells };
}
