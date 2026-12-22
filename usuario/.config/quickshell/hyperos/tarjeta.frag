#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec4 uv; float radio; float brillo; float tapa; vec4 borra; };
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * tam;
    vec2 q = abs(p) - tam * 0.5 + radio;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio;
    vec2 t = uv.xy + qt_TexCoord0 * uv.zw;
    if (t.y > borra.y && t.y < borra.w && t.x > borra.x && t.x < borra.z) t.y = 2.0 * borra.y - t.y;   // la linea de gestos no es de la ventana: se rellena con lo que tiene encima
    vec3 c = texture(src, t).rgb * brillo;
    if (t.y < tapa) c = vec3(0.0196, 0.0118, 0.0235);   // borra la barra de estado de la foto: la de verdad va aparte
    fragColor = vec4(c, 1.0) * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
