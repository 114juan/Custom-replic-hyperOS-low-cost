#!/usr/bin/env python3
"""Segunda parte del tema HyperOS: copia ya dibujados (PNG) los iconos comunes de Papirus-Dark
(acciones, carpetas, tipos de archivo, dispositivos y simbolicos) y genera la cache con sus pixeles.
Asi los programas GTK no lanzan un proceso aislado (bwrap + glycin) para decodificar cada SVG."""
import os, re, sys, subprocess, tempfile, ctypes, cairo, gi
from concurrent.futures import ThreadPoolExecutor
gi.require_version("Rsvg", "2.0")
from gi.repository import Rsvg
AQUI = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.expanduser("~/.local/share/icons/HyperOS"); PAP = "/usr/share/icons/Papirus-Dark"
COLOR = re.compile(r"^(folder|user)-(adwaita|black|blue|bluegrey|breeze|brown|carmine|cat-|cyan|darkcyan|deeporange|green|grey|indigo|magenta|nordic|orange|palebrown|paleorange|pink|red|teal|violet|white|yaru|yellow)|^(distributor-logo|start-here-)")
CATEG = re.compile(r"^(applications?-|preferences-|system-|help-|package-)")
GRUPOS = {"actions": (16, 22, 24), "places": (16, 22, 24, 32, 48, 64), "devices": (16, 22, 24, 32, 48, 64), "mimetypes": (16, 22, 24, 32, 48, 64), "status": (16, 22, 24, 32, 48), "emblems": (16, 22, 24, 32), "categories": (16, 22, 24, 32, 48)}
CLAROS = ("edit-find-symbolic", "system-search-symbolic", "system-run-symbolic"); SIMB = (16, 22, 24, 32); hechos = 0; REHACE = "--rehace" in sys.argv

def enlaza(src, dst):
    """Reproduce los enlaces de Papirus dentro del tema (relativos)."""
    if os.path.islink(dst) and os.readlink(dst) == src: return
    if os.path.lexists(dst): os.remove(dst)
    os.symlink(src, dst)

def fuente(o, n, g):
    """Archivo original de un icono; las carpetas usan la variante amarilla, como en HyperOS."""
    if g == "places":
        for a in ("folder", "user"):
            if n == a or n.startswith(a + "-"):
                c = f"{o}/{a}-yellow{n[len(a):]}.svg"
                if os.path.exists(c): return os.path.realpath(c)
        r = os.path.realpath(f"{o}/{n}.svg"); c = re.sub(r"/(folder|user)(?:-blue)?((?:-[^/]*)?\.svg)$", r"/\1-yellow\2", r)   # otros nombres de lo mismo: inode-directory, stock_folder, desktop...
        return c if os.path.exists(c) else r
    return os.path.realpath(f"{o}/{n}.svg")

FR = ctypes.CDLL(f"{AQUI}/franjas.so").franjas; FR.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_void_p, ctypes.c_int, ctypes.c_float]; FR.restype = None

def dibuja(svg, z, dst):
    """Doce veces mas grande y reducido en luz lineal con cada color en su franja del panel (ver franjas.c)."""
    K = 12; s = cairo.ImageSurface(cairo.FORMAT_ARGB32, z * K, z * K); r = Rsvg.Rectangle(); r.x = r.y = 0; r.width = r.height = z * K
    Rsvg.Handle.new_from_file(svg).render_document(cairo.Context(s), r); s.flush(); q = cairo.ImageSurface(cairo.FORMAT_ARGB32, z, z); o, w = s.get_data(), q.get_data()
    FR(ctypes.addressof(ctypes.c_char.from_buffer(o)), z, K, ctypes.addressof(ctypes.c_char.from_buffer(w)), 1, .1); del o, w; q.mark_dirty(); q.write_to_png(dst)

def main():
    global hechos; dirs = []; ya = set()
    for z in (32, 48, 64, 128):
        d = f"{OUT}/{z}x{z}/apps"
        if os.path.isdir(d): ya |= {f[:-4] for f in os.listdir(d)}
    for g, tam in GRUPOS.items():
        mayor = None
        for z in tam:
            o = f"{PAP}/{z}x{z}/{g}"
            if not os.path.isdir(o): continue
            d = f"{OUT}/{z}x{z}/{g}"; os.makedirs(d, exist_ok=True); prim = {}; mayor = (z, o); n0 = hechos
            for f in sorted(os.listdir(o), key=lambda f: (os.path.islink(f"{o}/{f}"), f)):
                n = f[:-4]
                if not f.endswith(".svg") or n in ya or COLOR.match(n) or n.endswith("-symbolic") or (g == "categories" and not CATEG.match(n)): continue
                real = fuente(o, n, g)
                if not os.path.exists(real): continue
                try:
                    if real in prim: enlaza(prim[real] + ".png", f"{d}/{n}.png")
                    else:
                        x = f"{d}/{n}.png"; prim[real] = n
                        if REHACE or os.path.islink(x) or not os.path.exists(x) or os.path.getmtime(x) < os.path.getmtime(real):
                            if os.path.islink(x): os.remove(x)
                            dibuja(real, z, x); hechos += 1
                except Exception as e: print("omitido", real, e, file=sys.stderr)
            dirs.append((f"{z}x{z}/{g}", f"Size={z}\nType=Fixed"))
        if mayor:   # por encima del mayor tamano dibujado se usa el SVG original
            z, o = mayor; d = f"{OUT}/grande/{g}"; os.makedirs(d, exist_ok=True)
            for f in os.listdir(f"{OUT}/{z}x{z}/{g}"): enlaza(fuente(o, f[:-4], g), f"{d}/{f[:-4]}.svg")
            dirs.append((f"grande/{g}", f"Size={z * 2}\nMinSize={z + 1}\nMaxSize=512\nType=Scalable"))
    sg = [g for g in os.listdir(f"{PAP}/16x16/symbolic") if os.path.isdir(f"{PAP}/16x16/symbolic/{g}")]; tareas = []
    for g in sg:
        o = f"{PAP}/16x16/symbolic/{g}"; prim = {}; claros = {os.path.realpath(f"{o}/{c}.svg") for c in CLAROS}; gd = f"{OUT}/grande/simbolicos-{g}"; os.makedirs(gd, exist_ok=True)
        for z in SIMB: os.makedirs(f"{OUT}/{z}x{z}/simbolicos-{g}", exist_ok=True)
        for f in sorted(os.listdir(o), key=lambda f: (os.path.islink(f"{o}/{f}"), f)):
            real = os.path.realpath(f"{o}/{f}"); n = f[:-4]
            if not f.endswith("-symbolic.svg") or not os.path.exists(real): continue
            if n in CLAROS:   # «Ejecutar» carga estos sin colorearlos: salian negros sobre negro
                x = f"{gd}/{f}"; c = open(real).read().replace("#444444", "#dfdfdf")
                if os.path.islink(x) or not os.path.exists(x) or open(x).read() != c:
                    if os.path.lexists(x): os.remove(x)
                    open(x, "w").write(c)
            else: enlaza(f"{o}/{f}", f"{gd}/{f}")
            for z in SIMB:
                d = f"{OUT}/{z}x{z}/simbolicos-{g}"
                if z == 32 and real in claros:   # lo pide a 32: que caiga en el SVG claro
                    if os.path.lexists(f"{d}/{n}.symbolic.png"): os.remove(f"{d}/{n}.symbolic.png")
                    continue
                if real in prim: enlaza(prim[real] + ".symbolic.png", f"{d}/{n}.symbolic.png")
                else: tareas.append((real, z, f"{d}/{n}.symbolic.png"))
            prim.setdefault(real, n)
        for z in SIMB: dirs.append((f"{z}x{z}/simbolicos-{g}", f"Size={z}\nType=Fixed"))
        dirs.append((f"grande/simbolicos-{g}", f"Size=64\nMinSize=33\nMaxSize=512\nType=Scalable"))
    tengo = {os.path.basename(x[2])[:-13] for x in tareas}; otros = {}
    for raiz in ("/usr/share/icons/hicolor", "/usr/share/icons/Adwaita/symbolic"):
        for c, _, fs in os.walk(raiz):
            for f in fs:
                if f.endswith("-symbolic.svg") and f[:-4] not in tengo and not any(os.path.lexists(f"{OUT}/16x16/simbolicos-{g}/{f[:-4]}.symbolic.png") for g in sg): otros.setdefault(f[:-4], os.path.join(c, f))
    if otros:
        os.makedirs(f"{OUT}/grande/simbolicos-otros", exist_ok=True)
        for z in SIMB: os.makedirs(f"{OUT}/{z}x{z}/simbolicos-otros", exist_ok=True); dirs.append((f"{z}x{z}/simbolicos-otros", f"Size={z}\nType=Fixed"))
        dirs.append(("grande/simbolicos-otros", "Size=64\nMinSize=33\nMaxSize=512\nType=Scalable"))
        for n, r in otros.items(): enlaza(r, f"{OUT}/grande/simbolicos-otros/{n}.svg"); tareas.extend((os.path.realpath(r), z, f"{OUT}/{z}x{z}/simbolicos-otros/{n}.symbolic.png") for z in SIMB)
    def simb(t):
        real, z, dst = t
        if os.path.exists(dst) and not os.path.islink(dst): return 0
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["gtk-encode-symbolic-svg", "-o", tmp, real, f"{z}x{z}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
            r = [x for x in os.listdir(tmp) if x.endswith(".symbolic.png")]
            if r: os.replace(f"{tmp}/{r[0]}", dst) if os.stat(tmp).st_dev == os.stat(OUT).st_dev else open(dst, "wb").write(open(f"{tmp}/{r[0]}", "rb").read()); return 1
        return 0
    with ThreadPoolExecutor(2) as ex: ns = sum(ex.map(simb, tareas))
    p = f"{OUT}/index.theme"; b = f"{AQUI}/.index-base"; t = open(b if os.path.exists(b) else p).read().split("\n# comunes")[0].rstrip("\n") + "\n"
    base = re.search(r"^Directories=(.*)$", t, re.M).group(1).split(","); base = [x for x in base if x.endswith("/apps")]
    t = re.sub(r"^Directories=.*$", "Directories=" + ",".join(base + [d for d, _ in dirs]), t, flags=re.M) + "\n# comunes\n"
    t += "".join(f"\n[{d}]\nContext={d.split('/')[1].split('-')[-1].capitalize()}\n{v}\n" for d, v in dirs)
    if not os.path.exists(p) or open(p).read() != t: open(b + ".n", "w").write(t); os.replace(b + ".n", p)
    if os.path.exists(b): os.remove(b)
    print(hechos, "dibujados,", ns, "simbolicos nuevos de", len(tareas)); subprocess.run([sys.executable, "-I", f"{AQUI}/hyper-iconos-cache", OUT], check=True)
main()
