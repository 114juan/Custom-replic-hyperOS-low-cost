// Respuesta al pulsar: se hunde al instante y vuelve suave. Uso: Hunde { id: h; zona: raton; a: .9 } scale: h.val
import QtQuick
Resorte { property MouseArea zona; property real a: .9; meta: zona && zona.pressed ? a : 1; z: .99; entra: .3; sale: .12 }
