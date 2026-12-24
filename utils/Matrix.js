// Huruf dan gambar dot-matrix 7 baris untuk MatrixDisplay, plus rencana gerak titik dari satu gambar ke gambar
// berikutnya. Murni JS supaya bisa dites dengan node (tests/matrix.test.cjs).
//
// Frame = { w: jumlah kolom, cells: [{ x, y, t }] }. x dihitung dari tengah gambar, y dari baris atas (0..6).
// t = nada titik: 0 teks, 1 aksen, 2 redup.

const ROWS = 7;

// ASCII 32..126, lima kolom per huruf, bit terendah = baris atas (tabel 5x7 klasik LCD)
const FONT = ("0000000000 00005f0000 0007000700 147f147f14 242a7f2a12 2313086462 3649552250 0005030000 001c224100 0041221c00 "
    + "082a1c2a08 08083e0808 0050300000 0808080808 0060600000 2010080402 3e4141413e 00427f4000 4261514946 2141454b31 "
    + "1814127f10 2745454539 3c4a494930 0171090503 3649494936 064949291e 0036360000 0056360000 0814224100 1414141414 "
    + "0041221408 0201510906 324979413e 7e1111117e 7f49494936 3e41414122 7f4141221c 7f49494941 7f09090101 3e41415132 "
    + "7f0808087f 00417f4100 2040413f01 7f08142241 7f40404040 7f0204027f 7f0408107f 3e4141413e 7f09090906 3e4151215e "
    + "7f09192946 4649494931 01017f0101 3f4040403f 1f2040201f 7f2018207f 6314081463 0304780403 6151494543 00007f4141 "
    + "0204081020 41417f0000 0402010204 4040404040 0001020400 2054545478 7f48444438 3844444420 384444487f 3854545418 "
    + "087e090102 081454543c 7f08040478 00447d4000 2040443d00 007f102844 00417f4000 7c04180478 7c08040478 3844444438 "
    + "7c14141408 081414187c 7c08040408 4854545420 043f444020 3c4040207c 1c2040201c 3c4030403c 4428102844 0c5050503c "
    + "4464544c44 0008364100 00007f0000 0041360800 0804080408").split(" ").map(h => [0, 2, 4, 6, 8].map(i => parseInt(h.slice(i, i + 2), 16)));

const DEGREE = [0x06, 0x09, 0x09, 0x06];

const ICONS = {
    volume: ["...#...", "..##..#", "####.#.", "####.#.", "####.#.", "..##..#", "...#..."],
    muted: ["...#...", "..##...", "####.#.#", "####..#.", "####.#.#", "..##...", "...#..."],
    brightness: ["...#...", ".#...#.", "..###..", "#.###.#", "..###..", ".#...#.", "...#..."],
    focus: [".#####.", "#...#.#", "#...#.#", "#...###", "#.....#", "#.....#", ".#####."],
    rest: [".......", "#####..", "#######", "#####.#", "#######", "#####..", ".###..."],
    record: [".......", "..###..", ".#####.", ".#####.", ".#####.", "..###..", "......."],
    music: ["..#####", "..#...#", "..#...#", "..#...#", ".##..##", "###.###", ".#...#."]
};

// Huruf beraksen dan tanda baca tipografis ke padanan ASCII
function fold(text) {
    return String(text).normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019\u02bc]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/[\u2013\u2014]/g, "-").replace(/\u2026/g, "...");
}

// true kalau semua huruf bisa digambar. Judul berhuruf Jepang, Arab, dsb. ditampilkan dengan font biasa.
function supported(text) {
    return /^[\x20-\x7e\u00b0]*$/.test(fold(text));
}

function glyph(ch) {
    if (ch === "\u00b0")
        return DEGREE;
    if (ch === " ")
        return [0, 0, 0];
    const cols = FONT[ch.charCodeAt(0) - 32] || FONT[31];
    // Angka selalu lima kolom supaya jam tidak bergeser; huruf dipangkas sesuai lebarnya
    if (ch >= "0" && ch <= "9")
        return cols;
    let a = 0;
    let b = cols.length;
    while (a < b && cols[a] === 0)
        a++;
    while (b > a && cols[b - 1] === 0)
        b--;
    return cols.slice(a, b);
}

function columns(text) {
    const out = [];
    for (const ch of text) {
        if (out.length > 0)
            out.push({ bits: 0, ch });
        for (const bits of glyph(ch))
            out.push({ bits, ch });
    }
    return out;
}

// Potong teks supaya muat di maxCols kolom
function fit(text, maxCols) {
    let s = fold(text).trim();
    if (maxCols <= 0 || columns(s).length <= maxCols)
        return s;
    while (s.length > 1 && columns(s + "..").length > maxCols)
        s = s.slice(0, -1).trim();
    return s + "..";
}

function finish(cells, w) {
    const half = Math.floor(w / 2);
    return { w, cells: cells.map(c => ({ x: c.x - half, y: c.y, t: c.t })) };
}

function textCells(text, x0, tone) {
    const cells = [];
    const cols = columns(text);
    cols.forEach((col, i) => {
        for (let y = 0; y < ROWS; y++)
            if (col.bits >> y & 1)
                cells.push({ x: x0 + i, y, t: tone(col.ch) });
    });
    return { cells, w: cols.length };
}

function iconCells(name, x0, t) {
    const rows = ICONS[name] || [];
    const cells = [];
    rows.forEach((row, y) => {
        for (let x = 0; x < row.length; x++)
            if (row[x] === "#")
                cells.push({ x: x0 + x, y, t });
    });
    return { cells, w: rows.reduce((w, row) => Math.max(w, row.length), 0) };
}

// Teks biasa; titik dua jam berwarna aksen
function text(value, options) {
    const o = options || {};
    let x = 0;
    let cells = [];
    if (o.icon) {
        const icon = iconCells(o.icon, 0, 1);
        cells = icon.cells;
        x = icon.w + 3;
    }
    const body = textCells(fit(value, o.maxCols || 0), x, ch => ch === ":" && !o.icon ? 1 : o.tone || 0);
    return finish(cells.concat(body.cells), x + body.w);
}

// Ikon + batang level + angka persen, untuk volume dan kecerahan
function level(icon, value, dimmed) {
    const steps = 24;
    const v = Math.max(0, Math.min(1, value));
    const lit = Math.round(v * steps);
    const head = iconCells(icon, 0, dimmed ? 2 : 0);
    const x0 = 11;
    const cells = head.cells;
    for (let i = 0; i < steps; i++)
        for (let y = 2; y < 5; y++)
            cells.push({ x: x0 + i, y, t: i < lit && !dimmed ? 1 : 2 });
    // Angka selalu tiga digit lebarnya, rata kanan, jadi tidak bergeser saat 99 ke 100
    const label = String(Math.round(v * 100));
    const cols = label.length * 6 - 1;
    const body = textCells(label, x0 + steps + 4 + 17 - cols, () => dimmed ? 2 : 0);
    return finish(cells.concat(body.cells), x0 + steps + 4 + 17);
}

function byColumn(a, b) {
    return a.x - b.x || a.y - b.y;
}

// Rencana gerak dari titik-titik lama ke frame baru. Titik yang selnya sama diam di tempat; sisanya
// dipasangkan berurutan dari kiri. Titik membelah atau menyatu kalau jumlahnya beda, jadi tidak ada yang
// muncul dari udara kecuali gambar awalnya memang kosong.
// Hasil: [{ x0, y0, t0, s0, x1, y1, t1, s1 }], s = skala (0 = tidak terlihat)
function plan(from, to) {
    const at = {};
    for (const c of to)
        at[c.x + "," + c.y] = c;
    const moves = [];
    const loose = [];
    const kept = {};
    for (const c of from) {
        const key = c.x + "," + c.y;
        if (at[key] && !kept[key]) {
            kept[key] = true;
            moves.push(move(c, at[key], 1, 1));
        } else {
            loose.push(c);
        }
    }
    const open = to.filter(c => !kept[c.x + "," + c.y]).sort(byColumn);
    loose.sort(byColumn);
    if (loose.length === 0) {
        for (const c of open)
            moves.push(move(c, c, 0, 1));
    } else if (open.length === 0) {
        for (const c of loose)
            moves.push(move(c, c, 1, 0));
    } else {
        const n = Math.max(loose.length, open.length);
        for (let i = 0; i < n; i++)
            moves.push(move(loose[Math.floor(i * loose.length / n)], open[Math.floor(i * open.length / n)], 1, 1));
    }
    return moves;
}

function move(a, b, s0, s1) {
    return { x0: a.x, y0: a.y, t0: a.t, s0, x1: b.x, y1: b.y, t1: b.t, s1 };
}

// Kemajuan satu titik (0..1): kolom kiri berangkat lebih dulu, lalu melambat di tujuan
function progress(time, x, halfWidth) {
    const spread = 0.35;
    const delay = halfWidth > 0 ? (x + halfWidth) / (2 * halfWidth) * spread : 0;
    const p = Math.max(0, Math.min(1, (time - delay) / (1 - spread)));
    return 1 - Math.pow(1 - p, 3);
}
