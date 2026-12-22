// Imagen con esquinas suaves y recorte, sin capas intermedias
import QtQuick
ShaderEffect { property var src; property vector2d tam: Qt.vector2d(width, height); property vector4d uv: Qt.vector4d(0, 0, 1, 1); property real radio: 0; property real brillo: 1; property real tapa: 0; property vector4d borra: Qt.vector4d(0, 0, 0, 0); fragmentShader: "tarjeta.frag.qsb" }
