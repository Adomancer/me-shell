#version 440
// Menggabungkan cipratan (splat.frag) menjadi tinta bertepi tajam, dan membalik warna huruf yang terkena tinta.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float swell;  // 0..1, tinta mengembang mengikuti bass
    float dry;    // 0..1, tinta surut saat barisnya selesai
    vec2 size;
    vec4 inkColor;
    vec4 inkTextColor;
    vec4 textColor;
};
layout(binding = 1) uniform sampler2D splats;
layout(binding = 2) uniform sampler2D letters;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void main() {
    float depth = texture(splats, qt_TexCoord0).a;
    float edge = 0.5 - 0.2 * swell + dry * (0.2 + 0.7 * noise(qt_TexCoord0 * size / 24.0));
    float aa = max(fwidth(depth - edge), 0.004) * 0.75;
    float ink = smoothstep(edge - aa, edge + aa, depth) * step(0.001, depth);
    float glyph = texture(letters, qt_TexCoord0).a * (1.0 - dry);
    // Warna ShaderEffect sudah dikali alpha
    vec4 word = mix(textColor, inkTextColor, ink) * glyph;
    fragColor = (word + inkColor * ink * (1.0 - word.a)) * qt_Opacity;
}
