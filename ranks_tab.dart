import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'common.dart';

class RanksTab extends StatefulWidget {
  const RanksTab({super.key});

  @override
  State<RanksTab> createState() => _RanksTabState();
}

class _RanksTabState extends State<RanksTab> {
  int _sel = 0;
  int _copyFrom = 0;
  String? _followName; // after move up/down the rank gets a new number: keep the selection on the same name
  int _pendingSlot = 0; // rank just created: select it as soon as the server confirms

  // draft of the selected rank (name / description)
  int _draftR = -1;
  String _name = '', _desc = '';
  bool _dirty = false;

  void _resolve(OrgController c) {
    if (_followName != null) {
      for (final o in c.ranks) {
        if (o.n == _followName) _sel = o.r;
      }
      _followName = null;
    }
    if (_pendingSlot > 0 && c.rankObj(_pendingSlot) != null) {
      _sel = _pendingSlot;
      _pendingSlot = 0;
    }
    if (c.rankObj(_sel) == null) {
      _sel = c.rankObj(c.myRank) != null ? c.myRank : (c.ranks.isNotEmpty ? c.ranks.last.r : 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      if (c.st == null) return const SizedBox.shrink();
      _resolve(c);
      final canEdit = c.can(Bit.rankEdit);
      final list = _list(c, canEdit);
      final o = c.rankObj(_sel);
      final detail = o == null ? const OEmpty('Select a rank', icon: 'layers') : _detail(c, o);

      return LayoutBuilder(builder: (context, box) {
        if (box.maxWidth >= 620) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 236,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 18),
                  child: list,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(6, 12, 14, 18),
                  child: detail,
                ),
              ),
            ],
          );
        }
        return TabPage(children: [list, const SizedBox(height: 12), detail]);
      });
    });
  }

  // ------------------------------------------------------------------ left: the ladder
  Widget _list(OrgController c, bool canEdit) {
    final accent = Ox.accent(c.st!.acc);
    final ranks = c.ranks.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canEdit) ...[
          OButton('New rank', icon: 'plus', kind: OKind.primary, compact: true, expand: true, onTap: () => _create(c)),
          const SizedBox(height: 10),
        ],
        if (ranks.isEmpty) OEmpty('No ranks yet.${canEdit ? ' Create the first one.' : ''}', icon: 'layers'),
        for (var i = 0; i < ranks.length; i++) _RankItem(c: c, o: ranks[i], selected: ranks[i].r == _sel, accent: accent, last: i == ranks.length - 1, onTap: () {
          setState(() {
            _sel = ranks[i].r;
            _copyFrom = 0;
          });
        }),
      ],
    );
  }

  // ------------------------------------------------------------------ right: one rank
  Widget _detail(OrgController c, RankInfo o) {
    final st = c.st!;
    final accent = Ox.accent(st.acc);
    final top = c.isTop(o.r);
    final editable = c.can(Bit.rankEdit) && c.outranks(o.r);

    if (_draftR != o.r || (!_dirty && (_name != o.n || _desc != o.d))) {
      _draftR = o.r;
      _name = o.n;
      _desc = o.d;
      _dirty = false;
    }

    final meta = 'Rank ${o.r}${top ? '  ·  leader rank' : o.r == 1 ? '  ·  start rank of new members' : ''}'
        '${c.dist.isNotEmpty ? '  ·  ${plural(c.memberCount(o.r), 'member')}' : ''}';

    final head = Row(
      children: [
        OInsignia(o.r, size: 58, accent: accent),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(o.n.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.h(22, spacing: 1)),
              const SizedBox(height: 3),
              Text(meta, style: Ox.b(10.5, color: Ox.mute)),
            ],
          ),
        ),
      ],
    );

    final parts = <Widget>[head, const SizedBox(height: 14)];

    if (editable) {
      final up = c.neighbour(o.r, 1), dn = c.neighbour(o.r, -1);
      final canUp = !top && o.r != 1 && up != null && !c.isTop(up.r) && c.outranks(up.r);
      final canDn = !top && o.r != 1 && dn != null && dn.r != 1 && c.outranks(dn.r);
      parts.addAll([
        OField(label: 'Name', value: _name, hint: 'Rank name', max: 24, onChanged: (v) => setState(() {
              _name = v;
              _dirty = true;
            })),
        const SizedBox(height: 10),
        OField(label: 'Description', value: _desc, hint: 'What is this rank for?', max: 60, onChanged: (v) => setState(() {
              _desc = v;
              _dirty = true;
            })),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OButton('Save', icon: 'save', kind: OKind.primary, compact: true, onTap: _dirty ? () {
              final name = cleanText(_name, 24).trim();
              if (name.isEmpty) {
                OrgUi.instance.error('Give the rank a name.');
                return;
              }
              c.send('org:rank_edit', {'r': o.r, 't': name, 'x': cleanText(_desc, 60).trim()});
              setState(() => _dirty = false);
            } : null),
            OButton('Move up', icon: 'up', compact: true, onTap: canUp ? () {
              _followName = o.n;
              c.send('org:rank_move', {'r': o.r, 'd': 1});
            } : null),
            OButton('Move down', icon: 'down', compact: true, onTap: canDn ? () {
              _followName = o.n;
              c.send('org:rank_move', {'r': o.r, 'd': -1});
            } : null),
            if (!top && o.r != 1) OButton('Delete', icon: 'trash', kind: OKind.danger, compact: true, onTap: () => _delete(c, o)),
          ],
        ),
      ]);
    } else {
      if (o.d.isNotEmpty) parts.add(Text(o.d, style: Ox.b(12)));
      parts.add(_Note(c.can(Bit.rankEdit) ? 'You can only edit ranks below your own.' : 'Only members with the "Manage ranks" action can edit ranks.'));
    }

    parts.add(const OSection('Rank actions'));
    parts.addAll(_actions(c, o));

    return OCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: parts),
    );
  }

  // ------------------------------------------------------------------ actions of a rank
  List<Widget> _actions(OrgController c, RankInfo o) {
    final st = c.st!;
    if (c.isTop(o.r)) return [const _Note('The leader can use every action. Nothing to set here.')];

    final canPerm = c.can(Bit.permEdit);
    final allowedRank = canPerm && c.outranks(o.r);
    final mask = c.permsOf(o.r);
    final out = <Widget>[];
    if (!canPerm) {
      out.add(const _Note('Only members with the "Manage rank actions" action can change these.'));
    } else if (!allowedRank) {
      out.add(const _Note('You can only change the actions of ranks below your own.'));
    }

    final groups = <String>[];
    final by = <String, List<ActionDef>>{};
    for (final a in c.acts) {
      if (!by.containsKey(a.g)) {
        by[a.g] = <ActionDef>[];
        groups.add(a.g);
      }
      by[a.g]!.add(a);
    }
    if (c.acts.isEmpty) out.add(const Loading());

    for (final g in groups) {
      out.add(Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(g.toUpperCase(), style: Ox.label(color: Ox.gold))));
      for (final a in by[g]!) {
        final on = (mask & a.b) != 0;
        var why = '';
        if (!allowedRank) {
          why = '';
        } else if (a.leaderOnly && !st.leader) {
          why = 'Only the leader can hand this out';
        } else if (!st.leader && (st.perms & a.b) == 0) {
          why = 'You do not have this action yourself';
        }
        final locked = !allowedRank || why.isNotEmpty;
        out.add(Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: on ? Ox.gold.withOpacity(.09) : const Color(0x0AFFFFFF),
            border: Border.all(color: on ? Ox.gold.withOpacity(.4) : Ox.lineSoft),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: on ? Ox.gold.withOpacity(.18) : const Color(0x12FFFFFF),
                ),
                alignment: Alignment.center,
                child: OIcon(a.i, size: 17, color: on ? Ox.gold : Ox.mute),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.n, style: Ox.b(12, w: FontWeight.w700)),
                    const SizedBox(height: 1),
                    Text(why.isNotEmpty ? why : a.d, style: Ox.b(10, color: why.isNotEmpty ? Ox.amber : Ox.mute)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OToggle(
                value: on,
                onChanged: locked
                    ? null
                    : (v) {
                        final nm = v ? (mask | a.b) : (mask & ~a.b);
                        c.setPermLocal(o.r, nm);
                        c.send('org:perm', {'r': o.r, 'b': a.b, 'v': v ? 1 : 0});
                      },
              ),
            ],
          ),
        ));
      }
    }

    if (allowedRank && c.ranks.length > 1) {
      final others = c.ranks.where((r) => r.r != o.r && !c.isTop(r.r)).toList();
      out.add(Padding(padding: const EdgeInsets.only(top: 14, bottom: 7), child: Text('COPY ACTIONS FROM ANOTHER RANK', style: Ox.label())));
      out.add(Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final r in others) OChip(r.n, sub: '${r.r}', selected: _copyFrom == r.r, onTap: () => setState(() => _copyFrom = r.r))],
      ));
      if (_copyFrom != 0) {
        out.add(const SizedBox(height: 9));
        out.add(Align(
          alignment: Alignment.centerLeft,
          child: OButton('Copy from ${c.rankName(_copyFrom)}', icon: 'copy', kind: OKind.primary, compact: true, onTap: () {
            c.send('org:permcopy', {'from': _copyFrom, 'to': o.r});
            setState(() => _copyFrom = 0);
          }),
        ));
      }
    }

    if (st.leader) {
      out.add(const SizedBox(height: 14));
      out.add(Align(
        alignment: Alignment.centerLeft,
        child: HoldButton(label: 'Hold to reset all ranks', icon: 'rotate', onConfirm: () => c.send('org:permreset')),
      ));
    }
    return out;
  }

  // ------------------------------------------------------------------ create / delete
  Future<void> _create(OrgController c) async {
    if (c.freeSlots().isEmpty) {
      OrgUi.instance.error('There is no free rank number you can use.');
      return;
    }
    final r = await OrgUi.instance.show<Map<String, dynamic>>((ctx, close) => _CreateRankDialog(c: c, close: close));
    if (r == null) return;
    _pendingSlot = ji(r['slot']);
    c.send('org:rank_create', {'r': r['slot'], 'c': r['copy'], 't': r['name'], 'x': r['desc']});
  }

  Future<void> _delete(OrgController c, RankInfo o) async {
    final n = c.dist.isNotEmpty ? c.memberCount(o.r) : 0;
    final to = await OrgUi.instance.show<int>((ctx, close) => _DeleteRankDialog(c: c, o: o, members: n, close: close));
    if (to == null) return;
    setState(() => _sel = 0);
    c.send('org:rank_delete', {'r': o.r, 'c': to});
  }
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: Ox.sky.withOpacity(.1),
        border: Border.all(color: Ox.sky.withOpacity(.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OIcon('info', size: 14, color: Ox.sky),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Ox.b(10.5, color: const Color(0xFFCFE4FF)))),
        ],
      ),
    );
  }
}

/// One step of the rank ladder: insignia node + connector line.
class _RankItem extends StatelessWidget {
  final OrgController c;
  final RankInfo o;
  final bool selected, last;
  final Color accent;
  final VoidCallback onTap;
  const _RankItem({required this.c, required this.o, required this.selected, required this.accent, required this.last, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final top = c.isTop(o.r);
    final mine = o.r == c.myRank;
    final sub = '${c.dist.isNotEmpty ? '${plural(c.memberCount(o.r), 'member')}  ·  ' : ''}${top ? 'all actions' : plural(c.actCount(o.r), 'action')}';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                const SizedBox(height: 22),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected ? Ox.brand : null,
                    color: selected ? null : const Color(0x44FFFFFF),
                    boxShadow: selected ? [BoxShadow(color: Ox.amber.withOpacity(.8), blurRadius: 8)] : null,
                  ),
                ),
                if (!last) Expanded(child: Container(width: 1.5, color: Ox.line)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Pressable(
                onTap: onTap,
                pressedScale: .98,
                builder: (context, down) => AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: selected ? LinearGradient(colors: [Ox.gold.withOpacity(.22), Ox.orange.withOpacity(.05)]) : null,
                    color: selected ? null : const Color(0x0AFFFFFF),
                    border: Border.all(color: selected ? Ox.gold.withOpacity(.6) : Ox.lineSoft),
                  ),
                  child: Row(
                    children: [
                      OInsignia(o.r, size: 34, accent: accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(12, w: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(9.5, color: Ox.mute)),
                          ],
                        ),
                      ),
                      if (top) const OPill('leader', color: Ox.gold) else if (mine) const OPill('you', color: Ox.teal) else if (o.r == 1) const OPill('start'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// dialogs
// =====================================================================================================================

class _CreateRankDialog extends StatefulWidget {
  final OrgController c;
  final void Function([Object? value]) close;
  const _CreateRankDialog({required this.c, required this.close});

  @override
  State<_CreateRankDialog> createState() => _CreateRankDialogState();
}

class _CreateRankDialogState extends State<_CreateRankDialog> {
  late int _slot = widget.c.freeSlots().first;
  String _name = '', _desc = '';
  int _copy = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final free = c.freeSlots();
    if (!free.contains(_slot) && free.isNotEmpty) _slot = free.first;
    final canPerm = c.can(Bit.permEdit);
    final above = c.st!.leader && c.topRank > 0 && _slot > c.topRank;
    return ODialog(
      title: 'New rank',
      icon: 'plus',
      width: 500,
      onClose: () => widget.close(null),
      actions: [
        OButton('Cancel', compact: true, onTap: () => widget.close(null)),
        OButton('Create rank', icon: 'check', kind: OKind.primary, compact: true, onTap: () {
          final name = cleanText(_name, 24).trim();
          if (name.isEmpty) {
            OrgUi.instance.error('Give the rank a name.');
            return;
          }
          widget.close(<String, dynamic>{'slot': _slot, 'name': name, 'desc': cleanText(_desc, 60).trim(), 'copy': _copy});
        }),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('RANK NUMBER (HIGHER = MORE POWER)', style: Ox.label()),
          const SizedBox(height: 7),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final r in free) OChip('$r', selected: _slot == r, onTap: () => setState(() => _slot = r))]),
          if (above) const _Note('This number is above the current leader rank. It becomes the new leader rank, and the leader moves up to it.'),
          const SizedBox(height: 12),
          OField(label: 'Name', value: _name, hint: 'e.g. Sergeant', max: 24, onChanged: (v) => setState(() => _name = v)),
          const SizedBox(height: 10),
          OField(label: 'Description (optional)', value: _desc, hint: 'What is this rank for?', max: 60, onChanged: (v) => setState(() => _desc = v)),
          if (canPerm && c.ranks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('START WITH THE ACTIONS OF', style: Ox.label()),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OChip('Nothing', selected: _copy == 0, onTap: () => setState(() => _copy = 0)),
                for (final o in c.ranks)
                  if (!c.isTop(o.r)) OChip(o.n, selected: _copy == o.r, onTap: () => setState(() => _copy = o.r)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DeleteRankDialog extends StatefulWidget {
  final OrgController c;
  final RankInfo o;
  final int members;
  final void Function([Object? value]) close;
  const _DeleteRankDialog({required this.c, required this.o, required this.members, required this.close});

  @override
  State<_DeleteRankDialog> createState() => _DeleteRankDialogState();
}

class _DeleteRankDialogState extends State<_DeleteRankDialog> {
  int _to = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.c, o = widget.o, n = widget.members;
    final choices = c.givable().where((g) => g.r != o.r).toList();
    return ODialog(
      title: 'Delete rank',
      icon: 'trash',
      width: 460,
      onClose: () => widget.close(null),
      actions: [
        OButton('Cancel', compact: true, onTap: () => widget.close(null)),
        HoldButton(
          label: n > 0 ? 'Hold: delete and move members' : 'Hold: delete rank',
          icon: 'trash',
          enabled: !(n > 0 && _to == 0),
          onConfirm: () => widget.close(_to),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            n > 0
                ? '${plural(n, 'member')} ${n == 1 ? 'holds' : 'hold'} "${o.n}". Choose the rank they move to:'
                : 'Delete "${o.n}"? This cannot be undone.',
            style: Ox.b(12.5),
          ),
          if (n > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final g in choices) OChip(g.n, sub: '${g.r}', selected: _to == g.r, onTap: () => setState(() => _to = g.r))],
            ),
          ],
        ],
      ),
    );
  }
}
