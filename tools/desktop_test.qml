import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
  id: test
  property var reader

  PanelWindow {
    anchors { left: true; right: true; top: true }
    implicitHeight: 32
    color: "#161616"
    Item { id: host; anchors.fill: parent }
  }

  Component.onCompleted: {
    const component = Qt.createComponent(Quickshell.env("LIBRARY_ENTRY"))
    reader = component.createObject(host, {height: 32, manageIpc: false})
    if (!reader) {
      console.error(component.errorString())
      Qt.quit()
      return
    }
    reader.open()
  }

  IpcHandler {
    target: "libraryTest"
    function ready(): string {
      const r = test.reader
      return r && r.opened && r.stateLoaded && r.translation ? "yes" : "no"
    }
    function renderView(view: string): string {
      const r = test.reader
      if (view === "reader") r.setMode("read")
      else if (view === "library") r.openLibrary(false)
      else if (view === "search") r.openSearch()
      else if (view === "keys") r.setMode("keys")
      else if (view === "fullscreen") { r.toggleFullscreen(true); r.setMode("read"); return r.fullscreen ? "ok" : "failed" }
      else if (view === "dracula") { r.goTo("dracula", 1, 0); return r.translationId === "dracula" ? "ok" : "failed" }
      else if (view === "divine") { r.goTo("divine-comedy", 2, 0); return r.translationId === "divine-comedy" ? "ok" : "failed" }
      else if (view === "quote") { r.goTo("jekyll-hyde", 8, 0); return r.translationId === "jekyll-hyde" ? "ok" : "failed" }
      else if (view === "quote-show") { r.pageView.showVerse(93); return r.pageView.page > 0 ? "ok" : "failed" }
      else if (view === "library-filter") {
        r.setMode("library"); r.libraryView.show(false); r.libraryView.setQuery("dostoevsky")
        return r.libraryView.rows.some(function(row) { return row.type === "book"; }) ? "ok" : "failed"
      }
      else if (view === "search-results") {
        r.setMode("search"); r.searchView.show(); r.searchView.query = "Utterson"; r.searchView.run()
        return r.searchView.results.length > 0 ? "ok" : "failed"
      }
      else if (view === "search-open") {
        r.setMode("search"); r.searchView.show(); r.searchView.query = "Utterson"; r.searchView.run()
        if (!r.searchView.results.length) return "failed"
        r.searchView.open(0)
        return r.mode === "read" && r.selectedVerse > 0 ? "ok" : "failed"
      }
      else return "unknown"
      return "ok"
    }
  }
}
