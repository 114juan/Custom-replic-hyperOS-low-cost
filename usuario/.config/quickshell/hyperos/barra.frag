#version 440
// la barra de estado de la foto sin su fondo negro: solo letras e iconos, para que siga visible sobre cualquier capa
layout(location = 0) in vec2 qt_TexCoord0; layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float alto; };
layout(binding = 1) uniform sampler2D src;
void main() { vec3 c = texture(src, vec2(qt_TexCoord0.x, qt_TexCoord0.y * alto)).rgb; float a = clamp((max(c.r, max(c.g, c.b)) - 0.035) / 0.9, 0.0, 1.0); fragColor = vec4(min(c, vec3(a)), a) * qt_Opacity; }
