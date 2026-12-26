import QtQuick
import QtQuick.Controls

Button {
    id: control

    property bool primary: false
    property bool danger: false
    property color accentColor: "#765744"
    property color accentHoverColor: "#6D4F3E"
    property color pressedColor: "#4F382D"
    property color dangerColor: "#884C42"
    property color dangerHoverColor: "#82483F"
    property color dangerPressedColor: "#6E352F"
    property color outlineColor: "#E6DDD1"

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    padding: 0
    implicitHeight: 36

    contentItem: Text {
        text: control.text
        color: !control.enabled ? "#796E64"
              : (control.primary || control.danger ? "#FFFCF7" : control.accentColor)
        font.pixelSize: 12
        font.weight: control.primary || control.danger ? Font.DemiBold : Font.Normal
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: 7
        color: {
            if (!control.enabled) return "#E7DDD1"
            if (control.danger) {
                if (control.down) return control.dangerPressedColor
                return control.hovered ? control.dangerHoverColor : control.dangerColor
            }
            if (control.primary) {
                if (control.down) return control.pressedColor
                return control.hovered ? control.accentHoverColor : control.accentColor
            }
            if (control.down) return "#E9DED2"
            return control.hovered ? "#F3EADF" : "transparent"
        }
        border.width: control.primary || control.danger ? 0 : 1
        border.color: control.danger
                      ? (control.hovered ? control.dangerHoverColor : control.dangerColor)
                      : (control.hovered ? "#D8CABB" : control.outlineColor)
        Behavior on color { ColorAnimation { duration: 125 } }
        Behavior on border.color { ColorAnimation { duration: 125 } }
    }
}
