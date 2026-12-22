#version 440
// La carita del desbloqueo de HyperOS, dibujada por formulas: nitida a cualquier tamano y con cada color en su franja del panel
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tinta; float lado; float ojos; float boca; float feliz; vec2 mira; float aro; float sueno; };
float arco(vec2 p, vec2 c, float a, float h) {   // trozo de parabola de media anchura a y altura h
    vec2 q = p - c; float x = clamp(q.x, -a, a), f = h * (1.0 - x * x / (a * a)), g = -2.0 * h * x / (a * a);
    return abs(q.x) > a ? length(q - vec2(x, 0.0)) : abs(q.y - f) / sqrt(1.0 + g * g);
}
float cara(vec2 p) {
    float px = 2.0 / lado, d = abs(length(p) - (1.0 - aro * 0.5 - px * 0.5)) - aro * 0.5;   // aro
    vec2 q = p - mira; q.x = abs(q.x);
    float h = 0.105 * ojos, v = length(q - vec2(0.31, clamp(q.y, -0.13 - h, -0.13 + h))) - 0.095;
    float r = arco(q, vec2(0.33, -0.09), 0.16, -0.14) - 0.055;
    float s = arco(q, vec2(0.33, -0.15), 0.165, 0.115) - 0.055;   // dormida: parpados cerrados
    d = min(d, mix(mix(v, r, feliz), s, sueno));
    float a = mix(mix(0.24, 0.34, feliz), 0.12, sueno); d = min(d, arco(p - mira, vec2(0.0, mix(0.34, 0.24, max(boca, 0.0))), a, boca * mix(mix(0.11, 0.26, feliz), 0.06, sueno)) - 0.055);
    return clamp(0.5 - d * lado * 0.5, 0.0, 1.0);
}
void main() {
    vec2 p = qt_TexCoord0 * 2.0 - 1.0; float f = 2.0 / (3.0 * lado);
    vec3 c = pow(vec3(cara(p - vec2(f, 0.0)), cara(p), cara(p + vec2(f, 0.0))), vec3(0.8));
    fragColor = vec4(c * tinta.rgb, c.g) * qt_Opacity;
}
