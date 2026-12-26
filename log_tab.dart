import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class LogTab extends StatelessWidget {
  const LogTab({super.key});

  static Color _tone(String s) {
    final t = s.toLowerCase();
    bool has(List<String> w) => w.any(t.contains);
    if (has(['kick', 'remov', 'fired', 'delet', 'left', 'reset'])) return Ox.rose;
    if (has(['invit', 'join', 'accept', 'recruit'])) return Ox.teal;
    if (has(['rank', 'promot', 'demot', 'perm', 'action'])) return Ox.gold;
    if (has(['deposit', 'withdr', 'paid', 'pay', 'bonus', r'$'])) return Ox.sky;
    if (has(['announce', 'motd', 'message', 'detail', 'colour', 'color'])) return Ox.violet;
    return Ox.mute;
  }

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      if (c.st == null) return const SizedBox.shrink();
      final logs = c.logs;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Expanded(child: Text('ORGANISATION LOG', style: Ox.h(16, spacing: 1))),
                OButton('Refresh', icon: 'rotate', compact: true, onTap: c.refreshLogs),
              ],
            ),
          ),
          Expanded(
            child: logs == null
                ? const Loading()
                : logs.isEmpty
                    ? const OEmpty('Nothing logged yet.', icon: 'scroll')
                    : ListView.builder(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                        itemCount: logs.length,
                        itemBuilder: (context, i) => _Row(e: logs[i], last: i == logs.length - 1),
                      ),
          ),
        ],
      );
    });
  }
}

class _Row extends StatelessWidget {
  final LogEntry e;
  final bool last;
  const _Row({required this.e, required this.last});

  @override
  Widget build(BuildContext context) {
    final tone = LogTab._tone(e.x);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tone,
                    boxShadow: [BoxShadow(color: tone.withOpacity(.6), blurRadius: 7)],
                  ),
                ),
                if (!last) Expanded(child: Container(width: 1.5, color: Ox.line)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(e.a, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(11.5, w: FontWeight.w700, color: Ox.gold))),
                      const SizedBox(width: 8),
                      Text(e.t, style: Ox.b(9.5, color: Ox.dim)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(e.x, style: Ox.b(11.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
