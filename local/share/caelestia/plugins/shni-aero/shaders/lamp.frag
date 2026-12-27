#version 440
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float lamp;
    float radius;
    vec4 src;
    vec4 dst;
};

void main() {
    vec2 q = abs((uv - 0.5) * src.zw) - src.zw * 0.5 + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float a = clamp(0.5 - d, 0.0, 1.0);
    a *= lamp > 0.5 ? 1.0 - smoothstep(0.9, 1.0, t) : 1.0 - smoothstep(0.25, 1.0, t);
    fragColor = texture(source, uv) * a * qt_Opacity;
}
