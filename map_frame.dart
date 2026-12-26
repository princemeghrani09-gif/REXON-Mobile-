import 'dart:async';

import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';
import '../hud/hud_metrics.dart';
import '../menu/menu_controller.dart';
import '../org/icons.dart';
import '../org/theme.dart';
import '../widgets/touch_region.dart';

/// true = show the frame on EVERY game pause screen (stats, brief ...), false = only on the map.
/// Use true if the frame does not appear on the map (the map detection is in gamesettings / SAMP.isMapOpen).
const bool kMapFrameOnAllPauseScreens = false;

/// Frame around the game's own map. The map picture itself is drawn by the game and stays untouched in the middle (touches
/// there go to the game: drag, zoom). The frame covers the edges, where the stock buttons are, and has its own buttons.
///
///   map opened  -> SAMP polls the game (isMapOpen) -> FlutterUiManager.setMapOpen -> bridge.mapOpen -> this frame
///   close       -> GameBridge.closeMap -> SAMP.closeGameMap (the Back key goes to the game)
class MapFrame extends StatefulWidget {
  const MapFrame({super.key});

  @override
  State<MapFrame> createState() => _MapFrameState();
}

class _MapFrameState extends State<MapFrame> {
  bool _show = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    final b = GameBridge.instance;
    b.paused.addListener(_check);
    b.mapOpen.addListener(_check);
    _check();
  }

  @override
  void dispose() {
    final b = GameBridge.instance;
    b.paused.removeListener(_check);
    b.mapOpen.removeListener(_check);
    _hideTimer?.cancel();
    super.dispose();
  }

  /// The game's pause / map flags can flip several times while its menu opens. The frame appears at once, but it only goes
  /// away after the flags have been "off" for 700 ms, so it does not blink.
  void _check() {
    final b = GameBridge.instance;
    final want = b.paused.value && (b.mapOpen.value || kMapFrameOnAllPauseScreens);
    if (want) {
      _hideTimer?.cancel();
      _hideTimer = null;
      if (!_show) setState(() => _show = true);
    } else if (_show && _hideTimer == null) {
      _hideTimer = Timer(const Duration(milliseconds: 700), () {
        _hideTimer = null;
        if (mounted) setState(() => _show = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) => _show ? const _MapFrameView() : const SizedBox.shrink();
}

const Color _barTop = Color(0xF2301606);
const Color _barBottom = Color(0xF2150A04);

class _MapFrameView extends StatelessWidget {
  const _MapFrameView();

  void _closeThen(VoidCallback after) {
    GameBridge.instance.closeMap();
    Future<void>.delayed(const Duration(milliseconds: 450), after); // the game needs a moment to close its menu
  }

  @override
  Widget build(BuildContext context) {
    final s = sdp(context);
    final pad = MediaQuery.of(context).padding;
    final topH = 42 * s, bottomH = 42 * s, sideW = 10 * s;
    final top = pad.top + topH, bottom = pad.bottom + bottomH, left = pad.left + sideW, right = pad.right + sideW;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ---- top bar
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top,
          child: TouchRegion(
            child: Container(
              padding: EdgeInsets.fromLTRB(pad.left + 14 * s, pad.top, pad.right + 10 * s, 0),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_barTop, _barBottom]),
                border: Border(bottom: BorderSide(color: Color(0x66FFB23E), width: 1.2)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28 * s,
                    height: 28 * s,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x59FFC24A), Color(0x1AFFC24A)]),
                      border: Border.all(color: const Color(0x66FFC24A)),
                    ),
                    child: OIcon('flag', size: 15 * s, color: Ox.gold),
                  ),
                  SizedBox(width: 10 * s),
                  Text('MAP', maxLines: 1, style: Ox.h(18 * s, color: const Color(0xFFFFF4DC), spacing: 0.6)),
                  SizedBox(width: 10 * s),
                  Text('SAN ANDREAS', maxLines: 1, style: Ox.b(10 * s, color: const Color(0x99FFFFFF), spacing: 0.8)),
                  const Spacer(),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: GameBridge.instance.closeMap,
                    child: SizedBox(
                      width: 40 * s,
                      height: 40 * s,
                      child: Center(
                        child: Container(
                          width: 30 * s,
                          height: 30 * s,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFFFFFF),
                            boxShadow: [BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 2))],
                          ),
                          child: Center(child: OIcon('x', size: 16 * s, color: const Color(0xFF222222))),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // ---- bottom bar with two buttons
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: bottom,
          child: TouchRegion(
            child: Container(
              padding: EdgeInsets.only(bottom: pad.bottom),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_barBottom, _barTop]),
                border: Border(top: BorderSide(color: Color(0x66FFB23E), width: 1.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _FrameButton(label: 'NAVIGATOR', icon: 'flag', main: true, s: s, onTap: () => _closeThen(() => GameBridge.instance.command('/gps'))),
                  SizedBox(width: 12 * s),
                  _FrameButton(label: 'PLAYER MENU', icon: 'layers', main: false, s: s, onTap: () => _closeThen(PlayerMenuController.instance.openMenu)),
                ],
              ),
            ),
          ),
        ),
        // ---- side bars
        Positioned(left: 0, top: top, bottom: bottom, width: left, child: const TouchRegion(child: ColoredBox(color: _barBottom))),
        Positioned(right: 0, top: top, bottom: bottom, width: right, child: const TouchRegion(child: ColoredBox(color: _barBottom))),
        // ---- thin gold line around the map picture (no touches)
        Positioned(
          left: left,
          right: right,
          top: top,
          bottom: bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0x99FFB23E), width: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FrameButton extends StatefulWidget {
  final String label, icon;
  final bool main;
  final double s;
  final VoidCallback onTap;
  const _FrameButton({required this.label, required this.icon, required this.main, required this.s, required this.onTap});

  @override
  State<_FrameButton> createState() => _FrameButtonState();
}

class _FrameButtonState extends State<_FrameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final main = widget.main;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: Opacity(
        opacity: _down ? 0.7 : 1,
        child: Container(
          height: 30 * s,
          padding: EdgeInsets.symmetric(horizontal: 16 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8 * s),
            gradient: main
                ? const LinearGradient(colors: [Color(0xFFFF922B), Color(0xFFE8590C)])
                : const LinearGradient(colors: [Color(0x1AFFFFFF), Color(0x1AFFFFFF)]),
            border: Border.all(color: main ? const Color(0x59FFFFFF) : const Color(0x40FFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OIcon(widget.icon, size: 14 * s, color: main ? const Color(0xFFFFFFFF) : Ox.gold),
              SizedBox(width: 7 * s),
              Text(widget.label, maxLines: 1, style: Ox.b(10.5 * s, color: main ? const Color(0xFFFFFFFF) : const Color(0xFFF3EBDC), w: FontWeight.w700, spacing: 0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
