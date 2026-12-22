// Tarjeta de lo que suena, como en la cortina de la tablet: caratula, titulo, mandos y barra que se puede arrastrar
import QtQuick
Rectangle {
    id: m
    property var media: null; property bool corre: false; signal toca()
    radius: 24; color: zona.containsMouse && !tira.containsMouse ? "#1b1b1d" : "#171717"; Behavior on color { ColorAnimation { duration: 160 } }
    readonly property real largo: media && media.lengthSupported && media.length > 0 && media.length < 360000 ? media.length : 0   // los directos dan una duracion absurda
    property real pos: 0; property real lleva: -1   // lleva: por donde va el dedo mientras se arrastra
    readonly property real parte: largo <= 0 ? 0 : lleva >= 0 ? lleva : Math.max(0, Math.min(1, pos / largo))
    function mira() { if (media && !asienta.running) pos = media.positionSupported ? media.position : 0 }
    function reloj(s) { const h = Math.floor(s / 3600), r = Math.floor(s % 3600), d = x => String(Math.floor(x)).padStart(2, "0"); return (h ? h + ":" : "") + d(r / 60) + ":" + d(r % 60) }
    onMediaChanged: { lleva = -1; mira() } onCorreChanged: if (corre) mira()
    Connections { target: m.media; ignoreUnknownSignals: true; function onPositionChanged() { m.mira() } function onPostTrackChanged() { m.lleva = -1; m.pos = 0; asienta.restart() } }   // la posicion nueva llega un poco despues
    Timer { running: m.corre && m.media !== null && m.media.isPlaying; interval: 500; repeat: true; onTriggered: m.mira() }
    Timer { id: asienta; interval: 450; onTriggered: { m.lleva = -1; m.mira() } }   // tras soltar, no vuelve atras mientras el reproductor responde
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: m.toca() }
    Caratula { x: 16; y: 16; width: 56; height: 56; url: m.visible && m.media ? m.media.trackArtUrl : "" }
    Text { x: 86; y: 20; width: m.width - 108; elide: Text.ElideRight; textFormat: Text.PlainText; text: m.media ? m.media.trackTitle || m.media.identity : ""; color: Tema.texto; font { family: Tema.letra; pixelSize: 18; weight: Font.Medium } }
    Text { x: 86; y: 47; width: m.width - 108; elide: Text.ElideRight; textFormat: Text.PlainText; text: m.media ? m.media.trackArtist || (m.media.trackTitle ? m.media.identity : "") : ""; color: Tema.tenue; font { family: Tema.letra; pixelSize: 14 } }
    Mando { x: m.width / 2 - 133 - tam / 2; y: 93; tam: 32; visible: m.media !== null && m.media.canGoPrevious; icono: "skip_previous"; onToca: m.media.previous() }
    Mando { x: m.width / 2 - tam / 2; y: 90; tam: 38; icono: "play_arrow"; otro: "pause"; cambia: m.media !== null && m.media.isPlaying; onToca: if (m.media) m.media.togglePlaying() }
    Mando { x: m.width / 2 + 133 - tam / 2; y: 93; tam: 32; visible: m.media !== null && m.media.canGoNext; icono: "skip_next"; onToca: m.media.next() }
    Text { width: 82; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: riel.verticalCenter; text: m.reloj(m.lleva >= 0 && m.largo > 0 ? m.lleva * m.largo : m.pos); color: Tema.tenue; font { family: Tema.letra; pixelSize: 13; features: ({ "tnum": 1 }) } }
    Text { x: m.width - 82; width: 82; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: riel.verticalCenter; text: m.largo > 0 ? m.reloj(m.largo) : m.media && m.media.isPlaying ? "En vivo" : "00:00"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13; features: ({ "tnum": 1 }) } }
    Resorte { id: gordo; meta: tira.pressed ? 1 : tira.containsMouse ? .5 : 0; z: 1; entra: .24; sale: .3 }
    Rectangle {
        id: riel; x: 86; y: 159 - height / 2; width: m.width - 172; height: 6 + 6 * gordo.val; radius: height / 2; color: "#333336"
        Rectangle { width: riel.height + (riel.width - riel.height) * m.parte; height: riel.height; radius: height / 2; color: m.largo > 0 ? "#ececee" : "#9a9a9e" }
        MouseArea {
            id: tira; anchors { fill: parent; topMargin: -12; bottomMargin: -12 } hoverEnabled: true; enabled: m.largo > 0 && m.media !== null && m.media.canSeek; preventStealing: true
            function va(x) { m.lleva = Math.max(0, Math.min(1, x / riel.width)) }
            onPressed: e => { asienta.stop(); va(e.x) } onPositionChanged: e => { if (pressed) va(e.x) }
            onReleased: { m.media.position = m.lleva * m.largo; asienta.restart() } onCanceled: m.lleva = -1
        }
    }
}
