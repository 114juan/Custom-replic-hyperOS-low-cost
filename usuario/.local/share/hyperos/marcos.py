"""Marcos de ventana xfwm4 estilo HyperOS."""
import cairo, os, math
D=os.path.expanduser("~/.local/share/themes/HyperOS-Dark/xfwm4/"); H=32; B=28
def h(x): return tuple(int(x[i:i+2],16)/255 for i in (0,2,4))
def im(w,a,col):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,a); c=cairo.Context(s); c.set_source_rgb(*h(col)); c.paint(); return s,c
F="0c0c0d"; L="373737"
for e in ("active","inactive"):
    for i in range(1,6):
        s,c=im(4,H,F); c.set_source_rgb(*h(L)); c.rectangle(0,0,4,1); c.fill(); s.write_to_png(f"{D}title-{i}-{e}.png")
    for n,x in (("top-left",0),("top-right",5)):
        s,c=im(6,H,F); c.set_source_rgb(*h(L)); c.rectangle(0,0,6,1); c.rectangle(x,0,1,H); c.fill(); s.write_to_png(f"{D}{n}-{e}.png")
    for n in ("left","right"):
        s,c=im(1,4,L); s.write_to_png(f"{D}{n}-{e}.png")
    s,c=im(4,1,L); s.write_to_png(f"{D}bottom-{e}.png")
    for n in ("bottom-left","bottom-right"): s,c=im(1,1,L); s.write_to_png(f"{D}{n}-{e}.png")
def boton(nom,est):
    s,c=im(B+2,H,F); c.set_source_rgb(*h(L)); c.rectangle(0,0,B+2,1); c.fill(); cx,cy=(B+2)/2,H/2+.5
    fondo={"prelight":"fa382e" if nom=="close" else "373737","pressed":"c92a22" if nom=="close" else "4a4a4a"}.get(est)
    if fondo: c.set_source_rgb(*h(fondo)); c.arc(cx,cy,11,0,7); c.fill()
    c.set_source_rgb(*h("ffffff" if fondo else "8a8a8a" if est=="inactive" else "e6e6e6")); c.set_line_width(1.6); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); r=4
    if nom=="close": c.move_to(cx-r,cy-r); c.line_to(cx+r,cy+r); c.move_to(cx+r,cy-r); c.line_to(cx-r,cy+r)
    elif nom=="hide": c.move_to(cx-r-.5,cy); c.line_to(cx+r+.5,cy)
    elif nom=="maximize": c.rectangle(cx-r,cy-r,2*r,2*r)
    elif nom=="maximize-toggled": c.rectangle(cx-r-.5,cy-r+2,2*r-1.5,2*r-1.5); c.move_to(cx-r+2,cy-r-.5); c.line_to(cx+r+.5,cy-r-.5); c.line_to(cx+r+.5,cy+r-2)
    else: c.arc(cx-5,cy,1,0,7); c.new_sub_path(); c.arc(cx,cy,1,0,7); c.new_sub_path(); c.arc(cx+5,cy,1,0,7)
    c.stroke(); s.write_to_png(f"{D}{nom}-{est}.png")
for n in ("close","hide","maximize","maximize-toggled","menu"):
    for e in ("active","inactive","prelight","pressed"): boton(n,e)
open(D+"themerc","w").write("""active_text_color=#f2f2f2
inactive_text_color=#8a8a8a
button_layout=|HMC
button_offset=6
button_spacing=0
full_width_title=true
title_alignment=center
title_vertical_offset_active=1
title_vertical_offset_inactive=1
title_shadow_active=false
title_shadow_inactive=false
show_app_icon=false
frame_border_top=1
""")
print(len(os.listdir(D)),"piezas")
