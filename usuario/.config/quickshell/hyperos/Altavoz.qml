// Altavoz del volumen: una onda, dos ondas o la raya de silencio, siempre pasando de una a otra sin cambiar de dibujo de golpe
import QtQuick
ShaderEffect {
    id: s
    property real lado: 26; property real nivel: 1; property bool mudo: false; property color tinta: Tema.texto
    property real una: a1.val; property real dos: a2.val; property real raya: a3.val
    Suave { id: a1; meta: s.mudo || s.nivel > .005 ? 1 : 0; dur: .28 }
    Suave { id: a2; meta: s.mudo || s.nivel > .5 ? 1 : 0; dur: .32 }
    Suave { id: a3; meta: s.mudo ? 1 : 0; dur: .3; durBaja: .22 }
    width: lado; height: lado; fragmentShader: "altavoz.frag.qsb"
}
