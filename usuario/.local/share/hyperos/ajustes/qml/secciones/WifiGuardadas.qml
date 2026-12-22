import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Redes guardadas"
    function olvida(r) { p.Window.window.pregunta({ titulo: "¿Olvidar «" + r.ssid + "»?", texto: "Se borrará su contraseña" + (r.ssid === Red.conectada.ssid ? " y se cortará la conexión." : "."), foco: 0, botones: [{ t: "Cancelar" }, { t: "Olvidar", rojo: true, f: () => { Red.olvida(r) } }] }) }
    Tarjeta { visible: Red.memoria.length > 0; Repeater { model: Red.memoria.length; Fila { required property int index; readonly property var d: Red.memoria[index] || ({}); titulo: d.ssid || ""; sub: d.ssid === Red.conectada.ssid ? "Conectado" : ""; glifo: d.segura ? "lock" : "wifi"; valor: "Olvidar"; toque: true; onToca: p.olvida(d) } } }
    Text { visible: Red.memoria.length === 0; width: parent.width; topPadding: 60; horizontalAlignment: Text.AlignHCenter; text: "No hay redes guardadas"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } }
}
