// Titulo con icono y, debajo, el deslizador
import QtQuick
import "."
Fila { id: f; property alias valor_: d.valor; property alias paso: d.paso; property alias gris: d.gris; property alias agarrado: d.agarrado; property alias vivo: d.vivo; property string cifra; signal mueve(real v); signal suelta(real v); signal icono()
    dibujo: glifo === "light_mode" ? sol : glifo.startsWith("volume_") ? altavoz : null
    Component { id: sol; Sol { nivel: d.vivo; agarrado: d.agarrado; tinta: f.tono } } Component { id: altavoz; Altavoz { nivel: d.vivo; mudo: f.glifo === "volume_off"; tinta: f.tono } }
    mas: 36; toque: false; tono: "#7c7c7e"; tinte: "#d2d2d4"; activeFocusOnTab: activa; valor: cifra; implicitHeight: 47 + 37 + (sub ? 17 : 0)
    teclas: e => { if (e.key !== Qt.Key_Left && e.key !== Qt.Key_Right) return false; d.teclaPaso(e.key === Qt.Key_Right ? 1 : -1); return true }
    Deslizador { id: d; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 14 } onMueve: v => f.mueve(v); onSuelta: v => f.suelta(v) }
    MouseArea { width: 44; height: 44; onClicked: f.icono() } }
