import QtQuick
import qs.Commons

// A short label for a section or byline.
Text {
  textFormat: Text.PlainText
  font.pixelSize: Style.font.subtitle + 1
  font.weight: Font.DemiBold
  elide: Text.ElideRight
}
