import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Sonido"; function pc(v) { return Math.round(v * 100) + " %" } function nom(d) { return d.puerto && d.puerto !== d.desc ? d.puerto : d.desc || "" }
    Ajuste { id: ev; canal: "xsettings"; prop: "/Net/EnableEventSounds"; tipo: "bool"; def: false } Ajuste { id: fe; canal: "xsettings"; prop: "/Net/EnableInputFeedbackSounds"; tipo: "bool"; def: false } Ajuste { id: mu; canal: "xfce4-notifyd"; prop: "/mute-sounds"; tipo: "bool"; def: false }
    readonly property var s: Sonido.salida; readonly property var e: Sonido.entrada
    Tarjeta { visible: Sonido.falla; Fila { titulo: "No responde el servicio de sonido"; sub: "Prueba a cerrar la sesión y volver a entrar"; glifo: "volume_off" } }
    Tarjeta { grupo: "Volumen"; visible: p.s.i !== undefined || p.e.i !== undefined
        FilaDes { visible: p.s.i !== undefined; height: visible ? implicitHeight : 0; titulo: "Volumen"; clave: "volumen"; glifo: p.s.mudo ? "volume_off" : "volume_up"; valor_: p.s.vol || 0; gris: !!p.s.mudo; cifra: p.s.mudo ? "En silencio" : p.pc(vivo); onMueve: v => { if (p.s.mudo && v > 0) Sonido.silencio("salida", p.s.i, false); Sonido.volumen("salida", p.s.i, v) } onIcono: Sonido.silencio("salida", p.s.i, !p.s.mudo) }
        FilaDes { visible: p.e.i !== undefined; height: visible ? implicitHeight : 0; titulo: "Micrófono"; clave: "microfono"; glifo: p.e.mudo ? "mic_off" : "mic"; valor_: p.e.vol || 0; gris: !!p.e.mudo; cifra: p.e.mudo ? "En silencio" : p.pc(vivo); onMueve: v => { if (p.e.mudo && v > 0) Sonido.silencio("entrada", p.e.i, false); Sonido.volumen("entrada", p.e.i, v) } onIcono: Sonido.silencio("entrada", p.e.i, !p.e.mudo) } }
    Tarjeta { grupo: "Dispositivos"; visible: Sonido.salidas.length + Sonido.entradas.length > 0
        FilaElige { titulo: "Salida"; clave: "salida"; sub: p.s.desc || ""; actual: p.s.nombre; otro: "Ninguno"; opciones: Sonido.salidas.map(d => ({ v: d.nombre, t: p.nom(d) })); onCambia: v => Sonido.elige("salida", v) }
        FilaElige { titulo: "Entrada"; clave: "entrada"; sub: p.e.desc || ""; actual: p.e.nombre; otro: "Ninguno"; opciones: Sonido.entradas.map(d => ({ v: d.nombre, t: p.nom(d) })); onCambia: v => Sonido.elige("entrada", v) } }
    Tarjeta { grupo: "Volumen por aplicación"; suelta: true; visible: !Sonido.falla
        Repeater { model: Sonido.apps.length; FilaDes { required property int index; readonly property var d: Sonido.apps[index] || ({}); titulo: d.nombre || ""; clave: index ? "" : "apps"; glifo: d.mudo ? "volume_off" : "music_note"; valor_: d.vol || 0; gris: !!d.mudo; cifra: d.mudo ? "En silencio" : p.pc(vivo); onMueve: v => { if (d.mudo && v > 0) Sonido.silencio("app", d.i, false); Sonido.volumen("app", d.i, v) } onIcono: Sonido.silencio("app", d.i, !d.mudo) } }
        Fila { visible: Sonido.apps.length === 0; height: visible ? implicitHeight : 0; titulo: "Ninguna aplicación está sonando"; clave: "apps"; tinte: Tema.tenue } }
    Tarjeta { grupo: "Sonidos del sistema"; FilaInt { titulo: "Sonidos de eventos"; clave: "eventos"; sub: "Alertas, errores y otros avisos de las aplicaciones"; on: ev.valor; onCambia: v => ev.valor = v } FilaInt { titulo: "Sonidos al pulsar"; activa: ev.valor; puede: ev.valor; on: fe.valor && ev.valor; onCambia: v => fe.valor = v } FilaInt { titulo: "Sonido de las notificaciones"; on: !mu.valor; onCambia: v => mu.valor = !v } }
    Enlaces { lista: [{ t: "No molestar", ruta: "notificaciones" }] }
}
