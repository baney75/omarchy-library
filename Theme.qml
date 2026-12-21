import QtQuick
import qs.Commons
import qs.Commons as Commons

// The Library palette follows the shell's light/dark setting. In Omarchy
// mode all surfaces and interactive states derive from the live theme.
QtObject {
  id: theme

  property QtObject bar: null
  property bool followTheme: false
  readonly property color shellPaper: Commons.Color.popups.background
  readonly property color shellInk: bar && bar.foreground !== undefined && bar.foreground.a > 0
    ? bar.foreground : Commons.Color.popups.text
  readonly property bool dark: Util.luminance(shellPaper) < 0.4

  readonly property color paper: followTheme ? shellPaper : dark ? "#181b20" : "#ffffff"
  readonly property color themeInk: !followTheme ? (dark ? "#f0f3f9" : "#191e27")
    : contrast(shellInk, paper) >= 4.5 ? shellInk : Commons.Color.popups.text
  readonly property color strong: themeInk
  readonly property color ink: floor(Util.mix(themeInk, paper, 0.09), 7)
  readonly property color soft: tone(8)
  readonly property color muted: followTheme ? tone(5.8) : dark ? "#b3bdcc" : "#586170"
  readonly property color faint: tone(4.8)
  readonly property color rule: followTheme ? Util.mix(paper, themeInk, 0.16) : dark ? "#363d48" : "#dde1e6"
  readonly property color edge: followTheme ? Util.mix(paper, themeInk, 0.38) : dark ? "#69788e" : "#a5afbf"
  readonly property color raised: followTheme ? Util.mix(paper, themeInk, 0.055) : dark ? "#21262e" : "#f5f7fa"

  // Monochrome themes use weight, outlines and underlines for emphasis.
  readonly property color accent: !followTheme ? (dark ? "#9cbaff" : "#224fca")
    : hasChroma(Commons.Color.accent) ? floor(Commons.Color.accent, 5) : themeInk
  readonly property color selection: followTheme ? Util.mix(paper, accent, dark ? 0.15 : 0.09)
    : dark ? "#293859" : "#eaf0ff"
  readonly property color hover: followTheme ? Util.mix(paper, accent, 0.07) : dark ? "#222c40" : "#f4f7ff"
  readonly property color button: followTheme ? accent : dark ? "#335ecd" : "#214bc3"
  readonly property color buttonText: followTheme ? paper : "#ffffff"

  // Keep the bar's icon font separate from the proportional interface.
  readonly property string ui: "sans-serif"
  readonly property string icons: Style.font.resolvedFamily
  property string serif: ui
  readonly property int radius: Style.space(8)
  readonly property int smallRadius: Style.space(6)
  readonly property int hairline: Math.max(1, Style.spacing.hairline)
  readonly property int caption: Style.font.body
  readonly property int body: Style.font.subtitle + 1
  readonly property int heading: Style.font.heading
  readonly property int title: Style.font.displayLarge

  function inset(width, limit) {
    return Math.max(Style.space(width < Style.space(580) ? 14 : 24), Math.round((width - Style.space(limit)) / 2));
  }

  // ---- The script of the translation being read -----------------------
  // Literata sets Latin and Cyrillic. Every other script gets a serif of its
  // own from the fonts the system carries, with the size and leading that
  // script needs: Devanagari and Bengali hang from a headline and stack
  // marks above and below it, Arabic carries its vowels over and under the
  // line, and Nastaliq runs downhill and wants the most room of all. `serif`
  // stays the face of the reader's own words; `text` is the face of
  // the book and its references.
  property string language: "en"
  readonly property var scripts: ({
    zh: { families: ["Noto Serif CJK SC", "Noto Serif CJK TC", "Source Han Serif SC"], scale: 1.0, leading: 1.1, spread: 1.0, plain: true },
    hi: { families: ["Noto Serif Devanagari", "Noto Sans Devanagari"], scale: 1.02, leading: 1.14, spread: 0.96, plain: true },
    bn: { families: ["Noto Serif Bengali", "Noto Sans Bengali"], scale: 1.02, leading: 1.14, spread: 0.96, plain: true },
    ar: { families: ["Noto Naskh Arabic", "Amiri", "Noto Sans Arabic"], scale: 1.2, leading: 1.16, spread: 0.8, plain: true, rtl: true },
    ur: { families: ["Noto Nastaliq Urdu", "Noto Naskh Arabic", "Noto Sans Arabic"], labels: ["Noto Naskh Arabic", "Noto Sans Arabic"],
      scale: 1.04, leading: 1.5, spread: 0.92, plain: true, rtl: true }
  })
  readonly property var script: scripts[language] || null
  readonly property var installed: Qt.fontFamilies()
  // The first of a script's faces that is installed; with none, the reader's
  // serif, and the system finds the glyphs where it can.
  readonly property string text: {
    var wanted = script ? script.families : [];
    for (var i = 0; i < wanted.length; i++) if (installed.indexOf(wanted[i]) >= 0) return wanted[i];
    return serif;
  }
  // Book names and references in the chrome, where a line has only the room
  // of a line: Nastaliq is too tall for that, so Urdu's labels are in Naskh.
  readonly property string label: {
    var wanted = script && script.labels ? script.labels : [];
    for (var i = 0; i < wanted.length; i++) if (installed.indexOf(wanted[i]) >= 0) return wanted[i];
    return text;
  }
  // The text's size and leading against Literata's.
  readonly property real scale: script ? script.scale : 1
  readonly property real leading: script ? script.leading : 1
  // The same for a line whose height is a share of the font's own, as in
  // the splash and the share card: these faces already carry tall lines,
  // so most want less added than Literata, not more.
  readonly property real spread: script && script.spread ? script.spread : 1
  // A script with no italic and no capitals is never slanted or letterspaced:
  // a slant is not its emphasis, and spacing pulls joined letters apart.
  readonly property bool plain: script ? script.plain === true : false
  readonly property bool rtl: script ? script.rtl === true : false

  readonly property var highlighters: ["#e5c07b", "#98c379", "#61afef", "#c678dd", "#e06c75", "#d19a66"]

  function hasChroma(color) {
    return Math.max(color.r, color.g, color.b) - Math.min(color.r, color.g, color.b) > 0.08;
  }

  function contrast(a, b) {
    var la = Util.luminance(a), lb = Util.luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
  }

  // `color` as it is where it clears `ratio` on the paper, and where it does
  // not, moved toward full ink until it does.
  function floor(color, ratio) {
    var wanted = Qt.color(color);
    if (contrast(wanted, paper) >= ratio) return wanted;
    var low = 0, high = 1;
    for (var i = 0; i < 12; i++) {
      var middle = (low + high) / 2;
      if (contrast(Util.mix(wanted, themeInk, middle), paper) >= ratio) high = middle;
      else low = middle;
    }
    return Util.mix(wanted, themeInk, high);
  }

  // The quietest mix of ink into paper that still reaches `ratio`.
  function tone(ratio) {
    var low = 0, high = 1;
    for (var i = 0; i < 12; i++) {
      var middle = (low + high) / 2;
      if (contrast(Util.mix(themeInk, paper, middle), paper) >= ratio) low = middle;
      else high = middle;
    }
    return Util.mix(themeInk, paper, low);
  }

  function highlighter(index) {
    return highlighters[index - 1] || accent;
  }

  // A highlighter laid on the paper: solid, so rich text can paint it.
  function highlightFill(index) {
    return Util.mix(paper, Qt.color(highlighter(index)), dark ? 0.30 : 0.38);
  }

  function hex(color) {
    function part(value) {
      var text = Math.round(Math.max(0, Math.min(1, value)) * 255).toString(16);
      return text.length < 2 ? "0" + text : text;
    }
    return "#" + part(color.r) + part(color.g) + part(color.b);
  }
}
