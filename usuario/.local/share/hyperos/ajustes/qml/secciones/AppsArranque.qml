import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Arranque automático"; Component.onCompleted: Apps.releeArranque(); readonly property var mias: Apps.arranque.filter(a => !a.sistema); readonly property var sis: Apps.arranque.filter(a => a.sistema)
    function pon(a, v) { if (a.sistema && !v) { p.Window.window.pregunta({ titulo: "¿Desactivar «" + a.nombre + "»?", texto: "Forma parte del escritorio: sin él puede faltar algo al iniciar la sesión.", foco: 0, botones: [{ t: "Cancelar" }, { t: "Desactivar", rojo: true, f: () => { Apps.ponArranque(a.id, false) } }] }); return } Apps.ponArranque(a.id, v) }
    component A: FilaInt { property var d: ({}); titulo: d.nombre || ""; sub: d.desc && d.desc !== d.nombre ? d.desc : ""; app: d.icono || "sin"; on: !!d.on; onCambia: v => p.pon(d, v) }
    Tarjeta { grupo: "Aplicaciones"; visible: p.mias.length > 0; pie: "Los cambios se notan la próxima vez que inicies sesión. Para añadir otra, entra en su ficha desde Apps."; Repeater { model: p.mias.length; A { required property int index; d: p.mias[index] || ({}) } } }
    Tarjeta { grupo: "Parte del escritorio"; visible: p.sis.length > 0; Repeater { model: p.sis.length; A { required property int index; d: p.sis[index] || ({}) } } }
}
