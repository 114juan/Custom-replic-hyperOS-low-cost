import QtQuick
Text {
    property int tam: 22; property bool lleno: true
    layer.enabled: scale !== 1 || rotation !== 0; layer.smooth: true   // girada o escalada, la letra nativa se rompe: pasa a imagen
    font.family: Tema.simbolos; font.pixelSize: tam; font.hintingPreference: tam >= 30 ? Font.PreferNoHinting : Font.PreferDefaultHinting   // en grande, el ajuste a pixeles deja una raya donde se tocan dos trazos
    font.variableAxes: ({ "FILL": lleno ? 1 : 0, "wght": 500, "opsz": 24 })
    color: Tema.texto; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; renderType: Text.NativeRendering
}
