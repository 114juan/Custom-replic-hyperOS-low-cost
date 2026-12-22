// Titulo con icono y, debajo, el deslizador
import QtQuick
import "."
Fila { id: f; property alias valor_: d.valor; property alias paso: d.paso; property alias gris: d.gris; property alias agarrado: d.agarrado; property alias vivo: d.vivo; property string cifra; signal mueve(real v); signal suelta(real v); signal icono()
    dibujo: glifo === "light_mode" ? sol : glifo.startsWith("volume_") ? altavoz : otro
    Component { id: sol; Sol { nivel: d.vivo; agarrado: d.agarrado; tinta: f.tono } } Component { id: altavoz; Altavoz { nivel: d.vivo; mudo: f.glifo === "volume_off"; tinta: f.tono } }
    // los demas dibujos se ladean hacia donde se arrastra y vuelven; «calor» los tiñe de ambar segun el nivel
    property bool calor: false
    Component { id: otro; Muda { width: 22; x: -1; tam: 21; lleno: true; text: f.glifo; color: f.calor && !d.gris ? Qt.rgba(.486 + .514 * d.vivo, .486 + .216 * d.vivo, .494 - .134 * d.vivo, 1) : f.tono
        rotation: Math.max(-22, Math.min(22, 90 * (d.vivo - s.val))); layer { enabled: Math.abs(rotation) > .05; smooth: true } Resorte { id: s; meta: d.vivo; z: .8; resp: .42; fin: .0005; vale: d.agarrado } } }
    mas: 36; toque: false; tono: "#7c7c7e"; tinte: "#d2d2d4"; activeFocusOnTab: activa; valor: cifra; implicitHeight: 47 + 37 + (sub ? 17 : 0)
    teclas: e => { if (e.key !== Qt.Key_Left && e.key !== Qt.Key_Right) return false; d.teclaPaso(e.key === Qt.Key_Right ? 1 : -1); return true }
    Deslizador { id: d; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 14 } onMueve: v => f.mueve(v); onSuelta: v => f.suelta(v) }
    MouseArea { width: 44; height: 44; onClicked: f.icono() } }
