#version 440
// Satu baris huruf yang mengalir di atas tiga garis bergelombang. letters: merah = sudah dinyanyikan, alpha = bentuk.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    float swell;
    float shift;     // geseran teks ke kiri, piksel
    float gone;      // 0..1, pergi
    float reach;     // sampai mana garisnya berwarna penuh, piksel layar
    vec2 size;
    vec2 sheet;      // ukuran tekstur huruf, piksel
    vec4 lineColor;
    vec4 restColor;
    vec4 textColor;
};
layout(binding = 1) uniform sampler2D letters;

float wave(float x) {
    float amp = 13.0 + 26.0 * swell;
    return sin(x / 128.0 - phase * 1.5) * amp + sin(x / 53.0 - phase * 2.7) * amp * 0.28;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float y = wave(p.x);
    float slope = wave(p.x + 1.0) - y;
    // Jarak tegak lurus, supaya garis tetap sama tebal di tanjakan
    float straight = inversesqrt(1.0 + slope * slope);

    // Huruf berdiri di atas gelombang dan ikut miring
    float base = size.y * 0.5 - sheet.y * 0.62;
    vec2 at = vec2(p.x + shift, p.y - y - base);
    at.x += (at.y - sheet.y * 0.7) * slope * 0.75;
    vec4 l = vec4(0.0);
    if (at.x > 0.0 && at.x < sheet.x && at.y > 0.0 && at.y < sheet.y)
        l = texture(letters, at / sheet);
    float sung = l.a > 0.0 ? l.r / l.a : 0.0;
    vec4 word = mix(textColor * 0.72, textColor, sung) * l.a;

    // Tiga garis, makin ke bawah makin tipis dan makin tertinggal
    vec4 lines = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        float n = float(i);
        float yy = wave(p.x - n * 10.0) + size.y * 0.5 + sheet.y * 0.34 + n * 17.0;
        float half_ = 5.5 - n * 1.4;
        float d = abs(p.y - yy) * straight - half_;
        float c = 1.0 - smoothstep(-0.7, 0.7, d);
        vec4 ink = mix(restColor, lineColor * (1.0 - n * 0.22), 1.0 - smoothstep(reach - 18.0, reach + 18.0, p.x - n * 26.0));
        lines = lines + ink * c * (1.0 - lines.a);
    }
    // Lenyap di kedua ujung, dan tersapu dari kiri saat barisnya selesai
    float ends = smoothstep(0.0, 0.13, qt_TexCoord0.x) * smoothstep(0.0, 0.13, 1.0 - qt_TexCoord0.x);
    float wipe = smoothstep(gone * 1.2 - 0.2, gone * 1.2, qt_TexCoord0.x + 0.001);
    vec4 c = word * wipe + lines * (1.0 - l.a * wipe) * (1.0 - gone);
    fragColor = c * ends * qt_Opacity;
}
