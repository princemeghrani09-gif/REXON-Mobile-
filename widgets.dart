import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'theme.dart';
import 'ui.dart';

// =====================================================================================================================
// shapes
// =====================================================================================================================

/// Rectangle with chamfered (cut) corners. Used for panels: the signature shape of this menu.
Path chamferPath(Size s, double cut, {bool tl = false, bool tr = true, bool br = false, bool bl = true}) {
  final w = s.width, h = s.height;
  final p = Path();
  p.moveTo(tl ? cut : 0, 0);
  p.lineTo(tr ? w - cut : w, 0);
  if (tr) p.lineTo(w, cut);
  p.lineTo(w, br ? h - cut : h);
  if (br) p.lineTo(w - cut, h);
  p.lineTo(bl ? cut : 0, h);
  if (bl) p.lineTo(0, h - cut);
  p.lineTo(0, tl ? cut : 0);
  if (tl) p.lineTo(cut, 0);
  p.close();
  return p;
}

Path shieldPath(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(w * .5, 0)
    ..lineTo(w, h * .15)
    ..lineTo(w, h * .6)
    ..quadraticBezierTo(w, h * .86, w * .5, h)
    ..quadraticBezierTo(0, h * .86, 0, h * .6)
    ..lineTo(0, h * .15)
    ..close();
}

Path starPath(Offset c, double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final rad = i.isEven ? r : r * .45;
    final a = -math.pi / 2 + i * math.pi / 5;
    final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
    if (i == 0) {
      p.moveTo(pt.dx, pt.dy);
    } else {
      p.lineTo(pt.dx, pt.dy);
    }
  }
  p.close();
  return p;
}

// =====================================================================================================================
// panel
// =====================================================================================================================

class OPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double cut;
  final Color? glow;
  final bool strong;
  const OPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.cut = 12,
    this.glow,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PanelPainter(cut, glow, strong),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _PanelPainter extends CustomPainter {
  final double cut;
  final Color? glow;
  final bool strong;
  _PanelPainter(this.cut, this.glow, this.strong);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = chamferPath(size, cut);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(strong ? 0xF2291F13 : 0xE61F180F),
            Color(strong ? 0xF2171109 : 0xE6130E09),
          ],
        ).createShader(rect),
    );
    if (glow != null) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.9, -1.1),
            radius: 1.1,
            colors: [glow!.withOpacity(.20), glow!.withOpacity(0)],
          ).createShader(rect),
      );
      canvas.restore();
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Ox.gold.withOpacity(.55), const Color(0x22FFFFFF), const Color(0x12FFFFFF)],
          stops: const [0, .35, 1],
        ).createShader(rect),
    );
    // little gold tab on the top-left corner
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, 26, 2.4), const Radius.circular(1.2)),
      Paint()..shader = Ox.brandH.createShader(Rect.fromLTWH(0, 0, 26, 2.4)),
    );
  }

  @override
  bool shouldRepaint(covariant _PanelPainter o) => o.cut != cut || o.glow != glow || o.strong != strong;
}

// =====================================================================================================================
// pressable + buttons
// =====================================================================================================================

class Pressable extends StatefulWidget {
  final Widget Function(BuildContext context, bool down) builder;
  final VoidCallback? onTap;
  final double pressedScale;
  const Pressable({super.key, required this.builder, this.onTap, this.pressedScale = .965});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final child = AnimatedScale(
      scale: (_down && widget.onTap != null) ? widget.pressedScale : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: widget.builder(context, _down),
    );
    if (widget.onTap == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: child,
    );
  }
}

enum OKind { primary, ghost, danger, soft }

class OButton extends StatelessWidget {
  final String label;
  final String? icon;
  final VoidCallback? onTap;
  final OKind kind;
  final bool compact;
  final bool expand;
  const OButton(
    this.label, {
    super.key,
    this.icon,
    this.onTap,
    this.kind = OKind.ghost,
    this.compact = false,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Pressable(
      onTap: onTap,
      builder: (context, down) {
        Color fg;
        BoxDecoration deco;
        final radius = BorderRadius.circular(compact ? 9 : 11);
        if (!enabled) {
          fg = Ox.dim;
          deco = BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: radius, border: Border.all(color: Ox.lineSoft));
        } else {
          switch (kind) {
            case OKind.primary:
              fg = const Color(0xFF1B1100);
              deco = BoxDecoration(
                gradient: Ox.brandH,
                borderRadius: radius,
                boxShadow: [BoxShadow(color: Ox.amber.withOpacity(down ? .15 : .38), blurRadius: 14, offset: const Offset(0, 4))],
              );
              break;
            case OKind.danger:
              fg = const Color(0xFFFFE3E6);
              deco = BoxDecoration(
                gradient: Ox.danger,
                borderRadius: radius,
                boxShadow: [BoxShadow(color: Ox.rose.withOpacity(.3), blurRadius: 12, offset: const Offset(0, 3))],
              );
              break;
            case OKind.soft:
              fg = Ox.gold;
              deco = BoxDecoration(color: Ox.gold.withOpacity(.13), borderRadius: radius, border: Border.all(color: Ox.gold.withOpacity(.35)));
              break;
            case OKind.ghost:
              fg = Ox.text;
              deco = BoxDecoration(color: const Color(0x12FFFFFF), borderRadius: radius, border: Border.all(color: Ox.line));
              break;
          }
        }
        return Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 11 : 16, vertical: compact ? 7 : 10),
          decoration: deco,
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[OIcon(icon!, size: compact ? 14 : 16, color: fg), SizedBox(width: compact ? 6 : 8)],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ox.b(compact ? 10 : 11, color: fg, w: FontWeight.w700, spacing: .8),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Round icon-only button (close, refresh, ...)
class OIconButton extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  const OIconButton(this.icon, {super.key, this.onTap, this.size = 34, this.color = Ox.text});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      builder: (context, down) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: down ? const Color(0x26FFFFFF) : const Color(0x12FFFFFF),
          border: Border.all(color: Ox.line),
        ),
        alignment: Alignment.center,
        child: OIcon(icon, size: size * .5, color: color),
      ),
    );
  }
}

class OChip extends StatelessWidget {
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback? onTap;
  const OChip(this.label, {super.key, this.sub, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      builder: (context, down) => AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? Ox.gold.withOpacity(.18) : const Color(0x10FFFFFF),
          border: Border.all(color: selected ? Ox.gold : Ox.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: Ox.b(11, w: FontWeight.w700, color: selected ? Ox.gold : Ox.text)),
            if (sub != null) ...[const SizedBox(width: 6), Text(sub!, style: Ox.b(9.5, color: Ox.mute))],
          ],
        ),
      ),
    );
  }
}

class OToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const OToggle({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final locked = onChanged == null;
    return Opacity(
      opacity: locked ? .38 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: locked ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          width: 40,
          height: 23,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: value ? Ox.brandH : null,
            color: value ? null : const Color(0x2AFFFFFF),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? const Color(0xFF1B1100) : const Color(0xFFD9D0C2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OPill extends StatelessWidget {
  final String text;
  final Color color;
  const OPill(this.text, {super.key, this.color = Ox.mute});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color.withOpacity(.14),
        border: Border.all(color: color.withOpacity(.4)),
      ),
      child: Text(text.toUpperCase(), style: Ox.b(8.5, color: color, w: FontWeight.w700, spacing: .8)),
    );
  }
}

/// Segmented control.
class OSeg extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const OSeg({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x14000000),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Ox.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  gradient: i == index ? Ox.brandH : null,
                ),
                child: Text(
                  labels[i].toUpperCase(),
                  style: Ox.b(9.5, w: FontWeight.w700, spacing: .8, color: i == index ? const Color(0xFF1B1100) : Ox.mute),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// identity: avatar, insignia, emblem
// =====================================================================================================================

Color hueColor(String name, {double l = .5}) {
  var n = 0;
  for (final c in name.codeUnits) {
    n = (n * 31 + c) % 360;
  }
  return HSLColor.fromAHSL(1, n.toDouble(), .58, l).toColor();
}

class OAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool duty;
  final bool online;
  const OAvatar(this.name, {super.key, this.size = 38, this.duty = false, this.online = false});

  @override
  Widget build(BuildContext context) {
    final c = hueColor(name, l: .46);
    final inner = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [hueColor(name, l: .58), hueColor(name, l: .3)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(initials(name), style: Ox.h(size * .36, color: const Color(0xFFFFFFFF), spacing: .5)),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              padding: EdgeInsets.all(duty ? 2.2 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: duty ? Ox.brand : null,
                boxShadow: duty ? [BoxShadow(color: Ox.amber.withOpacity(.45), blurRadius: 10)] : null,
              ),
              child: Container(
                padding: EdgeInsets.all(duty ? 1.4 : 0),
                decoration: BoxDecoration(shape: BoxShape.circle, color: duty ? Ox.ink : c.withOpacity(0)),
                child: inner,
              ),
            ),
          ),
          if (online)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: size * .3,
                height: size * .3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Ox.teal,
                  border: Border.all(color: Ox.ink, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rank insignia: chevrons (1-5) + stars for every further 5 ranks. Rank 1 = one chevron, rank 15 = five chevrons + two stars.
class OInsignia extends StatelessWidget {
  final int rank;
  final double size;
  final Color accent;
  const OInsignia(this.rank, {super.key, this.size = 40, this.accent = Ox.gold});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * .86,
      height: size,
      child: CustomPaint(painter: _InsigniaPainter(rank, accent)),
    );
  }
}

class _InsigniaPainter extends CustomPainter {
  final int rank;
  final Color accent;
  _InsigniaPainter(this.rank, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final plate = shieldPath(size);
    canvas.drawPath(
      plate,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF30251A), Color(0xFF15100A)],
        ).createShader(rect),
    );
    canvas.drawPath(
      plate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.1, w * .045)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent, accent.withOpacity(.3)],
        ).createShader(rect),
    );
    if (rank <= 0) return;

    final chevrons = ((rank - 1) % 5) + 1;
    final stars = (rank - 1) ~/ 5;
    final stroke = math.max(1.6, w * .1);
    final gap = h * .1;
    final chevH = h * .085;
    final total = (chevrons - 1) * gap + chevH;
    final starsH = stars > 0 ? h * .17 : 0.0;
    final blockH = total + starsH;
    var y = (h * .58 - blockH / 2) + starsH;

    if (stars > 0) {
      final r = w * .085;
      final totalW = stars * 2 * r + (stars - 1) * r * .6;
      var x = (w - totalW) / 2 + r;
      final sy = y - starsH + r * 1.1;
      for (var i = 0; i < stars; i++) {
        canvas.drawPath(starPath(Offset(x, sy), r), Paint()..color = Ox.gold);
        x += r * 2.6;
      }
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(accent, const Color(0xFFFFFFFF), .35)!, accent],
      ).createShader(rect);
    for (var i = 0; i < chevrons; i++) {
      final p = Path()
        ..moveTo(w * .24, y)
        ..lineTo(w * .5, y + chevH)
        ..lineTo(w * .76, y);
      canvas.drawPath(p, paint);
      y += gap;
    }
  }

  @override
  bool shouldRepaint(covariant _InsigniaPainter o) => o.rank != rank || o.accent != accent;
}

/// Organisation emblem: shield filled with the org colour + initials.
class OEmblem extends StatelessWidget {
  final String name;
  final Color accent;
  final double size;
  const OEmblem(this.name, {super.key, this.accent = Ox.gold, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * .88,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _EmblemPainter(accent))),
          Padding(
            padding: EdgeInsets.only(bottom: size * .06),
            child: Text(initials(name), style: Ox.h(size * .3, color: const Color(0xFF1B1100), spacing: .5)),
          ),
        ],
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  final Color accent;
  _EmblemPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shieldPath(size);
    canvas.drawShadow(path, accent.withOpacity(.8), 6, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(accent, const Color(0xFFFFFFFF), .45)!, accent, Color.lerp(accent, const Color(0xFF000000), .25)!],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x66FFFFFF),
    );
    final inner = Path()
      ..addPath(
        shieldPath(Size(size.width * .8, size.height * .8)),
        Offset(size.width * .1, size.height * .1),
      );
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x40000000),
    );
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter o) => o.accent != accent;
}

// =====================================================================================================================
// small layout helpers
// =====================================================================================================================

class OSection extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const OSection(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Row(
        children: [
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 6, height: 6, decoration: const BoxDecoration(gradient: Ox.brand)),
          ),
          const SizedBox(width: 9),
          Text(title.toUpperCase(), style: Ox.label()),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 1, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Ox.line, Color(0x00FFFFFF)])))),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}

class OCardTitle extends StatelessWidget {
  final String icon;
  final String title;
  final Widget? trailing;
  const OCardTitle(this.icon, this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Ox.gold.withOpacity(.14), border: Border.all(color: Ox.gold.withOpacity(.35))),
            alignment: Alignment.center,
            child: OIcon(icon, size: 15, color: Ox.gold),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(title.toUpperCase(), style: Ox.h(13.5, spacing: .9))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class OEmpty extends StatelessWidget {
  final String text;
  final String icon;
  const OEmpty(this.text, {super.key, this.icon = 'info'});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 10),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OIcon(icon, size: 24, color: Ox.dim),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: Ox.b(11, color: Ox.mute)),
          ],
        ),
      ),
    );
  }
}

/// Two columns on wide screens, stacked on narrow ones.
class OSplit extends StatelessWidget {
  final Widget left, right;
  final int flexL, flexR;
  final double gap;
  const OSplit({super.key, required this.left, required this.right, this.flexL = 1, this.flexR = 1, this.gap = 12});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 560) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: flexL, child: left),
              SizedBox(width: gap),
              Expanded(flex: flexR, child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [left, SizedBox(height: gap), right],
        );
      },
    );
  }
}

class OStatTile extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;
  const OStatTile({super.key, required this.icon, required this.label, required this.value, this.color = Ox.gold});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0x0DFFFFFF),
        border: Border.all(color: Ox.lineSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(.15), border: Border.all(color: color.withOpacity(.4))),
            alignment: Alignment.center,
            child: OIcon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.label()),
                const SizedBox(height: 3),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.h(19)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// text input
// =====================================================================================================================

class _CleanFormatter extends TextInputFormatter {
  final int max;
  _CleanFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = cleanText(newValue.text, max);
    if (t == newValue.text) return newValue;
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

/// Real text input (system keyboard). Prefer [OField] in forms: it opens [OrgUi.edit] at the top of the screen so the
/// keyboard never covers what you type (the game window does not resize for the keyboard).
class OTextInput extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLength;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  const OTextInput({
    super.key,
    required this.controller,
    this.hint = '',
    this.maxLength = 90,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<OTextInput> createState() => _OTextInputState();
}

class _OTextInputState extends State<OTextInput> {
  final FocusNode _focus = FocusNode();
  final GlobalKey<EditableTextState> _key = GlobalKey<EditableTextState>();

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focus.requestFocus();
        _key.currentState?.requestKeyboard();
      });
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Ox.b(13, w: FontWeight.w600);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _focus.requestFocus();
        _key.currentState?.requestKeyboard();
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (context, v, _) => v.text.isEmpty
                ? Text(widget.hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(13, color: Ox.dim))
                : const SizedBox.shrink(),
          ),
          EditableText(
            key: _key,
            controller: widget.controller,
            focusNode: _focus,
            style: style,
            cursorColor: Ox.gold,
            backgroundCursorColor: Ox.mute,
            selectionColor: Ox.gold.withOpacity(.35),
            cursorWidth: 2,
            cursorRadius: const Radius.circular(1),
            maxLines: widget.maxLines,
            minLines: 1,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            inputFormatters: [_CleanFormatter(widget.maxLength)],
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
          ),
        ],
      ),
    );
  }
}

/// A form field that looks like an input; tapping it opens the edit dialog.
class OField extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final int max;
  final bool multiline;
  final bool enabled;
  final ValueChanged<String> onChanged;
  const OField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint = 'Tap to edit',
    this.max = 90,
    this.multiline = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label.toUpperCase(), style: Ox.label())),
        Pressable(
          pressedScale: .99,
          onTap: !enabled
              ? null
              : () async {
                  final r = await OrgUi.instance.edit(label, value, max: max, hint: hint, multiline: multiline);
                  if (r != null) onChanged(r);
                },
          builder: (context, down) => Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: multiline ? 62 : 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: const Color(0x30000000),
              border: Border.all(color: down ? Ox.gold : Ox.line),
            ),
            child: Row(
              crossAxisAlignment: multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? hint : value,
                    maxLines: multiline ? 4 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ox.b(12.5, w: FontWeight.w600, color: value.isEmpty ? Ox.dim : (enabled ? Ox.text : Ox.mute)),
                  ),
                ),
                if (enabled) ...[const SizedBox(width: 8), const OIcon('pencil', size: 14, color: Ox.mute)],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================================================================================
// hold to confirm + keypad
// =====================================================================================================================

/// Dangerous action: the player has to HOLD the button (so a stray tap can never remove a member or wipe the ranks).
class HoldButton extends StatefulWidget {
  final String label;
  final String? icon;
  final VoidCallback onConfirm;
  final Duration hold;
  final bool enabled;
  const HoldButton({
    super.key,
    required this.label,
    required this.onConfirm,
    this.icon,
    this.hold = const Duration(milliseconds: 1100),
    this.enabled = true,
  });

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.hold)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        widget.onConfirm();
        _c.reset();
      }
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.enabled;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => _c.forward() : null,
      onTapUp: on ? (_) => _c.reverse() : null,
      onTapCancel: on ? () => _c.reverse() : null,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: on ? Ox.rose.withOpacity(.12) : const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: on ? Ox.rose.withOpacity(.55) : Ox.lineSoft),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _c.value,
                        heightFactor: 1,
                        child: Container(color: Ox.rose.withOpacity(.55)),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.icon != null) ...[OIcon(widget.icon!, size: 15, color: on ? Ox.rose : Ox.dim), const SizedBox(width: 8)],
                      Text(
                        (_c.value > 0 ? 'Keep holding...' : widget.label).toUpperCase(),
                        style: Ox.b(10.5, w: FontWeight.w700, spacing: .8, color: on ? const Color(0xFFFFD9DD) : Ox.dim),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// On-screen number pad (no system keyboard needed for amounts).
class OKeypad extends StatelessWidget {
  final ValueChanged<int> onDigit;
  final VoidCallback onClear;
  final VoidCallback onBack;
  const OKeypad({super.key, required this.onDigit, required this.onClear, required this.onBack});

  Widget _key(String label, VoidCallback tap, {String? icon, bool accent = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Pressable(
          onTap: tap,
          pressedScale: .94,
          builder: (context, down) => Container(
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: down ? Ox.gold.withOpacity(.22) : const Color(0x12FFFFFF),
              border: Border.all(color: down ? Ox.gold : Ox.lineSoft),
            ),
            alignment: Alignment.center,
            child: icon != null
                ? OIcon(icon, size: 17, color: accent ? Ox.gold : Ox.text)
                : Text(label, style: Ox.h(18, color: accent ? Ox.gold : Ox.text)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> k) => Row(children: k);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([_key('1', () => onDigit(1)), _key('2', () => onDigit(2)), _key('3', () => onDigit(3))]),
        row([_key('4', () => onDigit(4)), _key('5', () => onDigit(5)), _key('6', () => onDigit(6))]),
        row([_key('7', () => onDigit(7)), _key('8', () => onDigit(8)), _key('9', () => onDigit(9))]),
        row([_key('C', onClear, accent: true), _key('0', () => onDigit(0)), _key('', onBack, icon: 'chevron_left', accent: true)]),
      ],
    );
  }
}
