#version 440
// raya que tacha un simbolo (campana, microfono): se traza de arriba a abajo dejando su hueco; solo existe mientras se mueve
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float lado; float raya; vec4 tinta; };
layout(binding = 1) uniform sampler2D src;
float tramo(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, n = b - a; return length(q - n * clamp(dot(q, n) / dot(n, n), 0.0, 1.0)); }
void main() {
    float e = 24.0 / lado; vec2 z = qt_TexCoord0 * 24.0, a = vec2(3.4, 3.4), b = mix(a, vec2(20.6, 20.6), max(raya, 0.001)); float hay = smoothstep(0.0, 0.08, raya);
    float m = texture(src, qt_TexCoord0).a; m *= mix(1.0, clamp(0.5 + (tramo(z, a + vec2(1.4, -1.4), b + vec2(1.4, -1.4)) - 1.5) / e, 0.0, 1.0), hay);
    fragColor = tinta * max(m, clamp(0.5 - (tramo(z, a, b) - 1.0) / e, 0.0, 1.0) * hay) * qt_Opacity;
}
