// Va en la capa de abajo (nada normal llega a pisarla, su alto esta reservado): si no, al pulsarla se pondria por encima de su propia tarjeta
// La ventana de la barra: siempre en su sitio y con su alto reservado. No se oculta ni se mueve nunca (recolocar un panel recoloca los demas)
import Quickshell
import QtQuick
PanelWindow {
    id: f; property alias e: vista.e; property alias vista: vista; signal toca(string que)
    // solo anclada arriba y con su ancho puesto: anclada a los lados nace con otro tamano, lo cambia, y picom no llega a dibujarla
    anchors.top: true; implicitWidth: screen ? screen.width : 1366; implicitHeight: Tema.barra; exclusiveZone: Tema.barra; aboveWindows: false; focusable: false; color: "transparent"
    Rectangle { anchors.fill: parent; color: f.e.piel; Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutQuad } } }
    // sin ventana debajo, una sombra leve para que se lea sobre cualquier fondo de pantalla
    Rectangle { anchors.fill: parent; opacity: f.e.tono === "" ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 260 } } gradient: Gradient { GradientStop { position: 0; color: "#66000000" } GradientStop { position: 1; color: "#00000000" } } }
    FranjaVista { id: vista; anchors.fill: parent; onToca: q => f.toca(q); onBandeja: (i, x, m) => { if (m && i.hasMenu) { ancla.menu = i.menu; ancla.anchor.rect.x = x; ancla.open() } else i.activate() } }
    QsMenuAnchor { id: ancla; anchor.window: f; anchor.rect.y: Tema.barra; anchor.rect.width: 20; anchor.rect.height: 1 }
}
