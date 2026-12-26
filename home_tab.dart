import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      final st = c.st;
      if (st == null) return const SizedBox.shrink();
      return TabPage(
        children: [
          if (st.motd.isNotEmpty) ...[_Motd(text: st.motd), const SizedBox(height: 12)],
          _Hero(c: c, st: st),
          const SizedBox(height: 12),
          _Kpis(c: c, st: st),
          const SizedBox(height: 12),
          OSplit(
            flexL: 5,
            flexR: 6,
            left: _About(text: st.about),
            right: _OnlineNow(c: c),
          ),
        ],
      );
    });
  }
}

class _Motd extends StatelessWidget {
  final String text;
  const _Motd({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(colors: [Ox.amber.withOpacity(.22), Ox.orange.withOpacity(.07)]),
        border: Border.all(color: Ox.amber.withOpacity(.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: Ox.brand),
            alignment: Alignment.center,
            child: const OIcon('bell', size: 15, color: Color(0xFF1B1100)),
          ),
          const SizedBox(width: 11),
          Expanded(child: Text(text, style: Ox.b(12, w: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final OrgController c;
  final OrgState st;
  const _Hero({required this.c, required this.st});

  @override
  Widget build(BuildContext context) {
    final accent = Ox.accent(st.acc);
    final mr = st.rank;
    final ro = c.rankObj(mr);
    final ranks = c.ranks;
    RankInfo? next;
    for (final o in ranks) {
      if (next == null && o.r > mr) next = o;
    }

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text((st.leader ? 'Leader' : 'Your rank').toUpperCase(), style: Ox.label(color: Ox.gold)),
        const SizedBox(height: 4),
        Text(c.rankName(mr).toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.h(27, spacing: 1)),
        if (ro != null && ro.d.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(ro.d, maxLines: 2, overflow: TextOverflow.ellipsis, style: Ox.b(11, color: Ox.mute)),
        ],
        if (ranks.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              for (final o in ranks)
                Expanded(
                  child: Container(
                    height: 6,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: o.r <= mr ? Ox.brandH : null,
                      color: o.r <= mr ? null : const Color(0x24FFFFFF),
                      boxShadow: o.r == mr ? [BoxShadow(color: Ox.amber.withOpacity(.7), blurRadius: 8)] : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(next != null ? 'Next rank: ${next.n}' : 'Highest rank of the organisation', style: Ox.b(10, color: Ox.mute)),
        ],
      ],
    );

    final shift = OButton(
      st.shift ? 'End shift' : 'Start shift',
      icon: 'power',
      kind: st.shift ? OKind.danger : OKind.primary,
      onTap: () => c.send('org:shift'),
    );

    return OPanel(
      cut: 14,
      glow: accent,
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 480;
          final row = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              OInsignia(mr, size: 92, accent: accent),
              const SizedBox(width: 16),
              Expanded(child: info),
              if (wide) ...[const SizedBox(width: 14), shift],
            ],
          );
          if (wide) return row;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [row, const SizedBox(height: 12), shift]);
        },
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  final OrgController c;
  final OrgState st;
  const _Kpis({required this.c, required this.st});

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      OStatTile(icon: 'coin', label: 'Funds', value: money(st.funds), color: Ox.gold),
      OStatTile(icon: 'users', label: 'Members', value: c.roster != null ? '${c.roster!.length}' : '-', color: Ox.sky),
      OStatTile(icon: 'activity', label: 'Online', value: '${st.online}', color: Ox.teal),
      OStatTile(icon: 'userplus', label: 'Recruiting', value: st.rec ? 'Open' : 'Closed', color: st.rec ? Ox.teal : Ox.mute),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 560) {
          return Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: tiles[i])],
            ],
          );
        }
        final w = (box.maxWidth - 8) / 2;
        return Wrap(spacing: 8, runSpacing: 8, children: [for (final t in tiles) SizedBox(width: w, child: t)]);
      },
    );
  }
}

class _About extends StatelessWidget {
  final String text;
  const _About({required this.text});

  @override
  Widget build(BuildContext context) {
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OCardTitle('info', 'About'),
          Text(text.isEmpty ? 'No description yet.' : text, style: Ox.b(12, color: text.isEmpty ? Ox.dim : Ox.text)),
        ],
      ),
    );
  }
}

class _OnlineNow extends StatelessWidget {
  final OrgController c;
  const _OnlineNow({required this.c});

  @override
  Widget build(BuildContext context) {
    final roster = c.roster;
    final on = (roster ?? const <Member>[]).where((m) => m.online).take(8).toList();
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OCardTitle('users', 'Online now', trailing: roster == null ? null : OPill('${on.length}', color: Ox.teal)),
          if (roster == null)
            const Loading()
          else if (on.isEmpty)
            const OEmpty('Nobody else is online.', icon: 'users')
          else
            for (final m in on)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    OAvatar(m.n, size: 32, online: true, duty: m.s),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(12, w: FontWeight.w700)),
                          Text(c.rankName(m.r), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(10, color: Ox.mute)),
                        ],
                      ),
                    ),
                    if (m.s) const OPill('on duty', color: Ox.teal),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
