// Curva que imita el muelle de HyperOS (amortiguacion 0,95): arranca suave y se posa sin pasarse
import QtQuick
NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: [.25, .19, .2, 1, 1, 1] }
