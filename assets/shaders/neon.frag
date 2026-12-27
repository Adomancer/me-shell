#version 440
// Tabung neon dari huruf biasa: garis di tepi hurufnya, dan cahaya yang menyebar dari kata yang menyala.
// letters: merah = seterang apa katanya menyala, alpha = bentuk hurufnya. Keduanya dari tekstur yang sama.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float swell;
    vec2 size;
    vec4 tube;   // warna gas
    vec4 glass;  // tabung yang mati
};
layout(binding = 1) uniform sampler2D letters;
layout(binding = 2) uniform sampler2D soft;  // huruf yang sama, kecil, untuk cahaya

void main() {
    vec2 px = 1.0 / size;
    // Tepi huruf = beda antara bentuk yang ditebalkan dan ditipiskan
    float hi = 0.0, lo = 1.0, lit = 0.0;
    for (int i = 0; i < 16; i++) {
        float a = float(i) * 0.392699;
        vec4 s = texture(letters, qt_TexCoord0 + vec2(cos(a), sin(a)) * 3.0 * px);
        hi = max(hi, s.a);
        lo = min(lo, s.a);
        lit = max(lit, s.r);
    }
    float line = clamp(hi - lo, 0.0, 1.0);
    // Inti tabung lebih putih daripada tepinya
    float core = smoothstep(0.35, 1.0, line) * (1.0 - abs(texture(letters, qt_TexCoord0).a - 0.5) * 1.1);

    float halo = 0.0, shade = 0.0, total = 0.0;
    for (int i = 0; i < 40; i++) {
        float n = (float(i) + 0.5) / 40.0;
        float a = float(i) * 2.39996;
        float w = exp(-n * 2.6);
        vec4 s = texture(soft, qt_TexCoord0 + vec2(cos(a), sin(a)) * n * 58.0 * px, 2.6);
        halo += s.r * w;
        shade += s.a * w;
        total += w;
    }
    halo = halo / total * (1.7 + 0.9 * swell);

    vec4 dark = glass * line * (1.0 - lit);
    vec3 hot = mix(tube.rgb, vec3(1.0), 0.08 + 0.75 * max(core, 0.0));
    vec4 bright = vec4(hot, 1.0) * line * lit;
    vec4 glow = vec4(tube.rgb, 1.0) * (1.0 - exp(-halo * 1.3)) * 0.75;
    vec4 on = dark + bright;
    // Neon butuh gelap: wallpaper di belakangnya diredupkan
    vec4 sign = on + glow * (1.0 - on.a);
    float night = (1.0 - exp(-shade / total * 4.0)) * 0.62;
    fragColor = (sign + vec4(0.0, 0.0, 0.0, night) * (1.0 - sign.a)) * qt_Opacity;
}
