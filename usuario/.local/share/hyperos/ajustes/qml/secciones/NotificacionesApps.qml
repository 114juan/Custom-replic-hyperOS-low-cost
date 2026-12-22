import QtQuick
import Hyper
import ".."
Pagina { id: p; titulo: "Avisos por aplicación"
    Ajuste { id: con; canal: "xfce4-notifyd"; prop: "/applications/known_applications"; tipo: "lista"; def: [] } Ajuste { id: mu; canal: "xfce4-notifyd"; prop: "/applications/muted_applications"; tipo: "lista"; def: [] }
    readonly property var l: { const a = (con.valor || []).slice(); for (const m of mu.valor || []) if (!a.includes(m)) a.push(m); return a.sort((x, y) => x.localeCompare(y)) }
    function pon(n, v) { const a = (mu.valor || []).filter(x => x !== n); if (!v) a.push(n); mu.valor = a }
    Tarjeta { grupo: "Aplicaciones que han enviado avisos"; visible: p.l.length > 0; Repeater { model: p.l.length; FilaInt { required property int index; readonly property string n: p.l[index] || ""; titulo: n; app: n; on: !(mu.valor || []).includes(n); sub: on ? "" : "En silencio"; onCambia: v => p.pon(n, v) } } }
    Column { visible: p.l.length === 0; width: parent.width; topPadding: 90; spacing: 14; Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: "notifications"; tam: 46; color: Tema.apagado }
      Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Ninguna aplicación ha enviado avisos todavía"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 15 } } }
}
