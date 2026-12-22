#version 440
// sol del brillo: nucleo + 8 rayos que giran y crecen con el nivel; dibujado por distancia, definido en cualquier angulo
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float lado; float giro; float rayo; vec4 tinta; };
void main() {
    float e = 24.0 / lado; vec2 p = (qt_TexCoord0 - 0.5) * 24.0;   // rejilla de 24 como los demas simbolos
    float d = length(p) - 5.0, s = radians(45.0), a = atan(p.x, -p.y) - radians(giro);
    a = mod(a + s * 0.5, s) - s * 0.5; vec2 q = length(p) * vec2(sin(a), cos(a));
    float r0 = 8.1, r1 = mix(8.3, 11.0, rayo) ; float t = clamp(q.y, r0, r1); d = min(d, length(vec2(q.x, q.y - t)) - 1.0);
    fragColor = tinta * clamp(0.5 - d / e, 0.0, 1.0) * qt_Opacity;
}
