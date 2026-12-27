#version 440
// Bienvenida: aurora al pie y cuatro luces que caen en espiral hasta juntarse en el centro.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float gather; // 0 dispersas, 1 juntas
    float flash;
    float aurora;
    vec2 size;
};

float ribbon(vec2 p, float y, float amp, float freq, float phase, float width) {
    float c = y + amp * sin(p.x * freq + phase) + amp * 0.5 * sin(p.x * freq * 2.3 - phase * 1.3);
    float d = p.y - c;
    return d < 0.0 ? exp(d / width) : exp(-d / (width * 0.08));
}

void main() {
    vec2 p = (qt_TexCoord0 - vec2(0.5, 0.42)) * vec2(size.x / size.y, 1.0);
    vec3 col = mix(vec3(0.0, 0.012, 0.03), vec3(0.0, 0.035, 0.07), qt_TexCoord0.y);

    vec3 glow = vec3(0.0);
    glow += vec3(0.05, 0.55, 0.75) * ribbon(p, 0.40, 0.045, 2.1, time * 0.5, 0.20) * 0.55;
    glow += vec3(0.20, 0.80, 0.45) * ribbon(p, 0.46, 0.055, 1.6, -time * 0.4 + 2.0, 0.16) * 0.45;
    glow += vec3(0.10, 0.30, 0.90) * ribbon(p, 0.50, 0.040, 2.8, time * 0.6 + 4.0, 0.24) * 0.45;
    col += glow * aurora * (0.75 + 0.25 * sin(p.x * 3.0 + time));

    vec3 tint[4] = vec3[4](vec3(1.0, 0.32, 0.16), vec3(0.45, 0.95, 0.25), vec3(0.20, 0.62, 1.0), vec3(1.0, 0.80, 0.18));
    float alive = 1.0 - smoothstep(0.0, 0.6, flash);
    for (int i = 0; i < 4; i++) {
        for (int k = 0; k < 16; k++) {
            float g = clamp(gather - float(k) * 0.0065, 0.0, 1.0);
            float r = 0.62 * pow(1.0 - g, 1.35) + 0.018 * (1.0 - g);
            float a = 1.5708 * float(i) + 0.7854 + g * g * 9.5;
            float d = length(p - r * vec2(cos(a), sin(a)));
            float w = pow(1.0 - float(k) / 16.0, 2.0) * smoothstep(0.0, 0.15, g);
            col += tint[i] * w * (0.00011 / (d * d + 0.00012) * 0.35 + 0.026 * exp(-d * 24.0)) * alive;
        }
    }
    float d = length(p);
    col += vec3(0.85, 0.95, 1.0) * flash * (1.0 - flash) * 4.0 * (0.9 * exp(-d * 7.0) + 0.35 * exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 2.2));
    col += vec3(0.10, 0.30, 0.45) * flash * exp(-d * 5.0) * 0.8;
    // Ruido de medio nivel: sin él, los degradados oscuros salen a bandas en 8 bits
    float grain = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    fragColor = vec4(1.0 - exp(-col * 1.4) + grain / 255.0, 1.0) * qt_Opacity;
}
