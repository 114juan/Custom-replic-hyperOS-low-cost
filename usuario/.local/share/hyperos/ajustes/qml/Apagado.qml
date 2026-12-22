// Apagado de pantalla del gestor de energia: «suspender» y «apagar» el monitor van siempre a la vez
import QtQuick
import Hyper
import "."
QtObject { id: a; readonly property string c: "xfce4-power-manager"; readonly property string b: "/xfce4-power-manager/"
    readonly property Ajuste ac: Ajuste { canal: a.c; prop: a.b + "dpms-on-ac-off"; tipo: "uint"; def: 15 } readonly property Ajuste acS: Ajuste { canal: a.c; prop: a.b + "dpms-on-ac-sleep"; tipo: "uint"; def: 10 } readonly property Ajuste ba: Ajuste { canal: a.c; prop: a.b + "dpms-on-battery-off"; tipo: "uint"; def: 10 } readonly property Ajuste baS: Ajuste { canal: a.c; prop: a.b + "dpms-on-battery-sleep"; tipo: "uint"; def: 5 } readonly property Ajuste en: Ajuste { canal: a.c; prop: a.b + "dpms-enabled"; tipo: "bool"; def: true }
    function lee(ench) { if (!en.valor) return 0; const s = ench ? acS.valor : baS.valor, o = ench ? ac.valor : ba.valor; return s > 0 && o > 0 ? Math.min(s, o) : Math.max(s, o) }   // se queda negra con lo primero que llegue
    function pon(ench, m) { if (m > 0 && !en.valor) en.valor = true; if (ench) { ac.valor = m; acS.valor = m } else { ba.valor = m; baS.valor = m } } }
