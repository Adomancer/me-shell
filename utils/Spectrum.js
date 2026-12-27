// Mengolah spektrum cava untuk digambar. Murni JS supaya bisa dites dengan node (tests/spectrum.test.cjs).

// Spektrum dengan n kolom. Kalau dirapatkan, yang diambil nilai tertinggi supaya nada sempit tidak hilang; kalau
// direnggangkan, nilainya disambung lurus.
function resample(values, n) {
    const len = values ? values.length : 0;
    if (len === 0 || n <= 0)
        return [];
    const out = new Array(n);
    for (let i = 0; i < n; i++) {
        if (n <= len) {
            const end = Math.max(Math.floor(i * len / n) + 1, Math.floor((i + 1) * len / n));
            let top = 0;
            for (let j = Math.floor(i * len / n); j < end; j++)
                top = Math.max(top, values[j]);
            out[i] = top;
        } else {
            const at = i * (len - 1) / (n - 1);
            const a = Math.floor(at);
            const b = Math.min(len - 1, a + 1);
            out[i] = values[a] + (values[b] - values[a]) * (at - a);
        }
    }
    return out;
}

// Puncak tiap kolom untuk frame berikutnya: naik seketika, lalu jatuh makin cepat. state = hasil sebelumnya.
function fall(state, values, gravity) {
    const same = state && state.peaks.length === values.length;
    const peaks = new Array(values.length);
    const speeds = new Array(values.length);
    for (let i = 0; i < values.length; i++) {
        const speed = same ? state.speeds[i] + gravity : 0;
        const next = same ? state.peaks[i] - speed : 0;
        const pushed = values[i] >= next;
        peaks[i] = pushed ? values[i] : next;
        speeds[i] = pushed ? 0 : speed;
    }
    return { peaks, speeds };
}

// Titik yang menyala untuk nilai 0..1
function lit(value, rows) {
    return Math.round(Math.max(0, Math.min(1, value || 0)) * rows);
}
