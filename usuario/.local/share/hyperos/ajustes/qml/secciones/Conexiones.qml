import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Más conexiones"
    // modo avion: apaga las dos radios y recuerda cuales estaban encendidas
    readonly property bool hayRadio: Red.hay || Bt.hay; readonly property bool avion: hayRadio && Red.listo && Bt.listo && !Red.activo && !Bt.encendido
    function ponAvion(v) { if (v) { Sis.recuerda("avion.wifi", Red.activo); Sis.recuerda("avion.bt", Bt.encendido); if (Red.activo) Red.enciende(false); if (Bt.encendido) Bt.enciende(false) } else { const w = Sis.recuerdo("avion.wifi", true), b = Sis.recuerdo("avion.bt", true); if ((w || !b) && Red.hay) Red.enciende(true); if (b && Bt.hay) Bt.enciende(true) } }
    Tarjeta { FilaInt { titulo: "Modo avión"; clave: "avion"; sub: "Apaga el Wi-Fi y el Bluetooth a la vez"; on: p.avion; puede: p.hayRadio; onCambia: v => p.ponAvion(v) } }
    Tarjeta { grupo: "Cable"; suelta: true; Repeater { model: Red.cables.length; Fila { required property int index; readonly property var d: Red.cables[index] || ({}); titulo: "Conexión por cable"; clave: index ? "" : "cable"; sub: d.on ? [d.ip, d.velocidad].filter(x => x).join("  ·  ") : d.nombre || ""; valor: d.estado || ""; glifo: "lan" } }
        Fila { visible: Red.cables.length === 0; height: visible ? implicitHeight : 0; titulo: "Conexión por cable"; clave: "cable"; valor: "Sin adaptador"; glifo: "lan" } }
    Tarjeta { grupo: "VPN"; suelta: true; pie: "Aquí solo se ve su estado. Para añadir, cambiar o activar una VPN usa el editor de conexiones."; Repeater { model: Red.vpns.length; Fila { required property int index; readonly property var d: Red.vpns[index] || ({}); titulo: d.nombre || ""; clave: index ? "" : "vpn"; sub: d.tipo || ""; valor: d.estado || ""; glifo: "vpn_key" } }
        Fila { visible: Red.vpns.length === 0; height: visible ? implicitHeight : 0; titulo: "VPN"; clave: "vpn"; valor: "Ninguna configurada"; glifo: "vpn_key" } }
    Tarjeta { visible: Sis.hay("nm-connection-editor"); Fila { titulo: "Editor de conexiones"; clave: "editor"; sub: "IP fija, proxy, VPN y opciones avanzadas"; flecha: true; onToca: Sis.lanza("nm-connection-editor") } }
}
