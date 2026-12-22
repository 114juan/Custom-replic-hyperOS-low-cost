#version 440
// Fondo de la tarjeta de lo que suena: casi negro arriba y, desde abajo, el color de la caratula. Tramado: en un panel de 6 bits un degradado asi sale a franjas
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec4 uno; vec4 dos; float radio; float luz; float opaco; };
vec3 azar(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * tam, q = abs(p) - tam * 0.5 + radio; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio;
    vec2 u = qt_TexCoord0; float sube = 0.35 + 0.65 * luz;
    vec2 a = (u - vec2(0.50, 1.10)) / vec2(0.46, 0.86 * sube), b = (u - vec2(0.90, 1.12)) / vec2(0.38, 0.62 * sube), g = (u - vec2(0.08, 1.15)) / vec2(0.42, 0.66 * sube);
    float ka = exp(-dot(a, a) * 1.5), kb = exp(-dot(b, b) * 1.5), kg = exp(-dot(g, g) * 1.5);
    vec3 base = vec3(0.108, 0.108, 0.114), c = base;
    c = mix(c, mix(uno.rgb, vec3(0.42, 0.42, 0.50), 0.62), kg * 0.72 * luz); c = mix(c, uno.rgb, min(1.0, ka * 1.12) * luz); c = mix(c, dos.rgb, kb * 0.86 * luz);
    vec2 h = floor(u * tam); c += (azar(h) + azar(h + 61.7) - 1.0) * 1.6 / 255.0;
    float o = clamp(0.5 - d, 0.0, 1.0) * mix(opaco, 1.0, clamp(max(ka, max(kb, kg)) * luz, 0.0, 1.0));
    fragColor = vec4(c * o, o) * qt_Opacity;
}
