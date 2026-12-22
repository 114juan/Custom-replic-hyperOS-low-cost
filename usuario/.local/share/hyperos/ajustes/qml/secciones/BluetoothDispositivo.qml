import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; readonly property var d: { for (const l of [Bt.conectados, Bt.guardados]) for (const x of l) if (x.ruta === datos.ruta) return x; return {} } titulo: d.nombre || "Dispositivo"; readonly property bool hay: d.ruta !== undefined; onHayChanged: if (!hay) Qt.callLater(p.vuelve)
    Tarjeta { color: p.d.on ? Tema.conectado : Tema.tarjeta; Fila { titulo: p.d.nombre || ""; sub: p.d.estado || ""; glifo: p.d.icono || "bluetooth"; azul: !!p.d.on; derecha: Giro { anchors.verticalCenter: parent ? parent.verticalCenter : undefined; andando: !!p.d.ocupado } } }
    Tarjeta { Fila { titulo: p.d.on ? "Desconectar" : "Conectar"; enlace: true; toque: true; activa: !p.d.ocupado; onToca: p.d.on ? Bt.desconecta(p.d.ruta) : Bt.conecta(p.d.ruta) }
        Fila { titulo: "Olvidar este dispositivo"; rojo: true; toque: true; onToca: { const r = p.d.ruta; Window.window.pregunta({ titulo: "¿Olvidar «" + p.d.nombre + "»?", texto: "Habrá que emparejarlo otra vez para volver a usarlo.", foco: 0, botones: [{ t: "Cancelar" }, { t: "Olvidar", rojo: true, f: () => { Bt.olvida(r) } }] }) } } }
}
