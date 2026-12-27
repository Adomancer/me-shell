// Widget desktop: jenis yang ada, gaya siap pakai, dan isi config yang aman dipakai. Murni JS supaya bisa dites dengan
// node (tests/desktop-layout.test.cjs). Posisi dan tambatannya sama dengan lockscreen: utils/LockLayout.js.
//
// Item = { uid, id, h, v, x, y, scale, opacity, card, variant, text }
//   uid     nomor unik; satu jenis (id) boleh dipasang beberapa kali
//   h, v    sisi tempat widget ditambatkan, x dan y jaraknya dalam sel, kelipatan setengah
//   scale   0.5..3, opacity 0.2..1
//   card    latar di belakang widget, untuk wallpaper yang ramai
//   text    isi catatan, atau path gambar untuk foto

const MIN_SCALE = 0.5;
const MAX_SCALE = 3;
const MIN_OPACITY = 0.2;
// Lebih dari ini pasti config yang rusak
const MAX_ITEMS = 40;

// Urutan ini juga urutan di editor. at = posisi saat baru ditambahkan.
const TYPES = [
    { id: "clock", label: "Jam", icon: "schedule", variants: [["row", "Mendatar"], ["stack", "Bertumpuk"], ["seconds", "Dengan detik"], ["board", "Papan titik"], ["dial", "Jarum"], ["type", "Angka besar"]], at: { h: "center", v: "top", x: 0, y: 4 } },
    { id: "date", label: "Tanggal", icon: "calendar_today", variants: [["full", "Lengkap"], ["short", "Singkat"], ["large", "Tanggal besar"]], at: { h: "center", v: "top", x: 0, y: 8 } },
    { id: "lyrics", label: "Lirik", icon: "lyrics", variants: [["ink", "Cipratan tinta"], ["neon", "Lampu neon"], ["wave", "Gelombang"], ["label", "Pita label"], ["flap", "Papan flap"], ["next", "Dengan baris berikutnya"], ["line", "Satu baris"], ["list", "Lima baris"]], at: { h: "center", v: "bottom", x: 0, y: 3 } },
    { id: "music", label: "Musik", icon: "music_note", variants: [["compact", "Ringkas"], ["large", "Cover besar"], ["ring", "Cover bulat"]], at: { h: "left", v: "bottom", x: 1, y: 1 } },
    { id: "visual", label: "Visualizer", icon: "graphic_eq", variants: [["wide", "Selebar layar"], ["mirror", "Dari tengah"], ["up", "Dari bawah"]], at: { h: "center", v: "bottom", x: 0, y: 0 } },
    { id: "weather", label: "Cuaca", icon: "partly_cloudy_day", variants: [["now", "Sekarang"], ["days", "Tiga hari"], ["large", "Suhu besar"]], at: { h: "right", v: "top", x: 1, y: 2 } },
    { id: "calendar", label: "Kalender", icon: "calendar_month", variants: [["month", "Sebulan"], ["week", "Seminggu"]], card: true, at: { h: "right", v: "center", x: 1, y: 0 } },
    { id: "tasks", label: "Tugas", icon: "checklist", variants: [], card: true, at: { h: "left", v: "center", x: 1, y: 0 } },
    { id: "focus", label: "Timer fokus", icon: "timer", variants: [], at: { h: "left", v: "top", x: 1, y: 2 } },
    { id: "system", label: "Sistem", icon: "memory", variants: [["bars", "Batang"], ["dots", "Titik"]], card: true, at: { h: "left", v: "top", x: 1, y: 2 } },
    { id: "battery", label: "Baterai", icon: "battery_full", variants: [["text", "Teks"], ["dots", "Titik"]], at: { h: "right", v: "bottom", x: 1, y: 1 } },
    { id: "profile", label: "Sapaan", icon: "person", variants: [["greeting", "Sapaan"], ["photo", "Foto dan nama"]], at: { h: "center", v: "center", x: 0, y: 0 } },
    { id: "photo", label: "Gambar", icon: "image", variants: [["rounded", "Sudut lembut"], ["circle", "Bulat"], ["plain", "Bentuk aslinya"]], at: { h: "right", v: "center", x: 1, y: 0 } },
    { id: "note", label: "Catatan", icon: "edit_note", variants: [], text: "Tulis apa saja di sini", at: { h: "center", v: "center", x: 0, y: 0 } }
];

// [jenis, variant, scale, h, v, x, y, card]
const PRESETS = [
    {
        id: "calm",
        label: "Tenang",
        items: [["clock", "row", 0.8, "left", "bottom", 2, 4], ["date", "full", 1, "left", "bottom", 2, 2.5], ["weather", "now", 1, "right", "bottom", 2, 2.5]]
    },
    {
        id: "music",
        label: "Musik",
        items: [["clock", "row", 0.8, "center", "top", 0, 4], ["date", "full", 1, "center", "top", 0, 7.5], ["lyrics", "ink", 1.2, "center", "center", 0, 1], ["music", "compact", 1, "left", "bottom", 1.5, 5.5], ["visual", "wide", 1, "center", "bottom", 0, 0]]
    },
    {
        id: "board",
        label: "Papan",
        items: [["clock", "row", 0.8, "left", "top", 2, 3], ["date", "full", 1, "left", "top", 2, 6.5], ["weather", "days", 1, "left", "bottom", 1.5, 1.5, true], ["calendar", "month", 1, "right", "top", 1.5, 2.5, true], ["tasks", "", 1, "right", "center", 1.5, 2, true], ["system", "bars", 1, "right", "bottom", 1.5, 1.5, true]]
    },
    {
        id: "studio",
        label: "Studio",
        items: [["clock", "type", 1, "left", "top", 2, 3], ["date", "large", 1, "left", "top", 2, 8], ["music", "ring", 1.3, "right", "center", 3, -1], ["visual", "wide", 1, "center", "bottom", 0, 0]]
    },
    {
        id: "dial",
        label: "Analog",
        items: [["clock", "dial", 1.2, "center", "center", 0, -1], ["date", "large", 1, "left", "bottom", 2, 2], ["weather", "large", 1, "right", "bottom", 2, 2]]
    },
    {
        id: "bare",
        label: "Polos",
        items: [["clock", "row", 1.4, "center", "center", 0, 0]]
    }
];

function type(id) {
    return TYPES.find(t => t.id === id) || null;
}

function pick(v, allowed, fallback) {
    return allowed.indexOf(v) >= 0 ? v : fallback;
}

function number(v, lo, hi, step, fallback) {
    return typeof v === "number" && isFinite(v) ? Math.max(lo, Math.min(hi, Math.round(Math.round(v / step) * step * 100) / 100)) : fallback;
}

// Satu item yang pasti lengkap dan masuk akal, apa pun isi config-nya. null kalau jenisnya tidak dikenal.
function item(raw) {
    const t = raw && typeof raw === "object" ? type(raw.id) : null;
    if (!t)
        return null;
    return {
        uid: number(raw.uid, 1, 1e9, 1, 0),
        id: t.id,
        h: pick(raw.h, ["left", "center", "right"], t.at.h),
        v: pick(raw.v, ["top", "center", "bottom"], t.at.v),
        x: number(raw.x, -100, 100, 0.5, t.at.x),
        y: number(raw.y, -100, 100, 0.5, t.at.y),
        scale: number(raw.scale, MIN_SCALE, MAX_SCALE, 0.05, 1),
        opacity: number(raw.opacity, MIN_OPACITY, 1, 0.05, 1),
        card: typeof raw.card === "boolean" ? raw.card : t.card === true,
        variant: pick(raw.variant, t.variants.map(o => o[0]), t.variants.length > 0 ? t.variants[0][0] : ""),
        text: typeof raw.text === "string" ? raw.text.slice(0, 500) : t.text || ""
    };
}

function nextUid(list) {
    return list.reduce((top, i) => Math.max(top, i.uid), 0) + 1;
}

// Isi config menjadi daftar yang aman dipakai; uid yang kosong atau kembar diganti. Daftar kosong tetap kosong.
function normalize(list) {
    const out = [];
    if (!list || typeof list !== "object" || typeof list.length !== "number")
        return out;
    const clean = [];
    for (let i = 0; i < list.length && clean.length < MAX_ITEMS; i++) {
        const it = item(list[i]);
        if (it)
            clean.push(it);
    }
    let fresh = nextUid(clean);
    for (const it of clean)
        out.push(it.uid === 0 || get(out, it.uid) ? Object.assign({}, it, { uid: fresh++ }) : it);
    return out;
}

function preset(id) {
    const p = PRESETS.find(o => o.id === id) || PRESETS[0];
    return normalize(p.items.map(([type, variant, scale, h, v, x, y, card]) => ({ id: type, variant, scale, h, v, x, y, card: card === true })));
}

function get(list, uid) {
    return list.find(i => i.uid === uid) || null;
}

// Daftar baru dengan satu widget lagi, text = isi awalnya; uid-nya selalu yang terbesar (nextUid(list) sebelum ditambah)
function add(list, id, text) {
    const it = item({ id, text, uid: nextUid(list) });
    return !it || list.length >= MAX_ITEMS ? list : list.concat([it]);
}

function duplicate(list, uid) {
    const it = get(list, uid);
    return !it || list.length >= MAX_ITEMS ? list : list.concat([Object.assign({}, it, { uid: nextUid(list) })]);
}

function remove(list, uid) {
    return list.filter(i => i.uid !== uid);
}

function update(list, uid, changes) {
    return list.map(i => i.uid === uid ? item(Object.assign({}, i, changes, { uid, id: i.id })) : i);
}

// Ke urutan paling akhir = digambar paling atas
function raise(list, uid) {
    const it = get(list, uid);
    return it ? remove(list, uid).concat([it]) : list;
}

// id gaya siap pakai yang persis sama dengan daftar ini, atau ""
function presetOf(list) {
    const flat = l => JSON.stringify(l.map(i => Object.assign({}, i, { uid: 0 })).map(i => JSON.stringify(i)).sort());
    const mine = flat(list);
    const p = PRESETS.find(o => flat(preset(o.id)) === mine);
    return p ? p.id : "";
}

// Ukuran baru saat pojok widget ditarik sejauh (dx, dy) piksel. Widget yang ditambatkan di tengah tumbuh ke dua arah,
// jadi pojoknya hanya bergerak setengahnya.
function resize(it, w, h, dx, dy) {
    const grow = (d, side) => side === "center" ? d * 2 : side === "right" || side === "bottom" ? -d : d;
    const fx = 1 + grow(dx, it.h) / Math.max(1, w);
    const fy = 1 + grow(dy, it.v) / Math.max(1, h);
    // Sumbu yang paling jauh ditarik yang menentukan
    return number(it.scale * (Math.abs(fx - 1) > Math.abs(fy - 1) ? fx : fy), MIN_SCALE, MAX_SCALE, 0.05, it.scale);
}

// Setting v2.0 (jam, visualizer, dan lirik desktop terpisah) menjadi daftar widget
function fromLegacy(old) {
    const out = [];
    const base = old.visualizer ? 5 : 1.5;
    if (old.visualizer)
        out.push({ id: "visual", variant: "wide" });
    if (old.lyrics)
        out.push({ id: "lyrics", variant: "next", h: "center", v: "bottom", x: 0, y: base });
    if (old.clock) {
        const pos = String(old.position || "");
        const h = pos === "tengah" ? "center" : pos.includes("kanan") ? "right" : "left";
        const v = pos === "tengah" ? "center" : pos.includes("atas") ? "top" : "bottom";
        const [clock, date, weather] = v === "bottom" ? [base + 3.5, base + 2, base] : v === "top" ? [2, 5.5, 7] : [-2, 1, 2.5];
        const x = h === "center" ? 0 : 1.5;
        out.push({ id: "clock", scale: 0.8, h, v, x, y: clock }, { id: "date", h, v, x, y: date }, { id: "weather", h, v, x, y: weather });
    }
    return normalize(out);
}
