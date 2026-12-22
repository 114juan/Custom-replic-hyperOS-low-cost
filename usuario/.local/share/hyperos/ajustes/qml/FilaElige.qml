// Fila con menu: opciones [{v, t}]
import QtQuick
import QtQuick.Window
import "."
Fila { id: f; property var opciones: []; property var actual; property string otro: ""; signal cambia(var v); doble: opciones.length > 1; function igual(a, b) { return typeof a === "number" && typeof b === "number" ? Math.abs(a - b) < .01 : a === b }
    valor: { for (const o of opciones) if (igual(o.v, actual)) return o.t; return otro !== "" ? otro : actual === undefined || actual === null ? "" : String(actual) }
    onToca: Window.window.elige_(f, opciones, opciones.findIndex(o => igual(o.v, actual)), v => { pide.restart(); f.cambia(v) })
    Timer { id: pide; interval: 1200 } onValorChanged: if (pide.running) { pide.stop(); confirma() } }
