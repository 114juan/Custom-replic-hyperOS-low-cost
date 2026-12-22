#!/usr/bin/env python3
"""Genera el tema de iconos HyperOS: el dibujo de cada app, suelto (sin placa blanca detras, a peticion de la persona) y con la placa de color de la tablet cuando la tiene."""
import os, sys, glob, math, io, hashlib, subprocess, ctypes, cairo, gi
gi.require_version("Gtk","3.0"); gi.require_version("Gdk","3.0"); gi.require_version("Rsvg","2.0")
from gi.repository import Gtk, Gdk, GdkPixbuf, Rsvg
HOME=os.path.expanduser("~"); OUT=os.environ.get("HYPER_ICONOS",HOME+"/.local/share/icons/HyperOS"); REC=HOME+"/.local/share/hyperos/recortes"
SIZES=(32,48,64,128); N=256
EXACTOS=(46,60)   # dock y cajon: se dibujan a su tamano exacto en pantalla. No van en index.theme: solo los usa el panel
def forma(c,s,m=0):
    r=s/2-m; n=5.0; c.new_path()
    for i in range(361):
        t=math.radians(i); x,y=math.cos(t),math.sin(t)
        px=s/2+r*math.copysign(abs(x)**(2/n),x); py=s/2+r*math.copysign(abs(y)**(2/n),y)
        (c.move_to if i==0 else c.line_to)(px,py)
    c.close_path()
LIB=ctypes.CDLL(os.path.join(os.path.dirname(os.path.abspath(__file__)),"franjas.so")); LIB.suelta.argtypes=[ctypes.c_void_p,ctypes.c_int]; FR=LIB.franjas; FR.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_void_p,ctypes.c_int,ctypes.c_float]; FR.restype=None
# Cada tamano se dibuja aparte, K veces mas grande y encajado en la cuadricula final: el contorno cae en pixeles enteros.
# ARTE: caja del dibujo, en pixeles finales. Papirus trae un dibujo pensado para 32, 48, 64 y 128 justos (con su margen): se usa tal cual,
# y en 46 y 60 el de 48 y 64 sin encoger, que solo pierde margen vacio
ARTE={32:32,46:48,48:48,60:64,64:64,128:128}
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
    P=lambda v: round((128+(v-128)*1.46)*z/256)*K; Y=lambda v: round((128+(v-129)*1.46)*z/256)*K; Q=lambda v: v*T/256   # bordes rectos en pixeles enteros
    def rr(x,y,w,h,r):
        x,y,w,h,r=P(x),Y(y),P(x+w)-P(x),Y(y+h)-Y(y),Q(r*1.46)
        c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    c.set_source_rgb(*hexa("f59a00")); rr(50,62,84,60,16); c.fill(); rr(50,80,156,112,20); c.fill()
    g=cairo.LinearGradient(0,Y(100),0,Y(196)); g.add_color_stop_rgb(0,*hexa("ffd23c")); g.add_color_stop_rgb(1,*hexa("ffb01e")); c.set_source(g); rr(50,98,156,98,20); c.fill()
def grad(c,x0,y0,x1,y1,*k):
    g=cairo.LinearGradient(x0,y0,x1,y1)
    for i,h in enumerate(k): g.add_color_stop_rgb(i/(len(k)-1),*hexa(h))
    c.set_source(g)
def medio(c,T,z,K,parte):   # origen en el centro y radio 1 = el dibujo, con un numero par de pixeles de ancho
    c.translate(T/2,T/2); s=round(z*parte/2)*K; c.scale(s,s)
def chrome(c,T,z,K):
    medio(c,T,z,K,.92); G=math.radians; a,b=.866,.5; p=[(0,-b),(a*b,b*b),(-a*b,b*b)]   # p: donde cada raya toca el circulo de dentro
    for d,h,q,l in ((210,330,(p[0],p[2]),("d62d20","ea4335")),(330,450,(p[1],p[0]),("fcc31e","fbbc04")),(90,210,(p[2],p[1]),("34a853","1e8e3e"))):
        c.new_path(); c.arc(0,0,1,G(d),G(h)); c.line_to(*q[0]); c.line_to(*q[1]); c.close_path(); grad(c,-.8,-.8,.8,.8,*l); c.fill_preserve(); c.set_line_width(.006); c.stroke()
    c.set_source_rgb(1,1,1); c.arc(0,0,.5,0,7); c.fill(); grad(c,0,-.4,0,.4,"2b7df0","1a6fe0"); c.arc(0,0,.39,0,7); c.fill()
def fotos(c,T,z,K):   # el molinillo de cuatro petalos de la tablet
    medio(c,T,z,K,.94)
    for i,(h,l) in enumerate((("ff3a3a","ff74c4"),("2c7dff","aaa2f6"),("02a854","7ccbe6"),("ffc200","ffe11c"))):
        c.save(); c.rotate(i*math.pi/2); c.move_to(0,0); c.line_to(0,-.93); c.curve_to(0,-.975,.025,-1,.07,-1); c.curve_to(.35,-.985,.55,-.76,.55,-.5); c.curve_to(.55,-.22,.33,0,0,0); c.close_path()
        g=cairo.RadialGradient(0,0,0,0,0,.62); g.add_color_stop_rgb(0,*hexa(l)); g.add_color_stop_rgb(1,*hexa(h)); c.set_source(g); c.fill(); c.restore()
def video(c,T,z,K):   # tres cintas: azul, naranja encima y verde encima de las dos
    medio(c,T,z,K,.94); c.translate(-.02,0); w=.44; A,B,C=(-.55,-.77),(.76,0),(-.55,.77); c.set_line_width(w); c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(A[0],-.45); c.line_to(*C); grad(c,0,-.5,0,1,"0068ff","00a4ff"); c.stroke()
    c.move_to(*A); c.line_to(*B); grad(c,A[0],A[1],.6,-.1,"ffbb1c","ff5a17"); c.stroke()
    c.save(); c.rectangle(A[0]+w/2+.01,-2,4,4); c.clip(); c.move_to(*C); c.line_to(*B); grad(c,-.3,.6,.9,0,"04cf55","22e18e"); c.stroke(); c.restore()
def ajustes(c,T,z,K):   # el engranaje, sin la placa plateada
    medio(c,T,z,K,.94); c.set_source_rgb(*hexa("323746")); c.arc(0,0,1,0,7); c.fill(); c.set_source_rgb(*hexa("6b6e7b")); c.set_line_width(.1); c.arc(0,0,.46,0,7); c.stroke()
    n=24 if z<100 else 36; c.set_source_rgb(*hexa("e3ebf5")); c.new_path()   # en pequeno, menos dientes y mas gruesos: 36 se quedaban en una mancha
    for i in range(n):
        for f,rr in ((-.29,.79),(-.17,.91),(.17,.91),(.29,.79)): u=2*math.pi*(i+f)/n-math.pi/2; c.line_to(rr*math.cos(u),rr*math.sin(u))
    c.close_path(); c.new_sub_path(); c.arc_negative(0,0,.66,7,7-2*math.pi); c.close_path(); c.fill()
    c.set_line_width(.13 if z<100 else .11); c.set_line_cap(cairo.LINE_CAP_BUTT)
    for u in (-90,30,150): c.move_to(0,0); c.line_to(.72*math.cos(math.radians(u)),.72*math.sin(math.radians(u))); c.stroke()
    c.arc(0,0,.1,0,7); c.fill(); c.set_source_rgb(*hexa("14161c")); c.arc(0,0,.045,0,7); c.fill()
def terminal(c,T,z,K):
    base(c,T,hexa("3a3d42"),hexa("17181a")); g=max(2,round(18*z/256))*K; Q=lambda v: v*T/256; y=round(170*z/256)*K+(g/K%2)*K/2
    c.set_source_rgb(1,1,1); c.set_line_width(g); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(Q(74),Q(88)); c.line_to(Q(114),Q(128)); c.line_to(Q(74),Q(168)); c.stroke(); c.move_to(Q(134),y); c.line_to(Q(184),y); c.stroke()
def placa(dibuja):   # una placa cuadrada pesa mas a la vista que un circulo o un dibujo suelto: va algo mas pequena para que todos parezcan igual de grandes
    def d(c,T,z,K): y=2*round(.92*z/2); c.translate((z-y)/2*K,(z-y)/2*K); dibuja(c,y*K,y,K)
    return d
def recorte(f):
    pb=GdkPixbuf.Pixbuf.new_from_file(f)
    def d(c,T,z,K): forma(c,T); c.clip(); centra(c,T,pb,T*1.03)
    return d
def ajusta(f,z):   # las que no son de Papirus traen cada una su margen: se mide lo pintado y se deja a la medida de las demas
    pb=GdkPixbuf.Pixbuf.new_from_file_at_size(f,512,512) if isinstance(f,str) else f
    if not pb.get_has_alpha(): return pb,z*.88
    w,h,r,b=pb.get_width(),pb.get_height(),pb.get_rowstride(),pb.get_pixels(); X=[x for x in range(w) if any(b[y*r+x*4+3]>40 for y in range(0,h,2))]; Y=[y for y in range(h) if any(b[y*r+x*4+3]>40 for x in range(0,w,2))]
    if not X or not Y: return pb,z*.88
    return pb.new_subpixbuf(X[0],Y[0],X[-1]-X[0]+1,Y[-1]-Y[0]+1),z*.9
def app(da):   # da(caja en pixeles finales) devuelve el archivo o la imagen que mejor va a ese tamano
    def d(c,T,z,K):
        f=da(ARTE[z])
        if isinstance(f,str) and "/Papirus" in f: centra(c,T,f,ARTE[z]*K)
        else: pb,caja=ajusta(f,z); centra(c,T,pb,round(caja/2)*2*K)
        s=c.get_target(); s.flush(); o=s.get_data(); LIB.suelta(ctypes.addressof(ctypes.c_char.from_buffer(o)),T); del o; s.mark_dirty()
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
PROPIOS.update({"google-chrome":chrome,"org.xfce.settings.manager":ajustes,"preferences-system":ajustes,"preferences-desktop":ajustes,"multimedia-photo-viewer":fotos,"org.xfce.ristretto":fotos,"org.xfce.parole":video,"multimedia-video-player":video})
CAPT={"firewall-config":"seguridad","accessories-text-editor":"notas","org.xfce.mousepad":"notas","mousepad":"notas","whatsapp":"whatsapp"}   # con placa de color propia, recortadas de la tablet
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
            if clave in PROPIOS: s=placa(terminal) if PROPIOS[clave] is terminal else PROPIOS[clave]
            elif clave in CAPT and os.path.exists(f"{REC}/{CAPT[clave]}.png"): s=placa(recorte(f"{REC}/{CAPT[clave]}.png"))
            elif "/" in n: s=app(lambda caja,f=n: f)
            else:
                i=it.lookup_icon(n,N,Gtk.IconLookupFlags.FORCE_SIZE)
                if not i: sin.append(n); continue
                f=i.get_filename() or ""; grande=f if f.endswith(".svg") else i.load_icon()
                def da(caja,n=n,grande=grande):
                    if isinstance(grande,str) and "/Papirus" in grande:
                        x=it.lookup_icon(n,caja,0); g=x and x.get_filename()
                        if g and "/panel/" in g: g=g.replace("/panel/","/apps/"); g=g if os.path.exists(g) else None   # los de la barra son de un solo color
                        if g and g.endswith(".svg") and "/Papirus" in g and f"/{caja}x{caja}/" in g: return g
                    return grande
                s=app(da)
            guarda(s,dest); hechos.append(dest)
        except Exception as e: sin.append(f"{n} ({e})")
    r=subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),"iconos-comunes.py")]).returncode
    if r==0: os.makedirs(os.path.dirname(F),exist_ok=True); open(F,"w").write(fi)
    print(len(hechos),"iconos;","sin icono:",sin)
main()
