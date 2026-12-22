import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Teclado"; readonly property string c: "keyboards"; Component.onCompleted: { Teclado.relee(); Teclado.releeAtajos() }
    Ajuste { id: re; canal: p.c; prop: "/Default/KeyRepeat"; tipo: "bool"; def: true } Ajuste { id: de; canal: p.c; prop: "/Default/KeyRepeat/Delay"; tipo: "int"; def: 500 } Ajuste { id: ra; canal: p.c; prop: "/Default/KeyRepeat/Rate"; tipo: "int"; def: 20 } Ajuste { id: nu; canal: p.c; prop: "/Default/Numlock"; tipo: "bool"; def: false } Ajuste { id: rn; canal: p.c; prop: "/Default/RestoreNumlock"; tipo: "bool"; def: true } Ajuste { id: gr; canal: "keyboard-layout"; prop: "/Default/XkbOptions/Group"; tipo: "string"; def: "" }
    Tarjeta { grupo: "Escritura"; Fila { titulo: "Distribución del teclado"; clave: "distribucion"; sub: Teclado.activas.map(x => x.nombre).join("  ·  "); flecha: true; onToca: Window.window.dentro("teclado/distribuciones") }
        FilaElige { visible: Teclado.activas.length > 1; height: visible ? implicitHeight : 0; titulo: "Cambiar de distribución con"; actual: gr.valor; otro: "Sin elegir"; opciones: [{ v: "grp:alt_shift_toggle", t: "Alt + Mayús" }, { v: "grp:ctrl_shift_toggle", t: "Ctrl + Mayús" }, { v: "grp:caps_toggle", t: "Bloq Mayús" }, { v: "grp:menu_toggle", t: "Tecla Menú" }]; onCambia: v => gr.valor = v }
        FilaInt { titulo: "Bloq Núm al iniciar"; clave: "numeros"; on: nu.valor && rn.valor; onCambia: v => { nu.valor = v; if (v) rn.valor = true } } }
    Tarjeta { grupo: "Repetición"; FilaInt { titulo: "Repetir al mantener una tecla"; clave: "repetir"; on: re.valor; onCambia: v => re.valor = v }
        FilaDes { titulo: "Retraso"; clave: "retraso"; glifo: "timer"; activa: re.valor; gris: !re.valor; readonly property int ms: Math.round((150 + vivo * 850) / 10) * 10; valor_: (de.valor - 150) / 850; cifra: String(ms / 1000).replace(".", ",") + " s"; onSuelta: v => { if (re.valor) de.valor = ms } }
        FilaDes { titulo: "Velocidad"; clave: "velocidad"; glifo: "speed"; activa: re.valor; gris: !re.valor; readonly property int n: Math.round(5 + vivo * 55); valor_: (ra.valor - 5) / 55; cifra: n + " por segundo"; onSuelta: v => { if (re.valor) ra.valor = n } }
        Item { width: parent.width; height: 58; Campo { anchors { left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 } pista: "Mantén pulsada una tecla para probar" } } }
    Tarjeta { grupo: "Atajos"; Fila { titulo: "Atajos de teclado"; clave: "atajos"; sub: "Ver, buscar, cambiar y crear"; valor: String(Teclado.atajos.length); flecha: true; onToca: Window.window.dentro("teclado/atajos") } }
    Enlaces { lista: [{ t: "Ratón y panel táctil", clave: "raton", f: () => Sis.lanza("xfce4-mouse-settings") }] }
}
