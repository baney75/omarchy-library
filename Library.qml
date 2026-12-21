pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Ui
import "Model.js" as Model

// The library shelf: every complete public-domain edition, grouped by
// collection, filtered by title or author as you type. The pane beside it
// holds the reading parts of the book under the cursor, with its cover.
//
// Two places take the keyboard: the field (the list moves with Up and Down)
// and the chapter grid (arrows move the cursor, Enter opens). The panel hands
// the grid's keys over through move(), activate() and typed().
Item {
  id: library

  required property Theme theme
  property var shelf: ({ groups: [], books: [] })
  property var translation: null
  property string currentBook: ""
  property int currentChapter: 0
  // Where the reader has been: [{ book, chapter, verse }], newest first.
  property var recent: []
  // [{ book, chapter, verse }], newest first.
  property var bookmarks: []
  // "book:chapter" keys of parts already read.
  property var seen: ({})

  readonly property bool editing: field.activeFocus
  property string query: ""
  property var rows: []
  property int cursor: -1
  property string pane: "list"
  property int chapterCursor: 0
  property string digits: ""

  signal opened(string book, int chapter, int verse)
  signal dismissed()
  signal focusGrid()

  readonly property var row: cursor >= 0 && cursor < rows.length ? rows[cursor] : null
  readonly property string abbrev: translation ? Model.translationAbbrev(translation.id) : ""
  function shelfBook(id) {
    var list = library.shelf.books || [];
    for (var i = 0; i < list.length; i++) if (list[i].book === id) return list[i];
    return null;
  }
  function fold(value) {
    return String(value || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  }
  function placeLabel(id, chapter) {
    var book = library.shelfBook(id);
    var title = book ? book.title : (Model.canonBook(id) || {}).name || id;
    var titles = book && book.chapterTitles && book.chapterTitles[id];
    var part = titles && titles[chapter - 1];
    return part && part !== title ? title + " · " + part : title;
  }
  // What Enter would open when the field holds a title followed by a part.
  readonly property var typedReference: {
    var match = library.query.trim().match(/^(.*\D)\s*(\d+)\s*$/);
    if (!match) return null;
    var wanted = library.fold(match[1].trim());
    var number = parseInt(match[2], 10);
    var list = library.shelf.books || [];
    for (var i = 0; i < list.length; i++) {
      var book = list[i];
      if (library.fold(book.title) !== wanted && library.fold(book.book) !== wanted
          && library.fold(book.author) !== wanted) continue;
      if (number >= 1 && number <= book.parts) return { book: book.book, chapter: number, verse: 0 };
    }
    return null;
  }

  function selectable(index) {
    return index >= 0 && index < rows.length && (rows[index].type === "book" || rows[index].type === "place");
  }

  function catalogRows(query) {
    var tokens = library.fold(query).split(/\s+/).filter(function(word) { return word.length > 0; });
    var out = [];
    var groups = library.shelf.groups || [];
    var books = library.shelf.books || [];
    for (var g = 0; g < groups.length; g++) {
      var group = groups[g];
      var matched = [];
      for (var i = 0; i < books.length; i++) {
        var book = books[i];
        if (book.groupId !== group.id) continue;
        var haystack = library.fold([book.title, book.author, book.book, book.translator].join(" "));
        var ok = true;
        for (var t = 0; t < tokens.length; t++) if (haystack.indexOf(tokens[t]) < 0) { ok = false; break; }
        if (!ok) continue;
        matched.push({
          type: "book", id: book.book,
          name: book.title, author: book.author, written: book.written,
          chapters: book.parts, first: 1, available: true, rank: 3,
          via: book.book, viaAbbrev: "", group: group.title, section: "",
          cover: book.cover, description: book.description || "",
          translator: book.translator || "", source: book.sourceUrl || ""
        });
      }
      if (!matched.length) continue;
      out.push({ type: "group", id: group.id, title: group.title, count: matched.length, total: matched.length });
      out = out.concat(matched);
    }
    return out;
  }

  function rebuild() {
    var out = [];
    if (library.query.trim() === "") {
      if (library.recent.length) {
        out.push({ type: "group", title: "Continue reading", count: -1, total: 0 });
        for (var r = 0; r < Math.min(4, library.recent.length); r++) out.push(library.placeRow(library.recent[r], r === 0 ? "where you left off" : ""));
      }
      if (library.bookmarks.length) {
        out.push({ type: "group", title: "Bookmarks", count: -1, total: 0 });
        for (var b = 0; b < Math.min(5, library.bookmarks.length); b++) out.push(library.placeRow(library.bookmarks[b], ""));
      }
    }
    library.rows = out.concat(library.catalogRows(library.query));
  }

  function placeRow(place, note) {
    var book = library.shelfBook(place.book);
    var meta = Model.canonBook(place.book);
    return {
      type: "place",
      id: place.book,
      name: library.placeLabel(place.book, place.chapter),
      note: note,
      author: book ? book.author : "",
      written: book ? book.written : "",
      chapter: place.chapter,
      verse: place.verse || 0,
      chapters: book ? book.parts : (meta ? meta.chapters : 0),
      first: 1,
      available: true,
      via: place.book,
      viaAbbrev: "",
      group: book ? book.group : (meta ? meta.group : ""),
      section: "",
      cover: book ? book.cover : "",
      description: book ? book.description || "" : ""
    };
  }

  // Opens on the book being read. `jump` starts in the field, ready for a
  // reference; otherwise the cursor starts on the chapters of that book.
  function show(jump) {
    library.query = "";
    field.text = "";
    library.digits = "";
    library.rebuild();
    library.cursor = library.indexOfBook(library.currentBook);
    library.syncChapterCursor();
    if (jump || library.cursor < 0 || !library.row || library.row.chapters < 2) library.focusList();
    else { library.pane = "chapters"; library.focusGrid(); }
    Qt.callLater(function() {
      list.positionViewAtIndex(Math.max(0, library.cursor), ListView.Center);
      grid.positionViewAtIndex(Math.max(0, library.chapterCursor), GridView.Contain);
    });
  }

  function indexOfBook(id) {
    for (var i = 0; i < library.rows.length; i++) if (library.rows[i].type === "book" && library.rows[i].id === id) return i;
    return -1;
  }

  function focusList() {
    library.pane = "list";
    field.forceActiveFocus();
  }

  function syncChapterCursor() {
    var current = library.row;
    if (!current) { library.chapterCursor = 0; return; }
    var chapter = current.type === "place" ? current.chapter
      : (library.typedReference && library.typedReference.book === current.id ? library.typedReference.chapter
        : (current.id === library.currentBook ? library.currentChapter : current.first));
    library.chapterCursor = Math.max(0, Math.min(current.chapters - 1, chapter - current.first));
  }

  function moveCursor(delta) {
    var next = library.cursor;
    for (var guard = 0; guard < library.rows.length; guard++) {
      next += delta;
      if (next < 0 || next >= library.rows.length) return;
      if (library.selectable(next)) break;
    }
    library.cursor = next;
    library.syncChapterCursor();
    list.positionViewAtIndex(next, ListView.Contain);
  }

  function setQuery(text) {
    library.query = text;
    library.rebuild();
    // The best answer to what was typed, or the book being read.
    var best = -1, rank = 0;
    if (text.trim() !== "") {
      var wanted = library.typedReference ? library.typedReference.book : "";
      for (var i = 0; i < library.rows.length; i++) {
        if (library.rows[i].type !== "book") continue;
        var score = library.rows[i].rank + (library.rows[i].id === wanted ? 10 : 0);
        if (score > rank) { rank = score; best = i; }
      }
    } else best = library.indexOfBook(library.currentBook);
    library.cursor = best;
    library.syncChapterCursor();
    Qt.callLater(function() { list.positionViewAtIndex(Math.max(0, library.cursor), text.trim() === "" ? ListView.Center : ListView.Contain); });
  }

  function openChapter(index) {
    var current = library.row;
    if (!current) return;
    var position = Math.max(0, Math.min(current.chapters - 1, index));
    library.opened(current.id, current.first + position, 0);
  }

  // Enter in the field.
  function accept() {
    var typed = library.typedReference;
    if (typed) { library.opened(typed.book, typed.chapter, typed.verse); return; }
    var current = library.row;
    if (!current) return;
    if (current.type === "place") { library.opened(current.id, current.chapter, current.verse); return; }
    if (current.chapters < 2) { library.opened(current.id, current.first, 0); return; }
    library.pane = "chapters";
    library.focusGrid();
  }

  // ---- Keys the panel hands over while the grid has the keyboard --------
  function move(dx, dy) {
    var current = library.row;
    if (!current) return;
    if (library.pane !== "chapters") { if (dy) library.moveCursor(dy); return; }
    var columns = grid.columns;
    var next = library.chapterCursor + dx + dy * columns;
    if (dy < 0 && next < 0) return;
    if (dx < 0 && library.chapterCursor === 0) { library.focusList(); return; }
    library.chapterCursor = Math.max(0, Math.min(current.chapters - 1, next));
    grid.positionViewAtIndex(library.chapterCursor, GridView.Contain);
  }

  function activate() {
    if (library.pane === "chapters") library.openChapter(library.chapterCursor);
    else library.accept();
  }

  // Digits walk to a chapter number; a letter goes back to the field.
  function typed(text) {
    if (library.pane !== "chapters") return;
    var current = library.row;
    if (text >= "0" && text <= "9" && current) {
      var candidate = library.digits + text;
      var number = parseInt(candidate, 10);
      if (number < current.first || number > current.first + current.chapters - 1) { candidate = text; number = parseInt(text, 10); }
      library.digits = candidate;
      digitTimer.restart();
      if (number >= current.first && number <= current.first + current.chapters - 1) {
        library.chapterCursor = number - current.first;
        grid.positionViewAtIndex(library.chapterCursor, GridView.Contain);
      }
      return;
    }
    if (/^[a-zA-Z]$/.test(text)) {
      library.focusList();
      field.text = text;
    }
  }

  // Esc, one step at a time: the grid, then what was typed, then the library.
  function back() {
    if (library.pane === "chapters") { library.focusList(); return; }
    if (library.query !== "") { field.text = ""; return; }
    library.dismissed();
  }

  Timer { id: digitTimer; interval: 900; onTriggered: library.digits = "" }

  onTranslationChanged: if (visible) rebuild()
  onRecentChanged: if (visible) rebuild()

  // ---- Layout ----------------------------------------------------------
  readonly property int inset: Math.max(Style.space(24), Math.round((width - Style.space(1040)) / 2))
  readonly property int listWidth: Math.min(Style.space(330), Math.round((width - inset * 2) * 0.42))

  TextField {
    id: field
    anchors { left: parent.left; right: parent.right; top: parent.top }
    anchors.leftMargin: library.inset
    anchors.rightMargin: library.inset
    anchors.topMargin: Style.space(14)
    placeholderText: "Filter by title or author · Title 12 opens a reading part"
    foreground: library.theme.strong
    accent: library.theme.accent
    font.family: library.theme.ui
    trailingPadding: hint.visible ? hint.width + Style.space(20) : 0
    onTextChanged: library.setQuery(text)
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) { library.back(); event.accepted = true; }
      else if (event.key === Qt.Key_Down) { library.moveCursor(1); event.accepted = true; }
      else if (event.key === Qt.Key_Up) { library.moveCursor(-1); event.accepted = true; }
      else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { library.accept(); event.accepted = true; }
      else if (event.key === Qt.Key_Tab || (event.key === Qt.Key_Right && field.cursorPosition === field.text.length && library.row && library.row.chapters > 1)) {
        if (library.row && library.row.chapters > 1) { library.pane = "chapters"; library.focusGrid(); }
        event.accepted = true;
      }
    }

    Text {
      id: hint
      visible: library.typedReference !== null
      anchors.right: parent.right
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: {
        var typed = library.typedReference;
        if (!typed) return "";
        return "↵  " + library.placeLabel(typed.book, typed.chapter);
      }
      color: library.theme.accent
      font.family: library.theme.ui
      font.pixelSize: Style.font.bodySmall
    }
  }

  // ---- Books -----------------------------------------------------------
  ListView {
    id: list
    anchors { left: parent.left; top: field.bottom; bottom: parent.bottom }
    anchors.leftMargin: library.inset
    anchors.topMargin: Style.space(12)
    anchors.bottomMargin: Style.space(10)
    width: library.listWidth
    clip: true
    model: library.rows
    boundsBehavior: Flickable.StopAtBounds

    delegate: Item {
      id: entry

      required property var modelData
      required property int index
      readonly property bool pick: modelData.type === "book" || modelData.type === "place"
      readonly property bool atCursor: index === library.cursor
      readonly property bool reading: modelData.type === "book" && modelData.id === library.currentBook

      width: list.width
      height: modelData.type === "group" ? Style.space(index === 0 ? 26 : 40)
        : (modelData.type === "section" ? Style.space(24) : Style.space(28))

      // A testament.
      Item {
        visible: entry.modelData.type === "group"
        anchors.fill: parent

        Caps {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(8)
          anchors.right: tally.left
          anchors.rightMargin: Style.space(8)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(7)
          text: entry.modelData.title || ""
          color: library.theme.strong
          font.family: library.theme.ui
        }

        Text {
          id: tally
          anchors.right: parent.right
          anchors.rightMargin: Style.space(10)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(7)
          textFormat: Text.PlainText
          text: {
            var data = entry.modelData;
            if (data.type !== "group" || data.count < 0) return "";
            return String(data.total);
          }
          color: library.theme.faint
          font.family: library.theme.ui
          font.pixelSize: Style.font.caption
        }

        Rectangle {
          anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
          anchors.leftMargin: Style.space(8)
          anchors.rightMargin: Style.space(8)
          height: Math.max(1, Style.spacing.hairline)
          color: library.theme.rule
        }
      }

      // Law, History, Wisdom…
      Text {
        visible: entry.modelData.type === "section"
        anchors.left: parent.left
        anchors.leftMargin: Style.space(8)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.space(3)
        textFormat: Text.PlainText
        text: entry.modelData.title || ""
        color: library.theme.muted
        font.family: library.theme.serif
        font.italic: true
        font.pixelSize: Style.font.body
      }

      // A book, or a place to go back to.
      Rectangle {
        visible: entry.pick
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: Style.cornerRadius
        color: entry.atCursor ? library.theme.hover : (rowMouse.containsMouse ? library.theme.wash : "transparent")
        border.width: entry.atCursor && library.pane === "list" ? Math.max(1, Style.space(1)) : 0
        border.color: library.theme.accent

        Rectangle {
          visible: entry.reading
          anchors.left: parent.left
          anchors.leftMargin: Style.space(3)
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(3)
          height: Style.space(12)
          radius: width / 2
          color: library.theme.accent
        }

        Text {
          id: nameText
          anchors.left: parent.left
          anchors.leftMargin: Style.space(14)
          anchors.right: trail.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: entry.pick ? entry.modelData.name : ""
          color: entry.modelData.available === false ? library.theme.muted : (entry.reading || entry.atCursor ? library.theme.strong : library.theme.ink)
          font.family: library.theme.label
          font.pixelSize: Style.font.subtitle + 1
          font.weight: entry.reading ? Font.DemiBold : Font.Normal
          elide: Text.ElideRight
        }

        Text {
          id: trail
          anchors.right: parent.right
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: {
            var data = entry.modelData;
            if (!entry.pick) return "";
            if (data.type === "place") return data.note || "";
            return String(data.chapters) + (data.chapters === 1 ? " part" : " parts");
          }
          color: entry.modelData.available === false ? library.theme.soft : library.theme.faint
          font.family: library.theme.ui
          font.pixelSize: Style.font.caption
        }

        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            library.cursor = entry.index;
            library.syncChapterCursor();
            if (entry.modelData.type === "place") library.opened(entry.modelData.id, entry.modelData.chapter, entry.modelData.verse);
            else if (entry.modelData.chapters < 2) library.opened(entry.modelData.id, entry.modelData.first, 0);
            else { library.pane = "chapters"; library.focusGrid(); }
          }
        }
      }
    }
  }

  Text {
    visible: library.rows.length === 0
    anchors.horizontalCenter: list.horizontalCenter
    anchors.top: list.top
    anchors.topMargin: Style.space(40)
    width: list.width - Style.space(24)
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: "No book is called “" + library.query.trim() + "”."
    color: library.theme.muted
    font.family: library.theme.serif
    font.italic: true
    font.pixelSize: Style.font.subtitle + 1
  }

  Rectangle {
    anchors.left: list.right
    anchors.leftMargin: Style.space(18)
    anchors.top: list.top
    anchors.bottom: list.bottom
    width: Math.max(1, Style.spacing.hairline)
    color: library.theme.rule
  }

  // ---- The book under the cursor ---------------------------------------
  Item {
    id: detail
    anchors { left: list.right; right: parent.right; top: list.top; bottom: list.bottom }
    anchors.leftMargin: Style.space(38)
    anchors.rightMargin: library.inset
    visible: library.row !== null

    Caps {
      id: detailEyebrow
      width: parent.width - (detailCover.visible ? detailCover.width + Style.space(16) : 0)
      y: Style.space(4)
      text: library.row ? (library.row.section ? library.row.group + " · " + library.row.section : library.row.group) : ""
      color: library.theme.muted
      font.family: library.theme.ui
    }

    Text {
      id: detailTitle
      anchors.top: detailEyebrow.bottom
      anchors.topMargin: Style.space(6)
      width: parent.width - (detailCover.visible ? detailCover.width + Style.space(16) : 0)
      textFormat: Text.PlainText
      text: library.row ? library.row.name || "" : ""
      color: library.theme.strong
      font.family: library.theme.label
      font.pixelSize: Style.font.display
      font.weight: Font.Medium
      // A long name is set smaller before it is cut short.
      fontSizeMode: Text.HorizontalFit
      minimumPixelSize: Style.font.heading
      elide: Text.ElideRight
    }

    Text {
      id: detailNote
      anchors.top: detailTitle.bottom
      anchors.topMargin: Style.space(4)
      width: parent.width - (detailCover.visible ? detailCover.width + Style.space(16) : 0)
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      text: {
        var data = library.row;
        if (!data) return "";
        var count = data.chapters === 1 ? "One reading part" : data.chapters.toLocaleString(Qt.locale(), "f") + " reading parts";
        return [data.author, data.written, count].filter(function(item) { return item && String(item).length > 0; }).join(" · ");
      }
      color: library.theme.muted
      font.family: library.theme.ui
      font.pixelSize: Style.font.bodySmall
    }

    Image {
      id: detailCover
      visible: !!(library.row && library.row.type === "book" && library.row.cover)
      anchors.right: parent.right
      anchors.top: detailEyebrow.top
      width: Style.space(74)
      height: Style.space(104)
      fillMode: Image.PreserveAspectFit
      source: visible ? Qt.resolvedUrl(library.row.cover) : ""
      asynchronous: true
      cache: true
    }

    GridView {
      id: grid
      anchors { left: parent.left; right: parent.right; top: detailNote.bottom; bottom: gridHint.top }
      anchors.topMargin: Style.space(16)
      anchors.bottomMargin: Style.space(8)
      readonly property int columns: Math.max(4, Math.floor(width / Style.space(46)))
      cellWidth: Math.floor(width / columns)
      cellHeight: Style.space(36)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: library.row ? library.row.chapters : 0

      delegate: Item {
        id: cell

        required property int index
        readonly property int number: (library.row ? library.row.first : 1) + index
        readonly property bool reading: library.row !== null && library.row.id === library.currentBook && number === library.currentChapter
        readonly property bool atCursor: library.pane === "chapters" && index === library.chapterCursor
        readonly property bool read: library.row !== null && library.seen[library.row.id + ":" + number] === true

        width: grid.cellWidth
        height: grid.cellHeight

        Rectangle {
          anchors.fill: parent
          anchors.margins: Style.space(2)
          radius: Style.cornerRadius
          color: cell.reading ? library.theme.accentWash : (cell.atCursor || cellMouse.containsMouse ? library.theme.hover : "transparent")
          border.width: cell.atCursor ? Math.max(1, Style.space(1)) : 0
          border.color: library.theme.accent

          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: cell.number
            color: cell.reading ? library.theme.accent : (cell.read || cell.atCursor ? library.theme.strong : library.theme.soft)
            font.family: library.theme.ui
            font.pixelSize: Style.font.body
            font.bold: cell.reading
          }

          Rectangle {
            visible: cell.read && !cell.reading
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.space(4)
            width: Style.space(8)
            height: Math.max(1, Style.spacing.hairline)
            color: library.theme.muted
          }
        }

        MouseArea {
          id: cellMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: library.openChapter(cell.index)
        }
      }
    }

    Text {
      id: gridHint
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      textFormat: Text.PlainText
      elide: Text.ElideRight
      text: library.pane === "chapters"
        ? "↵ open · type a number · Esc books"
        : (library.row && library.row.chapters > 1 ? "↑↓ book · ↵ its chapters · Esc close" : "↑↓ book · ↵ open · Esc close")
      color: library.theme.faint
      font.family: library.theme.ui
      font.pixelSize: Style.font.caption
    }
  }
}
