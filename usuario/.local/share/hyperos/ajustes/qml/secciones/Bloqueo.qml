import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Pantalla de bloqueo"
    readonly property string c: "xfce4-screensaver"; function min(n) { return n === 1 ? "1 minuto" : n < 60 ? n + " minutos" : n === 60 ? "1 hora" : n / 60 + " horas" } function tiempos(l) { return l.map(n => ({ v: n, t: min(n) })) }
    Ajuste { id: bl; canal: p.c; prop: "/lock/enabled"; tipo: "bool"; def: true } Ajuste { id: sa; canal: p.c; prop: "/saver/idle-activation/enabled"; tipo: "bool"; def: true } Ajuste { id: sm; canal: p.c; prop: "/saver/idle-activation/delay"; tipo: "int"; def: 5 } Ajuste { id: sv; canal: p.c; prop: "/saver/enabled"; tipo: "bool"; def: true }
    Ajuste { id: la; canal: p.c; prop: "/lock/saver-activation/enabled"; tipo: "bool"; def: true } Ajuste { id: lm; canal: p.c; prop: "/lock/saver-activation/delay"; tipo: "int"; def: 0 } Ajuste { id: sl; canal: p.c; prop: "/lock/sleep-activation"; tipo: "bool"; def: true } Ajuste { id: pl; canal: "xfce4-power-manager"; prop: "/xfce4-power-manager/lock-screen-suspend-hibernate"; tipo: "bool"; def: true } Ajuste { id: fu; canal: p.c; prop: "/saver/fullscreen-inhibit"; tipo: "bool"; def: true }
    Apagado { id: ap }
    Tarjeta { FilaInt { titulo: "Bloquear la pantalla"; clave: "bloquear"; sub: "Pide la contraseña para volver a usar el equipo"; on: bl.valor; onCambia: v => bl.valor = v }
        FilaInt { titulo: "Bloquear al suspender"; clave: "suspender"; on: sl.valor && pl.valor; puede: bl.valor; activa: bl.valor; onCambia: v => { sl.valor = v; pl.valor = v } } }
    Tarjeta { grupo: "Tiempos"
        FilaElige { titulo: "Tiempo de inactividad"; clave: "inactividad"; sub: "Cuándo aparece la pantalla de bloqueo"; actual: sa.valor && sv.valor ? sm.valor : 0; otro: p.min(sm.valor); opciones: p.tiempos([1, 2, 3, 5, 10, 15, 30, 60]).concat([{ v: 0, t: "Nunca" }]); onCambia: v => { sa.valor = v > 0; if (v > 0) { if (!sv.valor) sv.valor = true; sm.valor = v } } }
        FilaElige { titulo: "Pedir la contraseña"; clave: "espera"; sub: "Después de aparecer la pantalla de bloqueo"; activa: bl.valor && sa.valor; actual: la.valor ? lm.valor : -1; otro: p.min(lm.valor); opciones: [{ v: 0, t: "Al instante" }].concat(p.tiempos([1, 2, 5, 10, 15, 30]), [{ v: -1, t: "Nunca" }]); onCambia: v => { la.valor = v >= 0; if (v >= 0) lm.valor = v } }
        FilaElige { titulo: "Apagar la pantalla"; clave: "apagar"; sub: Sistema.enchufado ? "Con el equipo enchufado" : "Con el equipo usando la batería"; actual: ap.lee(Sistema.enchufado); otro: p.min(ap.lee(Sistema.enchufado)); opciones: p.tiempos([1, 2, 3, 5, 10, 15, 30, 60]).concat([{ v: 0, t: "Nunca" }]); onCambia: v => ap.pon(Sistema.enchufado, v) } }
    Tarjeta { grupo: "Otros"; FilaInt { titulo: "No bloquear a pantalla completa"; clave: "completa"; sub: "Mientras ves un vídeo o juegas"; on: fu.valor; onCambia: v => fu.valor = v } Fila { titulo: "Bloquear ahora"; clave: "atajo"; enlace: true; toque: true; onToca: Sis.lanza("xflock4") } }
    Enlaces { lista: [{ t: "Batería y energía", ruta: "energia" }, { t: "Fondo de pantalla", ruta: "personalizacion" }] }
}
