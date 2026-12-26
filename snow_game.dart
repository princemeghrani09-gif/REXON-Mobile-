import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';
import 'snow_controller.dart';
import 'snow_models.dart';
import 'snow_widgets.dart';

const double _kRunSeconds = 60;
const double _kCountdown = 3;
const int _kLives = 3;

/// Most of each item one run may drop. server/snow_event.pwn rejects a result above its own caps (SNOW_CAP_*), so keep
/// these equal or lower.
const Map<SnowKind, int> _kSpawnCap = <SnowKind, int>{
  SnowKind.gold: 20,
  SnowKind.candy: 8,
  SnowKind.ice: 6,
  SnowKind.diamond: 2,
  SnowKind.gift: 2,
  SnowKind.cocoa: 3,
  SnowKind.bell: 3,
  SnowKind.mitten: 3,
};

/// Pictures for the game painter, decoded once.
class SnowImages {
  SnowImages._();
  static final Map<String, ui.Image> _cache = <String, ui.Image>{};
  static Future<void>? _loading;

  static ui.Image? get(String name) => _cache[name];

  static Future<void> load() => _loading ??= _loadAll();

  static Future<void> _loadAll() async {
    final names = <String>{for (final d in kSnowItems) d.asset, 'sc_basket'};
    for (final n in names) {
      try {
        final data = await rootBundle.load(snowAsset(n));
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _cache[n] = frame.image;
      } catch (_) {
        // missing picture: the painter draws a plain dot instead
      }
    }
  }
}

class _Drop {
  final SnowItemDef def;
  final double size, sway;
  double x, y, vy, rot, vr, phase;
  bool dead = false;
  _Drop(this.def,
      {required this.size,
      required this.x,
      required this.y,
      required this.vy,
      required this.rot,
      required this.vr,
      required this.phase,
      required this.sway});
}

class _Pop {
  final TextPainter fill, stroke;
  final double x;
  double y, t = 0;
  _Pop(this.fill, this.stroke, this.x, this.y);
}

class _Spark {
  double x, y, vx, vy, t = 0;
  final double life, r;
  final Color color;
  _Spark({required this.x, required this.y, required this.vx, required this.vy, required this.life, required this.r, required this.color});
}

class _BgFlake {
  double x, y;
  final double r, speed, drift, phase, a;
  _BgFlake(this.x, this.y, this.r, this.speed, this.drift, this.phase, this.a);
}

/// One Snow Catcher run: 3 s countdown, 60 s of falling items, a basket the player drags, 3 lives.
class SnowGame extends StatefulWidget {
  const SnowGame({super.key});

  @override
  State<SnowGame> createState() => _SnowGameState();
}

class _SnowGameState extends State<SnowGame> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final math.Random _rnd = math.Random();
  Duration _last = Duration.zero;

  Size _size = Size.zero;
  double _u = 1; // one design pixel (the screen is 590 design pixels high)

  double _clock = 0; // seconds since the countdown started
  double _timeLeft = _kRunSeconds;
  double _played = 0;
  int _lives = _kLives, _score = 0, _caught = 0;
  final Map<String, int> _got = <String, int>{};
  final Map<SnowKind, int> _spawned = <SnowKind, int>{};
  double _bellT = 0, _mittenT = 0;
  double _spawnIn = 0.3;
  double _shake = 0, _flash = 0;
  double _bx = -1, _target = -1, _bw = 0;
  bool _over = false, _quitAsk = false, _newBest = false;
  int _prevBest = 0;
  int _hudSig = 0;

  final List<_Drop> _drops = <_Drop>[];
  final List<_Pop> _pops = <_Pop>[];
  final List<_Spark> _sparks = <_Spark>[];
  final List<_BgFlake> _bg = <_BgFlake>[];
  final Map<String, List<TextPainter>> _big = <String, List<TextPainter>>{};

  @override
  void initState() {
    super.initState();
    _prevBest = SnowController.instance.best;
    SnowController.instance.gameBackHook = _onBack;
    SnowImages.load().then((_) {
      if (mounted) _frame.value++;
    });
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    if (SnowController.instance.gameBackHook == _onBack) SnowController.instance.gameBackHook = null;
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  /// Android back during a run: first press asks, second press resumes. After game over it leaves (returns false).
  bool _onBack() {
    if (_over) return false;
    setState(() => _quitAsk = !_quitAsk);
    return true;
  }

  bool get _running => !_over && !_quitAsk;
  double get _progress => ((_clock - _kCountdown) / _kRunSeconds).clamp(0.0, 1.0).toDouble();
  double get _basketGoalW => (_mittenT > 0 ? 330.0 : 230.0) * _u;
  double get _basketH => _bw * 0.5;
  double get _basketTop => _size.height - 8 * _u - _basketH;
  double _dx(_Drop d) => d.x + math.sin(d.phase) * d.sway;

  // ------------------------------------------------------------------------------------------------------------ loop

  void _tick(Duration elapsed) {
    double dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || _size.isEmpty) return;
    if (dt > 0.05) dt = 0.05;
    if (GameBridge.instance.paused.value) return; // game pause menu / map on top
    _updateBg(dt);
    _updateFx(dt);
    if (_running) _step(dt);
    _frame.value++;
    final sig = Object.hash(_score, _lives, _timeLeft.ceil(), _bellT.ceil(), _mittenT.ceil(), _over, _quitAsk);
    if (sig != _hudSig) {
      _hudSig = sig;
      setState(() {});
    }
  }

  void _step(double dt) {
    _clock += dt;
    if (_bx < 0) {
      _bx = _size.width / 2;
      _target = _bx;
    }
    _bw += (_basketGoalW - _bw) * math.min(1.0, dt * 10);
    final half = _bw / 2;
    _target = _target.clamp(half, _size.width - half).toDouble();
    _bx += (_target - _bx) * math.min(1.0, dt * 22);
    if (_clock < _kCountdown) return;

    _played += dt;
    _timeLeft -= dt;
    if (_bellT > 0) _bellT = math.max(0.0, _bellT - dt);
    if (_mittenT > 0) _mittenT = math.max(0.0, _mittenT - dt);

    _spawnIn -= dt;
    if (_spawnIn <= 0) {
      _spawn();
      _spawnIn = (0.62 - 0.32 * _progress) * (0.75 + _rnd.nextDouble() * 0.5);
    }

    final rim = _basketTop + _basketH * 0.18;
    for (final d in _drops) {
      d.y += d.vy * dt;
      d.phase += dt * 2.2;
      d.rot += d.vr * dt;
      final x = _dx(d);
      if (d.y >= rim - d.size * 0.2 && d.y <= rim + _basketH * 0.45 && (x - _bx).abs() < _bw * 0.44) {
        d.dead = true;
        _catch(d, x);
        if (_over) break;
      } else if (d.y - d.size > _size.height) {
        d.dead = true;
      }
    }
    _drops.removeWhere((d) => d.dead);
    if (!_over && _timeLeft <= 0) {
      _timeLeft = 0;
      _end();
    }
  }

  void _spawn() {
    final p = _progress;
    final weights = <double>[];
    double total = 0;
    for (final d in kSnowItems) {
      double w = d.weight;
      final cap = _kSpawnCap[d.kind];
      if (cap != null && (_spawned[d.kind] ?? 0) >= cap) w = 0;
      if (d.kind == SnowKind.bomb) w *= 1 + p * 1.3; // more bombs near the end
      if (d.kind == SnowKind.bell && _bellT > 0) w = 0;
      if (d.kind == SnowKind.mitten && _mittenT > 0) w = 0;
      if (d.kind == SnowKind.cocoa && _timeLeft > 40) w *= 0.25;
      weights.add(w);
      total += w;
    }
    double r = _rnd.nextDouble() * total;
    int i = 0;
    for (; i < weights.length - 1; i++) {
      r -= weights[i];
      if (r <= 0) break;
    }
    final def = kSnowItems[i];
    _spawned[def.kind] = (_spawned[def.kind] ?? 0) + 1;
    final size = 70 * _u * def.size;
    final flake = def.kind == SnowKind.flake || def.kind == SnowKind.gold;
    _drops.add(_Drop(
      def,
      size: size,
      x: size + _rnd.nextDouble() * (_size.width - size * 2),
      y: -size,
      vy: (150 + 175 * p) * _u * (0.85 + _rnd.nextDouble() * 0.3) * (def.kind == SnowKind.bomb ? 1.1 : 1.0),
      rot: _rnd.nextDouble() * math.pi * 2,
      vr: flake ? (_rnd.nextDouble() - 0.5) * 2.4 : (_rnd.nextDouble() - 0.5) * 0.8,
      phase: _rnd.nextDouble() * math.pi * 2,
      sway: flake ? (10 + _rnd.nextDouble() * 18) * _u : 4 * _u,
    ));
  }

  void _catch(_Drop d, double x) {
    final def = d.def;
    final y = _basketTop;
    switch (def.kind) {
      case SnowKind.bomb:
        _lives -= 1;
        _shake = 0.45;
        _flash = 1;
        _popText('-1 LIFE', Sn.red, x, y);
        _burst(x, y, Sn.red, 20);
        if (_lives <= 0) {
          _lives = 0;
          _end();
        }
      case SnowKind.cocoa:
        _timeLeft += 5;
        _popText('+5 SEC', Sn.green, x, y);
        _burst(x, y, Sn.gold, 14);
      case SnowKind.bell:
        _bellT = 8;
        _popText('DOUBLE POINTS', Sn.gold, x, y);
        _burst(x, y, Sn.gold, 16);
      case SnowKind.mitten:
        _mittenT = 8;
        _popText('BIG BASKET', Sn.light, x, y);
        _burst(x, y, Sn.snow, 16);
      default:
        final pts = def.points * (_bellT > 0 ? 2 : 1);
        _score += pts;
        _caught += 1;
        _got[def.currency] = (_got[def.currency] ?? 0) + def.amount;
        final plain = def.kind == SnowKind.flake;
        _popText('+$pts', plain ? Sn.snow : Sn.gold, x, y);
        _burst(x, y, plain ? Sn.ice : Sn.gold, def.points >= 8 ? 18 : 8);
    }
  }

  void _end() {
    if (_over) return;
    _over = true;
    _quitAsk = false;
    _newBest = _score > 0 && _score > _prevBest;
    SnowController.instance.finishRun(
        SnowRunStats(score: _score, caught: _caught, seconds: _played.round(), got: Map<String, int>.from(_got)));
    setState(() {});
  }

  void _updateFx(double dt) {
    for (final s in _sparks) {
      s.t += dt;
      s.vy += 620 * _u * dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
    }
    _sparks.removeWhere((s) => s.t >= s.life);
    for (final p in _pops) {
      p.t += dt;
      p.y -= 70 * _u * dt;
    }
    _pops.removeWhere((p) => p.t >= 0.9);
    if (_shake > 0) _shake = math.max(0.0, _shake - dt);
    if (_flash > 0) _flash = math.max(0.0, _flash - dt * 2.4);
  }

  void _updateBg(double dt) {
    if (_bg.isEmpty) {
      for (var i = 0; i < 46; i++) {
        final far = _rnd.nextDouble();
        _bg.add(_BgFlake(
          _rnd.nextDouble() * _size.width,
          _rnd.nextDouble() * _size.height,
          (1.2 + far * 2.6) * _u,
          (22 + far * 50) * _u,
          (6 + _rnd.nextDouble() * 14) * _u,
          _rnd.nextDouble() * math.pi * 2,
          0.35 + far * 0.5,
        ));
      }
    }
    for (final f in _bg) {
      f.y += f.speed * dt;
      f.x += math.sin(_clock * 0.8 + f.phase) * f.drift * dt;
      if (f.y > _size.height + 6) {
        f.y = -6;
        f.x = _rnd.nextDouble() * _size.width;
      }
    }
  }

  void _popText(String text, Color color, double x, double y) {
    final size = (text.startsWith('+') && text.length <= 4 ? 36.0 : 26.0) * _u;
    _pops.add(_Pop(_tp(text, size, color, false), _tp(text, size, Sn.navy, true), x, y));
    if (_pops.length > 12) _pops.removeAt(0);
  }

  void _burst(double x, double y, Color c, int n) {
    for (var i = 0; i < n; i++) {
      final a = -math.pi * (0.1 + 0.8 * _rnd.nextDouble());
      final sp = (140 + _rnd.nextDouble() * 240) * _u;
      _sparks.add(_Spark(
        x: x,
        y: y,
        vx: math.cos(a) * sp,
        vy: math.sin(a) * sp,
        life: 0.45 + _rnd.nextDouble() * 0.35,
        r: (2.5 + _rnd.nextDouble() * 3.5) * _u,
        color: c,
      ));
    }
    if (_sparks.length > 160) _sparks.removeRange(0, _sparks.length - 160);
  }

  TextPainter _tp(String text, double size, Color color, bool stroke) {
    final style = TextStyle(
      fontFamily: Sn.num,
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.5,
      color: stroke ? null : color,
      foreground: stroke
          ? (Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = size * 0.17
            ..strokeJoin = StrokeJoin.round
            ..color = color)
          : null,
    );
    return TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
  }

  // ------------------------------------------------------------------------------------------------------------ paint

  void _paint(Canvas canvas, Size size) {
    final bgPaint = Paint();
    for (final f in _bg) {
      bgPaint.color = Color.fromRGBO(255, 255, 255, f.a);
      canvas.drawCircle(Offset(f.x, f.y), f.r, bgPaint);
    }

    canvas.save();
    if (_shake > 0) {
      final m = _shake * 16 * _u;
      canvas.translate((_rnd.nextDouble() - 0.5) * m, (_rnd.nextDouble() - 0.5) * m);
    }
    for (final d in _drops) {
      final x = _dx(d);
      _glow(canvas, d, x);
      _img(canvas, d.def.asset, x, d.y, d.size, d.size, rot: d.rot);
    }
    if (_bw > 0 && _bx >= 0) {
      final h = _basketH;
      final top = _basketTop;
      canvas.drawOval(Rect.fromCenter(center: Offset(_bx, top + h * 0.96), width: _bw * 0.92, height: h * 0.2),
          Paint()..color = const Color(0x66041033));
      if (_mittenT > 0 || _bellT > 0) {
        final c = _bellT > 0 ? Sn.gold : Sn.light;
        final r = _bw * 0.62;
        final center = Offset(_bx, top + h * 0.5);
        canvas.drawCircle(center, r,
            Paint()..shader = ui.Gradient.radial(center, r, <Color>[c.withOpacity(0.45), c.withOpacity(0)]));
      }
      _img(canvas, 'sc_basket', _bx, top + h / 2, _bw, h);
    }
    canvas.restore();

    final sp = Paint();
    for (final s in _sparks) {
      final a = (1 - s.t / s.life).clamp(0.0, 1.0).toDouble();
      sp.color = s.color.withOpacity(a);
      canvas.drawCircle(Offset(s.x, s.y), s.r * (0.6 + 0.4 * a), sp);
    }
    for (final p in _pops) {
      final a = p.t < 0.6 ? 1.0 : (1 - (p.t - 0.6) / 0.3).clamp(0.0, 1.0).toDouble();
      final o = Offset(p.x - p.fill.width / 2, p.y - p.fill.height);
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, a));
      p.stroke.paint(canvas, o);
      p.fill.paint(canvas, o);
      canvas.restore();
    }

    if (!_over && _clock < _kCountdown + 0.7) _paintCountdown(canvas, size);

    if (_flash > 0) {
      final rect = Offset.zero & size;
      canvas.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.radial(rect.center, size.width * 0.62,
                <Color>[const Color(0x00FF2030), Color.fromRGBO(255, 32, 48, 0.55 * _flash)], <double>[0.5, 1]));
    }
  }

  void _paintCountdown(Canvas canvas, Size size) {
    final String label;
    final double frac;
    if (_clock < _kCountdown) {
      final left = _kCountdown - _clock;
      final n = left.ceil();
      label = '$n';
      frac = 1 - (left - (n - 1));
    } else {
      label = 'GO!';
      frac = (_clock - _kCountdown) / 0.7;
    }
    final tps = _big.putIfAbsent(label, () {
      final s = 150 * _u;
      return <TextPainter>[_tp(label, s, Sn.navy, true), _tp(label, s, label == 'GO!' ? Sn.gold : Sn.snow, false)];
    });
    final scale = 1.35 - 0.35 * Curves.easeOutBack.transform(frac.clamp(0.0, 1.0).toDouble());
    final alpha = frac > 0.75 ? ((1 - frac) * 4).clamp(0.0, 1.0).toDouble() : 1.0;
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    canvas.translate(size.width / 2, size.height * 0.45);
    canvas.scale(scale);
    final o = Offset(-tps[1].width / 2, -tps[1].height / 2);
    tps[0].paint(canvas, o);
    tps[1].paint(canvas, o);
    canvas.restore();

    if (_clock < _kCountdown) {
      final hint = _big.putIfAbsent('#hint', () {
        const t = 'Drag anywhere to move the basket';
        final s = 26 * _u;
        return <TextPainter>[_tp(t, s, Sn.navy, true), _tp(t, s, Sn.ice, false)];
      });
      final o2 = Offset(size.width / 2 - hint[1].width / 2, size.height * 0.45 + 100 * _u);
      hint[0].paint(canvas, o2);
      hint[1].paint(canvas, o2);
    }
  }

  void _glow(Canvas c, _Drop d, double x) {
    final Color? col = switch (d.def.kind) {
      SnowKind.gold || SnowKind.bell || SnowKind.gift => Sn.gold,
      SnowKind.diamond || SnowKind.ice => Sn.light,
      SnowKind.bomb => Sn.red,
      SnowKind.cocoa || SnowKind.mitten || SnowKind.candy => Sn.orange,
      _ => null,
    };
    if (col == null) return;
    final bomb = d.def.kind == SnowKind.bomb;
    final r = d.size * (bomb ? 0.95 : 0.85);
    final pulse = 0.7 + 0.3 * math.sin(d.phase * (bomb ? 5 : 3));
    final center = Offset(x, d.y);
    c.drawCircle(center, r,
        Paint()..shader = ui.Gradient.radial(center, r, <Color>[col.withOpacity((bomb ? 0.75 : 0.5) * pulse), col.withOpacity(0)]));
  }

  void _img(Canvas c, String name, double cx, double cy, double w, double h, {double rot = 0}) {
    final img = SnowImages.get(name);
    c.save();
    c.translate(cx, cy);
    if (rot != 0) c.rotate(rot);
    final dst = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    if (img != null) {
      c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst,
          Paint()..filterQuality = FilterQuality.medium);
    } else {
      c.drawOval(dst.deflate(w * 0.15), Paint()..color = Sn.ice);
    }
    c.restore();
  }

  // ------------------------------------------------------------------------------------------------------------ UI

  void _askQuit() => setState(() => _quitAsk = true);

  void _resume() => setState(() => _quitAsk = false);

  static String _fmtTime(double t) {
    final s = t.ceil();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      if (size != _size) {
        final first = _size.isEmpty;
        _size = size;
        _u = size.height / kSnowH;
        _big.clear();
        if (first) _bw = 230 * _u;
        _bx = -1;
      }
      final u = _u;
      final c = SnowController.instance;
      return Stack(fit: StackFit.expand, children: <Widget>[
        Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _target = e.localPosition.dx,
          onPointerMove: (e) => _target = e.localPosition.dx,
          child: RepaintBoundary(child: CustomPaint(painter: _GamePainter(this))),
        ),
        Positioned(
          left: pad.left + 12 * u,
          top: 8 * u,
          child: _HudPanel('sc_panel_lives${_lives.clamp(0, 3)}', w: 226 * u, h: 113 * u),
        ),
        Positioned(
          left: pad.left + 246 * u,
          top: 8 * u,
          child: _HudPanel('sc_panel_score', w: 226 * u, h: 113 * u, value: snGrouped(_score), gold: _bellT > 0),
        ),
        Positioned(
          right: pad.right + 112 * u,
          top: 4 * u,
          child: _HudPanel('sc_panel_time', w: 246 * u, h: 123 * u, value: _fmtTime(_timeLeft), warn: !_over && _timeLeft <= 10),
        ),
        Positioned(
          right: pad.right + 16 * u,
          top: 16 * u,
          child: ImgButton('sc_btn_home', width: 86 * u, height: 86 * u, onTap: _over ? null : _askQuit),
        ),
        Positioned(
          left: pad.left + 14 * u,
          top: 128 * u,
          child: _PowerUps(bell: _bellT, mitten: _mittenT, u: u),
        ),
        if (_quitAsk) _QuitPanel(onResume: _resume, onLeave: c.leaveRun),
        if (_over)
          _GameOver(
            score: _score,
            best: math.max(_prevBest, _score),
            newBest: _newBest,
            got: _got,
            status: c.runStatus,
            saved: c.runSaved || c.practice,
            starting: c.starting,
            onHome: () => c.showPage(SnowPage.hub),
            onRestart: c.requestStart,
            onShop: () => c.showPage(SnowPage.shop),
          ),
      ]);
    });
  }
}

class _GamePainter extends CustomPainter {
  final _SnowGameState g;
  _GamePainter(this.g) : super(repaint: g._frame);

  @override
  void paint(Canvas canvas, Size size) => g._paint(canvas, size);

  @override
  bool shouldRepaint(covariant _GamePainter old) => old.g != g;
}

/// One of the event's HUD pictures (lives / score / time) with the value written in its empty part.
class _HudPanel extends StatelessWidget {
  final String asset;
  final double w, h;
  final String? value;
  final bool warn, gold;
  const _HudPanel(this.asset, {required this.w, required this.h, this.value, this.warn = false, this.gold = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      height: h,
      child: Stack(children: <Widget>[
        Positioned.fill(
          child: Image.asset(snowAsset(asset), fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium),
        ),
        if (value != null)
          Positioned(
            left: w * 0.41,
            right: w * 0.08,
            top: h * 0.47,
            bottom: h * 0.14,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: FrostText(value!, size: h * 0.34, family: Sn.num, gold: gold, fill: warn ? const Color(0xFFFF8A8A) : null),
            ),
          ),
      ]),
    );
  }
}

/// Active power-ups (bell = double points, mitten = big basket) with the seconds left.
class _PowerUps extends StatelessWidget {
  final double bell, mitten, u;
  const _PowerUps({required this.bell, required this.mitten, required this.u});

  Widget _chip(String asset, String label, double t, Color c) {
    return Container(
      margin: EdgeInsets.only(right: 10 * u),
      padding: EdgeInsets.fromLTRB(6 * u, 4 * u, 14 * u, 4 * u),
      decoration: BoxDecoration(
        color: const Color(0xD90A2363),
        borderRadius: BorderRadius.circular(26 * u),
        border: Border.all(color: c, width: 2.5 * u),
        boxShadow: <BoxShadow>[BoxShadow(color: c.withOpacity(0.45), blurRadius: 12 * u)],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
        Image.asset(snowAsset(asset), width: 42 * u, height: 42 * u),
        SizedBox(width: 6 * u),
        FrostText(label, size: 20 * u, family: Sn.num),
        SizedBox(width: 8 * u),
        FrostText('${t.ceil()}s', size: 20 * u, family: Sn.num, gold: true),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      if (bell > 0) _chip('sc_bell', 'x2 POINTS', bell, Sn.gold),
      if (mitten > 0) _chip('sc_mitten', 'BIG BASKET', mitten, Sn.light),
    ]);
  }
}

class _QuitPanel extends StatelessWidget {
  final VoidCallback onResume, onLeave;
  const _QuitPanel({required this.onResume, required this.onLeave});

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: <Widget>[
      GestureDetector(onTap: onResume, child: Container(color: const Color(0xA6041033))),
      SnowCanvas(
        child: Center(
          child: SizedBox(
            width: 520,
            child: FrostPanel(
              icicles: true,
              padding: const EdgeInsets.fromLTRB(28, 30, 28, 26),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                const FrostText('LEAVE THE RUN?', size: 34, gold: true),
                const SizedBox(height: 10),
                Text('Everything you caught in this run will be lost.', textAlign: TextAlign.center, style: snBody(17)),
                const SizedBox(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                  FrostButton('LEAVE', height: 56, width: 170, onTap: onLeave),
                  const SizedBox(width: 20),
                  FrostButton('KEEP PLAYING', gold: true, height: 56, width: 240, onTap: onResume),
                ]),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _GameOver extends StatelessWidget {
  final int score, best;
  final bool newBest, saved, starting;
  final Map<String, int> got;
  final String status;
  final VoidCallback onHome, onRestart, onShop;
  const _GameOver({
    required this.score,
    required this.best,
    required this.newBest,
    required this.got,
    required this.status,
    required this.saved,
    required this.starting,
    required this.onHome,
    required this.onRestart,
    required this.onShop,
  });

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      for (final cur in kSnowCurrencies)
        if ((got[cur.key] ?? 0) > 0) ItemCount(cur.asset, got[cur.key]!, size: 34, prefix: '+'),
    ];
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(opacity: t.clamp(0.0, 1.0).toDouble(), child: child),
      child: Stack(fit: StackFit.expand, children: <Widget>[
        Container(color: const Color(0xB3041033)),
        SnowCanvas(
          child: Stack(children: <Widget>[
            Positioned(
              left: 340,
              top: 186,
              width: 600,
              height: 276,
              child: FrostPanel(
                icicles: true,
                padding: const EdgeInsets.fromLTRB(26, 44, 26, 16),
                child: Column(children: <Widget>[
                  Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
                    Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                      Text('SCORE', style: snBody(15, color: Sn.light, w: FontWeight.w700)),
                      FrostText(snGrouped(score), size: 54, family: Sn.num, gold: true),
                    ]),
                    Container(width: 2, height: 58, margin: const EdgeInsets.symmetric(horizontal: 34), color: const Color(0x555FB8FF)),
                    Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                      Text(newBest ? 'NEW BEST!' : 'BEST', style: snBody(15, color: newBest ? Sn.gold : Sn.light, w: FontWeight.w700)),
                      FrostText(snGrouped(best), size: 40, family: Sn.num),
                    ]),
                  ]),
                  const SizedBox(height: 14),
                  Text('YOU CAUGHT', style: snBody(13, color: Sn.light, w: FontWeight.w700)),
                  const SizedBox(height: 6),
                  if (items.isEmpty)
                    Text('Nothing caught this time - try again!', style: snBody(16))
                  else
                    Wrap(spacing: 22, runSpacing: 8, alignment: WrapAlignment.center, children: items),
                  const Spacer(),
                  Text(status,
                      textAlign: TextAlign.center,
                      style: snBody(14, color: saved ? const Color(0xFF8CF5B8) : Sn.ice, w: FontWeight.w700)),
                ]),
              ),
            ),
            Positioned(
              left: 440,
              top: 18,
              width: 400,
              height: 200,
              child: IgnorePointer(child: Image.asset(snowAsset('sc_banner_over'), fit: BoxFit.contain)),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 480,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                ImgButton('sc_btn_home', width: 92, height: 92, onTap: onHome),
                const SizedBox(width: 22),
                ImgButton('sc_btn_restart', width: 92, height: 92, onTap: starting ? null : onRestart),
                const SizedBox(width: 22),
                FrostButton('REWARD SHOP', icon: 'sc_gift', gold: true, height: 70, onTap: onShop),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
