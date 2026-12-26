import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';

/// The Flutter overlay sits on top of the game. Touches that do NOT land on a `TouchRegion` fall through to the game
/// (so the player can still steer / shoot under your HUD). Wrap buttons, lists, sliders ... in `TouchRegion`.
///
///   TouchRegion(child: GestureDetector(onTap: ..., child: MyButton()))
class TouchRegion extends StatefulWidget {
  final Widget child;
  const TouchRegion({super.key, required this.child});

  @override
  State<TouchRegion> createState() => _TouchRegionState();
}

class _TouchRegionState extends State<TouchRegion> {
  final GlobalKey _key = GlobalKey();
  bool _registered = false;

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void dispose() {
    if (_registered) TouchRegionHost._remove(this);
    super.dispose();
  }

  void _register() {
    _registered = true;
    TouchRegionHost._add(this);
  }

  Rect? _rect() {
    final ro = _key.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return null;
    final topLeft = ro.localToGlobal(Offset.zero);
    return topLeft & ro.size;
  }

  @override
  Widget build(BuildContext context) {
    // re-measure after every layout (the child may move / resize)
    WidgetsBinding.instance.addPostFrameCallback((_) => TouchRegionHost._schedulePush());
    return KeyedSubtree(key: _key, child: widget.child);
  }
}

/// Collects the rectangles of all TouchRegions and sends them to Android (debounced).
class TouchRegionHost extends StatelessWidget {
  final Widget child;
  const TouchRegionHost({super.key, required this.child});

  static final Set<_TouchRegionState> _regions = <_TouchRegionState>{};
  static bool _pushScheduled = false;
  static List<double> _last = const <double>[];

  static void _add(_TouchRegionState s) {
    _regions.add(s);
    _schedulePush();
  }

  static void _remove(_TouchRegionState s) {
    _regions.remove(s);
    _schedulePush();
  }

  static void _schedulePush() {
    if (_pushScheduled) return;
    _pushScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 16), () {
      _pushScheduled = false;
      final dpr = WidgetsBinding.instance.platformDispatcher.views.isNotEmpty
          ? WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio
          : 1.0;
      final flat = <double>[];
      for (final r in _regions) {
        final rect = r._rect();
        if (rect == null) continue;
        // Android wants physical pixels (same space as MotionEvent.getX()).
        flat..add(rect.left * dpr)..add(rect.top * dpr)..add(rect.width * dpr)..add(rect.height * dpr);
      }
      if (_sameList(flat, _last)) return;
      _last = flat;
      GameBridge.instance.setTouchRegions(flat);
    });
  }

  static bool _sameList(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.5) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => child;
}
