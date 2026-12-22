#version 440
// Icono de una app en un solo color, como en la barra de la tablet: se queda con el dibujo y quita la placa de color
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 tinta; float placa; };
layout(binding = 1) uniform sampler2D src;
void main() {
    if (placa < 0.5) { fragColor = vec4(tinta.rgb, 1.0) * texture(src, qt_TexCoord0).a * qt_Opacity; return; }
    vec4 p1 = texture(src, vec2(0.5, 0.115)), p2 = texture(src, vec2(0.5, 0.885)), p3 = texture(src, vec2(0.115, 0.5)), p4 = texture(src, vec2(0.885, 0.5));
    float hay = min(min(p1.a, p2.a), min(p3.a, p4.a)), a = 0.0;
    vec2 u = 0.5 + (qt_TexCoord0 - 0.5) * (hay > 0.9 ? 0.74 : 0.92);   // con placa se quitan sus margenes; un dibujo suelto va entero
    vec4 c = texture(src, u); vec3 k = c.rgb / max(c.a, 0.01);
    vec3 f = mix(mix(p1.rgb, p2.rgb, u.y), mix(p3.rgb, p4.rgb, u.x), 0.5);   // la placa puede llevar degradado
    a = hay > 0.9 ? smoothstep(0.16, 0.42, distance(k, f)) * c.a : c.a;
    fragColor = vec4(tinta.rgb, 1.0) * a * qt_Opacity;
}
