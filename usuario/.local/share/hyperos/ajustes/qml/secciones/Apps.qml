import QtQuick
import QtQuick.Window
import Hyper
import ".."
PaginaLista { id: p; titulo: "Apps"; pista: "Buscar aplicaciones"; property string filtro: ""; onBusca: s => filtro = Sis.llano(s.trim()); Component.onCompleted: Apps.relee(); elementos: filtro ? Apps.lista.filter(a => a.b.includes(filtro)) : Apps.lista; vacio: Apps.lista.length ? "No hay aplicaciones con ese nombre" : ""
    function resalta(c) { return c === "lista" ? true : p.halla(tiles, c) ? (p.halla(tiles, c).resalta(), true) : false }
    component Ficha: Item { id: f; property string clave; property string g; property string t; property color c; signal toca(); width: parent.width / 2; height: 82; activeFocusOnTab: true; Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { e.accepted = true; f.toca() } } function resalta() { br.restart() }
        Rectangle { id: v; anchors { fill: parent; margins: 5 } radius: 12; color: "white"; opacity: m.pressed ? .1 : m.containsMouse ? .035 : 0; Behavior on opacity { Curva { dura: 140 } } } Rectangle { id: l; anchors { fill: parent; margins: 5 } radius: 12; color: Tema.azul; opacity: 0 } SequentialAnimation { id: br; Curva { target: l; property: "opacity"; to: .5; dura: 260 } PauseAnimation { duration: 400 } Curva { target: l; property: "opacity"; to: 0; dura: 900 } }
        Rectangle { anchors { fill: parent; margins: 3 } radius: 13; color: "transparent"; border { width: 2; color: Tema.desliza } visible: f.activeFocus && Tema.teclado }
        Column { anchors.centerIn: parent; spacing: 7; Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: f.g; tam: 25; lleno: true; color: f.c } Text { anchors.horizontalCenter: parent.horizontalCenter; text: f.t; color: Tema.texto; font { family: Tema.letra; pixelSize: 13 } } } MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: f.toca() } }
    arriba: Tarjeta { Row { id: tiles; width: parent.width; Ficha { clave: "predeterminadas"; g: "star"; t: "Predeterminadas"; c: "#ffb90e"; onToca: Window.window.dentro("apps/predeterminadas") } Ficha { clave: "arranque"; g: "rocket_launch"; t: "Arranque automático"; c: "#3aa7ff"; onToca: Window.window.dentro("apps/arranque") } } }
    fila: Fila { id: f; required property int index; readonly property var d: p.elementos[index] || ({ nombre: "", icono: "", desc: "" }); lista: true; titulo: d.nombre; sub: d.desc; app: d.icono || "sin"; lineas: 1; flecha: true; onToca: Window.window.dentro("apps/ficha", { id: d.id }); Fondo { fila: f; n: p.elementos.length } }
}
