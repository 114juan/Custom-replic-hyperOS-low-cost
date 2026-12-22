#version 440
// Dos zetas que suben y crecen mientras la carita duerme. El cuadro mide el doble que la cara (de -2 a 2)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tinta; float lado; float ciclo; float fuerza; };
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float zeta(vec2 p, float f) {
    float t = 0.13 + 0.13 * f, g = 0.050 + 0.018 * f; vec2 q = p - vec2(0.86 + 0.60 * f + 0.05 * sin(f * 6.28), -0.74 - 1.02 * f);
    float d = min(min(seg(q, vec2(-t, -t), vec2(t, -t)), seg(q, vec2(t, -t), vec2(-t, t))), seg(q, vec2(-t, t), vec2(t, t))) - g;
    return clamp(0.5 - d * lado * 0.5, 0.0, 1.0) * smoothstep(0.0, 0.22, f) * (1.0 - smoothstep(0.62, 1.0, f));
}
void main() {
    vec2 p = (qt_TexCoord0 * 2.0 - 1.0) * 2.0; float a = ciclo < 0.5 ? 0.0 : 1.0;   // la segunda sale medio ciclo despues
    float c = max(zeta(p, fract(ciclo)), a * zeta(p, fract(ciclo + 0.5))) * fuerza;
    fragColor = vec4(tinta.rgb * c, c) * qt_Opacity;
}
