// Skala radio di tepi bawah bar. Murni JS supaya bisa dites dengan node (tests/tuner.test.cjs).

// Skala untuk satu jenis isi. count = jumlah jarak di seluruh skala (boleh pecahan: lagu jarang pas), mid dan major =
// tiap berapa garis ada yang sedang dan yang panjang. seconds = panjang lagu atau timer.
function scale(kind, seconds) {
    // Tiap seperempat jam, jam, dan enam jam
    if (kind === "day")
        return { count: 96, mid: 4, major: 24 };
    if (kind === "volume" || kind === "brightness")
        return { count: 100, mid: 5, major: 25 };
    if (!(seconds > 0))
        return { count: 0, mid: 1, major: 1 };
    // Jarak terkecil yang masih muat; garis panjangnya jatuh di menit, lima menit, setengah jam, atau jam yang bulat
    for (const [step, mid, major] of [[2, 5, 30], [10, 6, 30], [60, 5, 30], [300, 3, 12]])
        if (seconds / step <= 160)
            return { count: seconds / step, mid, major };
    return { count: Math.min(160, seconds / 3600), mid: 6, major: 24 };
}
