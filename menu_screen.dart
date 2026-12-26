import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../org/icons.dart';
import '../org/theme.dart';
import 'menu_controller.dart';

/// Player menu: 10 tiles on a gold / orange background. The layout is drawn on a 1280 x 590 design canvas and scaled to
/// the screen, so every tile keeps its place and proportion on any phone.
class PlayerMenuScreen extends StatelessWidget {
  const PlayerMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = PlayerMenuController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => c.open ? const _MenuView() : const SizedBox.shrink(),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------
// tiles. x / y / w / h = place on the 1280 x 590 canvas. iconW / iconH = icon size, iconRight / iconBottom = distance of
// the icon from the tile edge (negative = the icon is cut by the edge, like in the original design).
// ---------------------------------------------------------------------------------------------------------------------

class _TileDef {
  final String title;
  final String? subtitle;
  final Color color;
  final String icon;
  final double x, y, w, h;
  final double iconW, iconH, iconRight, iconBottom;
  final bool centered;
  final String command;
  const _TileDef({
    required this.title,
    this.subtitle,
    required this.color,
    required this.icon,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.iconW,
    required this.iconH,
    required this.iconRight,
    required this.iconBottom,
    required this.centered,
    required this.command,
  });
}

const List<_TileDef> _tiles = <_TileDef>[
  _TileDef(
    title: 'Character',
    subtitle: 'Your character statistics',
    color: Color(0xFFE3DC5A),
    icon: 'menu_character',
    x: 116, y: 104, w: 251, h: 161,
    iconW: 165, iconH: 165, iconRight: -4, iconBottom: -14,
    centered: false,
    command: kCmdCharacter,
  ),
  _TileDef(
    title: 'Family',
    color: Color(0xFF7ED63A),
    icon: 'menu_family',
    x: 385, y: 104, w: 158, h: 161,
    iconW: 150, iconH: 105, iconRight: 4, iconBottom: 0,
    centered: true,
    command: kCmdFamily,
  ),
  _TileDef(
    title: 'Animations',
    color: Color(0xFFFF6A5C),
    icon: 'menu_anim',
    x: 561, y: 104, w: 250, h: 161,
    iconW: 150, iconH: 150, iconRight: 2, iconBottom: -16,
    centered: false,
    command: kCmdAnimations,
  ),
  _TileDef(
    title: 'Promo code',
    color: Color(0xFF4BA8F0),
    icon: 'menu_promo',
    x: 829, y: 104, w: 159, h: 161,
    iconW: 124, iconH: 124, iconRight: 18, iconBottom: -4,
    centered: true,
    command: kCmdPromo,
  ),
  _TileDef(
    title: 'Report',
    subtitle: 'Ask the admins',
    color: Color(0xFFEDEDED),
    icon: 'menu_report',
    x: 1006, y: 104, w: 159, h: 161,
    iconW: 150, iconH: 150, iconRight: 4, iconBottom: -50,
    centered: true,
    command: kCmdReport,
  ),
  _TileDef(
    title: 'Transport',
    color: Color(0xFFF6A24C),
    icon: 'menu_car',
    x: 116, y: 291, w: 251, h: 259,
    iconW: 270, iconH: 216, iconRight: -46, iconBottom: 14,
    centered: false,
    command: kCmdTransport,
  ),
  _TileDef(
    title: 'Navigator',
    color: Color(0xFF3FD0C0),
    icon: 'menu_nav',
    x: 385, y: 291, w: 158, h: 259,
    iconW: 196, iconH: 196, iconRight: -19, iconBottom: -44,
    centered: true,
    command: kCmdNavigator,
  ),
  _TileDef(
    title: 'Inventory',
    subtitle: 'Store your items here',
    color: Color(0xFFD9895A),
    icon: 'menu_backpack',
    x: 561, y: 291, w: 250, h: 259,
    iconW: 190, iconH: 190, iconRight: -26, iconBottom: -28,
    centered: false,
    command: kCmdInventory,
  ),
  _TileDef(
    title: 'Donate',
    color: Color(0xFFC5EE3A),
    icon: 'menu_donate',
    x: 829, y: 291, w: 159, h: 259,
    iconW: 190, iconH: 165, iconRight: -18, iconBottom: -6,
    centered: true,
    command: kCmdDonate,
  ),
  _TileDef(
    title: 'Settings',
    color: Color(0xFF6C8BFF),
    icon: 'menu_settings',
    x: 1006, y: 291, w: 159, h: 259,
    iconW: 210, iconH: 210, iconRight: -34, iconBottom: -34,
    centered: true,
    command: kCmdSettings,
  ),
];

// ---------------------------------------------------------------------------------------------------------------------

class _MenuView extends StatelessWidget {
  const _MenuView();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final pad = mq.padding;
    final availW = size.width - pad.left - pad.right;
    final availH = size.height - pad.top - pad.bottom;
    final s = math.min(availW / 1280, availH / 590); // design px -> logical px
    final ox = pad.left + (availW - 1280 * s) / 2;
    final oy = pad.top + (availH - 590 * s) / 2;

    final closeSize = math.max(40.0, 38 * s);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _Background(),
          Positioned(
            left: ox + 116 * s,
            top: oy + 22 * s,
            child: Text(
              'PLAYER MENU',
              maxLines: 1,
              style: Ox.b(math.max(18.0, 38 * s), color: const Color(0xFFFFFFFF), w: FontWeight.w700),
            ),
          ),
          Positioned(
            left: ox + 1139 * s - closeSize / 2,
            top: oy + 55 * s - closeSize / 2,
            width: closeSize,
            height: closeSize,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: PlayerMenuController.instance.close,
              child: Center(
                child: Container(
                  width: math.max(30.0, 38 * s),
                  height: math.max(30.0, 38 * s),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFFFFFF),
                    boxShadow: [BoxShadow(color: Color(0x66FFC24A), blurRadius: 12)],
                  ),
                  child: Center(child: OIcon('x', size: math.max(16.0, 22 * s), color: const Color(0xFF2A1405))),
                ),
              ),
            ),
          ),
          for (final t in _tiles)
            Positioned(
              left: ox + t.x * s,
              top: oy + t.y * s,
              width: t.w * s,
              height: t.h * s,
              child: _Tile(def: t, s: s),
            ),
        ],
      ),
    );
  }
}

/// Gold / orange version of the original red background: dark brown edges, a bright orange band, a soft glow.
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A2204), Color(0xFFC9680C), Color(0xFF7A3A06), Color(0xFF3A1A04), Color(0xFF9A4F08)],
          stops: [0.0, 0.3, 0.55, 0.8, 1.0],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.45, -0.7),
            radius: 0.9,
            colors: [Color(0x33FFD36B), Color(0x00FFD36B)],
          ),
        ),
        child: SizedBox.expand(),
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  final _TileDef def;
  final double s;
  const _Tile({required this.def, required this.s});

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.def;
    final s = widget.s;
    final radius = BorderRadius.circular(math.max(5.0, 8 * s));
    final titleSize = math.max(10.5, 18 * s);
    final subSize = math.max(8.5, 11 * s);
    final pad = 13 * s;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () => PlayerMenuController.instance.run(t.command),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 90),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // glass: dark base + a diagonal wash of the tile colour
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(t.color.withOpacity(0.40), const Color(0x59000000)),
                        Color.alphaBlend(t.color.withOpacity(0.10), const Color(0x4D000000)),
                        Color.alphaBlend(t.color.withOpacity(0.22), const Color(0x40000000)),
                      ],
                      stops: const [0.0, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: t.iconRight * s,
                bottom: t.iconBottom * s,
                width: t.iconW * s,
                height: t.iconH * s,
                child: SvgPicture.asset('assets/icons/${t.icon}.svg', fit: BoxFit.contain),
              ),
              Positioned(
                left: pad,
                right: pad,
                top: 14 * s,
                child: Column(
                  crossAxisAlignment: t.centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: t.centered ? TextAlign.center : TextAlign.left,
                      style: Ox.b(titleSize, color: t.color, w: FontWeight.w700, spacing: 0.4),
                    ),
                    if (t.subtitle != null)
                      Padding(
                        padding: EdgeInsets.only(top: 4 * s),
                        child: SizedBox(
                          width: t.centered ? null : t.w * s * 0.5,
                          child: Text(
                            t.subtitle!,
                            maxLines: 2,
                            textAlign: t.centered ? TextAlign.center : TextAlign.left,
                            style: Ox.b(subSize, color: const Color(0xCCFFFFFF)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // border on top of the icon, so a cut icon still ends at a clean edge
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: t.color.withOpacity(0.75), width: math.max(1.0, 1.3 * s)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
