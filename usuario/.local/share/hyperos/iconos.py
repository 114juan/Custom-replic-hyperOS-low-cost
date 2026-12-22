#!/usr/bin/env python3
"""Genera el tema de iconos HyperOS: cada app instalada dentro de un cuadrado redondeado."""
import os, sys, glob, math, io, hashlib, subprocess, cairo, gi
gi.require_version("Gtk","3.0"); gi.require_version("Gdk","3.0")
from gi.repository import Gtk, Gdk, GdkPixbuf
HOME=os.path.expanduser("~"); OUT=HOME+"/.local/share/icons/HyperOS"; REC=HOME+"/.local/share/hyperos/recortes"
SIZES=(32,48,64,128); N=256
EXACTOS=(46,60)   # dock y cajon: se dibujan a su tamano exacto en pantalla. No van en index.theme: solo los usa el panel
def forma(c,s,m=0):
    r=s/2-m; n=5.0
    for i in range(361):
        t=math.radians(i); x,y=math.cos(t),math.sin(t)
        px=s/2+r*math.copysign(abs(x)**(2/n),x); py=s/2+r*math.copysign(abs(y)**(2/n),y)
        (c.move_to if i==0 else c.line_to)(px,py)
    c.close_path()
def pinta(c,pb,caja):
    k=min(caja/pb.get_width(),caja/pb.get_height()); c.save()
    c.translate((N-pb.get_width()*k)/2,(N-pb.get_height()*k)/2); c.scale(k,k)
    Gdk.cairo_set_source_pixbuf(c,pb,0,0); c.get_source().set_filter(cairo.FILTER_BEST); c.paint(); c.restore()
def base(c1,c2):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); c=cairo.Context(s); forma(c,N,2)
    g=cairo.LinearGradient(0,0,0,N); g.add_color_stop_rgb(0,*c1); g.add_color_stop_rgb(1,*c2); c.set_source(g); c.fill()
    return s,c
def hexa(h): return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def carpeta():
    s,c=base(hexa("ffffff"),hexa("ffffff"))
    def rr(x,y,w,h,r):
        c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    c.set_source_rgb(*hexa("f59a00")); rr(50,62,84,60,16); c.fill(); rr(50,80,156,112,20); c.fill()
    g=cairo.LinearGradient(0,100,0,196); g.add_color_stop_rgb(0,*hexa("ffd23c")); g.add_color_stop_rgb(1,*hexa("ffb01e")); c.set_source(g); rr(50,98,156,98,20); c.fill()
    return s
def terminal():
    s,c=base(hexa("3a3d42"),hexa("17181a")); c.set_source_rgb(1,1,1); c.set_line_width(18); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(74,88); c.line_to(114,128); c.line_to(74,168); c.stroke(); c.move_to(134,170); c.line_to(184,170); c.stroke(); return s
def recorte(f):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); c=cairo.Context(s); forma(c,N,3); c.clip(); pinta(c,GdkPixbuf.Pixbuf.new_from_file(f),N+4); return s
def app(pb):
    s,c=base(hexa("ffffff"),hexa("f4f4f6")); forma(c,N,2); c.clip(); pinta(c,pb,N*0.70); return s
def guarda(s,nombre):
    for z in SIZES+EXACTOS:
        d=f"{OUT}/{z}x{z}/apps"; os.makedirs(d,exist_ok=True)
        t=s
        if z!=N:   # de una sola vez y con el mejor filtro: encadenar reducciones ablandaba los bordes
            q=cairo.ImageSurface(cairo.FORMAT_ARGB32,z,z); c=cairo.Context(q); c.scale(z/N,z/N); c.set_source_surface(s); c.get_source().set_filter(cairo.FILTER_BEST); c.paint(); t=q
        b=io.BytesIO(); t.write_to_png(b); b=b.getvalue(); p=f"{d}/{nombre}.png"
        if not os.path.exists(p) or open(p,"rb").read()!=b: open(p+".n","wb").write(b); os.replace(p+".n",p)   # solo se escribe lo que cambia
PROPIOS={"thunar":carpeta,"org.xfce.thunar":carpeta,"system-file-manager":carpeta,"org.xfce.filemanager":carpeta,"file-manager":carpeta,
 "org.xfce.terminal":terminal,"org.xfce.terminalemulator":terminal,"utilities-terminal":terminal,"xfce4-terminal":terminal}
CAPT={"google-chrome":"chrome","org.xfce.settings.manager":"ajustes","preferences-system":"ajustes","preferences-desktop":"ajustes","firewall-config":"seguridad",
 "accessories-text-editor":"notas","org.xfce.mousepad":"notas","mousepad":"notas","multimedia-photo-viewer":"fotos","org.xfce.ristretto":"fotos","org.xfce.parole":"video","multimedia-video-player":"video","whatsapp":"whatsapp"}
def mt(p):
    try: return os.stat(p).st_mtime_ns
    except OSError: return 0
def firma(noms):
    """Resume todo lo que influye en el resultado: si no cambia, no hay nada que hacer."""
    aqui=os.path.dirname(os.path.abspath(__file__)); I="/usr/share/icons/"
    v=[(n,mt(n) if "/" in n else 0) for n in sorted(noms)]+[(p,mt(p)) for p in [I+t+"/icon-theme.cache" for t in ("hicolor","Papirus","Papirus-Dark","Adwaita")]+["/usr/share/pixmaps"]
      +sorted(glob.glob(REC+"/*"))+sorted(glob.glob(HOME+"/.local/share/icons/hicolor/*/apps"))+[aqui+"/"+x for x in ("iconos.py","iconos-comunes.py","hyper-iconos-cache")]]
    return hashlib.sha1(repr(v).encode()).hexdigest()
def main():
    it=Gtk.IconTheme(); it.set_custom_theme("Papirus-Dark"); hechos=[]; sin=[]
    os.makedirs(OUT,exist_ok=True)
    dirs=",".join(f"{z}x{z}/apps" for z in SIZES)
    with open(HOME+"/.local/share/hyperos/.index-base","w") as f:   # iconos-comunes lo completa y lo cambia de una vez: el tema nunca queda a medias
        f.write(f"[Icon Theme]\nName=HyperOS\nComment=Iconos redondeados estilo HyperOS\nInherits=Papirus-Dark,Adwaita,hicolor\nDirectories={dirs}\n")
        for z in SIZES: f.write(f"\n[{z}x{z}/apps]\nSize={z}\nContext=Applications\nType="+("Fixed\n" if z<128 else "Scalable\nMinSize=65\nMaxSize=512\n"))
    noms={}
    for d in ("/usr/share/applications",HOME+"/.local/share/applications"):
        for p in glob.glob(d+"/**/*.desktop",recursive=True):
            for l in open(p,errors="ignore"):
                if l.startswith("Icon="): noms[l[5:].strip()]=p; break
    for n in list(PROPIOS)+list(CAPT): noms.setdefault(n,"")
    F=HOME+"/.local/state/hyperos/iconos-firma"; fi=firma(noms)
    if "--rehace" not in sys.argv and os.path.exists(OUT+"/icon-theme.cache") and os.path.exists(F) and open(F).read()==fi: print("iconos: nada nuevo"); return
    for n in sorted(noms):
        if not n or "/" in n and not os.path.exists(n): continue
        clave=n.lower(); dest=os.path.splitext(os.path.basename(n))[0] if "/" in n else n
        try:
            if clave in PROPIOS: s=PROPIOS[clave]()
            elif clave in CAPT and os.path.exists(f"{REC}/{CAPT[clave]}.png"): s=recorte(f"{REC}/{CAPT[clave]}.png")
            elif "/" in n: s=app(GdkPixbuf.Pixbuf.new_from_file(n))
            else:
                i=it.lookup_icon(n,N,Gtk.IconLookupFlags.FORCE_SIZE)
                if not i: sin.append(n); continue
                s=app(i.load_icon())
            guarda(s,dest); hechos.append(dest)
        except Exception as e: sin.append(f"{n} ({e})")
    r=subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),"iconos-comunes.py")]).returncode
    if r==0: os.makedirs(os.path.dirname(F),exist_ok=True); open(F,"w").write(fi)
    print(len(hechos),"iconos;","sin icono:",sin)
main()
