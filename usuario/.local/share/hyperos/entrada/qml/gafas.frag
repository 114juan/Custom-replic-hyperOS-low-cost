#version 440
// Gafas de sol de la carita: cristales llenos con un reflejo, puente y patillas. El cuadro mide el doble que la cara (de -2 a 2)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tinta; float lado; float puestas; };
float caja(vec2 p, vec2 b, float ar, float ab) { float r = p.y > 0.0 ? ab : ar; vec2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
vec2 gafas(vec2 p) {   // x: distancia al dibujo entero; y: distancia al reflejo
    float s = 1.0 - puestas, a = -0.30 * s; p -= vec2(0.10 * s, -1.05 * s); p = mat2(cos(a), sin(a), -sin(a), cos(a)) * p;
    vec2 q = vec2(abs(p.x), p.y);
    float d = caja(q - vec2(0.365, -0.10), vec2(0.285, 0.215), 0.07, 0.19);
    d = min(d, caja(q - vec2(0.0, -0.245), vec2(0.14, 0.05), 0.03, 0.03)); d = min(d, caja(q - vec2(0.745, -0.255), vec2(0.135, 0.045), 0.03, 0.03));
    vec2 l = vec2(p.x < 0.0 ? p.x + 0.365 : p.x - 0.365, p.y + 0.10); float g = abs(dot(l - vec2(-0.09, -0.03), vec2(0.83, 0.56))) - 0.034;
    return vec2(d, max(g, abs(l.y) - 0.115));
}
void main() {
    vec2 p = (qt_TexCoord0 * 2.0 - 1.0) * 2.0; float f = 2.0 / (3.0 * lado), k = lado * 0.5, ver = smoothstep(0.02, 0.5, puestas), filo = 0.07 * smoothstep(0.0, 0.25, 1.0 - puestas);
    vec3 c; float borde = 0.0; for (int i = 0; i < 3; i++) { vec2 g = gafas(p - vec2(f * float(1 - i), 0.0)); c[i] = clamp(0.5 - g.x * k, 0.0, 1.0) * (1.0 - 0.8 * clamp(0.5 - g.y * k, 0.0, 1.0)); borde = max(borde, clamp(0.5 - (g.x - filo) * k, 0.0, 1.0)); }
    fragColor = vec4(pow(c, vec3(0.8)) * tinta.rgb, borde) * ver * qt_Opacity;   // al quitarselas, un filo negro las separa del aro
}
