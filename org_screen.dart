import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'controller.dart';
import 'icons.dart';
import 'models.dart';
import 'tabs/announce_tab.dart';
import 'tabs/funds_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/log_tab.dart';
import 'tabs/members_tab.dart';
import 'tabs/ranks_tab.dart';
import 'tabs/settings_tab.dart';
import 'tabs/stats_tab.dart';
import 'theme.dart';
import 'ui.dart';
import 'widgets.dart';

/// Organisation menu (Flutter replacement of screens/org.js). Opened by the server: WebUI_Open(playerid, "org").
class OrgScreen extends StatelessWidget {
  const OrgScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = OrgController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => c.open ? const _OrgRoot() : const SizedBox.shrink(),
    );
  }
}

class _TabDef {
  final OrgTab tab;
  final String label, icon;
  const _TabDef(this.tab, this.label, this.icon);
}

const List<_TabDef> _tabs = [
  _TabDef(OrgTab.home, 'Home', 'home'),
  _TabDef(OrgTab.members, 'Members', 'users'),
  _TabDef(OrgTab.ranks, 'Ranks', 'layers'),
  _TabDef(OrgTab.announce, 'Announce', 'megaphone'),
  _TabDef(OrgTab.funds, 'Funds', 'wallet'),
  _TabDef(OrgTab.stats, 'Stats', 'chart'),
  _TabDef(OrgTab.log, 'Log', 'scroll'),
  _TabDef(OrgTab.settings, 'Settings', 'sliders'),
];

class _OrgRoot extends StatefulWidget {
  const _OrgRoot();

  @override
  State<_OrgRoot> createState() => _OrgRootState();
}

class _OrgRootState extends State<_OrgRoot> with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 340))..forward();
  late final Animation<double> _curve = CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    const gap = 10.0;
    return DefaultTextStyle(
      style: Ox.base,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _BackdropPainter()))),
          FadeTransition(
            opacity: _curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: .965, end: 1).animate(_curve),
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left + gap, pad.top + gap, pad.right + gap, pad.bottom + gap),
                child: const _Frame(),
              ),
            ),
          ),
          _ModalLayer(pad: pad),
          _ToastLayer(top: pad.top + 18),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// backdrop: dusk skyline in launcher colours
// =====================================================================================================================

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  void _skyline(Canvas canvas, Size size, int seed, double baseY, double maxH, Color color, bool windows) {
    final rnd = math.Random(seed);
    final paint = Paint()..color = color;
    final lit = Paint()..color = Ox.gold.withOpacity(.5);
    var x = -10.0;
    while (x < size.width) {
      final bw = 16 + rnd.nextDouble() * 30;
      final bh = maxH * (.25 + rnd.nextDouble() * .75);
      final top = baseY - bh;
      canvas.drawRect(Rect.fromLTWH(x, top, bw, size.height - top), paint);
      if (windows) {
        for (var wy = top + 8; wy < baseY + 20 && wy < size.height - 4; wy += 9) {
          for (var wx = x + 4; wx < x + bw - 4; wx += 7) {
            if (rnd.nextDouble() < .1) canvas.drawRect(Rect.fromLTWH(wx, wy, 2.6, 3.4), lit);
          }
        }
      }
      x += bw + 1 + rnd.nextDouble() * 4;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF07050A), Color(0xFF190D10), Color(0xFF3B1A0E), Color(0xFF8E3C12)],
          stops: [0, .5, .8, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.55, 1.05),
          radius: .9,
          colors: [Ox.amber.withOpacity(.5), Ox.orange.withOpacity(.0)],
        ).createShader(rect),
    );
    _skyline(canvas, size, 3, size.height * .8, size.height * .34, const Color(0xFF150B09), false);
    _skyline(canvas, size, 9, size.height * .93, size.height * .38, const Color(0xFF0A0605), true);
    canvas.drawRect(rect, Paint()..color = const Color(0x8C040302));
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}

// =====================================================================================================================
// frame: header + navigation + content
// =====================================================================================================================

class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) {
    final c = OrgController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final st = c.st;
        return OPanel(
          cut: 16,
          strong: true,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(c: c, st: st),
              Container(height: 1, color: Ox.lineSoft),
              Expanded(
                child: st == null
                    ? const _Loading()
                    : LayoutBuilder(
                        builder: (context, box) {
                          final wide = box.maxWidth >= 620;
                          final content = ClipRect(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 190),
                              child: KeyedSubtree(key: ValueKey<OrgTab>(c.tab), child: _tabBody(c.tab)),
                            ),
                          );
                          if (wide) {
                            return Row(
                              children: [
                                _Rail(c: c),
                                Container(width: 1, color: Ox.lineSoft),
                                Expanded(child: content),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Expanded(child: content),
                              Container(height: 1, color: Ox.lineSoft),
                              _BottomBar(c: c),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabBody(OrgTab t) {
    switch (t) {
      case OrgTab.home:
        return const HomeTab();
      case OrgTab.members:
        return const MembersTab();
      case OrgTab.ranks:
        return const RanksTab();
      case OrgTab.announce:
        return const AnnounceTab();
      case OrgTab.funds:
        return const FundsTab();
      case OrgTab.stats:
        return const StatsTab();
      case OrgTab.log:
        return const LogTab();
      case OrgTab.settings:
        return const SettingsTab();
    }
  }
}

class _Loading extends StatefulWidget {
  const _Loading();

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(turns: _c, child: const OIcon('hex', size: 38, color: Ox.gold)),
          const SizedBox(height: 12),
          Text('LOADING ORGANISATION', style: Ox.label()),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final OrgController c;
  final OrgState? st;
  const _Header({required this.c, required this.st});

  @override
  Widget build(BuildContext context) {
    final accent = Ox.accent(st?.acc ?? 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 11),
      child: Row(
        children: [
          OEmblem(st?.name ?? '?', accent: accent, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  st == null ? 'ORGANISATION' : st!.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ox.h(21, spacing: 1.2),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (st != null && st!.leader) ...[const OIcon('crown', size: 12, color: Ox.gold), const SizedBox(width: 5)],
                    Flexible(
                      child: Text(
                        st == null ? 'Connecting...' : (st!.leader ? 'Leader' : c.rankName(st!.rank)).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ox.label(color: Ox.gold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (st != null) ...[
            _FundsChip(value: st!.funds),
            const SizedBox(width: 8),
            _DutySwitch(on: st!.shift, onTap: () => c.send('org:shift')),
            const SizedBox(width: 10),
          ],
          OIconButton('x', onTap: () => c.closeMenu(), size: 34),
        ],
      ),
    );
  }
}

class _FundsChip extends StatelessWidget {
  final int value;
  const _FundsChip({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: Ox.gold.withOpacity(.1),
        border: Border.all(color: Ox.gold.withOpacity(.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OIcon('coin', size: 15, color: Ox.gold),
          const SizedBox(width: 7),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(money(v), style: Ox.h(14.5, color: Ox.gold, spacing: .3)),
          ),
        ],
      ),
    );
  }
}

class _DutySwitch extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const _DutySwitch({required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      builder: (context, down) => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: on ? Ox.teal.withOpacity(.14) : const Color(0x12FFFFFF),
          border: Border.all(color: on ? Ox.teal.withOpacity(.7) : Ox.line),
          boxShadow: on ? [BoxShadow(color: Ox.teal.withOpacity(.25), blurRadius: 12)] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 22,
              height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, color: on ? Ox.teal : const Color(0x33FFFFFF)),
              alignment: Alignment.center,
              child: OIcon('power', size: 12, color: on ? const Color(0xFF05241A) : Ox.mute),
            ),
            const SizedBox(width: 8),
            Text(on ? 'ON DUTY' : 'OFF DUTY', style: Ox.b(10, w: FontWeight.w700, spacing: .9, color: on ? Ox.teal : Ox.mute)),
          ],
        ),
      ),
    );
  }
}

// =====================================================================================================================
// navigation
// =====================================================================================================================

class _Rail extends StatelessWidget {
  final OrgController c;
  const _Rail({required this.c});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        child: Column(
          children: [
            for (final t in _tabs)
              if (c.isTabVisible(t.tab)) _RailItem(def: t, selected: c.tab == t.tab, onTap: () => c.selectTab(t.tab)),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final _TabDef def;
  final bool selected;
  final VoidCallback onTap;
  const _RailItem({required this.def, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Pressable(
        onTap: onTap,
        pressedScale: .97,
        builder: (context, down) => AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: selected ? LinearGradient(colors: [Ox.gold.withOpacity(.24), Ox.orange.withOpacity(.06)]) : null,
            border: Border.all(color: selected ? Ox.gold.withOpacity(.55) : const Color(0x00000000)),
          ),
          child: Row(
            children: [
              OIcon(def.icon, size: 18, color: selected ? Ox.gold : Ox.mute),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  def.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ox.b(10.5, w: FontWeight.w700, spacing: .8, color: selected ? Ox.text : Ox.mute),
                ),
              ),
              if (selected) Container(width: 4, height: 4, decoration: const BoxDecoration(shape: BoxShape.circle, color: Ox.gold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final OrgController c;
  const _BottomBar({required this.c});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          for (final t in _tabs)
            if (c.isTabVisible(t.tab))
              Pressable(
                onTap: () => c.selectTab(t.tab),
                builder: (context, down) {
                  final sel = c.tab == t.tab;
                  return Container(
                    width: 62,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: sel ? Ox.gold.withOpacity(.16) : const Color(0x00000000),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OIcon(t.icon, size: 18, color: sel ? Ox.gold : Ox.mute),
                        const SizedBox(height: 3),
                        Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(8.5, w: FontWeight.w700, color: sel ? Ox.gold : Ox.mute)),
                      ],
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// modals + toast
// =====================================================================================================================

class _ModalLayer extends StatelessWidget {
  final EdgeInsets pad;
  const _ModalLayer({required this.pad});

  @override
  Widget build(BuildContext context) {
    final ui = OrgUi.instance;
    return AnimatedBuilder(
      animation: ui,
      builder: (context, _) {
        if (ui.modals.isEmpty) return const SizedBox.shrink();
        return Stack(
          fit: StackFit.expand,
          children: [
            for (final e in ui.modals)
              KeyedSubtree(
                key: ValueKey<int>(e.id),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: e.dismissible ? () => ui.closeEntry(e, null) : null,
                  child: Container(
                    color: const Color(0xB3050302),
                    padding: EdgeInsets.fromLTRB(pad.left + 18, pad.top + 14, pad.right + 18, pad.bottom + 14),
                    child: Align(
                      alignment: e.align,
                      child: GestureDetector(
                        onTap: () {}, // swallow taps inside the dialog
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 190),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, child) => Opacity(
                            opacity: v,
                            child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
                          ),
                          child: e.builder(context, ([Object? value]) => ui.closeEntry(e, value)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ToastLayer extends StatelessWidget {
  final double top;
  const _ToastLayer({required this.top});

  @override
  Widget build(BuildContext context) {
    final ui = OrgUi.instance;
    return AnimatedBuilder(
      animation: ui,
      builder: (context, _) {
        final color = ui.toastKind == ToastKind.ok ? Ox.teal : (ui.toastKind == ToastKind.error ? Ox.rose : Ox.gold);
        final icon = ui.toastKind == ToastKind.ok ? 'check' : (ui.toastKind == ToastKind.error ? 'alert' : 'info');
        return Positioned(
          top: top,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: ui.toastOn ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: AnimatedSlide(
                  offset: ui.toastOn ? Offset.zero : const Offset(0, -.6),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xF0161009),
                      border: Border.all(color: color.withOpacity(.7)),
                      boxShadow: [BoxShadow(color: color.withOpacity(.3), blurRadius: 18)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OIcon(icon, size: 16, color: color),
                        const SizedBox(width: 9),
                        Text(ui.toastText, style: Ox.b(12, w: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
