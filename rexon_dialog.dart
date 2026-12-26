// =============================================================================
// REXON dialog (Flutter)
// Requires: Flutter >= 3.27, flutter_svg ^2.0.10, font family "RexonSans"
//           (Montserrat 500/600/700 in pubspec.yaml).
//
//   native -> Flutter : MethodChannel "rexon/dialog"
//        'dialog:show'   {id, style, title, text, btn1, btn2}
//        'dialog:hide'   null
//        'dialog:back'   null            (Android back button, optional)
//        'dialog:config' {brand, primaryRight, scale, ...}  (optional)
//   Flutter -> native :
//        'dialogResponse' {id, button, listitem, inputtext}  (button 1 = positive, 0 = negative)
//        'dialogVisible'  bool           (use it to enable/disable touch capture)
// =============================================================================
library rexon_dialog;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

// ─────────────────────────────── models & config ───────────────────────────────

enum DialogStyle { msgbox, input, list, password, tablist, tablistHeaders }

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

class RexonDialogData {
  const RexonDialogData({
    required this.id,
    required this.style,
    this.title = '',
    this.text = '',
    this.btn1 = '',
    this.btn2 = '',
  });

  final int id;
  final DialogStyle style;
  final String title, text, btn1, btn2;

  factory RexonDialogData.fromMap(Map m) {
    final s = _int(m['style']);
    return RexonDialogData(
      id: _int(m['id']),
      style: (s >= 0 && s < DialogStyle.values.length) ? DialogStyle.values[s] : DialogStyle.msgbox,
      title: '${m['title'] ?? ''}',
      text: '${m['text'] ?? ''}',
      btn1: '${m['btn1'] ?? ''}',
      btn2: '${m['btn2'] ?? ''}',
    );
  }
}

class RexonDialogConfig {
  const RexonDialogConfig({
    this.brand = 'REXON MOBILE', // '' hides the eyebrow line
    this.primaryRight = false, // true: positive button on the right
    double scale = 1.0, // 0.4 .. 2.5
    this.backCloses = true, // back button = negative button (only if it exists)
    this.doubleTapConfirm = true, // double-tap a list row = positive button
    this.filterThreshold = 12, // show the search box above this many rows (0 = never)
    this.inputHint = 'Type here…',
    this.passwordHint = 'Password',
    this.searchHint = 'Search…',
    this.noResults = 'No matches',
    this.toneHook, // return: info ask warn error ok danger input pass list table
  }) : scale = (scale > 0.4 && scale < 2.5) ? scale : 1.0;

  final String brand, inputHint, passwordHint, searchHint, noResults;
  final bool primaryRight, backCloses, doubleTapConfirm;
  final double scale;
  final int filterThreshold;
  final String? Function(RexonDialogData d)? toneHook;

  factory RexonDialogConfig.fromMap(Map? m, {RexonDialogConfig base = const RexonDialogConfig()}) {
    if (m == null) return base;
    return RexonDialogConfig(
      brand: m['brand'] != null ? '${m['brand']}' : base.brand,
      primaryRight: m['primaryRight'] as bool? ?? base.primaryRight,
      scale: (m['scale'] as num?)?.toDouble() ?? base.scale,
      backCloses: m['backCloses'] as bool? ?? base.backCloses,
      doubleTapConfirm: m['doubleTapConfirm'] as bool? ?? base.doubleTapConfirm,
      filterThreshold: (m['filterThreshold'] as num?)?.toInt() ?? base.filterThreshold,
      inputHint: m['inputHint'] as String? ?? base.inputHint,
      passwordHint: m['passwordHint'] as String? ?? base.passwordHint,
      searchHint: m['searchHint'] as String? ?? base.searchHint,
      noResults: m['noResults'] as String? ?? base.noResults,
      toneHook: base.toneHook,
    );
  }
}

// ─────────────────────────────── controller / bridge ───────────────────────────────

class RexonDialogController extends ChangeNotifier {
  RexonDialogController({this.config = const RexonDialogConfig(), MethodChannel? channel})
      : _ch = channel ?? const MethodChannel('rexon/dialog') {
    _ch.setMethodCallHandler(_onCall);
  }

  RexonDialogConfig config;
  final MethodChannel _ch;
  RexonDialogData? current;
  int generation = 0;
  VoidCallback? onBack; // set by the visible dialog

  Future<dynamic> _onCall(MethodCall c) async {
    switch (c.method) {
      case 'dialog:show':
        show(RexonDialogData.fromMap(Map.from(c.arguments as Map)));
        break;
      case 'dialog:hide':
        hide();
        break;
      case 'dialog:back':
        onBack?.call();
        break;
      case 'dialog:config':
        config = RexonDialogConfig.fromMap(c.arguments as Map?, base: config);
        break;
    }
    return null;
  }

  void show(RexonDialogData d) {
    final wasOpen = current != null;
    current = d;
    generation++;
    notifyListeners();
    if (!wasOpen) _send('dialogVisible', true);
  }

  void hide() {
    if (current == null) return;
    current = null;
    notifyListeners();
  }

  /// Called by the dialog. The identity check makes double taps harmless.
  void respond(RexonDialogData d, int button, int listitem, String input) {
    if (!identical(current, d)) return;
    current = null;
    notifyListeners();
    _send('dialogResponse', {'id': d.id, 'button': button, 'listitem': listitem, 'inputtext': input});
  }

  /// Called when the exit animation finished.
  void notifyDismissed() {
    if (current == null) _send('dialogVisible', false);
  }

  void _send(String method, Object? args) {
    _ch.invokeMethod(method, args).catchError((_) => null); // ignore: no native side while testing
  }
}

// ─────────────────────────────── icons (Lucide, same paths as dialog.js) ───────────────────────────────

const _icons = <String, String>{
  'info': '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>',
  'ask': '<circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><path d="M12 17h.01"/>',
  'warn': '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
  'error': '<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6"/><path d="m9 9 6 6"/>',
  'ok': '<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>',
  'danger': '<path d="M3 6h18"/><path d="M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6"/><path d="M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2"/><path d="M10 11v6"/><path d="M14 11v6"/>',
  'input': '<path d="M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z"/><path d="m15 5 4 4"/>',
  'pass': '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  'list': '<path d="M3 12h.01"/><path d="M3 18h.01"/><path d="M3 6h.01"/><path d="M8 12h13"/><path d="M8 18h13"/><path d="M8 6h13"/>',
  'table': '<rect width="18" height="18" x="3" y="3" rx="2"/><path d="M3 9h18"/><path d="M3 15h18"/><path d="M12 3v18"/>',
  'check': '<path d="M20 6 9 17l-5-5"/>',
  'x': '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>',
  'eye': '<path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
  'eyeoff': '<path d="M9.88 9.88a3 3 0 1 0 4.24 4.24"/><path d="M10.73 5.08A10.43 10.43 0 0 1 12 5c7 0 10 7 10 7a13.16 13.16 0 0 1-1.67 2.68"/><path d="M6.61 6.61A13.526 13.526 0 0 0 2 12s3 7 10 7a9.74 9.74 0 0 0 5.39-1.61"/><path d="M2 2l20 20"/>',
  'clear': '<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6"/><path d="m9 9 6 6"/>',
  'search': '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
};

class _Ico extends StatelessWidget {
  const _Ico(this.name, this.size, this.color);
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

// ─────────────────────────────── SA-MP colour codes {RRGGBB} ───────────────────────────────

final _colorRe = RegExp(r'\{([0-9A-Fa-f]{6})\}');
String stripColors(String s) => s.replaceAll(_colorRe, '');

double _lum(int r, int g, int b) {
  double f(int c) {
    final x = c / 255;
    return x <= 0.03928 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
}

/// Keeps every colour readable on the dark card (same maths as fixColor in dialog.js).
Color? _fixColor(String hex) {
  var r = int.parse(hex.substring(0, 2), radix: 16);
  var g = int.parse(hex.substring(2, 4), radix: 16);
  var b = int.parse(hex.substring(4, 6), radix: 16);
  if (r > 235 && g > 235 && b > 235) return null; // white -> default text colour
  final l = _lum(r, g, b);
  if (l < 0.22) {
    final t = l < 0.04 ? 0.62 : (l < 0.12 ? 0.48 : 0.32);
    r = (r + (255 - r) * t).round();
    g = (g + (255 - g) * t).round();
    b = (b + (255 - b) * t).round();
  }
  return Color.fromARGB(255, r, g, b);
}

List<InlineSpan> paintSpans(String s) {
  final out = <InlineSpan>[];
  var last = 0;
  Color? col;
  void put(String t) {
    if (t.isEmpty) return;
    out.add(TextSpan(text: t, style: col == null ? null : TextStyle(color: col)));
  }

  for (final m in _colorRe.allMatches(s)) {
    put(s.substring(last, m.start));
    col = _fixColor(m[1]!);
    last = m.end;
  }
  put(s.substring(last));
  return out;
}

// ─────────────────────────────── tone + button classification ───────────────────────────────

enum Tone { info, ask, warn, error, ok, danger, input, pass, list, table }

RegExp _w(String en, String ru) =>
    RegExp('(?:^|[^a-zа-яё0-9])(?:(?:$en)(?![a-z0-9])|(?:$ru))', caseSensitive: false, unicode: true);

final _reError = _w("error|failed|failure|invalid|denied|incorrect|wrong|cannot|can't|unable|not enough|forbidden",
    'ошибк|неверн|неправильн|недостаточно|нельзя|отказано|запрещ|не удалось|не хватает|у вас нет');
final _reDanger = _w('delete|remove|ban|banned|kick|kicked|reset|wipe|terminate|disband|destroy|erase',
    'удал|сброс|забан|банить|кик|выгнат|распуст|расторг|уничтож|увол|стереть');
final _reWarn = _w('warning|attention|caution|careful|are you sure|confirm|permanent|irreversible',
    'внимани|предупрежд|осторожн|вы уверены|подтверд|безвозвратн|необратим');
final _reOk = _w('success|successful|successfully|completed|congratulations|thank you|thanks|you have (?:bought|purchased|received|sold)',
    'успешн|поздравля|спасибо|вы (?:купили|приобрели|получили|продали)');
final _reCancel = RegExp(
    r'^\s*(?:(?:no|нет)(?![a-zа-яё])|cancel|close|back|exit|decline|later|skip|dismiss|отмен|закр|назад|выход|отклон|позже|пропус)',
    caseSensitive: false,
    unicode: true);
final _reYes = RegExp(
    r'^\s*(?:(?:ok|okay|yes|да|ок)(?![a-zа-яё])|accept|confirm|buy|purchase|select|choose|apply|save|pay|submit|enter|log ?in|sign ?in|join|play|next|continue|take|use|rent|принят|подтверд|купит|выбрат|примен|сохран|оплат|войти|далее|продолж|начать|взять|аренд|использ)',
    caseSensitive: false,
    unicode: true);

Tone _pickTone(RexonDialogData d, RexonDialogConfig cfg) {
  final hook = cfg.toneHook;
  if (hook != null) {
    try {
      final t = Tone.values.asNameMap()[hook(d)];
      if (t != null) return t;
    } catch (_) {}
  }
  if (d.style == DialogStyle.list) return Tone.list;
  if (d.style == DialogStyle.tablist || d.style == DialogStyle.tablistHeaders) return Tone.table;
  final head = d.text.length > 220 ? d.text.substring(0, 220) : d.text;
  final plain = stripColors('${d.title} ${d.btn1} ${d.btn2} $head').toLowerCase();
  if (_reError.hasMatch(plain)) return Tone.error;
  if (_reDanger.hasMatch(stripColors('${d.title} ${d.btn1}').toLowerCase())) return Tone.danger;
  if (d.style == DialogStyle.password) return Tone.pass;
  if (_reWarn.hasMatch(plain)) return Tone.warn;
  if (_reOk.hasMatch(plain)) return Tone.ok;
  if (d.style == DialogStyle.input) return Tone.input;
  return d.btn2.isNotEmpty ? Tone.ask : Tone.info;
}

Color _toneColor(Tone t) {
  switch (t) {
    case Tone.warn:
      return const Color(0xFFFF9F43);
    case Tone.error:
    case Tone.danger:
      return const Color(0xFFFF5D63);
    case Tone.ok:
      return const Color(0xFF3DDC97);
    default:
      return const Color(0xFFFFC62E);
  }
}

// ─────────────────────────────── scale helpers ("sdp" units) ───────────────────────────────

const _accent = Color(0xFFFFC62E);

class _Scale extends InheritedWidget {
  const _Scale(this.u, {required super.child});
  final double u;
  static double of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<_Scale>()!.u;
  @override
  bool updateShouldNotify(_Scale o) => o.u != u;
}

extension _U on BuildContext {
  /// n "sdp": 1/360 of the short screen side, clamped to 0.7..1.25 px, times config scale.
  double u(double n) => _Scale.of(this) * n;
}

/// Input and buttons share this height (never below a comfortable touch size).
double _ctl(double u) => math.max(38 * u, 42.0);

Color _a(Color c, double o) => c.withOpacity(o);

TextStyle _ts(double size, FontWeight w, Color c, {double? height, double? ls}) => TextStyle(
    fontFamily: 'RexonSans',
    fontSize: size,
    fontWeight: w,
    color: c,
    height: height,
    letterSpacing: ls,
    decoration: TextDecoration.none);

// ─────────────────────────────── host (put it once, at the root) ───────────────────────────────

class RexonDialogHost extends StatefulWidget {
  const RexonDialogHost({super.key, required this.controller});
  final RexonDialogController controller;

  @override
  State<RexonDialogHost> createState() => _HostState();
}

class _HostState extends State<RexonDialogHost> {
  RexonDialogData? _data;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
    _data = widget.controller.current;
    _gen = widget.controller.generation;
  }

  @override
  void didUpdateWidget(RexonDialogHost old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final c = widget.controller;
    if (!mounted) return;
    setState(() {
      if (c.current != null) {
        _data = c.current;
        _gen = c.generation;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) return const SizedBox.shrink();
    final c = widget.controller;
    final mq = MediaQuery.of(context);
    final u = (math.min(mq.size.width, mq.size.height) / 360).clamp(0.7, 1.25).toDouble() * c.config.scale;
    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.noScaling),
      child: _Scale(
        u,
        child: Material(
          type: MaterialType.transparency,
          child: _Shell(
            key: ValueKey(_gen), // a new show() replaces the old dialog instantly
            data: d,
            controller: c,
            closing: c.current == null,
            onGone: () {
              if (!mounted) return;
              setState(() => _data = null);
              c.notifyDismissed();
            },
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────── list items ───────────────────────────────

const _maxCols = 6;

class _Item {
  _Item(this.index, this.raw, bool split) {
    final p = split ? raw.split('\t') : [raw];
    parts = p.length > _maxCols ? [...p.take(_maxCols - 1), p.skip(_maxCols - 1).join(' ')] : p;
    cells = parts.map(paintSpans).toList();
    plain = parts.map(stripColors).toList();
  }
  final int index; // listitem sent back to the server (header row = -1)
  final String raw;
  late final List<String> parts, plain;
  late final List<List<InlineSpan>> cells;
}

// ─────────────────────────────── the dialog ───────────────────────────────

class _Shell extends StatefulWidget {
  const _Shell({super.key, required this.data, required this.controller, required this.closing, required this.onGone});
  final RexonDialogData data;
  final RexonDialogController controller;
  final bool closing;
  final VoidCallback onGone;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with SingleTickerProviderStateMixin {
  late final AnimationController _a;
  late final Animation<double> _fade, _pop;
  late final Tone _tone;
  final _items = <_Item>[];
  _Item? _head;
  var _weights = <int>[1];
  var _sel = -1, _lastIdx = -2;
  var _lastTap = DateTime(2000);
  final _input = TextEditingController();
  final _filter = TextEditingController();

  RexonDialogData get d => widget.data;
  RexonDialogConfig get cfg => widget.controller.config;
  bool get _isTable => d.style == DialogStyle.tablist || d.style == DialogStyle.tablistHeaders;
  bool get _isList => d.style == DialogStyle.list || _isTable;
  bool get _isInput => d.style == DialogStyle.input || d.style == DialogStyle.password;

  @override
  void initState() {
    super.initState();
    _tone = _pickTone(d, cfg);
    _parse();
    _a = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 270), reverseDuration: const Duration(milliseconds: 160));
    _fade = CurvedAnimation(parent: _a, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
    _pop = CurvedAnimation(parent: _a, curve: const Cubic(.2, .9, .3, 1), reverseCurve: Curves.easeIn);
    _a.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && widget.closing) widget.onGone();
    });
    _a.forward();
    widget.controller.onBack = _back;
  }

  @override
  void didUpdateWidget(_Shell old) {
    super.didUpdateWidget(old);
    if (widget.closing && !old.closing) {
      FocusManager.instance.primaryFocus?.unfocus();
      _a.reverse();
    }
  }

  @override
  void dispose() {
    if (widget.controller.onBack == _back) widget.controller.onBack = null;
    _a.dispose();
    _input.dispose();
    _filter.dispose();
    super.dispose();
  }

  void _parse() {
    if (!_isList) return;
    final lines = d.text.replaceAll('\r', '').split('\n');
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    if (d.style == DialogStyle.tablistHeaders && lines.isNotEmpty) _head = _Item(-1, lines.removeAt(0), true);
    for (var i = 0; i < lines.length; i++) {
      _items.add(_Item(i, lines[i], _isTable));
    }
    if (_isTable) {
      final all = [..._items, if (_head != null) _head!];
      final cols = all.fold<int>(1, (m, e) => math.max(m, e.parts.length));
      _weights = List.generate(cols, (c) {
        var w = 4;
        for (final it in all) {
          if (c < it.plain.length) w = math.max(w, it.plain[c].length);
        }
        return w.clamp(4, 26).toInt();
      });
    }
    if (_items.isNotEmpty) _sel = _items.first.index;
  }

  // ── actions ──
  void _answer(int button) {
    HapticFeedback.selectionClick();
    var li = -1;
    var text = '';
    if (_isInput) {
      text = _input.text;
    } else if (_isList && _sel >= 0) {
      li = _sel;
      text = stripColors(_items.firstWhere((e) => e.index == _sel).raw);
    }
    widget.controller.respond(d, button, li, text);
  }

  void _back() {
    if (cfg.backCloses && d.btn2.isNotEmpty) _answer(0);
  }

  void _tapRow(_Item it) {
    final now = DateTime.now();
    final dbl = _lastIdx == it.index && now.difference(_lastTap).inMilliseconds < 350;
    _lastIdx = it.index;
    _lastTap = now;
    HapticFeedback.selectionClick();
    setState(() => _sel = it.index);
    if (dbl && cfg.doubleTapConfirm) _answer(1);
  }

  // ── build ──
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final u = context.u(1);
    final tc = _toneColor(_tone);
    final typing = mq.viewInsets.bottom > 0;
    final wide = _isTable;
    final w = math.min(mq.size.width * (wide ? .94 : .92), (wide ? 540 : 350) * u);
    final maxH = mq.size.height - mq.viewInsets.bottom - (typing ? 12 * u : 48 * u);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: stripColors(d.title),
        child: FadeTransition(
          opacity: _fade,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {}, // swallow taps: the game behind must not react
            child: Container(
              width: double.infinity,
              height: double.infinity,
              padding: EdgeInsets.fromLTRB(10 * u, (typing ? 4 : 10) * u, 10 * u, 10 * u),
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                    center: Alignment(0, -.16),
                    radius: 1.1,
                    colors: [Color(0x8C0A0B10), Color(0xD1020306)]),
              ),
              child: AnimatedAlign(
                alignment: typing ? Alignment.topCenter : Alignment.center,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .94, end: 1).animate(_pop),
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, .04), end: Offset.zero).animate(_pop),
                    child: _card(context, u, w, maxH, tc),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, double u, double w, double maxH, Color tc) {
    final pos = _Btn(
        label: d.btn1, primary: true, hot: _tone == Tone.danger || _tone == Tone.error, onTap: () => _answer(1));
    final neg = d.btn2.isEmpty ? null : _Btn(label: d.btn2, primary: false, hot: false, onTap: () => _answer(0));
    final order = neg == null ? [pos] : (cfg.primaryRight ? [neg, pos] : [pos, neg]);

    return Container(
      width: w,
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16 * u),
        border: Border.all(color: _a(Colors.white, .09)),
        gradient: const LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1C1F2A), Color(0xFF12141C)]),
        boxShadow: [
          BoxShadow(color: _a(Colors.black, .7), blurRadius: 38 * u, offset: Offset(0, 14 * u)),
          BoxShadow(color: _a(tc, .10), blurRadius: 30 * u),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15 * u),
        child: Stack(children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                    center: Alignment.topLeft, radius: 1.25, colors: [_a(tc, .12), _a(tc, 0)], stops: const [0, .55]),
              ),
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            _header(u, tc),
            Flexible(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16 * u, 10 * u, 16 * u, 4 * u),
                child: _body(context, u, tc),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16 * u, 10 * u, 16 * u, 14 * u),
              child: Row(children: [
                for (var i = 0; i < order.length; i++) ...[
                  if (i > 0) SizedBox(width: 8 * u),
                  Expanded(child: order[i]),
                ],
              ]),
            ),
          ]),
          Positioned(
            left: 16 * u,
            right: 16 * u,
            top: 0,
            height: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
                gradient: LinearGradient(colors: [_a(tc, 0), tc, _a(tc, 0)]),
                boxShadow: [BoxShadow(color: _a(tc, .7), blurRadius: 10 * u)],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header(double u, Color tc) {
    return Stack(children: [
      Padding(
        padding: EdgeInsets.fromLTRB(16 * u, 12 * u, 16 * u, 10 * u),
        child: Row(children: [
          Container(
            width: 32 * u,
            height: 32 * u,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10 * u),
              gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_a(tc, .28), _a(tc, .07)]),
              border: Border.all(color: _a(tc, .45)),
              boxShadow: [BoxShadow(color: _a(tc, .17), blurRadius: 10 * u, offset: Offset(0, 4 * u))],
            ),
            child: Center(child: _Ico(_tone.name, 17 * u, tc)),
          ),
          SizedBox(width: 10 * u),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (cfg.brand.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: 2 * u),
                  child: Text(cfg.brand.toUpperCase(),
                      maxLines: 1, style: _ts(9 * u, FontWeight.w700, _a(tc, .92), ls: 9 * u * .18)),
                ),
              Text(stripColors(d.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(15.5 * u, FontWeight.w700, Colors.white, height: 1.2)),
            ]),
          ),
        ]),
      ),
      Positioned(
        left: 16 * u,
        right: 16 * u,
        bottom: 0,
        height: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_a(Colors.white, 0), _a(Colors.white, .11), _a(Colors.white, 0)])),
        ),
      ),
    ]);
  }

  Widget _body(BuildContext context, double u, Color tc) {
    if (_isList) return _listBody(context, u, tc);
    final hasText = d.text.trim().isNotEmpty;
    final text = hasText
        ? Flexible(
            child: _Fade(
              builder: (c) => SingleChildScrollView(
                controller: c,
                physics: const ClampingScrollPhysics(),
                child: Text.rich(
                  TextSpan(children: paintSpans(d.text.replaceAll('\r', '').replaceAll('\t', '    '))),
                  style: _ts(12.5 * u, FontWeight.w500, const Color(0xFFD6DAE4), height: 1.5),
                ),
              ),
            ),
          )
        : null;
    if (!_isInput) return Column(mainAxisSize: MainAxisSize.min, children: [if (text != null) text]);
    final pw = d.style == DialogStyle.password;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (text != null) text,
      if (text != null) SizedBox(height: 10 * u),
      _Field(
        icon: pw ? 'pass' : 'input',
        controller: _input,
        hint: pw ? cfg.passwordHint : cfg.inputHint,
        password: pw,
        autofocus: true,
        onSubmitted: () => _answer(1),
      ),
    ]);
  }

  Widget _listBody(BuildContext context, double u, Color tc) {
    final q = _filter.text.trim().toLowerCase();
    final rows = q.isEmpty ? _items : _items.where((e) => e.plain.join(' ').toLowerCase().contains(q)).toList();
    final showSearch = cfg.filterThreshold > 0 && _items.length > cfg.filterThreshold;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (showSearch)
        Padding(
          padding: EdgeInsets.only(bottom: 8 * u),
          child: _Field(
              icon: 'search', controller: _filter, hint: cfg.searchHint, onChanged: () => setState(() {})),
        ),
      if (_head != null) _headRow(u, tc),
      if (rows.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 14 * u),
          child: Text(cfg.noResults, style: _ts(12 * u, FontWeight.w500, const Color(0xFF9AA0AC))),
        )
      else
        Flexible(
          child: _Fade(
            builder: (c) => ListView.separated(
              controller: c,
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(vertical: 2 * u),
              itemCount: rows.length,
              separatorBuilder: (_, __) => SizedBox(height: 4 * u),
              itemBuilder: (_, i) => _row(rows[i], u, tc),
            ),
          ),
        ),
    ]);
  }

  Widget _cellsRow(Widget Function(int c) cell, double u) => Row(children: [
        for (var c = 0; c < _weights.length; c++)
          Expanded(
            flex: _weights[c],
            child: Padding(padding: EdgeInsets.only(right: c < _weights.length - 1 ? 8 * u : 0), child: cell(c)),
          ),
      ]);

  Widget _headRow(double u, Color tc) {
    final h = _head!;
    return Container(
      padding: EdgeInsets.fromLTRB(12 * u, 2 * u, 12 * u, 6 * u),
      margin: EdgeInsets.only(bottom: 4 * u),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _a(Colors.white, .1)))),
      child: _cellsRow(
          (c) => Text(c < h.plain.length ? h.plain[c].toUpperCase() : '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(9 * u, FontWeight.w700, _a(tc, .92), ls: .8)),
          u),
    );
  }

  Widget _row(_Item it, double u, Color tc) {
    final sel = it.index == _sel;
    final base = _ts(12.5 * u, FontWeight.w600, const Color(0xFFE6E9F0), height: 1.3);
    final Widget content = _isTable
        ? _cellsRow(
            (c) => c < it.cells.length
                ? Text.rich(TextSpan(children: it.cells[c]), maxLines: 2, overflow: TextOverflow.ellipsis, style: base)
                : const SizedBox.shrink(),
            u)
        : Text.rich(TextSpan(children: it.cells.first), style: base);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tapRow(it),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: BoxConstraints(minHeight: _ctl(u)),
        padding: EdgeInsets.symmetric(horizontal: 12 * u, vertical: 8 * u),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10 * u),
          color: sel ? _a(tc, .14) : _a(Colors.white, .045),
          border: Border.all(color: sel ? _a(tc, .6) : Colors.transparent),
        ),
        child: Row(children: [
          if (!_isTable) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 16 * u,
              height: 16 * u,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? tc : Colors.transparent,
                border: Border.all(color: sel ? tc : _a(Colors.white, .28), width: 1.4),
              ),
              child: sel ? Center(child: _Ico('check', 10 * u, const Color(0xFF1A1200))) : null,
            ),
            SizedBox(width: 10 * u),
          ],
          Expanded(child: content),
        ]),
      ),
    );
  }
}

// ─────────────────────────────── scroll with soft top/bottom fade ───────────────────────────────

class _Fade extends StatefulWidget {
  const _Fade({required this.builder});
  final Widget Function(ScrollController c) builder;
  @override
  State<_Fade> createState() => _FadeState();
}

class _FadeState extends State<_Fade> {
  final _c = ScrollController();
  var _t = false, _b = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool _on(Notification n) {
    final ScrollMetrics? m = n is ScrollNotification
        ? n.metrics
        : n is ScrollMetricsNotification
            ? n.metrics
            : null;
    if (m != null) {
      final t = m.pixels > 2, b = m.pixels < m.maxScrollExtent - 2;
      if (t != _t || b != _b) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {
            _t = t;
            _b = b;
          });
        });
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final u = context.u(1);
    const solid = Color(0xFF000000), clear = Color(0x00000000);
    return NotificationListener<Notification>(
      onNotification: _on,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) {
          final h = math.max(r.height, 1.0);
          final ft = math.min(16 * u / h, .4), fb = math.min(20 * u / h, .4);
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_t ? clear : solid, solid, solid, _b ? clear : solid],
            stops: [0.0, _t ? ft : 0.0, _b ? 1 - fb : 1.0, 1.0],
          ).createShader(r);
        },
        child: widget.builder(_c),
      ),
    );
  }
}

// ─────────────────────────────── input field ───────────────────────────────

class _Field extends StatefulWidget {
  const _Field(
      {required this.icon,
      required this.controller,
      required this.hint,
      this.password = false,
      this.autofocus = false,
      this.onSubmitted,
      this.onChanged});
  final String icon, hint;
  final TextEditingController controller;
  final bool password, autofocus;
  final VoidCallback? onSubmitted, onChanged;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _focus = FocusNode();
  var _hide = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Widget _ib(double u, String icon, VoidCallback f) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: f,
        child: SizedBox(width: 30 * u, height: 30 * u, child: Center(child: _Ico(icon, 15 * u, _a(Colors.white, .55)))),
      );

  @override
  Widget build(BuildContext context) {
    final u = context.u(1);
    final f = _focus.hasFocus;
    final hasText = widget.controller.text.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: _ctl(u),
      padding: EdgeInsets.only(left: 12 * u, right: 6 * u),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11 * u),
        color: _a(Colors.black, .3),
        border: Border.all(color: f ? _a(_accent, .9) : _a(Colors.white, .13)),
        boxShadow: f ? [BoxShadow(color: _a(_accent, .2), spreadRadius: 2 * u)] : null,
      ),
      child: Row(children: [
        _Ico(widget.icon, 16 * u, f ? _accent : _a(Colors.white, .42)),
        SizedBox(width: 9 * u),
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            autofocus: widget.autofocus,
            obscureText: widget.password && _hide,
            enableSuggestions: !widget.password,
            autocorrect: !widget.password,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => widget.onSubmitted?.call(),
            onChanged: (_) => widget.onChanged?.call(),
            cursorColor: _accent,
            style: _ts(13 * u, FontWeight.w600, Colors.white),
            decoration: InputDecoration.collapsed(
              hintText: widget.hint,
              hintStyle: _ts(13 * u, FontWeight.w500, _a(Colors.white, .3)),
            ),
          ),
        ),
        if (hasText)
          _ib(u, 'clear', () {
            widget.controller.clear();
            widget.onChanged?.call();
          }),
        if (widget.password) _ib(u, _hide ? 'eye' : 'eyeoff', () => setState(() => _hide = !_hide)),
      ]),
    );
  }
}

// ─────────────────────────────── button ───────────────────────────────

class _Btn extends StatefulWidget {
  const _Btn({required this.label, required this.primary, required this.hot, required this.onTap});
  final String label;
  final bool primary, hot;
  final VoidCallback onTap;
  @override
  State<_Btn> createState() => _BtnState();
}

class _BtnState extends State<_Btn> {
  var _p = false;

  @override
  Widget build(BuildContext context) {
    final u = context.u(1);
    final label = stripColors(widget.label);
    final icon = _reCancel.hasMatch(label) ? 'x' : (_reYes.hasMatch(label) ? 'check' : null);
    final fg = widget.primary ? (widget.hot ? Colors.white : const Color(0xFF1A1200)) : _a(Colors.white, .88);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) => setState(() => _p = false),
      onTapCancel: () => setState(() => _p = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _p ? .97 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          height: _ctl(u),
          padding: EdgeInsets.symmetric(horizontal: 12 * u),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11 * u),
            gradient: widget.primary
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: widget.hot
                        ? const [Color(0xFFFF8A8F), Color(0xFFFF5D63)]
                        : const [Color(0xFFFFD54F), Color(0xFFFFB300)])
                : null,
            color: widget.primary ? null : _a(Colors.white, .08),
            border: widget.primary ? null : Border.all(color: _a(Colors.white, .13)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[_Ico(icon, 15 * u, fg), SizedBox(width: 7 * u)],
            Flexible(
              child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(13 * u, FontWeight.w700, fg)),
            ),
          ]),
        ),
      ),
    );
  }
}
