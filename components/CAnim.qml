import QtQuick
import qs.utils

ColorAnimation {
    duration: Appearance.anim.durations.small
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Appearance.anim.curves.standard
}
