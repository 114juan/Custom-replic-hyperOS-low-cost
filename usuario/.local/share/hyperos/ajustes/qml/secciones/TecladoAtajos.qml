import QtQuick
import QtQuick.Window
import Hyper
import ".."
PaginaLista { id: p; titulo: "Atajos de teclado"; pista: "Buscar por nombre o teclas"; property string filtro: ""; onBusca: s => filtro = s
    Component.onCompleted: Teclado.releeAtajos()
    elementos: { const q = Sis.llano(filtro).split(" ").filter(x => x), l = Teclado.atajos; return q.length ? l.filter(a => q.every(x => a.b.includes(x))) : l }
    acciones: Boton { icono: "add"; ayuda: "Crear un atajo"; onToca: p.crea() }
    function crea() { p.Window.window.pregunta({ titulo: "Atajo nuevo", texto: "Escribe la orden que quieres ejecutar.", campos: [{ id: "o", pista: "Por ejemplo: firefox" }], botones: [{ t: "Cancelar" }, { t: "Elegir teclas", azul: true, f: d => { const o = d.o.trim(); if (!o) { p.Window.window.dialogo.falla("Falta la orden"); return false } if (!Sis.hay(o.split(" ")[0])) { p.Window.window.dialogo.falla("No se encuentra el programa «" + o.split(" ")[0] + "»"); return false } Qt.callLater(() => p.teclas("", o)) } }] }) }
    // toma el teclado entero: asi la combinacion llega aqui aunque ya haga otra cosa
    property var espera: null
    function teclas(vieja, orden) { const w = p.Window.window; espera = { vieja: vieja, orden: orden }; w.pregunta({ titulo: "Pulsa la combinación", texto: "Mantén Ctrl, Alt o Win y pulsa otra tecla. Esc cancela.", codigo: "…", alCerrar: () => { Teclado.captura(w, false); p.espera = null }, botones: [{ t: "Cancelar" }] }); Teclado.captura(w, true) }
    Connections { target: Teclado
        function onTecla(t) { const w = p.Window.window, e = p.espera; if (!e) return; p.espera = null; const ya = Teclado.ocupada(t, e.vieja); w.dialogo.listo()
            Qt.callLater(() => w.pregunta({ titulo: ya ? "Esa combinación ya se usa" : "¿Guardar el atajo?", texto: ya ? "Ahora sirve para «" + ya + "». Si la guardas, dejará de hacerlo." : "", codigo: Teclado.legible(t), botones: [{ t: "Otra", f: () => { Qt.callLater(() => p.teclas(e.vieja, e.orden)) } }, { t: ya ? "Reemplazar" : "Guardar", azul: true, f: () => { Teclado.ponAtajo(e.vieja, t, e.orden); w.avisa("Atajo guardado") } }] })) }
        function onCancelada() { if (p.espera) p.Window.window.dialogo.cierra() } }
    function edita(a) { const w = p.Window.window; w.pregunta({ titulo: a.nombre, codigo: a.legible, campos: [{ id: "o", texto: a.orden, pista: "Orden" }], botones: [{ t: "Eliminar", rojo: true, f: () => { Teclado.quitaAtajo(a.tecla); w.avisa("Atajo eliminado") } }, { t: "Teclas", f: d => { const o = d.o.trim() || a.orden; Qt.callLater(() => p.teclas(a.tecla, o)) } }, { t: "Guardar", azul: true, f: d => { if (!d.o.trim()) { w.dialogo.falla("Falta la orden"); return false } if (d.o.trim() !== a.orden) Teclado.ponAtajo(a.tecla, a.tecla, d.o) } }] }) }
    fila: Fila { id: f; required property int index; readonly property var d: p.elementos[index] || ({ nombre: "", legible: "" }); lista: true; titulo: d.nombre; sub: d.ventana ? "Ventanas" : (d.orden || "").replace(/^\/home\/[^\/]+\/\.local\/bin\//, "").replace(/\/home\/[^\/]+/g, "~"); valor: d.legible; lineas: 1; flecha: !d.ventana; onToca: p.edita(d) 
        Fondo { fila: f; n: p.elementos.length } }
}
