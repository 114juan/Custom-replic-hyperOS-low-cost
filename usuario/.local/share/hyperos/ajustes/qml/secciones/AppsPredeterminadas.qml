import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Predeterminadas"; Component.onCompleted: Apps.releePapeles()
    Tarjeta { pie: "Lo que se abre al pulsar un enlace, una carpeta o un archivo."; Repeater { model: Apps.papeles.length; Fila { id: f; required property int index; readonly property var d: Apps.papeles[index] || ({}); titulo: d.titulo || ""; glifo: d.glifo || ""; cuadro: d.color || "#555555"; valor: d.app || ""; doble: d.n > 1
        onToca: { const l = Apps.candidatas(d.id); Window.window.elige_(f, l.map(x => ({ v: x.id, t: x.nombre })), l.findIndex(x => x.on), v => Apps.predetermina(d.id, v)) } } } }
}
