#version 440
// la capa mide 1 px mas por lado para tapar el borde suavizado del fondo
// el color nuevo se abre en circulo desde el punto tocado, con un borde de luz que se apaga al llegar
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 tam; vec2 punto; vec4 vieja; float radio_; float p; };
void main() {
    vec2 uv = qt_TexCoord0 * tam, m = (qt_TexCoord0 - 0.5) * tam;
    vec2 q = abs(m) - (tam * 0.5 - 0.4) + radio_;
    float borde = clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radio_), 0.0, 1.0);
    float lejos = length(max(punto, tam - punto)), r = p * (lejos + 26.0) - 13.0, d = distance(uv, punto);
    float resto = smoothstep(r - 9.0, r + 9.0, d);
    float x = (d - r) / 15.0, luz = exp(-x * x) * 0.55 * (1.0 - p);
    fragColor = (vec4(vieja.rgb, 1.0) * resto * (1.0 - luz) + vec4(1.0) * luz) * borde * qt_Opacity;
}
