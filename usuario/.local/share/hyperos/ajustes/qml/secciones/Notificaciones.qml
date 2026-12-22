import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Notificaciones y barra"; readonly property string c: "xfce4-notifyd"
    Ajuste { id: dn; canal: p.c; prop: "/do-not-disturb"; tipo: "bool"; def: false } Ajuste { id: du; canal: p.c; prop: "/expire-timeout"; tipo: "int"; def: 10 } Ajuste { id: de; canal: p.c; prop: "/expire-timeout-enabled"; tipo: "bool"; def: true } Ajuste { id: po; canal: p.c; prop: "/notify-location"; tipo: "string"; def: "top-right" } Ajuste { id: mu; canal: p.c; prop: "/mute-sounds"; tipo: "bool"; def: false } Ajuste { id: lo; canal: p.c; prop: "/notification-log"; tipo: "bool"; def: false }
    Ajuste { id: ma; canal: p.c; prop: "/applications/muted_applications"; tipo: "lista"; def: [] }
    // el reloj de la barra es un complemento del panel: hay que dar con su numero
    readonly property string reloj: { const l = Xf.lee("xfce4-panel", "/panels/panel-1/plugin-ids", []); for (const n of l) if (Xf.lee("xfce4-panel", "/plugins/plugin-" + n, "") === "clock") return "/plugins/plugin-" + n; return "" }
    Tarjeta { FilaInt { titulo: "No molestar"; clave: "molestar"; sub: "Los avisos se guardan sin mostrarse"; on: dn.valor; onCambia: v => dn.valor = v } }
    Tarjeta { id: pos; grupo: "Posición de los avisos"
        Fila { id: fp; clave: "posicion"; toque: false; activeFocusOnTab: true; implicitHeight: rej.height + 28; readonly property var l: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right"]
            teclas: e => { const i = l.indexOf(po.valor); if (e.key === Qt.Key_Right || e.key === Qt.Key_Left) { po.valor = l[(i + (e.key === Qt.Key_Right ? 1 : 5)) % 6]; return true } return false }
            Grid { id: rej; x: 14; y: 14; readonly property int col: parent.width > 520 ? 6 : 3; readonly property int an: Math.floor((parent.width - 28 - (col - 1) * 10) / col); columns: col; spacing: 10
                Repeater { model: fp.l; Item { id: q; required property string modelData; readonly property bool on: po.valor === modelData; width: rej.an; height: 82
                    Rectangle { id: marco; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(parent.width, 92); height: 56; radius: 9; color: "transparent"; border { width: 2; color: q.on ? Tema.desliza : "#565658" } Behavior on border.color { ColorAnimation { duration: 160 } }
                        Rectangle { width: 30; height: 8; radius: 3; color: q.on ? Tema.desliza : "#77777a"; x: q.modelData.endsWith("left") ? 7 : q.modelData.endsWith("right") ? parent.width - width - 7 : (parent.width - width) / 2; y: q.modelData.startsWith("top") ? 7 : parent.height - height - 7 } }
                    Text { anchors { top: marco.bottom; topMargin: 7; horizontalCenter: parent.horizontalCenter } text: ["Arriba izq.", "Arriba", "Arriba der.", "Abajo izq.", "Abajo", "Abajo der."][fp.l.indexOf(q.modelData)]; color: q.on ? Tema.desliza : "#b4b4b6"; font { family: Tema.letra; pixelSize: 12 } } MouseArea { anchors.fill: parent; onClicked: po.valor = q.modelData } } } } } }
    Tarjeta { FilaElige { titulo: "Duración de los avisos"; clave: "duracion"; actual: de.valor ? du.valor : 0; otro: du.valor + " segundos"; opciones: [3, 5, 8, 10, 15, 30].map(n => ({ v: n, t: n + " segundos" })).concat([{ v: 0, t: "Hasta cerrarlos" }]); onCambia: v => { de.valor = v > 0; if (v > 0) du.valor = v } }
        FilaInt { titulo: "Silenciar los sonidos de los avisos"; clave: "sonidos"; on: mu.valor; onCambia: v => mu.valor = v } FilaInt { titulo: "Guardar el historial"; clave: "registro"; sub: "Conserva los avisos para verlos más tarde"; on: lo.valor; onCambia: v => lo.valor = v }
        Fila { titulo: "Avisos por aplicación"; clave: "porapp"; valor: { const n = (ma.valor || []).length; return n === 0 ? "Todas permitidas" : n === 1 ? "1 en silencio" : n + " en silencio" } flecha: true; onToca: Window.window.dentro("notificaciones/apps") } }
    Tarjeta { grupo: "Barra superior"; visible: p.reloj !== ""
        Ajuste { id: rf; canal: "xfce4-panel"; prop: p.reloj + "/digital-time-format"; tipo: "string"; def: "%H:%M" } Ajuste { id: ah; canal: "xfce4-panel"; prop: "/panels/panel-1/autohide-behavior"; tipo: "uint"; def: 0 }
        FilaElige { titulo: "Reloj"; clave: "reloj"; readonly property var f: ["%H:%M   %a, %d %b", "%I:%M %p   %a, %d %b", "%H:%M:%S   %a, %d %b", "%H:%M", "%I:%M %p"]; actual: rf.valor; otro: "Personalizado"; opciones: [{ v: f[0], t: "15:30   mar, 22 dic" }, { v: f[1], t: "03:30 p. m.   mar, 22 dic" }, { v: f[2], t: "15:30:45   mar, 22 dic" }, { v: f[3], t: "15:30" }, { v: f[4], t: "03:30 p. m." }]; onCambia: v => rf.valor = v }
        FilaElige { titulo: "Ocultar la barra"; clave: "ocultar"; actual: ah.valor; opciones: [{ v: 0, t: "Nunca" }, { v: 1, t: "Cuando una ventana la tape" }, { v: 2, t: "Siempre" }]; onCambia: v => ah.valor = v } }
}
