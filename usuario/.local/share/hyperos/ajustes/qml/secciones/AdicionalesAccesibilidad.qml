import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Accesibilidad"
    Ajuste { id: fu; canal: "xsettings"; prop: "/Gtk/FontName"; tipo: "string"; def: "MiSans Latin 10" } Ajuste { id: te; canal: "xsettings"; prop: "/Net/ThemeName"; tipo: "string"; def: "adw-gtk3-dark" } Ajuste { id: an; canal: "xsettings"; prop: "/Gtk/EnableAnimations"; tipo: "bool"; def: true } Ajuste { id: pe; canal: "accessibility"; prop: "/StickyKeys"; tipo: "bool"; def: false } Ajuste { id: rb; canal: "accessibility"; prop: "/BounceKeys"; tipo: "bool"; def: false }
    readonly property real pt: { const m = String(fu.valor).match(/([\d.]+)$/); return m ? Number(m[1]) : 10 } readonly property bool alto: String(te.valor).startsWith("HighContrast")
    function grande(v) { if (v) Sis.recuerda("letra.antes", pt); const n = v ? 14 : Math.min(12, Sis.recuerdo("letra.antes", 10)); fu.valor = String(fu.valor).replace(/\s*[\d.]+$/, "") + " " + n } function contraste(v) { if (v) { Sis.recuerda("tema.antes", te.valor); te.valor = "HighContrastInverse" } else te.valor = Sis.recuerdo("tema.antes", "adw-gtk3-dark") }
    Tarjeta { grupo: "Vista"; FilaInt { titulo: "Texto grande"; clave: "grande"; sub: "Aumenta la letra de menús y aplicaciones"; on: p.pt >= 13; onCambia: v => p.grande(v) } FilaInt { titulo: "Alto contraste"; clave: "contraste"; sub: "Blanco sobre negro en las aplicaciones de XFCE y GTK"; on: p.alto; onCambia: v => p.contraste(v) } FilaInt { titulo: "Quitar las animaciones"; clave: "animaciones"; sub: "También en esta aplicación"; on: an.valor === false; onCambia: v => an.valor = !v } }
    Tarjeta { grupo: "Teclado"; FilaInt { titulo: "Teclas pegajosas"; clave: "pegajosas"; sub: "Pulsa Ctrl, Alt o Mayús sin mantenerlas"; on: pe.valor; onCambia: v => pe.valor = v } FilaInt { titulo: "Ignorar pulsaciones repetidas"; clave: "rebote"; sub: "Descarta las teclas pulsadas dos veces sin querer"; on: rb.valor; onCambia: v => rb.valor = v } }
    Enlaces { lista: [{ t: "Tamaño de letra", ruta: "pantalla:letra" }, { t: "Tamaño del cursor", ruta: "personalizacion:cursor" }] }
}
