// One-off: wrap each screen's Scaffold `body:` in PageBody so content is
// centred and capped at 1240px on Windows desktop/laptop windows.
//
// For each target we locate `body: <anchor>`, find the enclosing `Scaffold(`,
// match its closing paren, and insert `PageBody(child: ...)` around the body
// expression. Targets where another Scaffold argument follows the body are
// skipped (reported) so we never wrap the wrong expression.
import { readFileSync, writeFileSync, existsSync } from "node:fs";

const targets = [
  ["mobile/lib/screens/search/search_screen.dart", "body: RefreshIndicator("],
  ["mobile/lib/screens/auth/login_screen.dart", "body: SafeArea("],
  ["mobile/lib/screens/auth/signup_screen.dart", "body: SafeArea("],
  ["mobile/lib/screens/booking/checkout_screen.dart", "body: _loadingQuote"],
  [
    "mobile/lib/screens/booking/confirmation_screen.dart",
    "body: reservation.when(",
  ],
  ["mobile/lib/screens/contact/contact_screen.dart", "body: hotel == null"],
  ["mobile/lib/screens/hotel/hotel_screen.dart", "body: CustomScrollView("],
  ["mobile/lib/screens/account/bookings_screen.dart", "body: auth == null"],
  [
    "mobile/lib/screens/rooms/room_detail_screen.dart",
    "body: CustomScrollView(",
  ],
  ["mobile/lib/screens/settings/connection_screen.dart", "body: ListView("],
  ["mobile/lib/screens/staff/staff_today_screen.dart", "body: RefreshIndicator("],
  ["mobile/lib/screens/staff/staff_more_screen.dart", "body: ListView("],
  ["mobile/lib/screens/staff/staff_rooms_screen.dart", "body: rooms.when("],
  ["mobile/lib/screens/staff/staff_bookings_screen.dart", "body: Column("],
  ["mobile/lib/screens/staff/staff_payments_screen.dart", "body: Column("],
  ["mobile/lib/screens/staff/staff_booking_screen.dart", "body: _loading"],
];

const OPEN = { "(": ")", "[": "]", "{": "}" };

/** Index of the bracket matching the opener at `start`, quote/comment aware. */
function matchBracket(s, start) {
  const close = OPEN[s[start]];
  let depth = 0;
  let mode = null; // null | "'" | '"' | "line"
  let i = start;
  while (i < s.length) {
    const c = s[i];
    if (mode === "'" || mode === '"') {
      if (c === "\\") {
        i += 2;
        continue;
      }
      if (c === mode) mode = null;
      i++;
      continue;
    }
    if (mode === "line") {
      if (c === "\n") mode = null;
      i++;
      continue;
    }
    if (c === "/" && s[i + 1] === "/") {
      mode = "line";
      i += 2;
      continue;
    }
    if (c === "'" || c === '"') {
      mode = c;
      i++;
      continue;
    }
    if (c === s[start]) depth++;
    else if (c === close) {
      depth--;
      if (depth === 0) return i;
    }
    i++;
  }
  return -1;
}

const scaffoldArgs =
  /^\s*(appBar|bottomNavigationBar|floatingActionButton|drawer|endDrawer|persistentFooterButtons|backgroundColor|extendBody|resizeToAvoidBottomInset|primary|safeArea):/;

for (const [file, anchor] of targets) {
  if (!existsSync(file)) {
    console.log(`SKIP (missing) ${file}`);
    continue;
  }
  const s = readFileSync(file, "utf8");
  const hits = s.split(anchor).length - 1;
  if (hits !== 1) {
    console.log(`SKIP (${hits} anchors) ${file}`);
    continue;
  }
  const idx = s.indexOf(anchor);
  const bodyStart = idx + "body: ".length;

  const sc = s.lastIndexOf("Scaffold(", idx);
  if (sc < 0) {
    console.log(`SKIP (no enclosing Scaffold) ${file}`);
    continue;
  }
  const scaffoldClose = matchBracket(s, sc + "Scaffold".length);
  if (scaffoldClose < 0) {
    console.log(`SKIP (unbalanced Scaffold) ${file}`);
    continue;
  }

  // Another Scaffold argument on the body's own indentation line? Then the
  // body expression does not end at the Scaffold's closing paren.
  const bodyIndent = (s.slice(0, idx).match(/[^\n]*$/) || [""])[0];
  const between = s.slice(bodyStart, scaffoldClose);
  const lines = between.split("\n");
  const bodyLineIndent = (s.slice(0, idx).match(/\n(.*)$/m) || ["", ""])[1];
  const trailingArg = lines.some(
    (line) => line.startsWith(bodyLineIndent) && scaffoldArgs.test(line),
  );
  if (trailingArg) {
    console.log(`SKIP (body not last arg) ${file}`);
    continue;
  }
  void bodyIndent;

  let out = s.slice(0, bodyStart) + "PageBody(child: " + s.slice(bodyStart);
  const inserted = "PageBody(child: ".length;
  out = out.slice(0, scaffoldClose + inserted) + ")" + out.slice(scaffoldClose + inserted);

  const importLine = "import '../../core/widgets/responsive.dart';";
  if (!out.includes("core/widgets/responsive.dart")) {
    const m = out.match(/^import .*;\n/m);
    if (!m) {
      console.log(`SKIP (no import anchor) ${file}`);
      continue;
    }
    out = out.slice(0, m.index) + importLine + "\n" + out.slice(m.index);
  }

  writeFileSync(file, out);
  console.log(`OK   ${file}`);
}
