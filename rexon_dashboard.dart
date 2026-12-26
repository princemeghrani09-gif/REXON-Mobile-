// =============================================================================
// REXON vehicle dashboard - ENGINE / LIGHTS / speedometer / LOCK / turn signals
// Requires: Flutter >= 3.27, flutter_svg, font family "RexonSans" (same as rexon_dialog.dart)
//
//   native -> Flutter   (MethodChannel "rexon/vehicle")
//     'vehicle:show'    {speed, maxSpeed, fuel, health, mileage, engine, lights, locked, leftSignal, rightSignal}
//     'vehicle:update'  same keys, send only what changed
//     'vehicle:hide'
//   Flutter -> native
//     'vehicleAction'   {action: 'engine' | 'lights' | 'lock' | 'left' | 'right'}
//     'vehicleBounds'   {left, top, right, bottom}  physical px of the dashboard; 0,0,0,0 when hidden
//                       -> let the overlay capture touches inside this rect only
// The server stays the source of truth: buttons only send an action, the UI changes when
// native sends the new state back.
// =============================================================================
library rexon_dashboard;

import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _amber = Color(0xFFFFC62E);
const _red = Color(0xFFFF6B6B);

// ─────────────────────────────── state / bridge ───────────────────────────────

class RexonVehicleController extends ChangeNotifier {
  RexonVehicleController({MethodChannel? channel}) : _ch = channel ?? const MethodChannel('rexon/vehicle') {
    _ch.setMethodCallHandler(_onCall);
  }

  final MethodChannel _ch;
  bool visible = false, engine = false, lights = false, locked = false, leftSignal = false, rightSignal = false;
  double speed = 0, maxSpeed = 240, fuel = 100, health = 100, mileage = 0;

  Future<dynamic> _onCall(MethodCall c) async {
    switch (c.method) {
      case 'vehicle:show':
        apply(c.arguments as Map?);
        setVisible(true);
        break;
      case 'vehicle:update':
        apply(c.arguments as Map?);
        break;
      case 'vehicle:hide':
        setVisible(false);
        break;
    }
    return null;
  }

  void setVisible(bool v) {
    if (visible == v) return;
    visible = v;
    notifyListeners();
  }

  /// Applies any subset of the state keys.
  void apply(Map? m) {
    if (m == null) return;
    double? d(String k) => m[k] is num ? (m[k] as num).toDouble() : null;
    bool? b(String k) => m[k] is bool ? m[k] as bool : (m[k] is num ? (m[k] as num) != 0 : null);
    speed = d('speed') ?? speed;
    maxSpeed = (d('maxSpeed') ?? maxSpeed).clamp(1, 1000).toDouble();
    fuel = d('fuel') ?? fuel;
    health = d('health') ?? health;
    mileage = d('mileage') ?? mileage;
    engine = b('engine') ?? engine;
    lights = b('lights') ?? lights;
    locked = b('locked') ?? locked;
    leftSignal = b('leftSignal') ?? leftSignal;
    rightSignal = b('rightSignal') ?? rightSignal;
    notifyListeners();
  }

  void action(String a) {
    HapticFeedback.selectionClick();
    _ch.invokeMethod('vehicleAction', {'action': a}).catchError((_) => null);
  }

  void sendBounds(List<int> r) {
    _ch
        .invokeMethod('vehicleBounds', {'left': r[0], 'top': r[1], 'right': r[2], 'bottom': r[3]})
        .catchError((_) => null);
  }
}

// ─────────────────────────────── icons (Lucide) ───────────────────────────────

const _icons = <String, String>{
  'power': '<path d="M12 2v10"/><path d="M18.4 6.6a9 9 0 1 1-12.77.04"/>',
  'bulb':
      '<path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/>',
  'lock': '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  'unlock': '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 9.9-1"/>',
  'left': '<path d="m12 19-7-7 7-7"/><path d="M19 12H5"/>',
  'right': '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>',
  'fuel':
      '<line x1="3" x2="15" y1="22" y2="22"/><line x1="4" x2="14" y1="9" y2="9"/><path d="M14 22V4a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v18"/><path d="M14 13h2a2 2 0 0 1 2 2v2a2 2 0 0 0 2 2a2 2 0 0 0 2-2V9.83a2 2 0 0 0-.59-1.42L18 5"/>',
  'wrench':
      '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
  'route': '<circle cx="6" cy="19" r="3"/><path d="M9 19h8.5a3.5 3.5 0 0 0 0-7h-11a3.5 3.5 0 0 1 0-7H15"/><circle cx="18" cy="5" r="3"/>',
};

class _DIco extends StatelessWidget {
  const _DIco(this.name, this.size, this.color);
  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
        'stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">${_icons[name] ?? ''}</svg>',
        width: size,
        height: size,
        theme: SvgTheme(currentColor: color),
      );
}

TextStyle _t(double size, FontWeight w, Color c, {double? ls, double? h}) => TextStyle(
    fontFamily: 'RexonSans',
    fontSize: size,
    fontWeight: w,
    color: c,
    letterSpacing: ls,
    height: h,
    decoration: TextDecoration.none);

// ─────────────────────────────── host (put in the root Stack) ───────────────────────────────

class RexonDashboardHost extends StatefulWidget {
  /// [scale] multiplies the size (1.3 gives bigger touch targets on small phones).
  const RexonDashboardHost({super.key, required this.controller, this.scale = 1.0});
  final RexonVehicleController controller;
  final double scale;

  @override
  State<RexonDashboardHost> createState() => _DashState();
}

class _DashState extends State<RexonDashboardHost> with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final AnimationController _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  String? _last;

  RexonVehicleController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_signals);
    _signals();
  }

  @override
  void dispose() {
    c.removeListener(_signals);
    _blink.dispose();
    super.dispose();
  }

  void _signals() {
    final any = c.leftSignal || c.rightSignal;
    if (any && !_blink.isAnimating) {
      _blink.repeat();
    } else if (!any && _blink.isAnimating) {
      _blink.stop();
      _blink.value = 0;
    }
  }

  void _report() {
    if (!mounted) return;
    var r = [0, 0, 0, 0];
    final ro = _key.currentContext?.findRenderObject();
    if (c.visible && ro is RenderBox && ro.hasSize) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final o = ro.localToGlobal(Offset.zero);
      r = [
        (o.dx * dpr).round(),
        (o.dy * dpr).round(),
        ((o.dx + ro.size.width) * dpr).round(),
        ((o.dy + ro.size.height) * dpr).round(),
      ];
    }
    if (_last != r.toString()) {
      _last = r.toString();
      c.sendBounds(r);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([c, _blink]),
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _report());
        if (!c.visible) return const SizedBox.shrink();
        final mq = MediaQuery.of(context);
        final u = (math.min(mq.size.width, mq.size.height) / 360).clamp(0.7, 1.25).toDouble() * widget.scale;
        final blinkOn = _blink.value < .5;
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.noScaling),
          child: Material(
            type: MaterialType.transparency,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 3 * u + mq.padding.bottom),
                child: Row(
                  key: _key,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 12 * u),
                      child: _DashBtn(u: u, icon: 'power', label: 'ENGINE', lit: true, glow: c.engine, onTap: () => c.action('engine')),
                    ),
                    SizedBox(width: 4 * u),
                    Padding(
                      padding: EdgeInsets.only(bottom: 12 * u),
                      child: _DashBtn(u: u, icon: 'bulb', label: 'LIGHTS', lit: c.lights, glow: c.lights, onTap: () => c.action('lights')),
                    ),
                    SizedBox(width: 3 * u),
                    _Gauge(c: c, u: u),
                    SizedBox(width: 3 * u),
                    Padding(
                      padding: EdgeInsets.only(bottom: 12 * u),
                      child: _DashBtn(
                          u: u,
                          icon: c.locked ? 'lock' : 'unlock',
                          label: 'LOCK',
                          lit: c.locked,
                          glow: false,
                          onTap: () => c.action('lock')),
                    ),
                    SizedBox(width: 4 * u),
                    Padding(
                      padding: EdgeInsets.only(bottom: 12 * u),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _Pill(u: u, icon: 'left', on: c.leftSignal, blinkOn: blinkOn, onTap: () => c.action('left')),
                        SizedBox(height: 3.4 * u),
                        _Pill(u: u, icon: 'right', on: c.rightSignal, blinkOn: blinkOn, onTap: () => c.action('right')),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────── glass / amber styles ───────────────────────────────

BoxDecoration _glass(double u, {bool lit = false, bool glow = false, double radius = 5.5}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius * u),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: lit
            ? const [Color(0xFFFFD95A), Color(0xFFFFB300)]
            : const [Color(0xE64C515D), Color(0xE62D313B)],
      ),
      border: Border.all(color: lit ? const Color(0x66FFFFFF) : const Color(0x1FFFFFFF)),
      boxShadow: [
        BoxShadow(color: const Color(0x59000000), blurRadius: 6 * u, offset: Offset(0, 2 * u)),
        if (glow) BoxShadow(color: _amber.withOpacity(.5), blurRadius: 12 * u),
      ],
    );

class _DashBtn extends StatefulWidget {
  const _DashBtn(
      {required this.u, required this.icon, required this.label, required this.lit, required this.glow, required this.onTap});
  final double u;
  final String icon, label;
  final bool lit, glow;
  final VoidCallback onTap;

  @override
  State<_DashBtn> createState() => _DashBtnState();
}

class _DashBtnState extends State<_DashBtn> {
  var _p = false;

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final fg = widget.lit ? const Color(0xFF1A1200) : Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) => setState(() => _p = false),
      onTapCancel: () => setState(() => _p = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _p ? .94 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          width: 29 * u,
          height: 27 * u,
          decoration: _glass(u, lit: widget.lit, glow: widget.glow),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _DIco(widget.icon, 9.5 * u, fg),
            SizedBox(height: 1.8 * u),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.label, style: _t(5.6 * u, FontWeight.w800, fg, ls: .6)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.u, required this.icon, required this.on, required this.blinkOn, required this.onTap});
  final double u;
  final String icon;
  final bool on, blinkOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lit = on && blinkOn;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 29 * u,
        height: 11.9 * u,
        decoration: _glass(u, radius: 4.5).copyWith(
          border: Border.all(color: on ? _amber.withOpacity(.75) : const Color(0x1FFFFFFF)),
        ),
        child: Center(child: _DIco(icon, 8 * u, lit ? _amber : Colors.white.withOpacity(on ? .35 : .9))),
      ),
    );
  }
}

// ─────────────────────────────── speedometer ───────────────────────────────

class _Gauge extends StatelessWidget {
  const _Gauge({required this.c, required this.u});
  final RexonVehicleController c;
  final double u;

  Widget _stat(String icon, String text, bool warn, Alignment al) {
    final col = warn ? _red : Colors.white.withOpacity(.88);
    return Expanded(
      child: Align(
        alignment: al,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _DIco(icon, 6.6 * u, col),
            SizedBox(width: 2 * u),
            Text(text, style: _t(6.6 * u, FontWeight.w600, col)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cy = 42.6 * u + 2 * u; // arc centre (radius + half stroke)
    final frac = (c.speed / c.maxSpeed).clamp(0.0, 1.0).toDouble();
    final km = c.mileage < 100 ? c.mileage.toStringAsFixed(1) : c.mileage.round().toString();
    return SizedBox(
      width: 108 * u,
      height: cy + 17 * u,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: frac),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        builder: (context, f, _) => Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _GaugePainter(f, u))),
          Positioned(
            left: 0,
            right: 0,
            top: cy - 31 * u,
            child: Center(
              child: Text('${c.speed.round()}',
                  style: _t(34 * u, FontWeight.w700, Colors.white, h: 1.0)
                      .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: cy - 1.5 * u,
            child: Center(child: Text('KM/H', style: _t(5.8 * u, FontWeight.w600, Colors.white.withOpacity(.78), ls: 1))),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: cy + 6.5 * u,
            child: Row(children: [
              _stat('fuel', '${c.fuel.round()}%', c.fuel <= 15, Alignment.centerLeft),
              _stat('wrench', '${c.health.round()}%', c.health <= 30, Alignment.center),
              _stat('route', '$km km', false, Alignment.centerRight),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.frac, this.u);
  final double frac, u;

  static const _start = 170 * math.pi / 180, _sweep = 200 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size s) {
    final r = 42.6 * u, stroke = 4 * u;
    final center = Offset(s.width / 2, r + stroke / 2);
    final rect = Rect.fromCircle(center: center, radius: r);

    Paint line(double w, Color col) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = col;

    // track
    canvas.drawArc(rect, _start, _sweep, false, line(stroke + 1.6 * u, const Color(0x59000000)));
    canvas.drawArc(rect, _start, _sweep, false, line(stroke, const Color(0x2EFFFFFF)));

    // value arc
    if (frac > 0.004) {
      final p = line(stroke, Colors.white)
        ..shader = SweepGradient(
          colors: const [Color(0xFF42E0C8), Color(0xFFFFC62E), Color(0xFFFF5252), Color(0xFFFF5252)],
          stops: const [0, .28, .5556, 1],
          transform: const GradientRotation(_start),
        ).createShader(rect);
      canvas.drawArc(rect, _start, _sweep * frac, false, p);
    }

    // ticks
    const n = 30;
    for (var i = 0; i <= n; i++) {
      final major = i % 5 == 0;
      final a = _start + _sweep * i / n;
      final r2 = r - stroke / 2 - 2.2 * u, r1 = r2 - (major ? 4.6 : 2.6) * u;
      final lit = i / n <= frac;
      canvas.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * r1,
        center + Offset(math.cos(a), math.sin(a)) * r2,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (major ? 1.3 : .9) * u
          ..color = Colors.white.withOpacity(lit ? .95 : .34),
      );
    }

    // end dots
    void dot(double a, Color fill, Color ring) {
      final o = center + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawCircle(o, 3.1 * u, Paint()..color = ring);
      canvas.drawCircle(o, 2 * u, Paint()..color = fill);
    }

    dot(_start, const Color(0xFFD9FFF6), const Color(0xFF42E0C8));
    dot(_start + _sweep, const Color(0xFFFF5252), const Color(0xFFFFB3B3));
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.frac != frac || o.u != u;
}
