import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: "Wi-Fi"
    function onda(f) { return f >= 66 ? "wifi" : f >= 33 ? "wifi_2_bar" : "wifi_1_bar" }
    // si pide clave, el dialogo se queda abierto hasta saber si sirvio
    property string esperando: ""
    function toca(r) {
        if (r.ruta || !r.segura) { Red.conecta(r, ""); return } if (r.seg === "empresa") { win_().avisa("Esta red usa credenciales de empresa: añádela con el editor de conexiones", true); Sis.lanza("nm-connection-editor"); return }
        win_().pregunta({ titulo: r.ssid, texto: "Escribe la contraseña de la red.", campos: [{ id: "k", pista: "Contraseña", oculto: true }], alCerrar: () => { p.esperando = ""; Red.cancela() }, botones: [{ t: "Cancelar" }, { t: "Conectar", azul: true, f: d => { if (d.k.length < (r.seg === "wep" ? 5 : r.seg === "sae" ? 1 : 8)) { win_().dialogo.falla("La contraseña es demasiado corta"); return false } p.esperando = r.ssid; win_().dialogo.ocupado = true; Red.conecta(r, d.k); return false } }] }) }
    function otra() { win_().pregunta({ titulo: "Añadir una red", campos: [{ id: "n", pista: "Nombre de la red" }, { id: "k", pista: "Contraseña", oculto: true }], elige: { titulo: "Seguridad", v: "wpa", ops: [{ v: "wpa", t: "WPA2/WPA3" }, { v: "sae", t: "Solo WPA3" }, { v: "", t: "Abierta" }] }, alCerrar: () => { p.esperando = ""; Red.cancela() }, botones: [{ t: "Cancelar" }, { t: "Conectar", azul: true, f: d => { const n = d.n.trim(); if (!n) { win_().dialogo.falla("Falta el nombre de la red"); return false } if (d.elige && d.k.length < 8) { win_().dialogo.falla("La contraseña es demasiado corta"); return false } p.esperando = n; win_().dialogo.ocupado = true; Red.conectaOculta(n, d.elige, d.elige ? d.k : ""); return false } }] }) }
    function win_() { return p.Window.window }
    Connections { target: Red; function onResultado(ssid, ok, motivo) { if (p.esperando === ssid) { p.esperando = ""; if (ok) p.win_().dialogo.listo(); else p.win_().dialogo.falla(motivo) } else if (!ok) p.win_().avisa("«" + ssid + "»: " + motivo, true) } }
    component Candado: Simbolo { visible: false; anchors.verticalCenter: parent ? parent.verticalCenter : undefined; text: "lock"; lleno: true; tam: 14 }
    Tarjeta { FilaInt { titulo: "Wi-Fi"; clave: "wifi"; sub: Red.bloqueado ? "Desactivado con el interruptor del equipo" : ""; on: Red.activo; puede: Red.hay && !Red.bloqueado; onCambia: v => Red.enciende(v) } }
    Tarjeta { id: tc; readonly property var c: Red.conectada; visible: c.ssid !== undefined; color: c.on ? Tema.conectado : Tema.tarjeta
        Fila { titulo: tc.c.ssid || ""; sub: tc.c.on ? "Conectado" : tc.c.estado || ""; globo: tc.c.banda || ""; azul: !!tc.c.on; glifo: p.onda(tc.c.fuerza || 0); toque: true; onToca: Window.window.dentro("wifi/detalles"); derecha: [Candado { visible: !!tc.c.segura; color: tc.c.on ? "#a9d3f8" : "#8c8c8c" }, Redonda { clara: !!tc.c.on; onToca: Window.window.dentro("wifi/detalles") }] } }
    Tarjeta { grupo: "Redes guardadas"; visible: Red.guardadas.length > 0
        Repeater { model: Red.guardadas.length; Fila { required property int index; readonly property var d: Red.guardadas[index] || ({}); titulo: d.ssid || ""; globo: d.banda || ""; glifo: p.onda(d.fuerza || 0); toque: true; onToca: p.toca(d); derecha: [Candado { visible: !!d.segura; color: "#8c8c8c" }, Redonda { onToca: Window.window.dentro("wifi/guardadas") }] } } }
    Tarjeta { grupo: "Redes disponibles"; visible: Red.activo; suelta: true
        extra: Item { anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 1 } width: 34; height: 34; Boton { anchors.centerIn: parent; width: 34; height: 34; tam: 20; icono: "refresh"; ayuda: "Buscar otra vez"; visible: !Red.buscando; onToca: Red.actualiza() } Giro { anchors.centerIn: parent; andando: Red.buscando } }
        Repeater { model: Red.disponibles.length; Fila { required property int index; readonly property var d: Red.disponibles[index] || ({}); titulo: d.ssid || ""; globo: d.banda || ""; glifo: p.onda(d.fuerza || 0); toque: true; onToca: p.toca(d); derecha: Candado { visible: !!d.segura; color: "#8c8c8c" } } }
        Fila { visible: Red.disponibles.length === 0; height: visible ? implicitHeight : 0; titulo: Red.buscando ? "Buscando redes…" : "No hay más redes cerca"; tinte: Tema.tenue }
        Fila { titulo: "Añadir una red"; clave: "otra"; enlace: true; toque: true; onToca: p.otra() } }
    Tarjeta { grupo: "Más ajustes"; Fila { titulo: "Redes guardadas"; clave: "guardadas"; valor: String(Red.memoria.length); flecha: true; onToca: Window.window.dentro("wifi/guardadas") } }
}
