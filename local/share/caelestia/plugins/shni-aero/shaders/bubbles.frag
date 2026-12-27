#version 440
// Burbujas: pompas de jabón que refractan una foto fija del escritorio.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    vec2 size;
    float dim;
};

const int COUNT = 13;

float hash(float n) { return fract(sin(n * 91.7 + seed * 17.3) * 43758.5453); }

void main() {
    vec2 asp = vec2(size.x / size.y, 1.0);
    vec2 p = qt_TexCoord0 * asp;
    vec3 col = texture(source, qt_TexCoord0).rgb * dim;
    for (int i = 0; i < COUNT; i++) {
        float id = float(i);
        float r = 0.05 + 0.085 * hash(id + 0.5);
        vec2 room = asp - 2.0 * r;
        vec2 v = (vec2(hash(id + 11.0), hash(id + 23.0)) * 0.10 + 0.045) / room;
        vec2 c = r + abs(mod(vec2(hash(id + 31.0), hash(id + 47.0)) * 2.0 + v * time, 2.0) - 1.0) * room;
        c.y += 0.008 * sin(time * 1.3 + id);
        vec2 d = (p - c) / r;
        float q = dot(d, d);
        // Sombra suave bajo la pompa
        col *= 1.0 - 0.22 * smoothstep(1.5, 0.6, length(d - vec2(0.12, 0.2))) * step(1.0, q);
        if (q >= 1.0)
            continue;
        float nz = sqrt(1.0 - q);
        float rim = pow(1.0 - nz, 2.2);
        vec2 bent = p - d * r * rim * 1.15;
        vec3 inside = texture(source, clamp(bent / asp, 0.0, 1.0)).rgb * mix(dim, 1.0, 0.45);
        float film = nz * 1.7 + d.y * 0.35 + 0.12 * sin(d.x * 5.0 + time * 0.9 + id) + time * 0.06 + id * 0.37;
        vec3 rainbow = 0.55 + 0.45 * cos(6.2832 * (film + vec3(0.0, 0.33, 0.67)));
        inside = mix(inside, rainbow, 0.10 + 0.62 * rim);
        inside += rainbow * 0.18 * smoothstep(0.75, 1.0, q);
        // Dos brillos de ventana, como en las pompas de verdad
        float hi = smoothstep(0.24, 0.04, length((d - vec2(-0.42, -0.5)) * vec2(1.0, 1.5)));
        float lo = smoothstep(0.16, 0.02, length(d - vec2(0.46, 0.55)));
        inside += hi * 0.75 + lo * 0.28;
        col = mix(col, inside, smoothstep(1.0, 1.0 - 3.0 / (r * size.y), q));
    }
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
