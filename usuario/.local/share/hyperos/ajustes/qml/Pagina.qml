// Pagina de detalle: titulo centrado y columna de tarjetas
import QtQuick
import QtQuick.Window
import "."
Item { id: p
    property string titulo; property var datos: ({}); property bool dentro: false; default property alias contenido: col.data; property alias rollo: r; property real t: 1e6; property alias acciones: acc.data; property bool viva: true; signal vuelve()
    readonly property real lado: Math.round(Math.max(14, Math.min(50, (width - 430) * .16))); readonly property real ancho: Math.min(width - 2 * lado, 800)
    // cascada: cada bloque sale 34 ms despues del anterior y tarda 400; la curva es la de HyperOS
    function fase(i) { const x = Math.max(0, Math.min(1, (t - Math.min(i, 7) * 34) / 400)); return x >= 1 ? 1 : x <= 0 ? 0 : curva(x) }
    function curva(x) { let a = 0, b = 1, s = .5; for (let i = 0; i < 12; i++) { const u = 1 - s, bx = 3 * u * u * s * .25 + 3 * u * s * s * .2 + s * s * s; if (bx < x) a = s; else b = s; s = (a + b) / 2 } const u = 1 - s; return 3 * u * u * s * .19 + 3 * u * s * s + s * s * s }
    function numera() { let n = 0; for (const c of col.children) if (c.orden !== undefined && c.visible) { c.pagina = p; c.orden = n++ } }
    function entra() { numera(); if (Tema.quieto) { t = 1e6; return } t = 0; reloj.restart() }
    NumberAnimation { id: reloj; target: p; property: "t"; from: 0; to: 680 * Tema.lento; duration: 680 * Tema.lento; onFinished: p.t = 1e6 }
    // busca la fila con esa clave, la trae a la vista y la ilumina
    function halla(item, clave) { for (const c of item.children) { if (c.clave !== undefined && c.clave === clave && c.resalta) return c; const x = halla(c, clave); if (x) return x } return null }
    function resalta(clave) { const f = halla(col, clave); if (!f) return false; r.muestra(f); f.resalta(); return true }
    Item { id: barra; width: parent.width; height: 50; z: 5
        Boton { visible: p.dentro; x: Math.max(8, p.lado - 14); anchors.verticalCenter: parent.verticalCenter; icono: "arrow_back"; ayuda: "Atrás (Esc)"; onToca: p.vuelve() }
        Text { anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 150); text: p.titulo; color: Tema.texto; elide: Text.ElideRight; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 18; weight: Font.Medium } }
        Row { id: acc; anchors { right: parent.right; rightMargin: Math.max(8, p.lado - 14); verticalCenter: parent.verticalCenter } } }
    Rollo { id: r; anchors { top: barra.bottom; bottom: parent.bottom; left: parent.left; right: parent.right } contentHeight: col.height + 34
        Column { id: col; x: Math.round((r.width - p.ancho) / 2); y: 4; width: p.ancho; spacing: Tema.hueco } }
}
