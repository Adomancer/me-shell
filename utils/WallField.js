// Koleksi wallpaper sebagai spektrum titik: satu titik per gambar, diurutkan menurut warnanya. Murni JS supaya bisa
// dites dengan node (tests/wall-field.test.cjs).

// Di bawah ini warnanya terbaca sebagai abu-abu
const NEUTRAL = 0.13;

// Warna yang mewakili satu gambar: yang paling berwarna dari palet kecilnya, seperti aksen yang nanti dipilih matugen.
// colors = [{ r, g, b }] 0..1; hasilnya { h, s, l, neutral } dengan h 0..1
function represent(colors) {
    let best = null;
    let light = 0;
    for (const c of colors) {
        const hi = Math.max(c.r, c.g, c.b);
        const lo = Math.min(c.r, c.g, c.b);
        const chroma = hi - lo;
        light += (hi + lo) / 2 / colors.length;
        if (best && chroma <= best.chroma)
            continue;
        const h = chroma === 0 ? 0 : hi === c.r ? ((c.g - c.b) / chroma + 6) % 6 : hi === c.g ? (c.b - c.r) / chroma + 2 : (c.r - c.g) / chroma + 4;
        const l = (hi + lo) / 2;
        best = { chroma, h: h / 6, s: chroma === 0 ? 0 : chroma / (1 - Math.abs(2 * l - 1)), l };
    }
    if (!best || best.chroma < NEUTRAL)
        return { h: 0, s: 0, l: light, neutral: true };
    return { h: best.h, s: best.s, l: best.l, neutral: false };
}

// Tempatkan titik di kolom-kolom: abu-abu dulu, satu kolom kosong, lalu warna menurut hue. Tinggi kolom mengikuti
// banyaknya gambar di warna itu, paling banyak `rows`; kelebihannya bergeser ke kolom sebelah.
// items = [{ id, h, s, l, neutral }]; hasilnya { cols, rows, spots: { id: { col, row } } }, row 0 = paling bawah
function arrange(items) {
    const byId = (a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
    const gray = items.filter(i => i.neutral).sort((a, b) => a.l - b.l || byId(a, b));
    const color = items.filter(i => !i.neutral).sort((a, b) => a.h - b.h || byId(a, b));
    const wanted = Math.max(1, Math.min(60, Math.round(Math.sqrt(color.length) * 3.4)));
    const rows = Math.max(3, Math.ceil(color.length * 1.8 / wanted));
    const spots = {};
    let col = 0;
    let top = 0;
    const put = list => {
        // Gelap di bawah, terang di atas
        list.sort((a, b) => a.l - b.l || byId(a, b)).forEach((it, row) => spots[it.id] = { col, row });
        top = Math.max(top, list.length);
        col++;
    };
    const grayCols = Math.ceil(gray.length / rows);
    for (let i = 0; i < grayCols; i++)
        put(gray.slice(Math.round(i * gray.length / grayCols), Math.round((i + 1) * gray.length / grayCols)));
    if (gray.length > 0 && color.length > 0)
        col++;

    const counts = new Array(wanted).fill(0);
    for (const it of color) {
        const ideal = Math.min(wanted - 1, Math.floor(it.h * wanted));
        let at = ideal;
        for (let d = 0; counts[at] >= rows; d++) {
            const right = ideal + d;
            const left = ideal - d;
            at = right < wanted && counts[right] < rows ? right : left >= 0 && counts[left] < rows ? left : at;
        }
        counts[at]++;
    }
    let from = 0;
    for (const n of counts) {
        // Hue yang tidak dimiliki koleksi ini dilewati, supaya tidak ada lubang lebar
        if (n > 0)
            put(color.slice(from, from + n));
        from += n;
    }
    return { cols: col, rows: top, spots };
}

// Titik berikutnya ke arah (dx, dy) dari titik `id`, di antara ids. id itu sendiri kalau tidak ada lagi.
function step(field, ids, id, dx, dy) {
    const at = field.spots[id];
    if (!at)
        return ids.find(i => field.spots[i]) || "";
    let best = id;
    let cost = Infinity;
    for (const other of ids) {
        const p = field.spots[other];
        if (!p || other === id)
            continue;
        const along = (p.col - at.col) * dx + (p.row - at.row) * dy;
        const across = Math.abs((p.col - at.col) * dy) + Math.abs((p.row - at.row) * dx);
        // Naik turun hanya di kolom yang sama atau dekat; ke samping boleh pindah baris
        if (along <= 0)
            continue;
        const c = along * (dx !== 0 ? 4 : 1) + across * (dx !== 0 ? 1 : 4);
        if (c < cost) {
            cost = c;
            best = other;
        }
    }
    return best;
}

// Titik terdekat dari (col, row) pecahan, paling jauh `reach` sel; "" kalau tidak ada
function nearest(field, ids, col, row, reach) {
    let best = "";
    let near = reach;
    for (const id of ids) {
        const p = field.spots[id];
        const d = p ? Math.hypot(p.col - col, p.row - row) : Infinity;
        if (d <= near) {
            near = d;
            best = id;
        }
    }
    return best;
}
