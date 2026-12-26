import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 1 "sdp" = 1/360 of the SHORT side of the screen. This is the unit the old native HUD (@dimen/_30sdp ...)
/// and the old HTML HUD (--s) used, so every size below is written exactly like in the old files.
double sdp(BuildContext context) => MediaQuery.of(context).size.shortestSide / 360.0;

/// CSS blur (box/text-shadow blur radius B -> gaussian sigma B/2) as a Flutter [Shadow.blurRadius]
/// (Flutter turns blurRadius r into sigma r*0.57735+0.5).
double cssBlurToShadow(double cssBlur) => math.max(0.0, (cssBlur / 2.0 - 0.5) / 0.57735);

/// "1234567" -> "1 234 567" (non-breaking spaces, like the old HTML money bar).
String groupThousands(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u00A0');
    b.write(s[i]);
  }
  return b.toString();
}
