// Curva de HyperOS: sale con decision y se posa despacio, sin pasarse
import QtQuick
NumberAnimation { property int dura: 380; duration: dura; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.25, 0.19, 0.2, 1, 1, 1] }
