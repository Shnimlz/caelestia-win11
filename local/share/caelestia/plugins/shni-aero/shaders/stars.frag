#version 440
// Campo de estrellas: capas que se acercan desde el centro, con estela según la velocidad.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    vec2 size;
};

vec3 hash3(vec2 p) {
    vec3 q = vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)));
    return fract(sin(q + seed) * 43758.5453);
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * vec2(size.x / size.y, 1.0);
    float ang = 0.08 * sin(time * 0.05);
    p = mat2(cos(ang), -sin(ang), sin(ang), cos(ang)) * p;
    vec2 dir = normalize(p + 1e-5);
    vec3 col = vec3(0.0);
    const int LAYERS = 22;
    for (int i = 0; i < LAYERS; i++) {
        float z = fract(float(i) / float(LAYERS) + time * 0.055);
        float scale = mix(26.0, 0.8, sqrt(z));
        float bright = z * smoothstep(1.0, 0.86, z);
        vec2 g = p * scale + float(i) * 37.19;
        vec2 id = floor(g);
        vec3 h = hash3(id + float(i) * 13.0);
        if (h.z < 0.62)
            continue;
        vec2 cell = fract(g) - 0.5;
        vec2 f = cell - (h.xy - 0.5) * 0.45;
        // Estira la estrella en la dirección del viaje
        float along = dot(f, dir), across = dot(f, vec2(-dir.y, dir.x));
        float star = exp(-(along * along * 420.0 / (1.0 + 14.0 * z) + across * across * 900.0));
        // La estela no debe asomar por el borde de su celda, o se vería cortada
        star *= smoothstep(0.5, 0.3, max(abs(cell.x), abs(cell.y)));
        vec3 tint = mix(vec3(1.0, 0.86, 0.72), vec3(0.72, 0.85, 1.0), h.x);
        col += tint * star * bright * (0.6 + h.y);
    }
    float haze = exp(-dot(p, p) * 5.0);
    col += vec3(0.02, 0.03, 0.07) * haze;
    fragColor = vec4(1.0 - exp(-col * 1.8), 1.0) * qt_Opacity;
}
