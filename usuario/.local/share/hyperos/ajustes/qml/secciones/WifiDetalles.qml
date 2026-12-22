import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: Red.conectada.ssid || "Wi-Fi"; readonly property var filas: { Red.conectada; return Red.detalles() } readonly property bool hay: Red.conectada.ssid !== undefined; onHayChanged: if (!hay) Qt.callLater(p.vuelve)
    Tarjeta { visible: p.hay; Repeater { model: p.filas.length; Fila { required property int index; readonly property var d: p.filas[index] || ["", ""]; titulo: d[0]; valor: d[1]; fija: true; clave: d[0] === "Dirección IP" ? "ip" : "" } } }
    Tarjeta { Fila { titulo: "Desconectar"; enlace: true; toque: true; onToca: Red.desconecta() }
        Fila { titulo: "Olvidar esta red"; rojo: true; toque: true; onToca: { const r = Red.conectada; Window.window.pregunta({ titulo: "¿Olvidar «" + r.ssid + "»?", texto: "Se borrará su contraseña y habrá que escribirla otra vez para volver a conectarse.", foco: 0, botones: [{ t: "Cancelar" }, { t: "Olvidar", rojo: true, f: () => { Red.olvida(r) } }] }) } } }
}
