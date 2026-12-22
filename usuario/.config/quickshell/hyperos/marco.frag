#version 440
// Marco de la eleccion: una sola pieza con hueco para la miniatura, asi puede deslizarse por encima de las tarjetas
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec4 hueco; float radio; float dentro; vec4 color; vec4 borde; };
float caja(vec2 p, vec2 m, float r) { vec2 q = abs(p) - m + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void main() {
    vec2 p = qt_TexCoord0 * tam;
    float a = caja(p - tam * 0.5, tam * 0.5, radio), b = caja(p - hueco.xy - hueco.zw * 0.5, hueco.zw * 0.5, dentro);
    vec4 c = mix(color, borde, clamp(a + 1.5, 0.0, 1.0));
    fragColor = c * clamp(0.5 - a, 0.0, 1.0) * clamp(0.5 + b, 0.0, 1.0) * qt_Opacity;
}
