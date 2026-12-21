pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons

// Every key the reader answers to, in the order a reader meets them.
Item {
  id: keys

  required property Theme theme

  readonly property var groups: [
    { title: "Pages", column: 0, rows: [
      ["Space → l PgDn", "Next page"],
      ["⇧Space ← h PgUp", "Previous page"],
      ["Home  End", "First and last page"],
      ["[  ]", "Previous or next part"],
      ["{  }", "Previous or next book"],
      ["f", "Toggle full screen"]
    ] },
    { title: "Navigation", column: 1, rows: [
      ["c", "Library shelf"],
      ["g", "Find a book"],
      ["/", "Search this book"],
      ["⌫", "Return to last position"],
      ["?", "Show shortcuts"],
      ["Esc", "Back, then close"]
    ] },
    { title: "Passages", column: 0, rows: [
      ["j k ↓ ↑", "Next, previous passage"],
      ["1–6  0", "Highlight or clear"],
      ["b", "Bookmark"],
      ["n", "Write a note"],
      ["y  ↵", "Copy with citation"]
    ] },
    { title: "Appearance", column: 1, rows: [
      ["+  −", "Larger, smaller text"],
      ["Ctrl + − 0", "Resize or reset to 18 px"],
      ["Ctrl wheel / pinch", "Resize text"],
      ["a", "Text size and colours"],
      ["o", "Switch colour palette"]
    ] }
  ]

  readonly property bool single: width < Style.space(680)
  readonly property bool tight: height < Style.space(580)
  readonly property int gap: Style.space(tight ? 24 : 44)

  function scroll(direction) {
    viewport.contentY = Math.max(0, Math.min(viewport.contentHeight - viewport.height,
      viewport.contentY + direction * viewport.height * 0.7));
  }

  Flickable {
    id: viewport
    anchors.fill: parent
    anchors.leftMargin: keys.theme.inset(keys.width, 960)
    anchors.rightMargin: anchors.leftMargin
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentHeight: groupRow.implicitHeight + keys.gap * 2
    contentWidth: width
    onVisibleChanged: if (visible) contentY = 0

    Row {
      id: groupRow
      width: parent.width
      y: Math.max(keys.gap, (viewport.height - implicitHeight) / 2)
      spacing: keys.gap

      Repeater {
        model: keys.single ? 1 : 2

        Column {
          id: side
          required property int index
          width: keys.single ? groupRow.width : (groupRow.width - keys.gap) / 2
          spacing: keys.gap

          Repeater {
            model: keys.groups.filter(function(group) { return keys.single || group.column === side.index; })

            Column {
              id: group
              required property var modelData
              width: side.width
              spacing: Style.space(keys.tight ? 6 : 10)

              Caps {
                text: group.modelData.title
                color: keys.theme.strong
                font.family: keys.theme.ui
                font.pixelSize: keys.theme.heading + 1
              }

              Rectangle { width: parent.width; height: keys.theme.hairline; color: keys.theme.rule }

              Repeater {
                model: group.modelData.rows

                Item {
                  id: line
                  required property var modelData
                  width: group.width
                  height: Math.max(Style.space(keys.tight ? 24 : 28), description.implicitHeight)

                  Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: shortcut.implicitWidth + Style.space(14)
                    height: Style.space(keys.tight ? 23 : 26)
                    radius: keys.theme.smallRadius
                    color: keys.theme.raised
                    border.width: keys.theme.hairline
                    border.color: keys.theme.rule

                    Text {
                      id: shortcut
                      anchors.centerIn: parent
                      textFormat: Text.PlainText
                      text: line.modelData[0]
                      color: keys.theme.strong
                      font.family: keys.theme.ui
                      font.pixelSize: keys.theme.caption + 1
                      font.weight: Font.DemiBold
                    }
                  }

                  Text {
                    id: description
                    x: Style.space(keys.tight ? 146 : 156)
                    width: parent.width - x
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: line.modelData[1]
                    color: keys.theme.soft
                    font.family: keys.theme.ui
                    font.pixelSize: keys.theme.body
                    wrapMode: Text.WordWrap
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
