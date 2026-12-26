import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icons are real .svg files in assets/icons/ (24x24, stroke + soft duotone fill). They are tinted with [color].
/// Unknown names (the server sends action icon names in org:actions) fall back to `info`.
class OIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const OIcon(this.name, {super.key, this.size = 18, this.color = const Color(0xFFF8F1E6)});

  static const Set<String> known = {
    'home', 'users', 'layers', 'megaphone', 'wallet', 'chart', 'scroll', 'sliders', 'crown', 'x', 'search', 'plus',
    'minus', 'check', 'userplus', 'userminus', 'arrows', 'pencil', 'bell', 'lock', 'clock', 'power', 'save', 'send',
    'down', 'up', 'shield', 'shield_check', 'info', 'rotate', 'trash', 'alert', 'shirt', 'key', 'copy', 'tag',
    'chevron_right', 'chevron_left', 'chevron_down', 'flag', 'coin', 'mail', 'logout', 'star', 'activity', 'hex', 'bolt',
    'eye', 'eye_off',
  };

  @override
  Widget build(BuildContext context) {
    final n = known.contains(name) ? name : 'info';
    return SvgPicture.asset(
      'assets/icons/$n.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
