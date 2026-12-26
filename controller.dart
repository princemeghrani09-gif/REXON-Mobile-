import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../bridge/game_bridge.dart';
import '../menu/menu_controller.dart';
import '../settings/settings_controller.dart';
import '../snow/snow_controller.dart';
import 'models.dart';
import 'ui.dart';

enum OrgTab { home, members, ranks, announce, funds, stats, log, settings }

/// All state of the organisation menu + the whole server protocol (org:* events). Same events as the old HTML menu,
/// so the Pawn side does not change.
class OrgController extends ChangeNotifier {
  OrgController._();
  static final OrgController instance = OrgController._();

  static const int maxRank = 15;

  bool open = false;
  OrgTab tab = OrgTab.home;

  OrgState? st;
  List<ActionDef> acts = const <ActionDef>[];
  List<Member>? roster;
  List<int> dist = const <int>[];
  List<LogEntry>? logs;
  List<WeekRow>? weeks;
  List<TopRow>? top;
  List<Invitee>? invitees;

  StreamSubscription<MapEntry<String, String>>? _sub;

  void attach() {
    _sub ??= GameBridge.instance.server.listen(_onEvent);
  }

  // ------------------------------------------------------------------ server -> menu
  void _onEvent(MapEntry<String, String> e) {
    final n = e.key;
    var d = <String, dynamic>{};
    if (e.value.isNotEmpty) {
      try {
        d = jm(jsonDecode(e.value));
      } catch (_) {}
    }
    switch (n) {
      case 'ui.open':
        if (js(d['name']) == 'org') openMenu();
        return;
      case 'ui.close':
        if (js(d['name']) == 'org') closeMenu();
        return;
      case 'ui.toggle':
        if (js(d['name']) == 'org') {
          open ? closeMenu() : openMenu();
        }
        return;
      case 'ui.closeAll':
        closeMenu();
        return;
    }
    if (!open || !n.startsWith('org:')) return;

    switch (n) {
      case 'org:actions':
        acts = jl(d['a']).map(ActionDef.from).toList();
        break;
      case 'org:state':
        st = OrgState.from(d);
        if (!isTabVisible(tab)) tab = OrgTab.home;
        break;
      case 'org:roster':
        roster = jl(d['m']).map(Member.from).toList();
        dist = jl(d['d']).map((x) => ji(x)).toList();
        break;
      case 'org:rosterdirty':
        if (tab == OrgTab.home || tab == OrgTab.members || tab == OrgTab.stats || tab == OrgTab.ranks) send('org:roster');
        return;
      case 'org:logs':
        logs = jl(d['l']).map(LogEntry.from).toList();
        break;
      case 'org:weeks':
        weeks = jl(d['w']).map((x) => WeekRow(ji(jm(x)['m']))).toList();
        break;
      case 'org:top':
        top = jl(d['t']).map((x) {
          final m = jm(x);
          return TopRow(js(m['n']), ji(m['m']));
        }).toList();
        break;
      case 'org:invitelist':
        invitees = jl(d['p']).map((x) {
          final m = jm(x);
          return Invitee(ji(m['id']), js(m['n']));
        }).toList();
        break;
      default:
        return;
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ open / close
  void openMenu() {
    if (open) return;
    _reset();
    open = true;
    tab = OrgTab.home;
    GameBridge.instance.setCaptureAll(true);
    notifyListeners();
    send('org:ready');
    send('org:roster');
  }

  /// [tellServer]: the server needs `org:closed` (it stops sending live updates).
  void closeMenu({bool tellServer = true}) {
    if (!open) return;
    open = false;
    OrgUi.instance.closeAllModals();
    if (!PlayerMenuController.instance.open && !SettingsController.instance.open && !SnowController.instance.open) {
      GameBridge.instance.setCaptureAll(false);
    }
    _reset();
    notifyListeners();
    if (tellServer) send('org:closed');
  }

  void _reset() {
    st = null;
    acts = const <ActionDef>[];
    roster = null;
    dist = const <int>[];
    logs = null;
    weeks = null;
    top = null;
    invitees = null;
  }

  void selectTab(OrgTab t) {
    if (tab == t) return;
    tab = t;
    onTab();
    notifyListeners();
  }

  /// Data each tab needs (same requests as the old menu).
  void onTab() {
    if (tab == OrgTab.members || tab == OrgTab.home || tab == OrgTab.ranks) send('org:roster');
    if (tab == OrgTab.stats) {
      send('org:roster');
      send('org:stats');
    }
    if (tab == OrgTab.log) send('org:logs');
  }

  // ------------------------------------------------------------------ menu -> server
  void send(String event, [Map<String, dynamic>? data]) {
    GameBridge.instance.send(event, jsonEncode(data ?? <String, dynamic>{}));
  }

  // ------------------------------------------------------------------ rules (same as the server / old menu)
  bool can(int bit) {
    final s = st;
    return s != null && (s.leader || (s.perms & bit) != 0);
  }

  bool isTabVisible(OrgTab t) {
    final s = st;
    if (s == null) return t == OrgTab.home;
    switch (t) {
      case OrgTab.log:
        return s.leader || can(Bit.logs);
      case OrgTab.settings:
        return s.leader || can(Bit.info | Bit.motd);
      default:
        return true;
    }
  }

  List<OrgTab> get visibleTabs => OrgTab.values.where(isTabVisible).toList();

  int get topRank => st?.top ?? 0;
  int get myRank => st?.rank ?? 0;
  bool isTop(int r) => topRank > 0 && r >= topRank;
  bool outranks(int r) => st != null && (st!.leader || myRank > r);
  List<RankInfo> get ranks => st?.ranks ?? const <RankInfo>[];

  RankInfo? rankObj(int r) {
    for (final o in ranks) {
      if (o.r == r) return o;
    }
    return null;
  }

  String rankName(int r) => rankObj(r)?.n ?? 'Rank $r';
  int permsOf(int r) => (st != null && r >= 1 && r <= st!.rperms.length) ? st!.rperms[r - 1] : 0;
  int memberCount(int r) => (r >= 1 && r <= dist.length) ? dist[r - 1] : 0;
  int actCount(int r) {
    final m = permsOf(r);
    var n = 0;
    for (final a in acts) {
      if ((m & a.b) != 0) n++;
    }
    return n;
  }

  /// Ranks I may give to a member.
  List<RankInfo> givable() {
    final s = st;
    if (s == null) return const <RankInfo>[];
    final out = <RankInfo>[];
    if (topRank < 1) {
      for (var r = 1; r <= 14; r++) {
        if (s.leader || r < myRank) out.add(RankInfo(r, 'Rank $r', ''));
      }
      return out;
    }
    for (final o in ranks) {
      if (o.r < topRank && (s.leader || o.r < myRank)) out.add(o);
    }
    return out;
  }

  List<int> freeSlots() {
    final s = st;
    if (s == null) return const <int>[];
    final out = <int>[];
    for (var r = 1; r <= maxRank; r++) {
      if (rankObj(r) != null) continue;
      if (!s.leader && (r >= myRank || (topRank > 0 && r >= topRank))) continue;
      out.add(r);
    }
    return out;
  }

  RankInfo? neighbour(int r, int dir) {
    RankInfo? best;
    for (final o in ranks) {
      if (dir > 0 && o.r > r && (best == null || o.r < best.r)) best = o;
      if (dir < 0 && o.r < r && (best == null || o.r > best.r)) best = o;
    }
    return best;
  }

  void refreshLogs() {
    logs = null;
    notifyListeners();
    send('org:logs');
  }

  /// Local optimistic update of one rank action (the server confirms with org:state).
  void setPermLocal(int rank, int mask) {
    final s = st;
    if (s == null || rank < 1 || rank > s.rperms.length) return;
    s.rperms[rank - 1] = mask;
    notifyListeners();
  }
}
