import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class StatsTab extends StatelessWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      final st = c.st;
      if (st == null) return const SizedBox.shrink();
      return TabPage(
        children: [
          OSplit(
            flexL: 4,
            flexR: 6,
            left: _OnlineDonut(c: c),
            right: _DutyBars(c: c),
          ),
          const SizedBox(height: 12),
          OSplit(
            left: _PerRank(c: c),
            right: _TopDuty(c: c),
          ),
        ],
      );
    });
  }
}

// ---------------------------------------------------------------------------------------------------------------------
class _OnlineDonut extends StatelessWidget {
  final OrgController c;
  const _OnlineDonut({required this.c});

  @override
  Widget build(BuildContext context) {
    final st = c.st!;
    final total = c.roster?.length ?? st.online;
    final online = st.online;
    final duty = c.roster?.where((m) => m.s).length;
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OCardTitle('users', 'Online now'),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: total <= 0 ? 0.0 : (online / total).clamp(0.0, 1.0).toDouble()),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _DonutPainter(v))),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$online', style: Ox.h(34)),
                        Text('OF $total', style: Ox.label()),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(color: Ox.gold, text: 'Online'),
              const SizedBox(width: 14),
              if (duty != null) _Legend(color: Ox.teal, text: '$duty on duty'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 6),
        Text(text, style: Ox.b(10, color: Ox.mute)),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double value;
  _DonutPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 10);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..color = const Color(0x1FFFFFFF),
    );
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: const [Ox.gold, Ox.amber, Ox.orange, Ox.gold],
          stops: const [0, .45, .85, 1],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => o.value != value;
}

// ---------------------------------------------------------------------------------------------------------------------
class _DutyBars extends StatelessWidget {
  final OrgController c;
  const _DutyBars({required this.c});

  @override
  Widget build(BuildContext context) {
    final weeks = c.weeks;
    Widget body;
    if (weeks == null) {
      body = const SizedBox(height: 150, child: Loading());
    } else if (weeks.isEmpty) {
      body = const SizedBox(height: 150, child: OEmpty('No duty data yet.', icon: 'chart'));
    } else {
      final list = weeks.reversed.toList(); // oldest -> newest
      final hours = list.map((w) => (w.m / 60).round()).toList();
      final mx = math.max(1, hours.fold<int>(0, math.max));
      body = SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < hours.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${hours[i]}h', style: Ox.b(9.5, w: FontWeight.w700, color: i == hours.length - 1 ? Ox.gold : Ox.mute)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: hours[i] / mx),
                        duration: Duration(milliseconds: 500 + i * 60),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Container(
                          height: 4 + 100 * v,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: i == hours.length - 1 ? const [Ox.gold, Ox.orange] : [Ox.gold.withOpacity(.55), Ox.amber.withOpacity(.25)],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(i == hours.length - 1 ? 'NOW' : '-${hours.length - 1 - i}W', style: Ox.label()),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [const OCardTitle('chart', 'Duty hours - last weeks'), body],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------
class _PerRank extends StatelessWidget {
  final OrgController c;
  const _PerRank({required this.c});

  @override
  Widget build(BuildContext context) {
    final ranks = c.ranks.reversed.toList();
    var mx = 1;
    for (final o in ranks) {
      mx = math.max(mx, c.memberCount(o.r));
    }
    final accent = Ox.accent(c.st!.acc);
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OCardTitle('layers', 'Members per rank'),
          if (c.dist.isEmpty)
            const Loading()
          else
            for (final o in ranks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    OInsignia(o.r, size: 26, accent: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(11, w: FontWeight.w700)),
                          const SizedBox(height: 4),
                          _Bar(fraction: c.memberCount(o.r) / mx),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${c.memberCount(o.r)}', style: Ox.h(15)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double fraction;
  final Color color;
  const _Bar({required this.fraction, this.color = Ox.gold});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: const Color(0x1FFFFFFF)),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: fraction.clamp(0.0, 1.0).toDouble()),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), gradient: Ox.brandH)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------
class _TopDuty extends StatelessWidget {
  final OrgController c;
  const _TopDuty({required this.c});

  static const List<Color> _medal = [Color(0xFFFFC53D), Color(0xFFC9D2DC), Color(0xFFD08A4E)];

  @override
  Widget build(BuildContext context) {
    final top = c.top;
    var mx = 1;
    for (final t in top ?? const <TopRow>[]) {
      mx = math.max(mx, t.m);
    }
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OCardTitle('clock', 'Top on duty this week'),
          if (top == null)
            const Loading()
          else if (top.isEmpty)
            const OEmpty('No duty time recorded this week.', icon: 'clock')
          else
            for (var i = 0; i < top.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (i < 3 ? _medal[i] : const Color(0xFFFFFFFF)).withOpacity(i < 3 ? .2 : .08),
                        border: Border.all(color: i < 3 ? _medal[i] : Ox.line),
                      ),
                      alignment: Alignment.center,
                      child: Text('${i + 1}', style: Ox.h(13, color: i < 3 ? _medal[i] : Ox.mute)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(top[i].n, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(11.5, w: FontWeight.w700)),
                          const SizedBox(height: 4),
                          _Bar(fraction: top[i].m / mx),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${top[i].m ~/ 60}h ${top[i].m % 60}m', style: Ox.b(10.5, color: Ox.mute, w: FontWeight.w600)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
