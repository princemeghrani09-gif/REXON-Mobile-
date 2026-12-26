import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bridge/game_bridge.dart';
import '../menu/menu_controller.dart';
import '../org/controller.dart';
import '../settings/settings_controller.dart';
import 'snow_models.dart';

enum SnowPage { hub, game, shop }

/// Snow Catcher event (lib/snow/). Opened by the HUD's event logo (Android: FlutterUiManager.openSnowEvent -> "snowOpen")
/// or by the server (fl:snow:open).
///
/// Server protocol (server/snow_event.pwn):
///   -> snow:open {}                         <- fl:snow:state {flakes, candy, ice, diamond, gift, best, runs, maxRuns, shop:[..], owned:[..]}
///   -> snow:start {}                        <- fl:snow:start {ok, msg}
///   -> snow:result {score, caught, seconds, flakes, candy, ice, diamond, gift}   <- fl:snow:run {ok, msg} + fl:snow:state
///   -> snow:buy {id}                        <- fl:snow:buy {ok, id, msg} + fl:snow:state
///   -> snow:wear {id}                       <- fl:snow:toast {msg}      (owned outfit on again)
/// The server checks every number (caps per run, time between runs, costs); the client only shows.
class SnowController extends ChangeNotifier {
  SnowController._();
  static final SnowController instance = SnowController._();

  bool open = false;
  SnowPage page = SnowPage.hub;
  bool howTo = false;

  // ---- server state
  final Map<String, int> inv = <String, int>{for (final c in kSnowCurrencies) c.key: 0};
  int best = 0, runs = 0, maxRuns = 0;
  List<SnowReward> shop = kDefaultShop;
  Set<int> owned = <int>{};
  bool serverSeen = false;

  // ---- run
  /// Set by the running game: handles the back button first (asks before leaving). true = handled.
  bool Function()? gameBackHook;
  int runId = 0; // changes on every start: the game widget restarts
  bool starting = false;
  bool practice = false; // no server answer: the run is not saved
  SnowRunStats? lastRun;
  String runStatus = ''; // under the game-over score: "Saving...", "Saved!", reason
  bool runSaved = false;

  // ---- shop
  int? buying; // reward id waiting for the server
  SnowReward? confirm; // exchange confirmation open for this reward
  SnowReward? celebrate; // "you got it" overlay
  String shopTab = 'money';

  /// Short message banner (top of the screen).
  String? toast;
  Timer? _toastTimer, _startTimer, _buyTimer;
  StreamSubscription<MapEntry<String, String>>? _sub;

  void attach() {
    GameBridge.instance.snowOpenHandler = openEvent;
    _sub ??= GameBridge.instance.server.listen(_onServer);
  }

  // ------------------------------------------------------------------------------------------------ open / close

  void openEvent() {
    if (!open) {
      open = true;
      page = SnowPage.hub;
      howTo = false;
      GameBridge.instance.setCaptureAll(true); // modal: touches must not reach the game
      GameBridge.instance.pushBack(back);
    }
    notifyListeners();
    GameBridge.instance.send('snow:open');
  }

  void close() {
    if (!open) return;
    open = false;
    howTo = false;
    confirm = null;
    celebrate = null;
    page = SnowPage.hub;
    GameBridge.instance.popBack(back);
    if (!OrgController.instance.open && !PlayerMenuController.instance.open && !SettingsController.instance.open) {
      GameBridge.instance.setCaptureAll(false);
    }
    notifyListeners();
  }

  /// Android back button.
  void back() {
    if (celebrate != null) {
      celebrate = null;
    } else if (confirm != null) {
      confirm = null;
    } else if (howTo) {
      howTo = false;
    } else if (page == SnowPage.game) {
      final hook = gameBackHook;
      if (hook != null && hook()) return;
      leaveRun();
      return;
    } else if (page == SnowPage.shop) {
      page = SnowPage.hub;
    } else {
      close();
      return;
    }
    notifyListeners();
  }

  /// Leaves the game page without saving the run.
  void leaveRun() {
    page = SnowPage.hub;
    runId++;
    notifyListeners();
  }

  void showPage(SnowPage p) {
    page = p;
    howTo = false;
    notifyListeners();
  }

  void setHowTo(bool v) {
    howTo = v;
    notifyListeners();
  }

  void setShopTab(String t) {
    shopTab = t;
    notifyListeners();
  }

  // ------------------------------------------------------------------------------------------------ run

  /// Play: asks the server first (run limit). No answer within 3 s -> practice run (not saved).
  void requestStart() {
    if (starting) return;
    starting = true;
    lastRun = null;
    notifyListeners();
    GameBridge.instance.send('snow:start');
    _startTimer?.cancel();
    _startTimer = Timer(const Duration(seconds: 3), () {
      if (!starting) return;
      _beginRun(practice: true);
      showToast('No answer from the server: practice run (not saved)');
    });
  }

  void _beginRun({required bool practice}) {
    _startTimer?.cancel();
    starting = false;
    this.practice = practice;
    lastRun = null;
    runStatus = '';
    runSaved = false;
    runId++;
    page = SnowPage.game;
    howTo = false;
    notifyListeners();
  }

  /// The game ended (time up or no lives left).
  void finishRun(SnowRunStats s) {
    lastRun = s;
    if (s.score > best) best = s.score;
    if (practice) {
      runStatus = 'Practice run: items are not saved';
    } else {
      runStatus = 'Saving your items...';
      final m = <String, int>{'score': s.score, 'caught': s.caught, 'seconds': s.seconds};
      for (final c in kSnowCurrencies) {
        m[c.key] = s.got[c.key] ?? 0;
      }
      GameBridge.instance.send('snow:result', jsonEncode(m));
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------------------------------------ shop

  bool canAfford(SnowReward r) => r.cost.entries.every((e) => (inv[e.key] ?? 0) >= e.value);

  void askExchange(SnowReward r) {
    confirm = r;
    notifyListeners();
  }

  void cancelExchange() {
    confirm = null;
    notifyListeners();
  }

  void exchange(SnowReward r) {
    confirm = null;
    if (buying != null) return;
    if (!canAfford(r)) {
      showToast('Not enough items for ${r.name}');
      notifyListeners();
      return;
    }
    buying = r.id;
    notifyListeners();
    GameBridge.instance.send('snow:buy', jsonEncode(<String, int>{'id': r.id}));
    _buyTimer?.cancel();
    _buyTimer = Timer(const Duration(seconds: 6), () {
      if (buying == null) return;
      buying = null;
      showToast('No answer from the server, try again');
      notifyListeners();
    });
  }

  /// Puts an outfit the player already owns on again (the server answers with fl:snow:toast).
  void wear(SnowReward r) {
    GameBridge.instance.send('snow:wear', jsonEncode(<String, int>{'id': r.id}));
  }

  void closeCelebrate() {
    celebrate = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------------------------------------ server

  void _onServer(MapEntry<String, String> e) {
    if (!e.key.startsWith('fl:snow:')) return;
    final Map<String, dynamic> j = _json(e.value);
    switch (e.key) {
      case 'fl:snow:open':
        openEvent();
        return;
      case 'fl:snow:state':
        _applyState(j);
        break;
      case 'fl:snow:start':
        if (!starting) return;
        if (_int(j['ok']) == 1) {
          _beginRun(practice: false);
        } else {
          _startTimer?.cancel();
          starting = false;
          showToast('${j['msg'] ?? 'You cannot play right now'}');
        }
        break;
      case 'fl:snow:run':
        runSaved = _int(j['ok']) == 1;
        runStatus = '${j['msg'] ?? (runSaved ? 'Items saved!' : 'Items were not saved')}';
        break;
      case 'fl:snow:buy':
        _buyTimer?.cancel();
        final id = _int(j['id'], buying ?? -1);
        buying = null;
        if (_int(j['ok']) == 1) {
          final r = shop.where((s) => s.id == id);
          if (r.isNotEmpty) {
            celebrate = r.first;
            if (r.first.isSkin) owned.add(id);
          }
        } else {
          showToast('${j['msg'] ?? 'Exchange failed'}');
        }
        break;
      case 'fl:snow:toast':
        showToast('${j['msg'] ?? ''}');
        break;
    }
    notifyListeners();
  }

  void _applyState(Map<String, dynamic> j) {
    serverSeen = true;
    for (final c in kSnowCurrencies) {
      if (j.containsKey(c.key)) inv[c.key] = _int(j[c.key]);
    }
    best = _int(j['best'], best);
    runs = _int(j['runs'], runs);
    maxRuns = _int(j['maxRuns'], maxRuns);
    final s = j['shop'];
    if (s is List) {
      final list = <SnowReward>[];
      for (final x in s) {
        if (x is Map) {
          final r = SnowReward.fromJson(Map<String, dynamic>.from(x));
          if (r != null) list.add(r);
        }
      }
      if (list.isNotEmpty) shop = list;
    }
    final o = j['owned'];
    if (o is List) owned = o.whereType<num>().map((n) => n.toInt()).toSet();
  }

  void showToast(String msg) {
    if (msg.isEmpty) return;
    toast = msg;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      toast = null;
      notifyListeners();
    });
    notifyListeners();
  }

  static Map<String, dynamic> _json(String s) {
    try {
      final v = jsonDecode(s.isEmpty ? '{}' : s);
      if (v is Map) return Map<String, dynamic>.from(v);
    } catch (_) {}
    return <String, dynamic>{};
  }

  static int _int(Object? v, [int d = 0]) {
    if (v is num) return v.toInt();
    if (v is bool) return v ? 1 : 0;
    if (v is String) return int.tryParse(v) ?? d;
    return d;
  }
}
