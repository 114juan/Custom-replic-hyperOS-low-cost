#version 440
// Texto que no cabe: pasa de largo una vez, con los bordes difuminados y una segunda copia detras, como en la tablet
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float ancho; float largo; float va; float hueco; };
layout(binding = 1) uniform sampler2D src;
vec4 lee(float x, float y) { return x < 0.0 || x > largo ? vec4(0.0) : texture(src, vec2(x / largo, y)); }
void main() {
    float x = qt_TexCoord0.x * ancho, p = x + va; vec4 c = lee(p, qt_TexCoord0.y) + lee(p - largo - hueco, qt_TexCoord0.y);
    float izq = mix(1.0, smoothstep(0.0, 14.0, x), min(va, min(largo + hueco - va, 14.0)) / 14.0);
    fragColor = c * izq * smoothstep(0.0, 18.0, ancho - x) * qt_Opacity;
}
