#!/usr/bin/env python3
"""Genera el tema de iconos HyperOS: cada app instalada dentro de un cuadrado redondeado."""
import os, sys, glob, math, io, hashlib, subprocess, ctypes, cairo, gi
gi.require_version("Gtk","3.0"); gi.require_version("Gdk","3.0"); gi.require_version("Rsvg","2.0")
from gi.repository import Gtk, Gdk, GdkPixbuf, Rsvg
HOME=os.path.expanduser("~"); OUT=HOME+"/.local/share/icons/HyperOS"; REC=HOME+"/.local/share/hyperos/recortes"
SIZES=(32,48,64,128); N=256
EXACTOS=(46,60)   # dock y cajon: se dibujan a su tamano exacto en pantalla. No van en index.theme: solo los usa el panel
def forma(c,s,m=0):
    r=s/2-m; n=5.0; c.new_path()
    for i in range(361):
        t=math.radians(i); x,y=math.cos(t),math.sin(t)
        px=s/2+r*math.copysign(abs(x)**(2/n),x); py=s/2+r*math.copysign(abs(y)**(2/n),y)
        (c.move_to if i==0 else c.line_to)(px,py)
    c.close_path()
FR=ctypes.CDLL(os.path.join(os.path.dirname(os.path.abspath(__file__)),"franjas.so")).franjas; FR.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_void_p,ctypes.c_int,ctypes.c_float]; FR.restype=None
# Cada tamano se dibuja aparte, K veces mas grande y encajado en la cuadricula final: el contorno y la caja del dibujo caen en pixeles enteros
# (antes se reducia una sola lamina de 256 y los bordes quedaban a fracciones de pixel). ARTE: caja del dibujo, en pixeles finales.
ARTE={32:22,46:32,48:32,60:42,64:44,128:90}; DENTRO={22:22,32:32}   # Papirus trae un dibujo pensado para esos pixeles justos
def lienzo(z):
    K=12 if z<100 else 6; s=cairo.ImageSurface(cairo.FORMAT_ARGB32,z*K,z*K); c=cairo.Context(s); return s,c,K
def base(c,T,c1,c2):
    forma(c,T); g=cairo.LinearGradient(0,0,0,T); g.add_color_stop_rgb(0,*c1); g.add_color_stop_rgb(1,*c2); c.set_source(g); c.fill()
def centra(c,T,f,caja):   # f: archivo (svg o imagen) o pixbuf, centrado en una caja
    if isinstance(f,str) and f.endswith((".svg",".svgz")):
        r=Rsvg.Rectangle(); r.x=r.y=(T-caja)/2; r.width=r.height=caja; Rsvg.Handle.new_from_file(os.path.realpath(f)).render_document(c,r); return
    pb=GdkPixbuf.Pixbuf.new_from_file(f) if isinstance(f,str) else f
    k=min(caja/pb.get_width(),caja/pb.get_height()); c.save(); c.translate((T-pb.get_width()*k)/2,(T-pb.get_height()*k)/2); c.scale(k,k)
    Gdk.cairo_set_source_pixbuf(c,pb,0,0); c.get_source().set_filter(cairo.FILTER_BEST); c.paint(); c.restore()
def hexa(h): return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def carpeta(c,T,z,K):
    base(c,T,hexa("ffffff"),hexa("ffffff")); P=lambda v: round(v*z/256)*K; Q=lambda v: v*T/256   # bordes rectos en pixeles enteros
    def rr(x,y,w,h,r):
        x,y,w,h,r=P(x),P(y),P(x+w)-P(x),P(y+h)-P(y),Q(r)
        c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    c.set_source_rgb(*hexa("f59a00")); rr(50,62,84,60,16); c.fill(); rr(50,80,156,112,20); c.fill()
    g=cairo.LinearGradient(0,Q(100),0,Q(196)); g.add_color_stop_rgb(0,*hexa("ffd23c")); g.add_color_stop_rgb(1,*hexa("ffb01e")); c.set_source(g); rr(50,98,156,98,20); c.fill()
def terminal(c,T,z,K):
    base(c,T,hexa("3a3d42"),hexa("17181a")); g=max(2,round(18*z/256))*K; Q=lambda v: v*T/256; y=round(170*z/256)*K+(g/K%2)*K/2
    c.set_source_rgb(1,1,1); c.set_line_width(g); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(Q(74),Q(88)); c.line_to(Q(114),Q(128)); c.line_to(Q(74),Q(168)); c.stroke(); c.move_to(Q(134),y); c.line_to(Q(184),y); c.stroke()
def recorte(f):
    pb=GdkPixbuf.Pixbuf.new_from_file(f)
    def d(c,T,z,K): forma(c,T); c.clip(); centra(c,T,pb,T*1.03)
    return d
def app(da):   # da(caja en pixeles finales) devuelve el archivo o la imagen que mejor va a ese tamano
    def d(c,T,z,K): base(c,T,hexa("ffffff"),hexa("f4f4f6")); forma(c,T); c.clip(); centra(c,T,da(ARTE[z]),ARTE[z]*K)
    return d
def guarda(dibuja,nombre):
    for z in SIZES+EXACTOS:
        d=f"{OUT}/{z}x{z}/apps"; os.makedirs(d,exist_ok=True); s,c,K=lienzo(z); dibuja(c,z*K,z,K); s.flush()
        q=cairo.ImageSurface(cairo.FORMAT_ARGB32,z,z); o,w=s.get_data(),q.get_data()
        FR(ctypes.addressof(ctypes.c_char.from_buffer(o)),z,K,ctypes.addressof(ctypes.c_char.from_buffer(w)),0 if z>100 else 1,.0 if z>100 else .13); del o,w; q.mark_dirty()
        b=io.BytesIO(); q.write_to_png(b); b=b.getvalue(); p=f"{d}/{nombre}.png"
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
      +sorted(glob.glob(REC+"/*"))+sorted(glob.glob(HOME+"/.local/share/icons/hicolor/*/apps"))+[aqui+"/"+x for x in ("iconos.py","iconos-comunes.py","hyper-iconos-cache","franjas.so")]]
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
            if clave in PROPIOS: s=PROPIOS[clave]
            elif clave in CAPT and os.path.exists(f"{REC}/{CAPT[clave]}.png"): s=recorte(f"{REC}/{CAPT[clave]}.png")
            elif "/" in n: s=app(lambda caja,f=n: f)
            else:
                i=it.lookup_icon(n,N,Gtk.IconLookupFlags.FORCE_SIZE)
                if not i: sin.append(n); continue
                f=i.get_filename() or ""; grande=f if f.endswith(".svg") else i.load_icon()
                def da(caja,n=n,grande=grande):
                    if caja in DENTRO and isinstance(grande,str) and "/Papirus" in grande:
                        x=it.lookup_icon(n,caja,0); g=x and x.get_filename()
                        if g and "/panel/" in g: g=g.replace("/panel/","/apps/"); g=g if os.path.exists(g) else None   # los de la barra son blancos: sobre la placa blanca no se ven
                        if g and g.endswith(".svg") and "/Papirus" in g and f"/{caja}x{caja}/" in g: return g
                    return grande
                s=app(da)
            guarda(s,dest); hechos.append(dest)
        except Exception as e: sin.append(f"{n} ({e})")
    r=subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),"iconos-comunes.py")]).returncode
    if r==0: os.makedirs(os.path.dirname(F),exist_ok=True); open(F,"w").write(fi)
    print(len(hechos),"iconos;","sin icono:",sin)
main()
