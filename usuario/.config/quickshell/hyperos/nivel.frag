#version 440
// pieza redondeada con relleno desde abajo y borde recto, como los deslizadores de la tablet
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; float radio; float nivel; vec4 vacio; vec4 lleno; };
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * tam, q = abs(p) - tam * 0.5 + radio; float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio;
    float h = (1.0 - qt_TexCoord0.y) * tam.y; vec4 c = mix(vacio, lleno, clamp(nivel - h + 0.5, 0.0, 1.0));   // los colores ya llegan premultiplicados
    fragColor = c * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
