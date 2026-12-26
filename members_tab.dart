import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'common.dart';

class MembersTab extends StatefulWidget {
  const MembersTab({super.key});

  @override
  State<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<MembersTab> {
  final TextEditingController _q = TextEditingController();
  int _filter = 0; // 0 all, 1 online, 2 on duty
  int? _open;
  bool _inviting = false;
  int? _pick;
  String _why = '';
  final Set<int> _sent = <int>{};

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _toggle(int p) {
    setState(() {
      _open = _open == p ? null : p;
      _pick = null;
      _why = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      if (c.st == null) return const SizedBox.shrink();
      return _inviting ? _invite(c) : _list(c);
    });
  }

  // ------------------------------------------------------------------ member list
  Widget _list(OrgController c) {
    final roster = c.roster;
    final q = _q.text.toLowerCase();
    final shown = <Member>[];
    if (roster != null) {
      for (final m in roster) {
        if (q.isNotEmpty && !m.n.toLowerCase().contains(q)) continue;
        if (_filter == 1 && !m.online) continue;
        if (_filter == 2 && !m.s) continue;
        shown.add(m);
      }
    }
    final total = roster?.length ?? 0;
    final online = roster?.where((m) => m.online).length ?? 0;

    final toolbar = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 230,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0x30000000),
                border: Border.all(color: Ox.line),
              ),
              child: Row(
                children: [
                  const OIcon('search', size: 15, color: Ox.mute),
                  const SizedBox(width: 9),
                  Expanded(child: OTextInput(controller: _q, hint: 'Search members', maxLength: 24, onChanged: (_) => setState(() {}))),
                ],
              ),
            ),
          ),
          OSeg(labels: const ['All', 'Online', 'On duty'], index: _filter, onChanged: (i) => setState(() => _filter = i)),
          if (c.can(Bit.invite))
            OButton('Invite', icon: 'userplus', kind: OKind.primary, compact: true, onTap: () {
              setState(() {
                _inviting = true;
                _sent.clear();
              });
              c.invitees = null;
              c.send('org:invitelist');
            }),
          if (roster != null) Text('$online / $total online', style: Ox.b(10, color: Ox.mute)),
        ],
      ),
    );

    return Column(
      children: [
        toolbar,
        Expanded(
          child: roster == null
              ? const Loading()
              : shown.isEmpty
                  ? const OEmpty('No members found.', icon: 'users')
                  : ListView.builder(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _MemberRow(
                        key: ValueKey<int>(shown[i].p),
                        c: c,
                        m: shown[i],
                        open: _open == shown[i].p,
                        pick: _pick,
                        why: _why,
                        onToggle: () => _toggle(shown[i].p),
                        onPick: (r) => setState(() => _pick = r),
                        onWhy: (t) => setState(() => _why = t),
                        onDone: () => setState(() {
                          _open = null;
                          _pick = null;
                          _why = '';
                        }),
                      ),
                    ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ invite
  Widget _invite(OrgController c) {
    final list = c.invitees;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: [
              OButton('Back', icon: 'chevron_left', compact: true, onTap: () => setState(() => _inviting = false)),
              const SizedBox(width: 12),
              Expanded(child: Text('INVITE A PLAYER', style: Ox.h(16, spacing: 1))),
              OButton('Refresh', icon: 'rotate', compact: true, onTap: () {
                c.invitees = null;
                c.send('org:invitelist');
                setState(() {});
              }),
            ],
          ),
        ),
        Expanded(
          child: list == null
              ? const Loading()
              : list.isEmpty
                  ? const OEmpty('Nobody to invite right now.', icon: 'userplus')
                  : ListView.builder(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final p = list[i];
                        final sent = _sent.contains(p.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: OCard(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            child: Row(
                              children: [
                                OAvatar(p.n, size: 38, online: true),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(12.5, w: FontWeight.w700)),
                                      Text('ID ${p.id}', style: Ox.b(10, color: Ox.mute)),
                                    ],
                                  ),
                                ),
                                OButton(
                                  sent ? 'Sent' : 'Invite',
                                  icon: sent ? 'check' : 'userplus',
                                  kind: sent ? OKind.soft : OKind.primary,
                                  compact: true,
                                  onTap: sent
                                      ? null
                                      : () {
                                          c.send('org:invite', {'id': p.id});
                                          setState(() => _sent.add(p.id));
                                        },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  final OrgController c;
  final Member m;
  final bool open;
  final int? pick;
  final String why;
  final VoidCallback onToggle, onDone;
  final ValueChanged<int?> onPick;
  final ValueChanged<String> onWhy;
  const _MemberRow({
    super.key,
    required this.c,
    required this.m,
    required this.open,
    required this.pick,
    required this.why,
    required this.onToggle,
    required this.onPick,
    required this.onWhy,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final st = c.st!;
    final accent = Ox.accent(st.acc);
    final mine = m.p == st.me;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(colors: [Color(open ? 0x1CFFC53D : 0x0FFFFFFF), const Color(0x08FFFFFF)]),
          border: Border.all(color: open ? Ox.gold.withOpacity(.5) : Ox.lineSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Pressable(
              onTap: onToggle,
              pressedScale: .995,
              builder: (context, down) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    OAvatar(m.n, size: 40, duty: m.s, online: m.online),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (m.l) ...[const OIcon('crown', size: 13, color: Ox.gold), const SizedBox(width: 5)],
                              Flexible(child: Text(m.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(12.5, w: FontWeight.w700))),
                              if (mine) ...[const SizedBox(width: 7), const OPill('you', color: Ox.gold)],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('${c.rankName(m.r)}  ·  rank ${m.r}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(10, color: Ox.mute)),
                        ],
                      ),
                    ),
                    if (m.online) OPill(m.s ? 'on duty' : 'online', color: Ox.teal) else Text(ago(m.t), style: Ox.b(10, color: Ox.dim)),
                    const SizedBox(width: 10),
                    OInsignia(m.r, size: 30, accent: accent),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: open ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const OIcon('chevron_down', size: 16, color: Ox.mute),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: open ? _body(context, st, mine) : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 12, bottom: 7), child: Text(t.toUpperCase(), style: Ox.label()));

  Widget _body(BuildContext context, OrgState st, bool mine) {
    final locked = m.l || mine || (!st.leader && m.r >= c.myRank);
    final parts = <Widget>[];

    if (c.can(Bit.ranks) && !locked) {
      final opts = c.givable().where((o) => o.r != m.r).toList();
      parts.add(_label('Change rank'));
      if (opts.isEmpty) {
        parts.add(Text('No other rank available to you.', style: Ox.b(10.5, color: Ox.mute)));
      } else {
        parts.add(Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final o in opts) OChip(o.n, sub: '${o.r}', selected: pick == o.r, onTap: () => onPick(o.r))],
        ));
      }
      if (pick != null) {
        parts.add(const SizedBox(height: 9));
        parts.add(Align(
          alignment: Alignment.centerLeft,
          child: OButton('Set rank: ${c.rankName(pick!)}', icon: 'check', kind: OKind.primary, compact: true, onTap: () {
            c.send('org:rank', {'p': m.p, 'r': pick});
            onPick(null);
          }),
        ));
      }
    }

    if (c.can(Bit.funds) && m.online && !mine) {
      parts.add(_label('Pay a bonus from the funds'));
      parts.add(Align(
        alignment: Alignment.centerLeft,
        child: OButton('Pay a bonus...', icon: 'wallet', compact: true, onTap: () async {
          final a = await OrgUi.instance.amount('Bonus for ${m.n}', confirmLabel: 'Pay', icon: 'wallet', note: 'Paid from the organisation funds (${money(st.funds)} available).');
          if (a != null && a > 0) c.send('org:pay', {'p': m.p, 'a': a});
        }),
      ));
    }

    if (c.can(Bit.uninvite) && !locked) {
      parts.add(_label('Remove from the organisation'));
      parts.add(OField(label: 'Reason (optional)', value: why, hint: 'Tap to write a reason', max: 60, onChanged: onWhy));
      parts.add(const SizedBox(height: 9));
      parts.add(Align(
        alignment: Alignment.centerLeft,
        child: HoldButton(
          label: 'Hold to remove',
          icon: 'userminus',
          onConfirm: () {
            c.send('org:kick', {'p': m.p, 'x': cleanText(why, 60).trim()});
            onDone();
          },
        ),
      ));
    }

    if (parts.isEmpty) {
      parts.add(Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(locked ? 'You cannot manage this member.' : 'Your rank has no actions for members.', style: Ox.b(11, color: Ox.mute)),
      ));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(height: 1, color: Ox.lineSoft), ...parts]),
    );
  }
}
