// Altavoz del volumen: abre una onda o dos segun el nivel y traza la raya al silenciar
import QtQuick
import "."
ShaderEffect {
    id: s
    property real lado: 22; property real nivel: 1; property bool mudo: false; property color tinta: Tema.texto; property real una: a1.val; property real dos: a2.val; property real raya: Math.max(0, Math.min(1, a3.val))
    Resorte { id: a1; meta: s.mudo || s.nivel > .005 ? 1 : 0; z: 1; resp: .3 } Resorte { id: a2; meta: s.mudo || s.nivel > .5 ? 1 : 0; z: 1; resp: .34 } Resorte { id: a3; meta: s.mudo ? 1 : 0; z: 1; resp: .32 }
    width: lado; height: lado; fragmentShader: "altavoz.frag.qsb"
}
