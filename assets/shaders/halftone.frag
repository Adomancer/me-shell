#version 440

// Pergantian wallpaper: titik-titik berwarna gambar baru tumbuh menyebar dari satu tempat sampai menutupi gambar lama,
// lalu tiap titik berubah menjadi gambarnya. Hasil compile-nya (halftone.frag.qsb) ikut disimpan di repo.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float cell;
    vec2 size;
    vec2 origin;
    // Bagian gambar yang terlihat setelah dipotong seukuran layar
    vec2 cropFrom;
    vec2 cropTo;
};

layout(binding = 1) uniform sampler2D from;
layout(binding = 2) uniform sampler2D to;

vec2 crop(vec2 uv, vec2 s) {
    return (uv - 0.5) * s + 0.5;
}

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 center = (floor(px / cell) + 0.5) * cell;
    vec2 far = max(origin, size - origin);
    float late = distance(center, origin) / length(far);
    // Setiap titik butuh 45% waktu; yang jauh mulai belakangan
    float t = clamp((progress - late * 0.55) / 0.45, 0.0, 1.0);
    // Di akhir jari-jarinya melewati pojok sel, jadi tidak ada celah
    float radius = smoothstep(0.0, 0.7, t) * (cell * 0.7072 + 1.0);
    float inside = (1.0 - smoothstep(radius - 1.0, radius + 0.001, distance(px, center))) * step(0.001, t);
    vec3 old = texture(from, crop(qt_TexCoord0, cropFrom)).rgb;
    vec3 flatColor = texture(to, crop(clamp(center / size, 0.0, 1.0), cropTo)).rgb;
    vec3 full = texture(to, crop(qt_TexCoord0, cropTo)).rgb;
    fragColor = vec4(mix(old, mix(flatColor, full, smoothstep(0.55, 1.0, t)), inside), 1.0) * qt_Opacity;
}
