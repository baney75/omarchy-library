pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons

// Every key the reader answers to, in the order a reader meets them.
Item {
  id: keys

  required property Theme theme

  readonly property var groups: [
    { title: "Pages", column: 0, rows: [
      ["Space → l PgDn", "Next page, next part"],
      ["⇧Space ← h PgUp", "Previous page"],
      ["Home  End", "First and last page"],
      ["[  ]", "Previous, next reading part"],
      ["{  }", "Previous, next book"],
      ["f", "Full screen and back"]
    ] },
    { title: "Finding", column: 1, rows: [
      ["c", "Library shelf"],
      ["g", "Find a book"],
      ["/", "Search this book"],
      ["⌫", "Back to where you were"],
      ["?", "These keys"],
      ["Esc", "Back, then close"]
    ] },
    { title: "A passage", column: 0, rows: [
      ["j k ↓ ↑", "Next, previous passage"],
      ["1–6  0", "Highlight · clear it"],
      ["b", "Bookmark"],
      ["n", "Write a note"],
      ["y  ↵", "Copy with its reference"]
    ] },
    { title: "The page", column: 1, rows: [
      ["+  −", "Larger, smaller text"],
      ["Ctrl + − 0", "The same · 0 back to 18 px"],
      ["Ctrl wheel", "Size the text; a pinch too"],
      ["a", "Text size and colours"],
      ["o", "Library colours or the theme's"]
    ] }
  ]

  readonly property int column: Math.min(Style.space(430), Math.floor((width - Style.space(96)) / 2))
  readonly property bool tight: height < Style.space(520)

  Flow {
    anchors.centerIn: parent
    width: keys.column * 2 + Style.space(48)
    spacing: Style.space(48)

    Repeater {
      model: 2

      Column {
        id: side

        required property int index
        width: keys.column
        spacing: Style.space(14)

        Repeater {
          model: keys.groups.filter(function(group) { return group.column === side.index; })

          Column {
            id: group

            required property var modelData
            width: side.width
            spacing: Style.space(5)

            Caps {
              text: group.modelData.title
              color: keys.theme.strong
              font.family: keys.theme.ui
            }

            Rectangle { width: parent.width; height: Math.max(1, Style.spacing.hairline); color: keys.theme.rule }

            Repeater {
              model: group.modelData.rows

              Item {
                id: line

                required property var modelData
                width: group.width
                height: Style.space(keys.tight ? 20 : 24)

                Text {
                  width: Style.space(132)
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: line.modelData[0]
                  color: keys.theme.strong
                  font.family: keys.theme.ui
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                }

                Text {
                  x: Style.space(140)
                  width: parent.width - x
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: line.modelData[1]
                  color: keys.theme.soft
                  font.family: keys.theme.serif
                  font.pixelSize: Style.font.body
                  elide: Text.ElideRight
                }
              }
            }
          }
        }
      }
    }
  }
}
