import QtQuick
import "."
Text { property int tam: 22; property bool lleno: false
    font.family: "Material Symbols Rounded"; font.pixelSize: tam; font.variableAxes: ({ "FILL": lleno ? 1 : 0, "wght": 400, "opsz": 24 }); color: Tema.texto; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
