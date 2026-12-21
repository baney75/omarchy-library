import QtQuick
import qs.Commons

Rectangle {
  id: pill
  required property Theme theme
  property string text: ""
  property bool primary: false
  property bool current: false
  property bool quiet: false
  property int maxWidth: 10000
  signal clicked()

  implicitWidth: Math.min(maxWidth, label.implicitWidth + Style.space(quiet ? 16 : 26))
  implicitHeight: Style.space(quiet ? 30 : 34)
  radius: theme.smallRadius
  color: primary ? theme.button : current ? theme.selection
    : mouse.containsMouse ? theme.hover : quiet ? "transparent" : theme.paper
  border.width: primary || quiet ? 0 : theme.hairline
  border.color: current || mouse.containsMouse ? theme.accent : theme.rule
  opacity: enabled ? (mouse.pressed ? 0.8 : 1) : 0.45

  Text {
    id: label
    anchors.centerIn: parent
    width: Math.max(0, pill.width - Style.space(14))
    horizontalAlignment: Text.AlignHCenter
    elide: Text.ElideRight
    textFormat: Text.PlainText
    text: pill.text
    color: pill.primary ? pill.theme.buttonText
      : pill.current || pill.quiet || mouse.containsMouse ? pill.theme.accent : pill.theme.strong
    font.family: pill.theme.ui
    font.pixelSize: pill.theme.body
    font.weight: pill.current || pill.primary ? Font.DemiBold : Font.Normal
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: pill.clicked()
  }
}
