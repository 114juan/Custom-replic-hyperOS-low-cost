import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Pantalla y brillo"; Component.onCompleted: Pantalla.relee()
    Ajuste { id: fu; canal: "xsettings"; prop: "/Gtk/FontName"; tipo: "string"; def: "MiSans Latin 10" }
    readonly property real pt: { const m = String(fu.valor).match(/([\d.]+)$/); return m ? Number(m[1]) : 10 } function ponPt(n) { fu.valor = String(fu.valor).replace(/\s*[\d.]+$/, "") + " " + n }
    readonly property var este: { for (const m of Pantalla.modos) if (m.modo === Pantalla.modo) return m; return { hz: [] } } function hz(x) { return String(Math.round(x * 100) / 100).replace(".", ",") + " Hz" }
    Tarjeta { grupo: "Nivel de brillo"; visible: Pantalla.hayBrillo; FilaDes { titulo: "Brillo de la pantalla"; clave: "brillo"; glifo: "light_mode"; valor_: Pantalla.brillo; onMueve: v => Pantalla.brillo = v } }
    Tarjeta { grupo: "Modo lectura"; FilaInt { titulo: "Modo lectura"; clave: "lectura"; sub: "Tonos cálidos que cansan menos la vista de noche"; on: Pantalla.lectura; onCambia: v => Pantalla.lectura = v } FilaDes { titulo: "Calidez"; glifo: "nightlight"; calor: true; activa: Pantalla.lectura; valor_: Pantalla.calidez; gris: !Pantalla.lectura; cifra: vivo < .33 ? "Suave" : vivo < .66 ? "Media" : "Intensa"; onMueve: v => { if (Pantalla.lectura) Pantalla.calidez = v } } }
    Tarjeta { grupo: "Pantalla"; visible: Pantalla.modos.length > 0
        FilaElige { titulo: "Resolución"; clave: "resolucion"; actual: Pantalla.modo; opciones: Pantalla.modos.map(m => ({ v: m.modo, t: m.modo.replace("x", " × ") + (m.mejor ? " (recomendada)" : "") })); onCambia: v => { const m = Pantalla.modos.find(x => x.modo === v); if (m) Pantalla.prueba(v, m.hz[0]) } }
        FilaElige { visible: Pantalla.hz > 0; height: visible ? implicitHeight : 0; titulo: "Frecuencia"; clave: "frecuencia"; actual: Pantalla.hz; otro: p.hz(Pantalla.hz); opciones: p.este.hz.map(h => ({ v: h, t: p.hz(h) })); onCambia: v => Pantalla.prueba(Pantalla.modo, v) } }
    Tarjeta { grupo: "Letra"; pie: "Se nota en las aplicaciones de XFCE y GTK. Algunas lo aplican al abrirse de nuevo."; FilaElige { titulo: "Tamaño de letra"; clave: "letra"; actual: p.pt; otro: p.pt + " pt"; opciones: [{ v: 9, t: "Pequeña" }, { v: 10, t: "Normal" }, { v: 11, t: "Mediana" }, { v: 12, t: "Grande" }, { v: 14, t: "Muy grande" }]; onCambia: v => p.ponPt(v) }
        Item { width: parent.width; height: mu.height + 26; Text { id: mu; x: 14; y: 8; width: parent.width - 28; text: "Así se leerán los menús y los botones."; color: "#c8c8ca"; wrapMode: Text.WordWrap; font { family: Tema.letra; pixelSize: Math.round(p.pt * 96 / 72) } } } }
    Enlaces { lista: [{ t: "Pantalla de bloqueo", ruta: "bloqueo" }, { t: "Accesibilidad", ruta: "adicionales/accesibilidad" }] }
}
