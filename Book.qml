import QtQuick
import QtQuick.Shapes

// A small open book mark for the bar. Drawn locally so it does not depend on
// which Nerd Font glyph variant the running bar uses.
Item {
  id: book
  property color color: "white"
  property real size: 16
  width: size
  height: size

  Shape {
    width: 24
    height: 24
    transformOrigin: Item.TopLeft
    scale: book.size / 24
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: 1.9
      strokeColor: book.color
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: "M2.5 4.2 C5 3.1 8 3.3 10.5 4.8 L10.5 19.2 C8 17.8 5 17.6 2.5 18.6 Z M13.5 4.8 C16 3.3 19 3.1 21.5 4.2 L21.5 18.6 C19 17.6 16 17.8 13.5 19.2 Z" }
    }
  }
}
