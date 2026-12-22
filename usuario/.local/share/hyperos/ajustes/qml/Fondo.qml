// Fondo de tarjeta para las filas de una lista larga: cada fila pinta su trozo
import QtQuick
import "."
Rectangle { property Item fila: null; property int n: 0; readonly property int i: fila && fila.index !== undefined ? fila.index : 0; z: -1; anchors.fill: parent; color: Tema.tarjeta; topLeftRadius: i === 0 ? Tema.radio : 0; topRightRadius: topLeftRadius; bottomLeftRadius: i === n - 1 ? Tema.radio : 0; bottomRightRadius: bottomLeftRadius }
