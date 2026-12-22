#version 440
// altavoz del volumen: las ondas nacen del cono una a una y la raya de silencio se traza de arriba a abajo
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float lado; float una; float dos; float raya; vec4 tinta; };
float tramo(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, n = b - a; return length(q - n * clamp(dot(q, n) / dot(n, n), 0.0, 1.0)); }
float cono(vec2 p) {
    vec2 v[6] = vec2[](vec2(3.6, 9.6), vec2(7.2, 9.6), vec2(11.4, 5.4), vec2(11.4, 18.6), vec2(7.2, 14.4), vec2(3.6, 14.4));
    float d = dot(p - v[0], p - v[0]), s = 1.0;
    for (int i = 0, j = 5; i < 6; j = i, i++) {
        vec2 g = v[j] - v[i], w = p - v[i], b = w - g * clamp(dot(w, g) / dot(g, g), 0.0, 1.0); d = min(d, dot(b, b));
        bvec3 c = bvec3(p.y >= v[i].y, p.y < v[j].y, g.x * w.y > g.y * w.x); if (all(c) || all(not(c))) s = -s;
    }
    return s * sqrt(d) - 0.6;
}
void main() {
    float e = 24.0 / lado; vec2 p = qt_TexCoord0 * 24.0; p.x -= (1.0 - dos) * 1.85 + (1.0 - una) * (1.0 - dos) * 1.85;   // sin ondas, el cono queda centrado
    float m = clamp(0.5 - cono(p) / e, 0.0, 1.0); vec2 q = p - vec2(12.0, 12.0); float r = length(q), corte = clamp(0.5 + (q.x - 2.0) / e, 0.0, 1.0);
    m = max(m, clamp(0.5 - (r - mix(2.2, 4.5, una)) / e, 0.0, 1.0) * corte * una);
    m = max(m, clamp(0.5 - (abs(r - mix(5.4, 7.9, dos)) - 1.0) / e, 0.0, 1.0) * corte * dos);
    if (raya > 0.0) { vec2 z = qt_TexCoord0 * 24.0, a = vec2(3.4, 3.4), b = mix(a, vec2(20.6, 20.6), raya);
        m *= clamp(0.5 + (tramo(z, a + vec2(1.4, -1.4), b + vec2(1.4, -1.4)) - 1.5) / e, 0.0, 1.0); m = max(m, clamp(0.5 - (tramo(z, a, b) - 1.0) / e, 0.0, 1.0)); }
    fragColor = tinta * m * qt_Opacity;
}
