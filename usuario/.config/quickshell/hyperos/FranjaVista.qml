// La barra de estado como la de la tablet: hora, lo que suena (o la fecha), avisos, los tres puntos de la ventana y el estado del equipo
import Quickshell
import QtQuick
import QtQuick.Shapes
Item {
    id: v
    property var e; property bool sinHora: false; property bool vale: true; signal toca(string que); signal bandeja(var item, real x, bool menu)
    property color tinta: e.tinta; Behavior on tinta { enabled: v.vale; ColorAnimation { duration: 260 } }
    // sitio de cada cosa: de aqui salen la tarjeta de lo que suena, la hora de los avisos y el menu de los puntos
    readonly property real pastillaX: hora.x + hora.width + 7; readonly property real pastillaY: (height - 23) / 2; readonly property int margen: 24
    height: Tema.barra
    component Letra: Text { color: v.tinta; textFormat: Text.PlainText; font { family: Tema.letra; pixelSize: 15; weight: Font.DemiBold; features: ({ "tnum": 1 }) } }
    component Toca: MouseArea { property string que; height: v.height; hoverEnabled: true; onClicked: v.toca(que) }
    // ---- izquierda
    Letra { id: hora; x: v.margen; anchors.verticalCenter: parent.verticalCenter; text: v.e.hora; opacity: v.sinHora ? 0 : 1 }
    Suave { id: pm; meta: v.e.pastilla ? 1 : 0; dur: v.e.vuela ? .26 : .42; durBaja: v.e.tarjeta ? .3 : .42; vale: v.vale }
    Letra { id: fecha; x: hora.x + hora.width + 9; anchors.verticalCenter: parent.verticalCenter; text: v.e.fecha; visible: pm.val < .5; opacity: 1 - pm.val * 2.2; font.weight: Font.Medium }
    Rectangle { id: pas; visible: pm.val > .01 && !v.e.vuela; opacity: Math.min(1, pm.val * 1.6); x: v.pastillaX; y: v.pastillaY; height: 23; width: 46 + 36 * pm.val; radius: 11.5; color: v.e.tono === "" ? "#59000000" : v.e.clara ? "#16000000" : v.e.piel.hslLightness < .07 ? "#1affffff" : "#2e000000"; scale: hp.val; Hunde { id: hp; zona: zp; a: .94 }
        Miniatu { x: 11; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 14; radio: 3.5; url: v.e.media ? v.e.media.trackArtUrl : "" }
        Ondas { x: parent.width - 26; anchors.verticalCenter: parent.verticalCenter; opacity: Math.max(0, pm.val * 2 - 1); fase: v.e.fase; viva: v.e.suena; color: v.e.onda } }
    Row { id: avs; x: pm.val < .02 ? fecha.x + fecha.width + 9 : fecha.x + fecha.width + 9 + (v.pastillaX + 82 + 9 - fecha.x - fecha.width - 9) * pm.val; anchors.verticalCenter: parent.verticalCenter; spacing: 7
        // el icono de quien avisa sube a su sitio al llegar; si despues avisa otro, sube el nuevo
        Item { id: ico; width: 15; height: 15; visible: ia0.val > 0; readonly property real k: Math.min(ia0.val, lle.val); property var ultimas: []; readonly property string quien: v.e.avisan.length ? v.e.avisan[0].id : ""
            function pon() { if (quien === "") return; ultimas = v.e.dibujos(v.e.avisan[0].icon); if (v.vale && ia0.val > .5) lle.va(0, 1) } onQuienChanged: pon(); Component.onCompleted: pon()
            Suave { id: ia0; meta: ico.quien !== "" ? 1 : 0; dur: .42; durBaja: .26; vale: v.vale } Suave { id: lle; val: 1; meta: 1; dur: .42 }
            // su dibujo de un solo color si el tema lo tiene; si no, se saca del icono quitandole la placa
            Rutas { id: ia; visible: false; width: 15; height: 15; sourceSize: Qt.size(60, 60); rutas: ico.ultimas }
            ShaderEffect { y: 8 * (1 - ico.k); width: 15; height: 15; opacity: ico.k * ico.k; visible: ia.hay; property var src: ia; property color tinta: v.tinta; property real placa: ia.van === 0 ? 0 : 1; fragmentShader: "glifo.frag.qsb" } }
        Row { visible: pn.val > 0; opacity: pn.val; anchors.verticalCenter: parent.verticalCenter; spacing: 2.5; Suave { id: pn; meta: v.e.avisan.length > 1 ? 1 : 0; dur: .36; durBaja: .22; vale: v.vale }
            Repeater { model: 3; Rectangle { width: 2.5; height: 2.5; radius: 1.25; antialiasing: true; color: v.tinta } } } }
    Toca { que: "hora"; x: 0; width: pm.val > .5 ? v.pastillaX - 3 : avs.x }
    Toca { id: zp; que: "media"; enabled: v.e.pastilla; x: v.pastillaX - 3; width: 88 }
    Toca { que: "hora"; x: avs.x; width: avs.width + 12 }
    // ---- centro: el asa de la ventana
    Row { anchors.centerIn: parent; spacing: 4; opacity: v.e.hayVentana ? 1 : 0; visible: opacity > 0; Behavior on opacity { enabled: v.vale; Curva { duration: 260 } } scale: hc.val; Hunde { id: hc; zona: zc; a: .86 }
        Repeater { model: 3; Rectangle { width: 4.5; height: 4.5; radius: 2.25; antialiasing: true; color: v.tinta; opacity: zc.containsMouse ? 1 : .68; Behavior on opacity { NumberAnimation { duration: 160 } } } } }
    Toca { id: zc; que: "puntos"; enabled: v.e.hayVentana; width: 84; anchors.horizontalCenter: parent.horizontalCenter }
    // ---- derecha
    Row { id: der; anchors { right: parent.right; rightMargin: v.margen; verticalCenter: parent.verticalCenter } spacing: 5
        // ScriptModel: al llegar un programa solo nace el suyo; con la lista tal cual renacian todos
        Repeater { model: ScriptModel { values: v.e.bandeja } Item { id: it; required property var modelData; width: 22 * bn.val - 5; opacity: Math.max(0, bn.val * 2 - 1); height: v.height; anchors.verticalCenter: parent.verticalCenter; Suave { id: bn; dur: .42 } Component.onCompleted: Qt.callLater(() => { if (!bn) return; if (!v.vale) bn.salta(1); bn.meta = 1 })
             Rutas { id: ib; anchors.centerIn: parent; width: 16; height: 16; sourceSize: Qt.size(64, 64); rutas: v.e.deBandeja(it.modelData.icon); visible: !it.liso; }
            readonly property bool liso: String(ib.source).includes("/panel/"); ShaderEffect { anchors.fill: ib; visible: it.liso && ib.hay; property var src: ib; property color tinta: v.tinta; property real placa: 0; fragmentShader: "glifo.frag.qsb" }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; onClicked: m => { const q = it.mapToItem(null, 0, 0); if (m.button === Qt.MiddleButton) it.modelData.secondaryActivate(); else v.bandeja(it.modelData, q.x, m.button === Qt.RightButton || it.modelData.onlyMenu) } } } }
        // lo que aparece o se va lo hace corriendose: los demas se apartan o cierran el hueco, sin saltos
        component Entra: Item { id: en; property bool si; property real ancho: 17; default property alias hijo: den.data
            visible: ev.val > 0; width: (ancho + 5) * ev.val - 5; height: v.height; anchors.verticalCenter: parent.verticalCenter; opacity: Math.max(0, ev.val * 2 - 1)
            Suave { id: ev; meta: en.si ? 1 : 0; dur: .42; vale: v.vale } Item { id: den; width: en.ancho; height: parent.height } }
        Entra { si: v.e.azul; Vivo { anchors.verticalCenter: parent.verticalCenter; icono: v.e.azulCon ? "bluetooth_connected" : "bluetooth"; gesto: "late"; tam: 17; color: v.tinta } }
        Entra { si: v.e.callado; Vivo { anchors.verticalCenter: parent.verticalCenter; icono: "notifications_off"; gesto: "campana"; tam: 17; color: v.tinta } }
        Item { width: 19; height: 17; anchors.verticalCenter: parent.verticalCenter
            Simbolo { x: -1; anchors.verticalCenter: parent.verticalCenter; tam: 18; color: v.e.red || v.e.cable ? v.tinta : v.e.flojo; text: v.e.cable ? "lan" : !v.e.conRadio ? "wifi_off" : ["wifi", "wifi_1_bar", "wifi_2_bar", "wifi"][v.e.barras]; opacity: 1
                Simbolo { visible: v.e.barras === 1 || v.e.barras === 2; anchors.fill: parent; text: "wifi"; tam: 18; color: v.e.flojo; z: -1; opacity: .7 } }
            // trafico: la flecha se enciende mientras sube o baja algo. Cambia de golpe, como en la tablet: fundirla cada 2 s era lo unico que hacia trabajar al panel en reposo
            component Flecha: Shape { property bool on; width: 5; height: 3; preferredRendererType: Shape.CurveRenderer; opacity: on ? 1 : .5; ShapePath { strokeWidth: -1; fillColor: v.tinta; startX: 0; startY: 3; PathLine { x: 2.5; y: 0 } PathLine { x: 5; y: 3 } } }
            Flecha { visible: v.e.red !== null; x: 15; y: 9; on: v.e.sube } Flecha { visible: v.e.red !== null; x: 15; y: 13; on: v.e.baja; rotation: 180 } }
        // con el cargador puesto no se muestra: sale y entra corriendose, y la Wi-Fi ocupa su sitio
        Entra { si: v.e.conPila; ancho: 26; Pila { anchors.verticalCenter: parent.verticalCenter; ancho: 26; alto: 14.5; nivel: v.e.carga; enchufada: v.e.enchufada; llena_: v.e.tinta; resto: v.e.flojo; numero: v.e.clara ? "#ffffff" : "#1a1a1c" } } }
    Toca { que: "estado"; anchors.right: parent.right; width: Math.max(84, v.margen + 5 + (v.e.conPila ? 28 : 0) + 24 + (v.e.azul ? 22 : 0) + (v.e.callado ? 22 : 0)) }
}
