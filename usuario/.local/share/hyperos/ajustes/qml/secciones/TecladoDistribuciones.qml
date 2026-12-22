import QtQuick
import QtQuick.Window
import Hyper
import ".."
PaginaLista { id: p; titulo: "Distribución del teclado"; pista: "Buscar idioma o país"; elementos: Teclado.distribuciones(""); onBusca: s => { const l = Teclado.distribuciones(s); elementos = s.trim() ? l.filter(x => !x.id.includes("(")).concat(l.filter(x => x.id.includes("("))) : l } readonly property var ids: Teclado.activas.map(x => x.id)
    function toca(d) { const w = p.Window.window; if (ids.includes(d.id)) { if (ids.length < 2) return; w.pregunta({ titulo: d.nombre, botones: [{ t: "Quitar", f: () => { Teclado.ponActivas(ids.filter(x => x !== d.id)) } }, { t: "Usar primero", azul: true, f: () => { Teclado.ponActivas([d.id].concat(ids.filter(x => x !== d.id))) } }] }); return }
        w.pregunta({ titulo: "¿Usar «" + d.nombre + "»?", texto: "Puedes cambiar la actual o tener las dos y alternar con Alt + Mayús.", botones: [{ t: "Tener las dos", f: () => { Teclado.ponActivas(ids.concat([d.id])) } }, { t: "Cambiar", azul: true, f: () => { Teclado.ponActivas([d.id]) } }] }) }
    arriba: Tarjeta { grupo: "En uso"; Repeater { model: Teclado.activas.length; Fila { required property int index; readonly property var d: Teclado.activas[index] || ({ id: "", nombre: "" }); titulo: d.nombre; valor: index === 0 ? "Principal" : ""; toque: Teclado.activas.length > 1; onToca: p.toca(d) } }
        Fila { visible: !Teclado.delSistema; height: visible ? implicitHeight : 0; titulo: "Volver a la del sistema"; enlace: true; toque: true; onToca: Teclado.usaSistema() } }
    fila: Fila { required property int index; readonly property var d: p.elementos[index] || ({ id: "", nombre: "" }); lista: true; titulo: d.nombre; lineas: 1; toque: true; valor: [index - 1, index + 1].some(i => p.elementos[i] && p.elementos[i].nombre === d.nombre) ? (d.id.match(/\((.+)\)/) || ["", d.id])[1] : ""; onToca: p.toca(d); derecha: Simbolo { visible: p.ids.includes(d.id); text: "check"; tam: 20; color: Tema.desliza } Fondo { fila: parent; n: p.elementos.length } }
}
