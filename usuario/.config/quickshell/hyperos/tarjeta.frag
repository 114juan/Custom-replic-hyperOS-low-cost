#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec4 uv; float radio; float brillo; float tapa; vec4 borra; float fr; };
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * tam;
    vec2 q = abs(p) - tam * 0.5 + radio;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio;
    vec2 t = uv.xy + qt_TexCoord0 * uv.zw;
    if (t.y > borra.y && t.y < borra.w && t.x > borra.x && t.x < borra.z) t.y = 2.0 * borra.y - t.y;   // la linea de gestos no es de la ventana: se rellena con lo que tiene encima
    vec2 f = vec2(uv.z / tam.x / 3.0 * fr, 0.0);   // cada color donde esta su franja en el panel: la miniatura se lee mejor
    vec3 c = vec3(texture(src, t - f).r, texture(src, t).g, texture(src, t + f).b) * brillo;
    if (t.y < tapa) c = vec3(0.0196, 0.0118, 0.0235);   // borra la barra de estado de la foto: la de verdad va aparte
    fragColor = vec4(c, 1.0) * pow(clamp(0.5 - d, 0.0, 1.0), 0.72) * qt_Opacity;
}
