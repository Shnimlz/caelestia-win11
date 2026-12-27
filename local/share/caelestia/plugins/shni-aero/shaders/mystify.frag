#version 440
// Mystify: dos cuadriláteros que rebotan en los bordes y dejan estela.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    vec2 size;
};

const int ECHOES = 14;

float hash(float n) { return fract(sin(n * 127.1 + seed * 31.7) * 43758.5453); }

vec2 corner(float id, float t) {
    vec2 v = vec2(0.055 + 0.075 * hash(id), 0.06 + 0.08 * hash(id + 9.0));
    vec2 p = vec2(hash(id + 3.0), hash(id + 5.0)) * 2.0 + v * t;
    return abs(mod(p, 2.0) - 1.0);
}

float segment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    return length(pa - ba * clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0));
}

void main() {
    vec2 asp = vec2(size.x / size.y, 1.0);
    vec2 p = qt_TexCoord0 * asp;
    float px = 1.0 / size.y;
    vec3 col = vec3(0.0);
    for (int s = 0; s < 2; s++) {
        float base = float(s) * 40.0;
        for (int e = 0; e < ECHOES; e++) {
            float t = time * 1.6 - float(e) * 0.16;
            vec2 a = corner(base, t) * asp, b = corner(base + 10.0, t) * asp;
            vec2 c = corner(base + 20.0, t) * asp, d = corner(base + 30.0, t) * asp;
            float dist = min(min(segment(p, a, b), segment(p, b, c)), min(segment(p, c, d), segment(p, d, a)));
            float fade = pow(1.0 - float(e) / float(ECHOES), 1.4);
            float line = smoothstep(1.7 * px, 0.4 * px, dist) + 0.16 * exp(-dist * 130.0);
            vec3 hue = 0.55 + 0.45 * cos(6.2832 * (time * 0.035 + float(s) * 0.45 + float(e) * 0.022 + vec3(0.0, 0.33, 0.67)));
            col += hue * line * fade;
        }
    }
    col = 1.0 - exp(-col * 1.5);
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
