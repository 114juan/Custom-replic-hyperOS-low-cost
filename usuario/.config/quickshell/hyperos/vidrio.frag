#version 440
// Fondo de las cortinas en una sola pasada: la pantalla que retrocede, su desenfoque y el velo oscuro.
// Se mezcla con toda la precision y al final se trama: en 8 bits (y mas en un panel de 6) un oscuro suave sale a franjas.
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec2 bt; float r; float hunde; float velo; float tapa; vec4 base; };
layout(binding = 1) uniform sampler2D foto; layout(binding = 2) uniform sampler2D bor;
vec3 suave(vec2 t) {   // interpolacion cubica con 4 lecturas: sin los rombos de la lineal al ampliar tanto
    vec2 p = t * bt - 0.5, i = floor(p), f = p - i, w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w3 = f * f * f / 6.0, w2 = 1.0 - w0 - w1 - w3;
    vec2 a = w0 + w1, b = w2 + w3, ta = (i + w1 / a - 0.5) / bt, tb = (i + w3 / b + 1.5) / bt;
    return (texture(bor, ta).rgb * a.x + texture(bor, vec2(tb.x, ta.y)).rgb * b.x) * a.y + (texture(bor, vec2(ta.x, tb.y)).rgb * a.x + texture(bor, tb).rgb * b.x) * b.y;
}
vec3 azar(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
void main() {
    vec2 u = qt_TexCoord0 - 0.5; vec3 c = suave(u / (1.08 - 0.08 * r) + 0.5);
    if (r < 0.995) {
        float s = 1.0 - hunde * r, rad = 36.0 * min(1.0, r * 3.0); vec2 p = u * tam, q = abs(p) - tam * s * 0.5 + rad, t = u / s + 0.5;
        float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
        vec3 f = texture(foto, t).rgb; if (t.y < tapa) f = vec3(0.0196, 0.0118, 0.0235);
        c = mix(c, f, clamp(0.5 - d, 0.0, 1.0) * (1.0 - r));
    }
    c = mix(c, base.rgb, velo * r); vec2 g = floor(qt_TexCoord0 * tam);
    c += (azar(g) + azar(g + 61.7) - 1.0) / 255.0 * min(1.0, r * 4.0);
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
