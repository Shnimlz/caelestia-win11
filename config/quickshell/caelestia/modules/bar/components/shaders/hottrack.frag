#version 440
// Botón de la barra al estilo de Windows 7: cristal si la app está abierta y, al pasar el ratón,
// una luz que lo sigue con el color medio del icono.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hover;
    float glass;
    float radius;
    vec2 mouse;
    vec2 size;
};

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 q = abs(px - size * 0.5) - size * 0.5 + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float mask = clamp(0.5 - d, 0.0, 1.0);

    vec4 mean = textureLod(source, vec2(0.5), 5.0);
    vec3 c = mean.rgb / max(mean.a, 0.05);
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    c = clamp(mix(vec3(l), c, 1.9), 0.0, 1.0);
    c = c / max(max(c.r, max(c.g, c.b)), 0.25);

    float glow = exp(-dot(px - mouse, px - mouse) / (size.x * size.x * 0.16));
    float floorGlow = smoothstep(0.35, 1.0, qt_TexCoord0.y);
    vec3 col = c * hover * (0.62 * glow + 0.20 * floorGlow);
    float a = hover * (0.50 * glow + 0.16 * floorGlow);

    // Brillo de cristal en la mitad superior y filo interior
    float gloss = (1.0 - smoothstep(0.40, 0.47, qt_TexCoord0.y)) * mix(0.16, 0.05, qt_TexCoord0.y * 2.0);
    float edge = smoothstep(-1.6, -0.4, d) * 0.22;
    float g = (gloss + edge) * max(glass, hover * 0.6);
    fragColor = vec4(col + g, clamp(a + g, 0.0, 1.0)) * mask * qt_Opacity;
}
