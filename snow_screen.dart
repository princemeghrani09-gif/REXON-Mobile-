import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';
import 'snow_controller.dart';
import 'snow_game.dart';
import 'snow_models.dart';
import 'snow_widgets.dart';

/// Snow Catcher event: hub (play / how to play / shop / your items), the mini-game and the reward shop.
/// Full-screen modal over the game; opened from the HUD's event logo.
class SnowScreen extends StatelessWidget {
  const SnowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SnowController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => c.open ? _SnowRoot(c: c) : const SizedBox.shrink(),
    );
  }
}

class _SnowRoot extends StatelessWidget {
  final SnowController c;
  const _SnowRoot({required this.c});

  @override
  Widget build(BuildContext context) {
    final Widget page = switch (c.page) {
      SnowPage.hub => _Hub(key: const ValueKey<String>('hub'), c: c),
      SnowPage.game => SnowGame(key: ValueKey<String>('game${c.runId}')),
      SnowPage.shop => _Shop(key: const ValueKey<String>('shop'), c: c),
    };
    final confirm = c.confirm, celebrate = c.celebrate, toast = c.toast;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Stack(fit: StackFit.expand, children: <Widget>[
        const _Backdrop(),
        // always in the list (stable positions keep the pages' state); the game draws its own snow
        Visibility(visible: c.page != SnowPage.game, child: const SnowFall()),
        AnimatedSwitcher(
          key: const ValueKey<String>('pages'),
          duration: const Duration(milliseconds: 220),
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: <Widget>[...previous, if (current != null) current]),
          child: page,
        ),
        if (c.howTo) _HowTo(c: c),
        if (confirm != null) _Confirm(c: c, r: confirm),
        if (celebrate != null) _Celebrate(c: c, r: celebrate),
        if (toast != null) _Toast(text: toast),
      ]),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: <Widget>[
      Image.asset(snowAsset('sc_bg'), fit: BoxFit.cover, filterQuality: FilterQuality.medium),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0x33041033), Color(0x00041033), Color(0x55041033)],
            stops: <double>[0, 0.45, 1],
          ),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------------------------------------------------------------- hub

class _Hub extends StatelessWidget {
  final SnowController c;
  const _Hub({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    return SnowCanvas(
      child: Stack(children: <Widget>[
        Positioned(left: 22, top: 16, child: ImgButton('sc_btn_home', width: 84, height: 84, onTap: c.close)),
        Positioned(
          left: 150,
          top: 0,
          width: 530,
          height: 265,
          child: _Bob(amp: 6, child: Image.asset(snowAsset('sc_logo'), fit: BoxFit.contain, filterQuality: FilterQuality.medium)),
        ),
        const Positioned(
          left: 95,
          top: 262,
          width: 640,
          child: Center(child: FrostText('Catch the falling snow, trade it for rewards!', size: 21)),
        ),
        Positioned(
          left: 92,
          top: 322,
          child: ImgButton('sc_btn_howto', width: 230, height: 115, onTap: () => c.setHowTo(true)),
        ),
        Positioned(left: 335, top: 298, width: 160, child: _PlayButton(c: c)),
        Positioned(left: 508, top: 322, child: _ShopTile(onTap: () => c.showPage(SnowPage.shop))),
        Positioned(left: 95, top: 518, width: 640, child: _StatsRow(c: c)),
        Positioned(left: 790, top: 34, width: 452, height: 262, child: _BagPanel(c: c)),
        const Positioned(left: 790, top: 318, width: 452, height: 250, child: _GuidePanel()),
      ]),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final SnowController c;
  const _PlayButton({required this.c});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      _Pulse(
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[BoxShadow(color: Color(0x885FB8FF), blurRadius: 30, spreadRadius: 2)],
          ),
          child: ImgButton('sc_btn_play', width: 160, height: 160, onTap: c.starting ? null : c.requestStart),
        ),
      ),
      const SizedBox(height: 4),
      FrostText(c.starting ? 'WAIT...' : 'PLAY', size: 32, gold: true),
    ]);
  }
}

/// Same shape as the "How to play?" picture: blue snowy tile, gift icon, two lines of text.
class _ShopTile extends StatelessWidget {
  final VoidCallback onTap;
  const _ShopTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 230,
        height: 115,
        child: FrostPanel(
          radius: 24,
          glow: true,
          padding: const EdgeInsets.fromLTRB(12, 14, 14, 10),
          child: Row(children: <Widget>[
            Image.asset(snowAsset('sc_gift'), width: 76, height: 76),
            const SizedBox(width: 6),
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: FrostText('Reward\nShop', size: 27, gold: true),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final SnowController c;
  const _StatsRow({required this.c});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
      _Pill(children: <Widget>[
        Image.asset(snowAsset('sc_flake_gold'), width: 30, height: 30),
        const SizedBox(width: 8),
        Text('BEST SCORE', style: snBody(14, color: Sn.light, w: FontWeight.w700)),
        const SizedBox(width: 10),
        FrostText(snGrouped(c.best), size: 24, family: Sn.num, gold: true),
      ]),
      const SizedBox(width: 14),
      if (c.maxRuns > 0)
        _Pill(children: <Widget>[
          Text('PLAYS TODAY', style: snBody(14, color: Sn.light, w: FontWeight.w700)),
          const SizedBox(width: 10),
          FrostText('${c.runs} / ${c.maxRuns}', size: 24, family: Sn.num),
        ])
      else if (!c.serverSeen)
        _Pill(children: <Widget>[Text('Connecting to the server...', style: snBody(14, color: Sn.ice))]),
    ]);
  }
}

class _Pill extends StatelessWidget {
  final List<Widget> children;
  const _Pill({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xCC0A2363),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x995FB8FF), width: 2),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _BagPanel extends StatelessWidget {
  final SnowController c;
  const _BagPanel({required this.c});

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      icicles: true,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
      child: Column(children: <Widget>[
        const FrostText('MY SNOW BAG', size: 26, gold: true),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[for (final cur in kSnowCurrencies) _BagSlot(cur: cur, count: c.inv[cur.key] ?? 0)],
        ),
      ]),
    );
  }
}

class _BagSlot extends StatelessWidget {
  final SnowCurrency cur;
  final int count;
  const _BagSlot({required this.cur, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0x80041033),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x665FB8FF), width: 1.5),
      ),
      child: Row(children: <Widget>[
        Image.asset(snowAsset(cur.asset), width: 48, height: 48, filterQuality: FilterQuality.medium),
        const SizedBox(width: 6),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            FittedBox(fit: BoxFit.scaleDown, child: FrostText(snGrouped(count), size: 26, family: Sn.num)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(cur.name, style: snBody(11, color: Sn.light, w: FontWeight.w700))),
          ]),
        ),
      ]),
    );
  }
}

class _GuidePanel extends StatelessWidget {
  const _GuidePanel();

  static String _tag(SnowItemDef d) => switch (d.kind) {
        SnowKind.cocoa => '+5 SEC',
        SnowKind.bell => 'x2',
        SnowKind.mitten => 'WIDE',
        SnowKind.bomb => 'AVOID',
        _ => '+${d.points}',
      };

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
      child: Column(children: <Widget>[
        const FrostText('WHAT TO CATCH', size: 26, gold: true),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 6,
          children: <Widget>[
            for (final d in kSnowItems)
              SizedBox(
                width: 80,
                child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                  Image.asset(snowAsset(d.asset), width: 50, height: 50, filterQuality: FilterQuality.medium),
                  const SizedBox(height: 2),
                  FrostText(_tag(d),
                      size: 17,
                      family: Sn.num,
                      gold: d.points >= 5 || d.kind == SnowKind.bell,
                      fill: d.kind == SnowKind.bomb ? const Color(0xFFFF7A86) : null),
                ]),
              ),
          ],
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------------------------------------------------- shop

class _Shop extends StatelessWidget {
  final SnowController c;
  const _Shop({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    final list = c.shop.where((r) => c.shopTab == 'skin' ? r.isSkin : !r.isSkin).toList();
    return Stack(fit: StackFit.expand, children: <Widget>[
      Container(color: const Color(0x4D041033)),
      SnowCanvas(
        child: Stack(children: <Widget>[
          Positioned(
            left: 22,
            top: 16,
            child: ImgButton('sc_btn_home', width: 84, height: 84, onTap: () => c.showPage(SnowPage.hub)),
          ),
          const Positioned(left: 124, top: 20, child: FrostText('REWARD SHOP', size: 48, gold: true)),
          Positioned(right: 22, top: 26, child: _InvBar(c: c)),
          Positioned(
            left: 126,
            top: 98,
            child: Row(children: <Widget>[
              _TabButton(label: 'MONEY', icon: 'sc_cash', selected: c.shopTab != 'skin', onTap: () => c.setShopTab('money')),
              const SizedBox(width: 14),
              _TabButton(label: 'SKINS', icon: 'sc_outfit_frost', selected: c.shopTab == 'skin', onTap: () => c.setShopTab('skin')),
            ]),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 170,
            bottom: 8,
            child: list.isEmpty
                ? Center(child: Text('Nothing here yet', style: snBody(18)))
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 50),
                    child: Row(children: <Widget>[
                      for (var i = 0; i < list.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 20),
                        _RewardCard(c: c, r: list[i]),
                      ],
                    ]),
                  ),
          ),
        ]),
      ),
    ]);
  }
}

class _InvBar extends StatelessWidget {
  final SnowController c;
  const _InvBar({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xD90A2363),
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: const Color(0xAA5FB8FF), width: 2),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
        for (var i = 0; i < kSnowCurrencies.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 16),
          ItemCount(kSnowCurrencies[i].asset, c.inv[kSnowCurrencies[i].key] ?? 0, size: 30),
        ],
      ]),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label, icon;
  final bool selected;
  final VoidCallback onTap;
  const _TabButton({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FrostButton(label, icon: icon, gold: selected, height: 56, width: 190, onTap: onTap);
  }
}

class _RewardCard extends StatelessWidget {
  final SnowController c;
  final SnowReward r;
  const _RewardCard({required this.c, required this.r});

  @override
  Widget build(BuildContext context) {
    final owned = r.isSkin && c.owned.contains(r.id);
    final can = c.canAfford(r);
    final busy = c.buying == r.id;
    final legendary = r.desc.toLowerCase().contains('legendary');
    final Widget button;
    if (owned) {
      button = FrostButton('WEAR', icon: r.icon, height: 52, width: 230, onTap: () => c.wear(r));
    } else if (busy) {
      button = const FrostButton('WAIT...', gold: true, height: 52, width: 230);
    } else {
      button = FrostButton(can ? 'EXCHANGE' : 'NEED MORE',
          gold: can, height: 52, width: 230, onTap: can && c.buying == null ? () => c.askExchange(r) : null);
    }
    return SizedBox(
      width: 280,
      height: 404,
      child: FrostPanel(
        glow: can && !owned,
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 16),
        child: Column(children: <Widget>[
          SizedBox(
            height: 172,
            child: Stack(alignment: Alignment.center, children: <Widget>[
              CustomPaint(size: const Size(190, 172), painter: _GlowPainter(legendary || !r.isSkin ? Sn.gold : Sn.light)),
              Image.asset(snowAsset(r.icon), width: 156, height: 156, filterQuality: FilterQuality.medium),
              if (legendary) const Positioned(top: 0, right: 0, child: _Badge('LEGENDARY')),
              if (owned) const Positioned(top: 0, right: 0, child: _Badge('OWNED', color: Sn.green)),
            ]),
          ),
          FittedBox(fit: BoxFit.scaleDown, child: FrostText(r.name, size: 28, gold: !r.isSkin || legendary)),
          const SizedBox(height: 2),
          Text(r.desc, maxLines: 1, overflow: TextOverflow.ellipsis, style: snBody(13)),
          const Spacer(),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: <Widget>[
              for (final e in r.cost.entries)
                ItemCount(snowCurrency(e.key).asset, e.value,
                    size: 28, color: (c.inv[e.key] ?? 0) >= e.value ? Sn.snow : const Color(0xFFFF8A8A)),
            ],
          ),
          const SizedBox(height: 14),
          button,
        ]),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, {this.color = Sn.gold});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Sn.navy, width: 2),
      ),
      child: Text(text,
          style: const TextStyle(
            fontFamily: Sn.num,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Sn.navy,
            letterSpacing: 0.6,
            decoration: TextDecoration.none,
          )),
    );
  }
}

/// Soft light behind an icon.
class _GlowPainter extends CustomPainter {
  final Color color;
  _GlowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.55;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: <Color>[color.withOpacity(0.55), color.withOpacity(0)])
              .createShader(Rect.fromCircle(center: c, radius: r)));
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) => old.color != color;
}

// ------------------------------------------------------------------------------------------------------------- pop-ups

class _HowTo extends StatelessWidget {
  final SnowController c;
  const _HowTo({required this.c});

  @override
  Widget build(BuildContext context) {
    return SnowScrim(
      onTap: () => c.setHowTo(false),
      child: SnowCanvas(
        child: Center(
          child: SizedBox(
            width: 960,
            child: FrostPanel(
              icicles: true,
              padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                const FrostText('HOW TO PLAY', size: 38, gold: true),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                  SizedBox(
                    width: 340,
                    child: Column(children: const <Widget>[
                      _Rule('sc_basket', 'Drag anywhere on the screen to move the basket.'),
                      _Rule('sc_bomb', 'You have 3 lives. Every frost bomb you catch takes one.'),
                      _Rule('sc_cocoa', 'A run lasts 60 seconds. Hot cocoa adds 5 more.'),
                      _Rule('sc_gift', 'What you catch goes to your bag. Trade it in the Reward Shop.'),
                    ]),
                  ),
                  Container(width: 2, height: 300, margin: const EdgeInsets.symmetric(horizontal: 18), color: const Color(0x445FB8FF)),
                  Expanded(
                    child: Wrap(spacing: 10, runSpacing: 6, children: <Widget>[
                      for (final d in kSnowItems)
                        SizedBox(
                          width: 260,
                          height: 54,
                          child: Row(children: <Widget>[
                            Image.asset(snowAsset(d.asset), width: 46, height: 46, filterQuality: FilterQuality.medium),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    FrostText(d.name, size: 17, align: TextAlign.left),
                                    Text(d.info,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: snBody(12.5, color: d.kind == SnowKind.bomb ? const Color(0xFFFF9AA4) : Sn.ice)),
                                  ]),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                  FrostButton('GOT IT', height: 56, width: 190, onTap: () => c.setHowTo(false)),
                  const SizedBox(width: 20),
                  FrostButton('PLAY NOW', gold: true, height: 56, width: 220, onTap: () {
                    c.setHowTo(false);
                    c.requestStart();
                  }),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final String asset, text;
  const _Rule(this.asset, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: <Widget>[
        SizedBox(width: 64, height: 56, child: Image.asset(snowAsset(asset), fit: BoxFit.contain)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: snBody(15.5, color: Sn.snow))),
      ]),
    );
  }
}

class _Confirm extends StatelessWidget {
  final SnowController c;
  final SnowReward r;
  const _Confirm({required this.c, required this.r});

  @override
  Widget build(BuildContext context) {
    return SnowScrim(
      onTap: c.cancelExchange,
      child: SnowCanvas(
        child: Center(
          child: SizedBox(
            width: 540,
            child: FrostPanel(
              icicles: true,
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                const FrostText('EXCHANGE?', size: 36, gold: true),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                  Stack(alignment: Alignment.center, children: <Widget>[
                    CustomPaint(size: const Size(120, 110), painter: _GlowPainter(r.isSkin ? Sn.light : Sn.gold)),
                    Image.asset(snowAsset(r.icon), width: 104, height: 104),
                  ]),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: <Widget>[
                      FrostText(r.name, size: 30, gold: !r.isSkin, align: TextAlign.left),
                      const SizedBox(height: 4),
                      Text(r.isSkin ? 'Your character wears it right away.' : 'The money goes straight to your pocket.',
                          style: snBody(15)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                Text('COST', style: snBody(14, color: Sn.light, w: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(spacing: 18, runSpacing: 6, alignment: WrapAlignment.center, children: <Widget>[
                  for (final e in r.cost.entries) ItemCount(snowCurrency(e.key).asset, e.value, size: 32),
                ]),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
                  FrostButton('CANCEL', height: 56, width: 170, onTap: c.cancelExchange),
                  const SizedBox(width: 20),
                  FrostButton('YES, EXCHANGE', gold: true, height: 56, width: 250, onTap: () => c.exchange(r)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Celebrate extends StatelessWidget {
  final SnowController c;
  final SnowReward r;
  const _Celebrate({required this.c, required this.r});

  @override
  Widget build(BuildContext context) {
    return SnowScrim(
      onTap: c.closeCelebrate,
      color: const Color(0xE6041033),
      child: SnowCanvas(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (context, t, child) => Transform.scale(scale: t, child: child),
            child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
              const FrostText('YOU GOT IT!', size: 52, gold: true),
              const SizedBox(height: 4),
              SizedBox(
                width: 300,
                height: 250,
                child: Stack(alignment: Alignment.center, children: <Widget>[
                  const _SpinRays(size: 300),
                  Image.asset(snowAsset(r.icon), width: 180, height: 180),
                ]),
              ),
              FrostText(r.name, size: 36, gold: !r.isSkin),
              const SizedBox(height: 6),
              Text(r.isSkin ? 'Your new skin is on. Enjoy the winter look!' : 'The money was added to your pocket.',
                  style: snBody(17, color: Sn.snow)),
              const SizedBox(height: 20),
              FrostButton('AWESOME!', gold: true, height: 58, width: 230, onTap: c.closeCelebrate),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final String text;
  const _Toast({required this.text});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top + 12;
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: IgnorePointer(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xEE0A2363),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Sn.light, width: 1.5),
              boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x66041033), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: Text(text, textAlign: TextAlign.center, style: snBody(14, color: Sn.snow)),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------------------------- motion

/// Falling snow in front of the background (hub / shop). The game draws its own.
class SnowFall extends StatefulWidget {
  const SnowFall({super.key});

  @override
  State<SnowFall> createState() => _SnowFallState();
}

class _SnowFallState extends State<SnowFall> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  final List<List<double>> _f = <List<double>>[]; // x, y (0..1), radius, speed, phase, alpha
  final math.Random _rnd = math.Random();
  double _t = 0, _lastV = 0;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 70; i++) {
      final far = _rnd.nextDouble();
      _f.add(<double>[_rnd.nextDouble(), _rnd.nextDouble(), 1 + far * 2.6, 0.03 + far * 0.07, _rnd.nextDouble() * 6.28, 0.3 + far * 0.55]);
    }
    _c.addListener(_move);
  }

  void _move() {
    double dt = _c.value - _lastV;
    _lastV = _c.value;
    if (dt < 0) dt += 1; // wrapped
    if (dt > 0.05 || GameBridge.instance.paused.value) return;
    _t += dt;
    for (final f in _f) {
      f[1] += f[3] * dt;
      if (f[1] > 1.02) {
        f[1] = -0.02;
        f[0] = _rnd.nextDouble();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(painter: _SnowFallPainter(this)));
  }
}

class _SnowFallPainter extends CustomPainter {
  final _SnowFallState s;
  _SnowFallPainter(this.s) : super(repaint: s._c);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    final k = size.height / kSnowH;
    for (final f in s._f) {
      p.color = Color.fromRGBO(255, 255, 255, f[5]);
      final x = f[0] * size.width + math.sin(s._t * 0.9 + f[4]) * 12 * k;
      canvas.drawCircle(Offset(x, f[1] * size.height), f[2] * k, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowFallPainter old) => old.s != s;
}

/// Floats its child gently up and down.
class _Bob extends StatefulWidget {
  final Widget child;
  final double amp;
  const _Bob({required this.child, this.amp = 6});

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, (Curves.easeInOut.transform(_c.value) - 0.5) * 2 * widget.amp), child: child),
    );
  }
}

/// Breathes its child (play button).
class _Pulse extends StatefulWidget {
  final Widget child;
  const _Pulse({required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.scale(scale: 1 + 0.05 * Curves.easeInOut.transform(_c.value), child: child),
    );
  }
}

/// Slowly turning gold light rays (reward pop-up).
class _SpinRays extends StatefulWidget {
  final double size;
  const _SpinRays({required this.size});

  @override
  State<_SpinRays> createState() => _SpinRaysState();
}

class _SpinRaysState extends State<_SpinRays> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Transform.rotate(
        angle: _c.value * math.pi * 2,
        child: CustomPaint(size: Size.square(widget.size), painter: _RaysPainter()),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    final rays = Path();
    const n = 14;
    for (var i = 0; i < n; i++) {
      final a = i * math.pi * 2 / n;
      rays
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.09) * r, c.dy + math.sin(a - 0.09) * r)
        ..lineTo(c.dx + math.cos(a + 0.09) * r, c.dy + math.sin(a + 0.09) * r)
        ..close();
    }
    canvas.drawPath(
        rays,
        Paint()
          ..shader = RadialGradient(colors: <Color>[Sn.gold.withOpacity(0.75), Sn.gold.withOpacity(0)]).createShader(rect));
    canvas.drawCircle(
        c,
        r * 0.55,
        Paint()
          ..shader =
              RadialGradient(colors: <Color>[const Color(0xCCFFF3C4), const Color(0x00FFC53D)]).createShader(rect.deflate(r * 0.45)));
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => false;
}
