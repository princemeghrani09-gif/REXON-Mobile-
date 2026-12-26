import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'snow_models.dart';

/// Snow Catcher look (matches assets/snow: deep blue panels with snow caps, white chunky text, gold for "buy / play").
class Sn {
  Sn._();

  static const Color navy = Color(0xFF0A2363);
  static const Color deep = Color(0xFF0E2F7A);
  static const Color mid = Color(0xFF1F55B8);
  static const Color light = Color(0xFF5FB8FF);
  static const Color ice = Color(0xFFBFE7FF);
  static const Color snow = Color(0xFFFFFFFF);
  static const Color gold = Color(0xFFFFC53D);
  static const Color amber = Color(0xFFFF9E00);
  static const Color orange = Color(0xFFF7651E);
  static const Color goldEdge = Color(0xFF8A4B00);
  static const Color red = Color(0xFFFF4D5E);
  static const Color green = Color(0xFF3DDC84);

  static const String head = 'Montserrat';
  static const String num = 'Akrobat';
}

/// Chunky title text: white (or gold) fill over a dark blue outline, like the event logo.
class FrostText extends StatelessWidget {
  final String text;
  final double size;
  final bool gold;
  final Color stroke;
  final TextAlign align;
  final String family;
  final double spacing;
  final Color? fill; // solid fill instead of the white / gold gradient
  const FrostText(this.text,
      {super.key,
      this.size = 18,
      this.gold = false,
      this.fill,
      this.stroke = Sn.navy,
      this.align = TextAlign.center,
      this.family = Sn.head,
      this.spacing = 0.3});

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: family == Sn.num ? FontWeight.w800 : FontWeight.w700,
      letterSpacing: spacing,
      height: 1.1,
      decoration: TextDecoration.none,
    );
    final outline = base.copyWith(
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, size * 0.16)
        ..strokeJoin = StrokeJoin.round
        ..color = stroke,
    );
    Widget face = Text(text, textAlign: align, style: base.copyWith(color: fill ?? Sn.snow));
    if (fill == null) {
      face = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gold
              ? const <Color>[Color(0xFFFFF0A8), Sn.gold, Sn.amber]
              : const <Color>[Sn.snow, Color(0xFFD9F0FF)],
        ).createShader(r),
        child: face,
      );
    }
    return Stack(children: <Widget>[
      Text(text, textAlign: align, style: outline),
      face,
    ]);
  }
}

/// Size of the design canvas the event pages are laid out on (same as the player menu).
const double kSnowW = 1280, kSnowH = 590;

/// The 1280 x 590 design canvas, scaled to fit the screen inside the safe area. Empty parts let touches through.
class SnowCanvas extends StatelessWidget {
  final Widget child;
  const SnowCanvas({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.of(context).padding,
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(width: kSnowW, height: kSnowH, child: child),
        ),
      ),
    );
  }
}

/// Plain body text on the blue panels.
TextStyle snBody(double size, {Color color = Sn.ice, FontWeight w = FontWeight.w600}) => TextStyle(
      fontFamily: 'Montserrat',
      fontSize: size,
      fontWeight: w,
      color: color,
      height: 1.25,
      decoration: TextDecoration.none,
    );

/// Blue frosted panel with a snow cap on top (and small icicles under it when [icicles]).
class FrostPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool icicles;
  final bool glow;
  final double radius;
  const FrostPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.fromLTRB(14, 16, 14, 12),
      this.icicles = false,
      this.glow = false,
      this.radius = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FrostPanelPainter(icicles: icicles, glow: glow, radius: radius),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _FrostPanelPainter extends CustomPainter {
  final bool icicles, glow;
  final double radius;
  _FrostPanelPainter({required this.icicles, required this.glow, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    if (glow) {
      canvas.drawRRect(r.inflate(4), Paint()
        ..color = Sn.gold.withOpacity(0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x55041033));
    canvas.drawRRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF2A62C9), Sn.deep, Color(0xFF0A2468)],
            stops: <double>[0, 0.55, 1],
          ).createShader(Offset.zero & size));
    // inner light edge + dark outer edge
    canvas.drawRRect(r.deflate(3), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Sn.light.withOpacity(0.75));
    canvas.drawRRect(r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = glow ? Sn.gold : Sn.navy);
    // gloss
    final gloss = RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 6, size.width - 12, math.min(size.height * 0.32, 40.0)), Radius.circular(radius - 4));
    canvas.drawRRect(gloss, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Sn.snow.withOpacity(0.16), Sn.snow.withOpacity(0)],
      ).createShader(gloss.outerRect));
    paintSnowCap(canvas, size.width, radius);
    if (icicles) _icicles(canvas, size);
  }

  void _icicles(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Sn.snow, Sn.ice],
      ).createShader(Rect.fromLTWH(0, size.height - 2, size.width, 16));
    final rnd = math.Random(7);
    for (double x = size.width * 0.62; x < size.width - radius; x += 9 + rnd.nextDouble() * 8) {
      final h = 6 + rnd.nextDouble() * 9;
      final path = Path()
        ..moveTo(x - 3.5, size.height - 2)
        ..lineTo(x + 3.5, size.height - 2)
        ..lineTo(x, size.height - 2 + h)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _FrostPanelPainter old) => old.icicles != icicles || old.glow != glow || old.radius != radius;
}

/// White snow along the top edge of a panel / button of width [w].
void paintSnowCap(Canvas canvas, double w, double radius, {double scale = 1}) {
  final path = Path()..moveTo(radius * 0.5, 4 * scale);
  final rnd = math.Random(w.round());
  double x = radius * 0.5;
  while (x < w - radius * 0.5) {
    final step = (14 + rnd.nextDouble() * 16) * scale;
    final nx = math.min(w - radius * 0.5, x + step);
    final up = (6 + rnd.nextDouble() * 7) * scale;
    path.quadraticBezierTo((x + nx) / 2, -up, nx, 4 * scale);
    x = nx;
  }
  // lower edge with soft drips
  double y = 4 * scale;
  path.lineTo(w - radius * 0.5, y + 5 * scale);
  x = w - radius * 0.5;
  while (x > radius * 0.5) {
    final step = (16 + rnd.nextDouble() * 18) * scale;
    final nx = math.max(radius * 0.5, x - step);
    final drop = (4 + rnd.nextDouble() * 7) * scale;
    path.quadraticBezierTo((x + nx) / 2, y + drop + 6 * scale, nx, y + 5 * scale);
    x = nx;
  }
  path.close();
  canvas.drawPath(path.shift(Offset(0, 2 * scale)), Paint()..color = Sn.light.withOpacity(0.55));
  canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Sn.snow, Color(0xFFE3F4FF)],
        ).createShader(Rect.fromLTWH(0, -14 * scale, w, 30 * scale)));
}

/// Shrinks a little while pressed.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.92 : 1,
        duration: const Duration(milliseconds: 90),
        child: Opacity(opacity: enabled ? 1 : 0.55, child: widget.child),
      ),
    );
  }
}

/// A button that is one of the event pictures (play, home, restart, how to play).
class ImgButton extends StatelessWidget {
  final String asset;
  final double width, height;
  final VoidCallback? onTap;
  const ImgButton(this.asset, {super.key, required this.width, required this.height, this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Image.asset(snowAsset(asset), width: width, height: height, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
      );
}

/// Glossy pill button: gold (main actions) or blue with a snow cap.
class FrostButton extends StatelessWidget {
  final String label;
  final String? icon; // assets/snow picture left of the label
  final bool gold;
  final double height;
  final double? width;
  final VoidCallback? onTap;
  const FrostButton(this.label, {super.key, this.icon, this.gold = false, this.height = 42, this.width, this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = FrostText(label, size: height * 0.38, stroke: gold ? Sn.goldEdge : Sn.navy);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Image.asset(snowAsset(icon!), width: height * 0.72, height: height * 0.72, filterQuality: FilterQuality.medium),
          SizedBox(width: height * 0.16),
        ],
        // a fixed width shrinks a long label to fit; without one the button grows with its label
        if (width != null) Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: text)) else text,
      ],
    );
    return Pressable(
      onTap: onTap,
      child: CustomPaint(
        painter: _ButtonPainter(gold: gold),
        child: SizedBox(
          height: height,
          width: width,
          child: Padding(padding: EdgeInsets.symmetric(horizontal: height * 0.42), child: Center(child: content)),
        ),
      ),
    );
  }
}

class _ButtonPainter extends CustomPainter {
  final bool gold;
  _ButtonPainter({required this.gold});

  @override
  void paint(Canvas canvas, Size size) {
    final rad = size.height * 0.34;
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(rad));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = gold ? const Color(0x88663300) : const Color(0x66041033));
    canvas.drawRRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gold
                ? const <Color>[Color(0xFFFFE27A), Sn.amber, Sn.orange]
                : const <Color>[Color(0xFF55A8FF), Sn.mid, Color(0xFF123E96)],
          ).createShader(Offset.zero & size));
    final gloss = RRect.fromRectAndRadius(Rect.fromLTWH(4, 3, size.width - 8, size.height * 0.42), Radius.circular(rad - 3));
    canvas.drawRRect(gloss, Paint()..color = Sn.snow.withOpacity(gold ? 0.28 : 0.2));
    canvas.drawRRect(r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = gold ? Sn.goldEdge : Sn.navy);
    if (!gold) {
      canvas.save();
      canvas.translate(0, -1);
      paintSnowCap(canvas, size.width, rad, scale: size.height / 100);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ButtonPainter old) => old.gold != gold;
}

/// Icon + amount of an event currency (inventory, costs).
class ItemCount extends StatelessWidget {
  final String asset;
  final int count;
  final double size;
  final Color color;
  final String? prefix;
  const ItemCount(this.asset, this.count, {super.key, this.size = 22, this.color = Sn.snow, this.prefix});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Image.asset(snowAsset(asset), width: size, height: size, filterQuality: FilterQuality.medium),
      SizedBox(width: size * 0.22),
      Text('${prefix ?? ''}${_grouped(count)}',
          style: TextStyle(
            fontFamily: Sn.num,
            fontSize: size * 0.82,
            fontWeight: FontWeight.w800,
            color: color,
            decoration: TextDecoration.none,
            shadows: const <Shadow>[Shadow(color: Color(0xCC041033), offset: Offset(0, 1.5), blurRadius: 2)],
          )),
    ]);
  }
}

String _grouped(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

String snGrouped(int n) => _grouped(n);

/// Darkened full-screen layer behind pop-ups; tapping it calls [onTap].
class SnowScrim extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  const SnowScrim({super.key, required this.child, this.onTap, this.color = const Color(0xA6041033)});

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: <Widget>[
      GestureDetector(onTap: onTap, child: Container(color: color)),
      Center(child: child),
    ]);
  }
}
