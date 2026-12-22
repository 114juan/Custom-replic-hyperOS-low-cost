import QtQuick
import QtQuick.Window
import "."
Window {
    id: w
    color: "#000000"; flags: Qt.FramelessWindowHint; title: bloqueo ? "Pantalla de bloqueo" : "Inicio de sesión"
    // la usan dos programas: hyper-entrada (inicio de sesion) y hyper-bloqueo (bloqueo y vuelta de una suspension)
    readonly property bool bloqueo: Ent.bloqueo === true; property bool escribio: false; onAbiertoChanged: if (!abierto) escribio = false
    readonly property real e: Math.max(.8, height / 768); function px(v) { return Math.round(v * e) }
    property bool abierto: false; property bool sale: false; property bool menu: false; property bool mira: false; property bool probando: false; property string fallo: ""
    Component.onCompleted: { Tema.lento = lentitud; ini.va(0, 1); Ent.miraMayus() }
    Suave { id: ini; dur: .7 }                                                            // aparece
    Suave { id: ab; meta: w.abierto ? 1 : 0; dur: .5; durBaja: .36 }           // de la hora a la clave
    Suave { id: fin; meta: w.sale ? 1 : 0; dur: w.bloqueo ? .32 : .5; onLlego: if (val === 1) Ent.entra() } // se va
    Timer { id: calma; interval: 45000; onTriggered: { clave.clear(); w.abierto = false; w.menu = false; w.fallo = "" } }
    function abre() { calma.restart(); if (!abierto && !sale) { abierto = true; cara.parpadea() } }
    function prueba() { if (probando || sale || clave.length === 0) return; probando = true; fallo = ""; mira = false; Ent.prueba(clave.text) }
    Connections { target: Ent
        function onBien() { w.probando = false; w.fallo = ""; cara.contenta = true; adios.start() }
        function onMal(t) { w.probando = false; adios.stop(); w.sale = false; cara.contenta = false; w.fallo = t; clave.clear(); cara.niega(); tiembla.t = 0; tiembla.running = true; calma.restart() } }
    Connections { target: w.bloqueo ? Ent : null; function onDespierta() { hora.va = hora.dice(new Date()); if (!w.probando && !w.sale) { clave.clear(); w.abierto = false; w.menu = false; w.fallo = "" } if (cara.dormida) cara.respira() } }
    Timer { id: adios; interval: 260 * Tema.lento; onTriggered: w.sale = true }          // que se vea la sonrisa
    MouseArea { id: raton; anchors.fill: parent; hoverEnabled: true; property int movido: 0; cursorShape: movido > 3 ? Qt.ArrowCursor : Qt.BlankCursor; onPositionChanged: movido++; onClicked: { if (w.menu) w.menu = false; else w.abre(); clave.forceActiveFocus() } }

    // la hora: mismo sitio, tamano y letra que en el bloqueo
    Item { id: hora; x: w.px(62); y: w.px(200) - cifras.baselineOffset + 14 * (1 - ini.val); width: cifras.width; height: cifras.height; opacity: ini.val * (1 - fin.val); transformOrigin: Item.Left; scale: 1 + .04 * fin.val; layer { enabled: hora.scale !== 1; smooth: true }
        function dice(d) { return Ent.h24 ? Qt.formatTime(d, "HH:mm") : ((d.getHours() + 11) % 12 + 1) + Qt.formatTime(d, ":mm") }   // 12 h sin "p. m.", como la tablet
        property string va: dice(new Date())
        Text { id: cifras; text: hora.va; color: Tema.texto; opacity: cam.val; font { family: "MiSans Latin Normal"; pixelSize: w.px(78) } }
        Text { id: antes; color: Tema.texto; opacity: 1 - cam.val; visible: opacity > 0; font: cifras.font }
        Suave { id: cam; val: 1; meta: 1; dur: .5 }
        Timer { running: true; repeat: true; triggeredOnStart: true; interval: 1000; onTriggered: { const d = new Date(), t = hora.dice(d); if (t !== hora.va) { antes.text = hora.va; hora.va = t; cam.va(0, 1) } interval = 60040 - d.getSeconds() * 1000 - d.getMilliseconds() } } }

    // estado, arriba a la derecha
    Row { anchors { right: parent.right; rightMargin: w.px(24) } y: 9; spacing: 9; opacity: ini.val * (1 - fin.val)
        Simbolo { anchors.verticalCenter: parent.verticalCenter; visible: Ent.red; text: "wifi"; tam: 19; color: "#ececee" }
        Bateria { anchors.verticalCenter: parent.verticalCenter; visible: Ent.bateria >= 0 && !Ent.cargando; nivel: Ent.bateria; carga: Ent.cargando } }

    // la carita: arriba en reposo; al pulsar una tecla baja y crece hasta quedar sobre la clave
    readonly property int medio: Math.round(height * .43)
    Cara { id: cara; width: Math.round(w.px(28) + w.px(30) * ab.val); height: width; anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(w.px(36) + (w.medio - w.px(134) - w.px(36)) * ab.val) + 10 * (1 - ini.val) - 6 * fin.val; opacity: ini.val * (1 - fin.val); atenta: w.abierto && clave.length > 0; gafas: w.bloqueo && !Ent.dormida && !w.escribio; dormida: w.bloqueo && Ent.dormida && !w.escribio; tinta: Qt.tint("#c8c8ca", Qt.rgba(.95, .95, .95, ab.val)) }

    Item { id: hoja; visible: ab.val > .004 || fin.running; width: w.px(320); height: w.px(52); anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: tiembla.x; y: w.medio + 18 * (1 - ab.val) + 10 * fin.val
        readonly property real o: Math.max(0, Math.min(1, (ab.val - .3) / .6)) * (1 - fin.val)
        Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: w.px(18) } opacity: hoja.o; text: Ent.nombre; color: Tema.texto; font { family: Tema.letra; pixelSize: w.px(18); weight: Font.Medium } textFormat: Text.PlainText
            MouseArea { enabled: Ent.cuantos > 1; anchors { fill: parent; margins: -10 } cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { clave.clear(); Ent.otro() } } }
        Rectangle { id: pild; anchors.horizontalCenter: parent.horizontalCenter; height: parent.height; width: Math.round((parent.height + (parent.width - parent.height) * ab.val) / 2) * 2; radius: height / 2; color: Tema.campo; opacity: hoja.o; border { width: 1; color: w.fallo !== "" ? "#66ff5b52" : clave.activeFocus && clave.length ? "#3a3a3d" : "#2a2a2c" } Behavior on border.color { ColorAnimation { duration: 200 } }
            Text { anchors.centerIn: parent; text: "Contraseña"; color: "#77777b"; font { family: Tema.letra; pixelSize: w.px(16) } opacity: clave.length ? 0 : hoja.o; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
            // puntos: cada uno nace con un pequeño salto; mientras se comprueba, una ola los recorre
            Item { id: caja; anchors { fill: parent; leftMargin: w.px(48); rightMargin: w.px(48) } clip: true
                Row { id: fila; visible: !w.mira; spacing: w.px(8); anchors.verticalCenter: parent.verticalCenter; x: Math.round(Math.min((caja.width - width) / 2, caja.width - width)); Behavior on x { enabled: clave.length > 1; Curva { duration: 200 } }
                    Repeater { id: rp; model: puntos
                        Item { id: pu; required property int index; width: w.px(9); height: w.px(9); Suave { id: na; dur: .22 } Component.onCompleted: na.va(0, 1)
                            Rectangle { anchors.fill: parent; radius: width / 2; color: Tema.texto; scale: na.val; opacity: na.val * (w.probando ? .45 + .55 * Math.pow(Math.max(0, Math.sin(ola.t * 5.2 - pu.index * .62)), 2) : 1) } } } }
                Text { visible: w.mira; anchors.verticalCenter: parent.verticalCenter; x: Math.min((caja.width - width) / 2, caja.width - width); text: clave.text; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: w.px(17) } } }
            ListModel { id: puntos }
            component Redondo: Item { id: re; property string icono; property bool lleno: false; property bool hay: clave.length > 0; signal toca(); width: w.px(36); height: width; anchors.verticalCenter: parent.verticalCenter; visible: hv.val > .01; opacity: hv.val; Suave { id: hv; meta: re.hay ? 1 : 0; dur: .24; durBaja: .16 } scale: (.7 + .3 * hv.val) * (mr.pressed ? .9 : 1); Behavior on scale { enabled: hv.val === 1; Curva { duration: 160 } } layer { enabled: re.scale !== 1; smooth: true }
                Rectangle { anchors.fill: parent; radius: width / 2; color: re.lleno ? Tema.azul : "#ffffff"; opacity: re.lleno ? 1 : mr.containsMouse ? .08 : 0; Behavior on opacity { enabled: !re.lleno; NumberAnimation { duration: 140 } } }
                Simbolo { anchors.centerIn: parent; text: re.icono; tam: w.px(re.lleno ? 22 : 20); color: re.lleno ? "#ffffff" : "#9a9a9e" }
                MouseArea { id: mr; anchors.fill: parent; hoverEnabled: true; onClicked: { re.toca(); clave.forceActiveFocus() } } }
            Redondo { x: w.px(8); icono: w.mira ? "visibility_off" : "visibility"; hay: clave.length > 0 && !w.probando && !cara.contenta; onToca: { w.mira = !w.mira; calma.restart() } }
            Redondo { x: parent.width - width - w.px(8); icono: "arrow_forward"; lleno: true; hay: clave.length > 0 && !w.probando && !cara.contenta; onToca: w.prueba() }
        }
        Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: w.px(16) } text: w.fallo !== "" ? w.fallo : Ent.mayus ? "Mayúsculas activadas" : ""; color: w.fallo !== "" ? Tema.rojo : "#a8a8ad"; font { family: Tema.letra; pixelSize: w.px(14) } opacity: text !== "" ? hoja.o : 0; Behavior on opacity { enabled: ab.val === 1; NumberAnimation { duration: 160 } } }
    }
    FrameAnimation { id: ola; property real t: 0; running: w.probando; onRunningChanged: t = 0; onTriggered: t += Math.min(.034, frameTime) / Tema.lento }
    FrameAnimation { id: tiembla; property real x: 0; property real t: 0; running: false; onTriggered: { t += Math.max(1, Math.min(2, Math.round(frameTime * 60))) / 60 / Tema.lento; if (t >= .46) { x = 0; running = false } else x = Math.round(11 * Math.sin(t / .46 * 18.85) * Math.pow(1 - t / .46, 1.3)) } }
    TextInput { id: clave; width: 1; height: 1; opacity: 0; focus: true; echoMode: TextInput.Password; readOnly: w.probando || w.sale; maximumLength: 128; cursorVisible: false; inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
        onTextChanged: { while (puntos.count > length) puntos.remove(puntos.count - 1); while (puntos.count < length) puntos.append({}); if (length) { w.abre(); w.escribio = true; w.fallo = "" } calma.restart(); cara.sigue((length - 6) / 6) }
        Keys.onPressed: ev => { Ent.miraMayus(); if (ev.key === Qt.Key_Escape) { if (w.menu) w.menu = false; else if (length) clear(); else w.abierto = false; ev.accepted = true } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { if (length) w.prueba(); else w.abre(); ev.accepted = true } else if (![Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_CapsLock].includes(ev.key) || ev.key === Qt.Key_CapsLock) w.abre() }
        Keys.onReleased: Ent.miraMayus(); onActiveFocusChanged: if (!activeFocus) forceActiveFocus() }

    // apagar, reiniciar y suspender: un icono discreto que se abre
    Rectangle { id: men; anchors { right: parent.right; bottom: parent.bottom; margins: w.px(20) } height: w.px(44); width: Math.round(w.px(44) + (fm.width + w.px(8)) * am.val); radius: height / 2; color: Qt.rgba(.11, .11, .118, am.val); opacity: ini.val * (1 - fin.val); clip: am.running
        Suave { id: am; meta: w.menu ? 1 : 0; dur: .38; durBaja: .28 }
        Row { id: fm; x: w.px(8); height: parent.height; opacity: Math.max(0, (am.val - .35) / .65); visible: am.val > .3; spacing: w.px(2)
            Repeater { model: w.bloqueo ? [["bedtime", "Suspender", "suspende"]] : [["bedtime", "Suspender", "suspende"], ["restart_alt", "Reiniciar", "reinicia"], ["power_settings_new", "Apagar", "apaga"]]   // bloqueado hay trabajo abierto: no se ofrece apagar
                Item { id: op; required property var modelData; width: fo.width + w.px(22); height: parent.height; Rectangle { anchors { fill: parent; topMargin: 6; bottomMargin: 6 } radius: height / 2; color: "#ffffff"; opacity: mo.pressed ? .16 : mo.containsMouse ? .09 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
                    Row { id: fo; anchors.centerIn: parent; spacing: 7; Simbolo { anchors.verticalCenter: parent.verticalCenter; text: op.modelData[0]; tam: w.px(19); color: Tema.texto } Text { anchors.verticalCenter: parent.verticalCenter; text: op.modelData[1]; color: Tema.texto; font { family: Tema.letra; pixelSize: w.px(14) } } }
                    MouseArea { id: mo; anchors.fill: parent; hoverEnabled: true; enabled: w.menu; onClicked: { w.menu = false; Ent.energia(op.modelData[2]) } } } } }
        Item { anchors.right: parent.right; width: w.px(44); height: width; Simbolo { anchors.centerIn: parent; text: w.menu ? "close" : "power_settings_new"; tam: w.px(21); color: mp.containsMouse || w.menu ? Tema.texto : "#7c7c80"; Behavior on color { ColorAnimation { duration: 160 } } }
            MouseArea { id: mp; anchors.fill: parent; hoverEnabled: true; onClicked: { w.menu = !w.menu; calma.restart() } } } }
}
