/// Parsed server data (org:state, org:roster, ...). Everything is read defensively: the server is Pawn, numbers may be
/// ints or strings, flags 0/1 or true/false.

bool jb(dynamic v) => v == true || v == 1 || v == '1';
int ji(dynamic v, [int d = 0]) => v is num ? v.toInt() : (v is String ? (int.tryParse(v) ?? d) : d);
String js(dynamic v) => v == null ? '' : v.toString();
List<dynamic> jl(dynamic v) => v is List ? v : const <dynamic>[];
Map<String, dynamic> jm(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// Rank action bits the menu itself needs (full list comes from org:actions).
class Bit {
  Bit._();
  static const int invite = 1,
      uninvite = 2,
      ranks = 4,
      annSend = 8,
      annEdit = 16,
      funds = 32,
      logs = 64,
      motd = 128,
      warn = 256,
      outfit = 512,
      info = 1024,
      rankEdit = 2048,
      permEdit = 4096;
}

class RankInfo {
  final int r;
  final String n, d;
  const RankInfo(this.r, this.n, this.d);
  factory RankInfo.from(dynamic o) {
    final m = jm(o);
    return RankInfo(ji(m['r']), js(m['n']), js(m['d']));
  }
}

class ActionDef {
  final int b;
  final String n, d, g, i;
  final bool leaderOnly;
  const ActionDef(this.b, this.n, this.d, this.g, this.i, this.leaderOnly);
  factory ActionDef.from(dynamic o) {
    final m = jm(o);
    return ActionDef(ji(m['b']), js(m['n']), js(m['d']), js(m['g']), js(m['i']), jb(m['l']));
  }
}

class OrgState {
  final String name, about, motd;
  final bool leader, shift, rec;
  final int perms, rank, top, funds, online, acc, me;
  final List<RankInfo> ranks;
  final List<int> rperms;
  final List<String> ann;

  const OrgState({
    required this.name,
    required this.about,
    required this.motd,
    required this.leader,
    required this.shift,
    required this.rec,
    required this.perms,
    required this.rank,
    required this.top,
    required this.funds,
    required this.online,
    required this.acc,
    required this.me,
    required this.ranks,
    required this.rperms,
    required this.ann,
  });

  factory OrgState.from(Map<String, dynamic> m) => OrgState(
        name: js(m['name']),
        about: js(m['about']),
        motd: js(m['motd']),
        leader: jb(m['leader']),
        shift: jb(m['shift']),
        rec: jb(m['rec']),
        perms: ji(m['perms']),
        rank: ji(m['rank']),
        top: ji(m['top']),
        funds: ji(m['funds']),
        online: ji(m['online']),
        acc: ji(m['acc']),
        me: ji(m['me'], -1),
        ranks: jl(m['ranks']).map(RankInfo.from).toList(),
        rperms: jl(m['rperms']).map((e) => ji(e)).toList(),
        ann: jl(m['ann']).map((e) => js(e)).toList(),
      );
}

class Member {
  final int p, r, o, t;
  final String n;
  final bool s, l;
  const Member(this.p, this.n, this.r, this.o, this.s, this.t, this.l);
  bool get online => o >= 0;
  factory Member.from(dynamic o) {
    final m = jm(o);
    return Member(ji(m['p']), js(m['n']), ji(m['r']), ji(m['o'], -1), jb(m['s']), ji(m['t']), jb(m['l']));
  }
}

class LogEntry {
  final String t, a, x;
  const LogEntry(this.t, this.a, this.x);
  factory LogEntry.from(dynamic o) {
    final m = jm(o);
    return LogEntry(js(m['t']), js(m['a']), js(m['x']));
  }
}

class WeekRow {
  final int m;
  const WeekRow(this.m);
}

class TopRow {
  final String n;
  final int m;
  const TopRow(this.n, this.m);
}

class Invitee {
  final int id;
  final String n;
  const Invitee(this.id, this.n);
}
