import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../theme.dart';

/// Rebuilds [builder] whenever the organisation state changes.
class OrgBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, OrgController c) builder;
  const OrgBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final c = OrgController.instance;
    return AnimatedBuilder(animation: c, builder: (context, _) => builder(context, c));
  }
}

/// Standard scrolling page of a tab.
class TabPage extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  const TabPage({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 18)});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// Light card used inside the big panel.
class OCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? tint;
  const OCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.tint});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [(tint ?? const Color(0xFFFFFFFF)).withOpacity(.075), const Color(0x08FFFFFF)],
        ),
        border: Border.all(color: tint != null ? tint!.withOpacity(.3) : Ox.lineSoft),
      ),
      child: child,
    );
  }
}

class Loading extends StatelessWidget {
  final String text;
  const Loading([this.text = 'Loading...', Key? key]) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(child: Text(text.toUpperCase(), style: Ox.label())),
    );
  }
}
