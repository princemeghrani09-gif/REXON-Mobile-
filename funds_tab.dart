import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'common.dart';

class FundsTab extends StatelessWidget {
  const FundsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      final st = c.st;
      if (st == null) return const SizedBox.shrink();
      final canWithdraw = c.can(Bit.funds);
      return TabPage(
        children: [
          OPanel(
            cut: 14,
            glow: Ox.amber,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Ox.brand,
                    boxShadow: [BoxShadow(color: Ox.amber.withOpacity(.5), blurRadius: 22)],
                  ),
                  alignment: Alignment.center,
                  child: const OIcon('coin', size: 34, color: Color(0xFF1B1100)),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ORGANISATION ACCOUNT', style: Ox.label(color: Ox.gold)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: st.funds.toDouble()),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(money(v), style: Ox.h(40, spacing: .5)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OSplit(
            left: _Box(
              icon: 'plus',
              title: 'Deposit',
              text: 'Every member can put cash into the account.',
              button: 'Deposit',
              enabled: true,
              onTap: () async {
                final a = await OrgUi.instance.amount('Deposit', confirmLabel: 'Deposit', icon: 'plus', note: 'The money is taken from your cash.');
                if (a != null && a > 0) c.send('org:deposit', {'a': a});
              },
            ),
            right: _Box(
              icon: 'wallet',
              title: 'Withdraw',
              text: canWithdraw ? 'Bonuses to members are paid from the Members tab.' : 'Your rank cannot withdraw money.',
              button: 'Withdraw',
              enabled: canWithdraw,
              onTap: () async {
                final a = await OrgUi.instance.amount('Withdraw', confirmLabel: 'Withdraw', icon: 'wallet', note: '${money(st.funds)} available in the account.', max: st.funds);
                if (a != null && a > 0) c.send('org:withdraw', {'a': a});
              },
            ),
          ),
        ],
      );
    });
  }
}

class _Box extends StatelessWidget {
  final String icon, title, text, button;
  final bool enabled;
  final VoidCallback onTap;
  const _Box({required this.icon, required this.title, required this.text, required this.button, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OCardTitle(icon, title),
          Text(text, style: Ox.b(11, color: Ox.mute)),
          const SizedBox(height: 14),
          OButton(button, icon: icon, kind: OKind.primary, expand: true, onTap: enabled ? onTap : null),
        ],
      ),
    );
  }
}
