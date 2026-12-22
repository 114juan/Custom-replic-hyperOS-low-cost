import QtQuick
import QtQuick.Window
import Hyper
import ".."
Pagina { id: p; titulo: d.nombre || "Aplicación"; property var d: ({}); property var paq: []; property bool arr: false; function mira() { arr = Apps.arranca(datos.id) }
    Component.onCompleted: { Apps.releeArranque(); d = Apps.ficha(datos.id); mira() } Connections { target: Apps; function onPaquete(id, t) { if (id === p.datos.id) p.paq = t.split("\n") } function onArranqueCambia() { p.mira() } }
    Column { width: parent.width; spacing: 8; property int orden: -1; property var pagina: null; opacity: p.fase(0)
        Image { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; sourceSize: Qt.size(72, 72); asynchronous: true; source: p.d.icono ? "image://app/" + encodeURIComponent(p.d.icono) : "" } Text { anchors.horizontalCenter: parent.horizontalCenter; text: p.d.nombre || ""; color: Tema.texto; font { family: Tema.letra; pixelSize: 21 } }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: p.d.desc || ""; color: Tema.tenue; wrapMode: Text.WordWrap; font { family: Tema.letra; pixelSize: 13 } } Item { width: 1; height: 2 } BotonP { anchors.horizontalCenter: parent.horizontalCenter; texto: "Abrir"; fondo: Tema.azul; onToca: Apps.abre(p.datos.id) } }
    Tarjeta { FilaInt { titulo: "Abrir al iniciar la sesión"; on: p.arr; onCambia: v => v ? Apps.anadeArranque(p.datos.id) : Apps.ponArranque(p.datos.id, false) } }
    Tarjeta { grupo: "Información"; visible: p.paq.length > 0; Fila { titulo: "Origen"; valor: p.paq.length > 1 ? "Paquete «" + p.paq[0] + "»" : "Instalada a mano" } Fila { visible: p.paq.length > 1; height: visible ? implicitHeight : 0; titulo: "Versión"; valor: p.paq[1] || "" } Fila { visible: p.paq.length > 1; height: visible ? implicitHeight : 0; titulo: "Tamaño"; valor: p.paq[2] || "" } Fila { titulo: "Programa"; valor: p.d.exe || ""; fija: true } }
}
