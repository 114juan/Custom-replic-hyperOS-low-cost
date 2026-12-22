// Mensaje breve abajo en el centro
import QtQuick
import "."
Rectangle { id: a
    property bool vivo: false; property bool mal: false; function muestra(t, e) { txt.text = t; mal = !!e; vivo = true; fuera.restart() }
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 } z: 95; width: Math.min(parent.width - 40, txt.implicitWidth + 74); height: Math.max(44, txt.height + 22); radius: 22; color: Tema.flota; border { width: 1; color: "#3c3c3f" } property real k: vivo ? 1 : 0; Behavior on k { Curva { dura: a.vivo ? 320 : 220 } } opacity: k; visible: k > .01; transform: Translate { y: 18 * (1 - a.k) }
    Simbolo { x: 16; anchors.verticalCenter: parent.verticalCenter; text: a.mal ? "error" : "check_circle"; lleno: true; tam: 21; color: a.mal ? "#ff6b63" : Tema.verde }
    Text { id: txt; x: 46; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, a.parent.width - 114); color: Tema.texto; wrapMode: Text.WordWrap; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 14 } } Timer { id: fuera; interval: 3600; onTriggered: a.vivo = false } MouseArea { anchors.fill: parent; onClicked: a.vivo = false }
}
