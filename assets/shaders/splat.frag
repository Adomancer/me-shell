#version 440
// Satu cipratan tinta di belakang satu kata: badan, percikan yang terlempar, dan tetesan. Hasilnya bukan warna, tapi
// "kedalaman" tinta (0.5 = tepi), supaya cipratan yang berdekatan menyatu di ink.frag.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;      // umur, 0..1
    float power;  // kuatnya, ~1
    float seed;
    vec2 size;
    vec2 core;    // setengah ukuran kata
    float drip;   // 1 = menetes
};

float hash(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

void main() {
    if (t <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float burst = 1.0 - pow(1.0 - min(t / 0.3, 1.0), 4.0);
    // Sedikit melebar lewat batas lalu kembali
    float over = sin(min(t / 0.45, 1.0) * 3.14159) * 7.0 * power;

    // Badan: kotak tumpul seukuran kata dengan tepi bergerigi
    vec2 half_ = core * vec2(0.3 + 0.7 * burst, burst);
    float r = min(half_.x, half_.y) * 0.9;
    vec2 q = abs(p) - half_ + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    d -= (noise(p / 19.0) * 15.0 - 5.0 + noise(p / 7.0) * 4.0) * burst + over;

    // Percikan: masih tersambung ke badan saat terlempar, lalu lepas
    for (int i = 0; i < 11; i++) {
        float n = float(i);
        float a = (n + hash(n)) / 11.0 * 6.28318;
        vec2 dir = vec2(cos(a), sin(a));
        float far = hash(n + 20.0);
        vec2 at = dir * core * 0.9 + dir * (8.0 + 46.0 * far) * burst * power;
        float rad = (2.0 + 7.5 * (1.0 - far) * hash(n + 40.0)) * power * min(burst * 2.0, 1.0);
        d = smin(d, length(p - at) - rad, mix(26.0, 5.0, burst));
    }

    // Tetesan yang turun pelan
    float fall = smoothstep(0.15, 1.0, t) * drip;
    for (int i = 0; i < 2; i++) {
        float n = float(i) + 60.0;
        float x = (hash(n) - 0.5) * 1.6 * core.x;
        float len = (14.0 + 44.0 * hash(n + 5.0)) * fall;
        vec2 v = p - vec2(x, core.y * 0.8);
        v.y -= clamp(v.y, 0.0, core.y * 0.2 + len);
        float bulb = 2.4 + 2.6 * smoothstep(0.5, 1.0, (p.y - core.y) / max(len, 1.0));
        if (fall > 0.0)
            d = smin(d, length(v) - bulb, 9.0);
    }

    float depth = d > 0.0 ? 0.5 - d / 32.0 : 0.5 - 0.5 * d / (core.y + 12.0);
    fragColor = vec4(clamp(depth, 0.0, 1.0)) * qt_Opacity;
}
