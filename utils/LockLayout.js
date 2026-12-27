// Tata letak lockscreen: elemen apa saja yang ada dan posisinya di kisi titik. Murni JS supaya bisa dites dengan
// node (tests/lock-layout.test.cjs).
//
// Item = { id, h, v, x, y, size, variant, text }
//   h, v  sisi tempat item ditambatkan: "left"/"center"/"right" dan "top"/"center"/"bottom"
//   x, y  jarak dari sisi itu dalam sel. Untuk "center": geseran titik tengah item dari tengah layar.
// Karena ditambatkan ke sisi terdekat, item tetap di pojoknya saat isinya melebar atau resolusinya beda.

// Tinggi layar selalu 27 sel; 1080p = 40 piksel per sel
const ROWS = 27;
// Jarak terdekat item ke tepi layar, dalam sel
const MARGIN = 1;
const SCALES = [0.75, 1, 1.4];
const SIZE_NAMES = ["Kecil", "Sedang", "Besar"];

// Urutan ini juga urutan di editor. at = posisi saat baru ditambahkan.
const TYPES = [
    { id: "clock", label: "Jam", icon: "schedule", variants: [["row", "Mendatar"], ["stack", "Bertumpuk"], ["seconds", "Dengan detik"], ["board", "Papan titik"], ["dial", "Jarum"], ["type", "Angka besar"]], at: { h: "center", v: "top", x: 0, y: 6 } },
    { id: "date", label: "Tanggal", icon: "calendar_today", variants: [["full", "Lengkap"], ["short", "Singkat"], ["large", "Tanggal besar"]], at: { h: "center", v: "top", x: 0, y: 10 } },
    { id: "password", label: "Password", icon: "password", locked: true, variants: [["pill", "Kapsul"], ["bare", "Tanpa kotak"]], at: { h: "center", v: "center", x: 0, y: 4 } },
    { id: "profile", label: "Sapaan", icon: "person", variants: [["greeting", "Sapaan"], ["photo", "Foto dan nama"]], at: { h: "center", v: "center", x: 0, y: 1 } },
    { id: "music", label: "Musik", icon: "music_note", variants: [["compact", "Ringkas"], ["large", "Cover besar"], ["ring", "Cover bulat"], ["lyrics", "Lirik"]], at: { h: "left", v: "bottom", x: 1, y: 1 } },
    { id: "visual", label: "Visualizer", icon: "graphic_eq", variants: [["mirror", "Dari tengah"], ["up", "Dari bawah"]], at: { h: "center", v: "bottom", x: 0, y: 4 } },
    { id: "notifs", label: "Notifikasi", icon: "notifications", variants: [["count", "Jumlah"], ["apps", "Per aplikasi"], ["content", "Dengan isinya"]], at: { h: "right", v: "center", x: 1, y: 0 } },
    { id: "weather", label: "Cuaca", icon: "partly_cloudy_day", variants: [["now", "Sekarang"], ["days", "Tiga hari"], ["large", "Suhu besar"]], at: { h: "right", v: "top", x: 1, y: 1 } },
    { id: "calendar", label: "Kalender", icon: "calendar_month", variants: [["month", "Sebulan"], ["week", "Seminggu"]], at: { h: "right", v: "center", x: 1, y: 0 } },
    { id: "tasks", label: "Tugas", icon: "checklist", variants: [], at: { h: "left", v: "center", x: 1, y: 0 } },
    { id: "focus", label: "Timer fokus", icon: "timer", variants: [], at: { h: "left", v: "top", x: 1, y: 1 } },
    { id: "system", label: "Sistem", icon: "memory", variants: [["bars", "Batang"], ["dots", "Titik"]], at: { h: "left", v: "top", x: 1, y: 1 } },
    { id: "battery", label: "Baterai", icon: "battery_full", variants: [["text", "Teks"], ["dots", "Titik"]], at: { h: "right", v: "bottom", x: 4, y: 1 } },
    { id: "power", label: "Tombol daya", icon: "power_settings_new", variants: [["short", "Tidur dan matikan"], ["all", "Dengan restart"]], at: { h: "right", v: "bottom", x: 1, y: 1 } },
    { id: "note", label: "Catatan", icon: "edit_note", variants: [], text: "Tulis apa saja di sini", at: { h: "center", v: "bottom", x: 0, y: 2 } }
];

const PRESETS = [
    {
        id: "calm",
        label: "Tenang",
        items: [["clock", "row", 1, "center", "top", 0, 6], ["date", "full", 1, "center", "top", 0, 10], ["password", "pill", 1, "center", "center", 0, 4], ["music", "compact", 1, "left", "bottom", 1, 1], ["notifs", "count", 1, "right", "bottom", 8, 1], ["battery", "text", 1, "right", "bottom", 4, 1], ["power", "short", 1, "right", "bottom", 1, 1]]
    },
    {
        id: "poster",
        label: "Poster",
        items: [["clock", "stack", 2, "left", "top", 2, 2], ["date", "full", 2, "left", "center", 2, 0], ["password", "pill", 1, "left", "bottom", 2, 2], ["weather", "now", 1, "right", "top", 2, 2], ["music", "large", 1, "right", "bottom", 2, 2]]
    },
    {
        id: "board",
        label: "Papan",
        items: [["clock", "seconds", 1, "center", "top", 0, 4], ["date", "full", 1, "center", "top", 0, 9], ["password", "pill", 1, "center", "center", 0, 4], ["weather", "days", 1, "left", "top", 2, 4], ["tasks", "", 1, "left", "center", 2, 3], ["calendar", "month", 1, "right", "top", 2, 4], ["notifs", "apps", 1, "right", "center", 2, 4], ["music", "compact", 1, "left", "bottom", 2, 1], ["battery", "dots", 1, "right", "bottom", 5, 1], ["power", "short", 1, "right", "bottom", 2, 1]]
    },
    {
        id: "studio",
        label: "Studio",
        items: [["clock", "type", 1, "left", "top", 2, 2], ["date", "large", 1, "left", "top", 2, 7], ["password", "pill", 1, "left", "bottom", 2, 2], ["music", "ring", 2, "right", "center", 3, 0], ["battery", "dots", 1, "right", "bottom", 2, 1]]
    },
    {
        id: "dial",
        label: "Analog",
        items: [["clock", "dial", 1, "center", "center", 0, -4], ["password", "pill", 1, "center", "center", 0, 5], ["date", "large", 1, "left", "bottom", 2, 2], ["weather", "large", 1, "right", "bottom", 2, 2]]
    },
    {
        id: "bare",
        label: "Polos",
        items: [["clock", "row", 2, "center", "center", 0, -3], ["password", "bare", 1, "center", "center", 0, 4]]
    }
];

function type(id) {
    return TYPES.find(t => t.id === id) || null;
}

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function pick(v, allowed, fallback) {
    return allowed.indexOf(v) >= 0 ? v : fallback;
}

// Satu item yang pasti lengkap dan masuk akal, apa pun isi config-nya. null kalau jenisnya tidak dikenal.
function item(raw) {
    const t = raw && typeof raw === "object" ? type(raw.id) : null;
    if (!t)
        return null;
    const h = pick(raw.h, ["left", "center", "right"], t.at.h);
    const v = pick(raw.v, ["top", "center", "bottom"], t.at.v);
    const num = (n, fallback) => typeof n === "number" && isFinite(n) ? clamp(Math.round(n), -100, 100) : fallback;
    return {
        id: t.id,
        h,
        v,
        x: num(raw.x, t.at.x),
        y: num(raw.y, t.at.y),
        size: pick(raw.size, [0, 1, 2], 1),
        variant: pick(raw.variant, t.variants.map(o => o[0]), t.variants.length > 0 ? t.variants[0][0] : ""),
        text: typeof raw.text === "string" ? raw.text.slice(0, 200) : t.text || ""
    };
}

function preset(id) {
    const p = PRESETS.find(o => o.id === id) || PRESETS[0];
    return p.items.map(([type, variant, size, h, v, x, y]) => item({ id: type, variant, size, h, v, x, y }));
}

// Isi config menjadi tata letak yang aman dipakai. Kosong = gaya bawaan. Kolom password selalu ada.
function normalize(list) {
    if (!list || typeof list !== "object" || typeof list.length !== "number" || list.length === 0)
        return preset("calm");
    const out = [];
    for (let i = 0; i < list.length; i++) {
        const it = item(list[i]);
        if (it && !has(out, it.id))
            out.push(it);
    }
    for (const t of TYPES)
        if (t.locked && !has(out, t.id))
            out.push(item({ id: t.id }));
    return out;
}

function get(list, id) {
    return list.find(i => i.id === id) || null;
}

function has(list, id) {
    return get(list, id) !== null;
}

// text = isi awal, untuk catatan
function add(list, id, text) {
    const it = item({ id, text });
    return !it || has(list, id) ? list : list.concat([it]);
}

function remove(list, id) {
    const t = type(id);
    return t && t.locked ? list : list.filter(i => i.id !== id);
}

function update(list, id, changes) {
    return list.map(i => i.id === id ? item(Object.assign({}, i, changes)) : i);
}

// id gaya siap pakai yang persis sama dengan tata letak ini, atau ""
function presetOf(list) {
    const flat = l => JSON.stringify(l.slice().sort((a, b) => a.id < b.id ? -1 : 1).map(i => [i.id, i.h, i.v, i.x, i.y, i.size, i.variant, i.text]));
    const mine = flat(list);
    const p = PRESETS.find(o => flat(preset(o.id)) === mine);
    return p ? p.id : "";
}

function cell(screenH) {
    return screenH / ROWS;
}

// Satu sumbu: awal item dalam piksel, selalu di dalam layar
function start(anchor, offset, length, screen, c) {
    const s = anchor === "center" ? screen / 2 + offset * c - length / 2 : anchor === "left" || anchor === "top" ? offset * c : screen - offset * c - length;
    return clamp(s, 0, Math.max(0, screen - length));
}

function place(it, w, h, sw, sh) {
    const c = cell(sh);
    return { x: start(it.h, it.x, w, sw, c), y: start(it.v, it.y, h, sh, c) };
}

// Kebalikan start(): sisi tambatan dari sepertiga layar tempat titik tengahnya berada, lalu dibulatkan ke kelipatan
// step sel
function anchor(pos, length, screen, c, names, step, margin) {
    const mid = pos + length / 2;
    const snap = v => Math.round(v / c / step) * step || 0;
    if (mid < screen / 3)
        return [names[0], Math.max(margin, snap(pos))];
    if (mid > screen * 2 / 3)
        return [names[2], Math.max(margin, snap(screen - pos - length))];
    return [names[1], snap(mid - screen / 2)];
}

// Tambatan baru untuk item yang dilepas di (px, py). Lockscreen memakai sel penuh; desktop lebih rapat.
function drop(px, py, w, h, sw, sh, step = 1, margin = MARGIN) {
    const c = cell(sh);
    const [ah, x] = anchor(clamp(px, 0, Math.max(0, sw - w)), w, sw, c, ["left", "center", "right"], step, margin);
    const [av, y] = anchor(clamp(py, 0, Math.max(0, sh - h)), h, sh, c, ["top", "center", "bottom"], step, margin);
    return { h: ah, v: av, x, y };
}

function overlaps(a, b) {
    return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
}

// Tempat kosong terdekat dari posisi item untuk kotak w x h, dengan jarak setengah sel ke elemen lain. Posisi semula
// kalau layarnya penuh.
function free(it, w, h, others, sw, sh) {
    const c = cell(sh);
    const p = place(it, w, h, sw, sh);
    const fits = (x, y) => !others.some(o => overlaps({ x: x - c / 2, y: y - c / 2, w: w + c, h: h + c }, o));
    if (fits(p.x, p.y))
        return { h: it.h, v: it.v, x: it.x, y: it.y };
    let best = null;
    for (let y = MARGIN * c; y + h <= sh - MARGIN * c + 0.5; y += c)
        for (let x = MARGIN * c; x + w <= sw - MARGIN * c + 0.5; x += c) {
            const d = Math.pow(x - p.x, 2) + Math.pow(y - p.y, 2);
            if (best && d >= best.d)
                continue;
            // Yang diperiksa adalah posisi setelah menempel ke kisi
            const at = drop(x, y, w, h, sw, sh);
            const q = place(at, w, h, sw, sh);
            if (fits(q.x, q.y))
                best = { d, at };
        }
    return best ? best.at : { h: it.h, v: it.v, x: it.x, y: it.y };
}
