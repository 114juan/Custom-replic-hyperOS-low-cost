import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Bluetooth"
    Tarjeta { FilaInt { titulo: "Bluetooth"; clave: "bluetooth"; sub: Bt.parado ? "El servicio está parado. Al activarlo se pide tu contraseña" : Bt.listo && !Bt.hay ? "Este equipo no tiene Bluetooth" : ""; on: Bt.encendido; puede: Bt.hay || Bt.parado; onCambia: v => Bt.enciende(v) } }
    Tarjeta { visible: Bt.encendido
        Fila { titulo: "Nombre del equipo"; clave: "nombre"; valor: Bt.nombre; flecha: true; onToca: Window.window.pregunta({ titulo: "Nombre del equipo", texto: "Así lo verán los demás dispositivos.", campos: [{ id: "n", texto: Bt.nombre, pista: "Nombre" }], botones: [{ t: "Cancelar" }, { t: "Guardar", azul: true, f: d => { if (!d.n.trim()) return false; Bt.renombra(d.n.trim()) } }] }) }
        FilaInt { titulo: "Visible para otros dispositivos"; clave: "visible"; on: Bt.visible; onCambia: v => Bt.ponVisible(v) } }
    Repeater { model: Bt.encendido ? Bt.conectados.length : 0; Tarjeta { required property int index; readonly property var d: Bt.conectados[index] || ({}); color: Tema.conectado; Fila { titulo: parent.parent.parent.d.nombre || ""; sub: parent.parent.parent.d.estado || ""; azul: true; glifo: parent.parent.parent.d.icono || "bluetooth"; toque: true; onToca: Window.window.dentro("bluetooth/dispositivo", { ruta: parent.parent.parent.d.ruta }); derecha: Redonda { clara: true; onToca: parent.parent.toca() } } } }
    Tarjeta { visible: Bt.encendido && Bt.guardados.length > 0; grupo: "Dispositivos guardados"
        Repeater { model: Bt.guardados.length; Fila { id: g; required property int index; readonly property var d: Bt.guardados[index] || ({}); titulo: d.nombre || ""; sub: d.estado || ""; glifo: d.icono || "bluetooth"; toque: true; onToca: if (!d.ocupado) Bt.conecta(d.ruta); derecha: [Giro { anchors.verticalCenter: parent ? parent.verticalCenter : undefined; andando: !!g.d.ocupado }, Redonda { onToca: Window.window.dentro("bluetooth/dispositivo", { ruta: g.d.ruta }) }] } } }
    Tarjeta { visible: Bt.encendido; suelta: true; grupo: "Dispositivos disponibles"
        extra: Item { anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 1 } width: 34; height: 34; Boton { anchors.centerIn: parent; width: 34; height: 34; tam: 20; icono: "refresh"; ayuda: "Buscar otra vez"; visible: !Bt.buscando; onToca: Bt.busca_(true) } Giro { anchors.centerIn: parent; andando: Bt.buscando } }
        Repeater { model: Bt.disponibles.length; Fila { required property int index; readonly property var d: Bt.disponibles[index] || ({}); titulo: d.nombre || ""; sub: d.estado || ""; glifo: d.icono || "bluetooth"; toque: true; onToca: if (!d.ocupado) Bt.empareja(d.ruta); derecha: Giro { anchors.verticalCenter: parent ? parent.verticalCenter : undefined; andando: !!parent.parent.d.ocupado } } }
        Fila { visible: Bt.disponibles.length === 0; height: visible ? implicitHeight : 0; titulo: Bt.buscando ? "Buscando dispositivos…" : "No hay dispositivos cerca"; tinte: Tema.tenue } }
}
