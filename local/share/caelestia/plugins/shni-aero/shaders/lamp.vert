#version 440
// Lámpara mágica: las filas de la ventana bajan hacia el icono y, al bajar, se estrechan siguiendo
// una S entre los bordes de la ventana y los del icono.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float lamp;
    float radius;
    vec4 src; // x, y, ancho, alto de la ventana
    vec4 dst; // centro x, y, medio ancho del icono
};

void main() {
    uv = qt_MultiTexCoord0;
    vec2 center = src.xy + src.zw * 0.5;
    vec2 p;
    if (lamp > 0.5) {
        float bend = smoothstep(0.0, 0.45, t);
        float slide = clamp((t - 0.18) / 0.82, 0.0, 1.0);
        slide *= slide * (1.6 - 0.6 * slide);
        float span = max(dst.y - src.y, 1.0);
        float y = min(src.y + uv.y * src.w + slide * span, dst.y);
        float s = smoothstep(0.0, 1.0, clamp((y - src.y) / span, 0.0, 1.0)) * bend;
        p = vec2(mix(center.x, dst.x, s) + (uv.x - 0.5) * 2.0 * mix(src.z * 0.5, dst.z, s), y);
    } else {
        // Windows 7: encoge, cae un poco hacia el icono y se inclina
        float k = 1.0 - 0.45 * t;
        vec2 q = (uv - 0.5) * src.zw * k;
        q.x *= 1.0 - (uv.y - 0.5) * 0.35 * t;
        p = mix(center, vec2(dst.x, dst.y - src.w * 0.2), t * t * 0.7) + q;
    }
    gl_Position = qt_Matrix * vec4(p, 0.0, 1.0);
}
