import QtQuick
import qs.Commons
import qs.Ui

// The shelf filter, passage search and note editor share focus and selection.
TextField {
  id: field
  required property Theme theme
  property bool searchIcon: true
  property string hint: ""

  foreground: theme.strong
  accent: theme.accent
  selectionTint: theme.selection
  placeholderTextColor: theme.muted
  font.family: theme.ui
  font.pixelSize: searchIcon ? theme.heading : theme.body
  verticalPadding: Style.space(searchIcon ? 12 : 8)
  horizontalPadding: Style.space(14)
  leftPadding: searchIcon ? Style.space(43) : horizontalPadding
  trailingPadding: tip.visible ? tip.width + Style.space(28) : horizontalPadding

  background: Rectangle {
    radius: field.theme.radius
    color: field.theme.paper
    border.width: field.theme.hairline
    border.color: field.activeFocus || field.hovered ? field.accent : field.theme.edge

    Rectangle {
      visible: field.activeFocus
      anchors.fill: parent
      anchors.margins: -Style.space(3)
      radius: parent.radius + Style.space(3)
      color: "transparent"
      border.width: Style.space(3)
      border.color: field.theme.selection
    }

    Text {
      visible: field.searchIcon
      anchors.left: parent.left
      anchors.leftMargin: Style.space(15)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: ""
      font.family: field.theme.icons
      font.pixelSize: field.theme.heading
      color: field.activeFocus ? field.accent : field.theme.muted
    }

    Text {
      id: tip
      visible: field.hint !== "" && field.width > Style.space(450)
      anchors.right: parent.right
      anchors.rightMargin: field.horizontalPadding
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(implicitWidth, parent.width * 0.4)
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: field.hint
      color: field.text ? field.accent : field.theme.muted
      font.family: field.theme.ui
      font.pixelSize: field.theme.caption
    }
  }
}
