#!/usr/bin/python3 -I
"""Reescribe en picom.conf la animación de minimizar y volver: cada ventana vuela a su icono del dock.
Uso: minimizar.py [segundos_minimizar] [segundos_volver]"""
import os, re, sys
IDA = float(sys.argv[1]) if len(sys.argv) > 1 else 0.34
VUELTA = float(sys.argv[2]) if len(sys.argv) > 2 else 0.32
C = "cubic-bezier(0.34,0.12,0.42,1)"          # la curva del tema: reparte el recorrido, sin saltos entre cuadros
f = os.path.realpath(os.path.expanduser("~/.config/picom/picom.conf"))
s = open(f).read()

def bloque(que, dx):
    """La ventana encoge ENTERA, sin deformarse, y vuela en curva: primero se aleja, luego cae en el icono."""
    ida = que == "hide"
    a, b, t = (0, 1, IDA) if ida else (1, 0, VUELTA)
    op = (f'opacity = {{ duration = {t*.24:.3f}; delay = {t*.76:.3f}; start = "window-raw-opacity-before"; end = 0; }};' if ida else
          f'opacity = {{ duration = {t*.2:.3f}; start = "window-raw-opacity-before"; end = "window-raw-opacity"; }};')
    # var-s tamaño, var-x y var-y posición. El tamaño va por delante al bajar y por detrás al volver: el mismo camino en los dos sentidos
    def v(n, dura, tarde):
        d = t * tarde if ida else t * (1 - dura - tarde)
        return f'{n} = {{ curve = "{C}"; duration = {t*dura:.3f};' + (f" delay = {d:.3f};" if d > .0005 else "") + f" start = {a}; end = {b}; }};"
    return f'''{{ triggers = ["{que}"]; {op}
      {v("var-s", .90, 0)} {v("var-x", .88, 0)} {v("var-y", .92, .08)}
      scale-x = "1 - var-s * (1 - 46 / window-width)"; scale-y = "scale-x";
      offset-x = "var-x * (window-monitor-x + window-monitor-width / 2 + {dx} - window-x - window-width / 2) + (1 - scale-x) * window-width / 2";
      offset-y = "var-y * (window-monitor-y + window-monitor-height - 49 - window-y - window-height / 2) + (1 - scale-y) * window-height / 2";
      shadow-opacity = "opacity"; shadow-scale-x = "scale-x"; shadow-scale-y = "scale-y"; shadow-offset-x = "offset-x"; shadow-offset-y = "offset-y"; }}'''

INI, FIN = "  # >> minimizar a su icono (lo escribe ~/setup/minimizar.py)\n", "  # << minimizar a su icono\n"
if INI in s:
    s = re.sub(re.escape(INI) + ".*?" + re.escape(FIN), "", s, flags=re.S)
def cambia(que, s):
    # el bloque general: desde '{ triggers = ["que"];' con dos espacios de sangría hasta el siguiente al mismo nivel
    m = re.search(r'^  \{ triggers = \["' + que + r'"\];.*?\},\n(?=  [#{])', s, flags=re.S | re.M)
    assert m, que
    return s[:m.start()] + "  " + bloque(que, 0) + ",\n" + s[m.end():]
for q in ("show", "hide"):
    s = cambia(q, s)
# _HYPER_ICONO = 20 + 2*puesto - iconos (lo pone shell.qml); centro del icono = 35 + 28,5*(2*puesto - iconos)
reglas = "".join(f'  {{ match = "_HYPER_ICONO@ = {20+h}"; animations = ({bloque("hide", 35+28.5*h)}, {bloque("show", 35+28.5*h)}); }},\n' for h in range(-5, 4))   # hasta 5 iconos
assert s.count("rules = (\n") == 1
s = s.replace("rules = (\n", "rules = (\n" + INI + reglas + FIN)
open(sys.argv[3] if len(sys.argv) > 3 else f, "w").write(s)
