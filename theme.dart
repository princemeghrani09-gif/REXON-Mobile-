import 'package:flutter/widgets.dart';

/// Design tokens of the organisation menu. Palette = launcher (gold -> amber -> orange), plus a few supporting colours.
class Ox {
  Ox._();

  // ---- launcher palette (colors.xml: speed / dl_accent / gradient2 / gradient1)
  static const Color gold = Color(0xFFFFC53D);
  static const Color amber = Color(0xFFFF9E00);
  static const Color orange = Color(0xFFF75514);
  static const Color ember = Color(0xFFCE0E03);

  // ---- supporting colours (used sparingly: status, info, danger)
  static const Color teal = Color(0xFF2EE6A6);
  static const Color sky = Color(0xFF58A9FF);
  static const Color rose = Color(0xFFFF4D5E);
  static const Color violet = Color(0xFFB794FF);

  // ---- surfaces (warm black, so gold reads as light)
  static const Color ink = Color(0xFF0A0806);
  static const Color panel = Color(0xFF16110C);
  static const Color panel2 = Color(0xFF211A12);
  static const Color line = Color(0x26FFFFFF);
  static const Color lineSoft = Color(0x14FFFFFF);
  static const Color text = Color(0xFFF8F1E6);
  static const Color mute = Color(0xFFA99D8B);
  static const Color dim = Color(0xFF6E6558);

  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, amber, orange],
  );
  static const LinearGradient brandH = LinearGradient(colors: [gold, amber, orange]);
  static const LinearGradient danger = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B6B), Color(0xFFD7263D)],
  );

  /// Organisation colour (server index `acc`, same 8 choices as before). 0 = launcher gold.
  static const List<Color> accents = [
    Color(0xFFFFC62E),
    Color(0xFF4C8CFF),
    Color(0xFFFF5D63),
    Color(0xFF3DDC97),
    Color(0xFFB36BFF),
    Color(0xFFFF8A3D),
    Color(0xFF2EC4C4),
    Color(0xFFFF6FAE),
  ];
  static Color accent(int i) => accents[(i >= 0 && i < accents.length) ? i : 0];

  // ---- type
  static const String head = 'Akrobat';
  static const String body = 'Montserrat';

  static const TextStyle base = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: text,
    decoration: TextDecoration.none,
    height: 1.25,
  );

  static TextStyle h(double size, {Color color = text, double spacing = 0.4, FontWeight w = FontWeight.w800}) =>
      TextStyle(fontFamily: head, fontSize: size, fontWeight: w, color: color, letterSpacing: spacing, height: 1.05, decoration: TextDecoration.none);

  static TextStyle b(double size, {Color color = text, FontWeight w = FontWeight.w500, double spacing = 0}) =>
      TextStyle(fontFamily: body, fontSize: size, fontWeight: w, color: color, letterSpacing: spacing, height: 1.28, decoration: TextDecoration.none);

  /// small caps label
  static TextStyle label({Color color = mute}) =>
      TextStyle(fontFamily: body, fontSize: 9, fontWeight: FontWeight.w700, color: color, letterSpacing: 1.3, decoration: TextDecoration.none);

  static Color alpha(Color c, double a) => c.withOpacity(a);
}

/// $12,345
String money(num n) => '\$${grouped(n)}';

String grouped(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

/// "5 min ago"
String ago(int t) {
  if (t <= 0) return 'never';
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final d = (now - t) < 0 ? 0 : (now - t);
  if (d < 3600) return '${(d ~/ 60) < 1 ? 1 : d ~/ 60} min ago';
  if (d < 86400) return '${d ~/ 3600} h ago';
  if (d < 86400 * 60) return '${d ~/ 86400} d ago';
  return '${d ~/ 86400 ~/ 30} mo ago';
}

String plural(int n, String w) => '$n $w${n == 1 ? '' : 's'}';

/// Two or three letters for an avatar / emblem.
String initials(String name) {
  final words = name
      .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && (w.length > 2 || w == w.toUpperCase()))
      .toList();
  final s = words.take(3).map((w) => w[0].toUpperCase()).join();
  return s.isEmpty ? '?' : s;
}

/// Same plain-text rule as the server: printable ASCII only, no { } " \ %
String cleanText(String t, [int max = 90]) {
  var s = t.replaceAll(RegExp(r'[^\x20-\x7E]'), ' ').replaceAll(RegExp(r'[{}"\\%]'), ' ').replaceAll(RegExp(r'\s+'), ' ');
  s = s.replaceFirst(RegExp(r'^\s+'), '');
  return s.length > max ? s.substring(0, max) : s;
}
