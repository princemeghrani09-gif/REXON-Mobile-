import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../org/icons.dart';
import '../org/theme.dart';
import 'settings_controller.dart';

// colours of the design
const Color _orange = Color(0xFFFF922B);
const Color _orangeDark = Color(0xFFE8590C);
const Color _yellow = Color(0xFFFFD43B);
const Color _sand = Color(0xFFEBD5BE);
const Color _sandDim = Color(0xFFD9BE9E);
const Color _edge = Color(0x3DFFFFFF); // white 24 %
const Color _line = Color(0x1AFFFFFF); // white 10 %

/// Settings: category rail on the left, the settings of the chosen category on the right, RESET / APPLY at the bottom.
/// Opened from the player menu (Settings tile). The values go to the game through SettingsController.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SettingsController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => c.open ? const _SettingsView() : const SizedBox.shrink(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    final c = SettingsController.instance;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: AnimatedBuilder(animation: c, builder: (context, _) => _content(context, c)),
    );
  }

  Widget _content(BuildContext context, SettingsController c) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final pad = mq.padding;
    final availW = size.width - pad.left - pad.right;
    final availH = size.height - pad.top - pad.bottom;
    final k = math.max(0.7, math.min(1.3, math.min(availW / 1000, availH / 450))); // design 1000 x 450 -> screen
    double f(double base, double minSize) => math.max(minSize, base * k);
    final side = math.max(16.0, 60 * k);
    final closeSize = math.max(36.0, 38 * k);

    return Stack(
      fit: StackFit.expand,
      children: [
        // backdrop: yellow -> orange -> dark brown
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.7),
              radius: 1.4,
              colors: [Color(0xFFF59F00), Color(0xFFD9480F), Color(0xFF4A1403)],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        // one big gear in the corner
        Positioned(
          right: -30 * k,
          bottom: -50 * k,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: 0.314,
              child: SvgPicture.asset(
                'assets/icons/settings_gear_bg.svg',
                width: 360 * k,
                height: 360 * k,
                colorFilter: const ColorFilter.mode(Color(0x1FFFE066), BlendMode.srcIn),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(pad.left + side, pad.top + 10 * k, pad.right + side, pad.bottom + 14 * k),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- top bar
              SizedBox(
                height: math.max(40.0, 48 * k),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('SETTINGS', maxLines: 1, style: Ox.b(f(24, 17), color: const Color(0xFFFFFFFF), w: FontWeight.w700, spacing: 0.4)),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        '/ PLAYER SYSTEM PREFERENCES',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ox.b(f(11.5, 9.5), color: const Color(0xFFFFE8CC)),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: c.close,
                      child: SizedBox(
                        width: closeSize + 8,
                        height: closeSize + 8,
                        child: Center(
                          child: Container(
                            width: closeSize,
                            height: closeSize,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFFFFFFF),
                              boxShadow: [BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 2))],
                            ),
                            child: Center(child: OIcon('x', size: closeSize * 0.5, color: const Color(0xFF222222))),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 8 * k),
              // ---- rail + panel
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _rail(c, k, f),
                    SizedBox(width: math.max(10.0, 14 * k)),
                    Expanded(child: _panel(c, k, f)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------------------------------------------------
  // left rail
  // ---------------------------------------------------------------------------------------------------------------------

  Widget _rail(SettingsController c, double k, double Function(double, double) f) {
    final width = math.max(150.0, math.min(240.0, 224 * k));
    return Container(
      width: width,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB87C2D12), Color(0xC72E0D02)]),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _edge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.only(top: 8 * k, left: 1, right: 1),
              child: Column(
                children: [
                  for (var i = 0; i < kSettingsCategories.length; i++)
                    _RailItem(
                      category: kSettingsCategories[i],
                      active: i == c.category,
                      height: math.max(44.0, 46 * k),
                      fontSize: f(12, 11.5),
                      onTap: () => c.selectCategory(i),
                    ),
                ],
              ),
            ),
          ),
          Container(height: 1, margin: EdgeInsets.symmetric(horizontal: 14 * k), color: const Color(0x24FFFFFF)),
          Padding(
            padding: EdgeInsets.fromLTRB(14 * k, 9 * k, 14 * k, 12 * k),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('PERFORMANCE PRESET', maxLines: 1, style: Ox.b(f(9.5, 9), color: const Color(0xFFE6BE9A), w: FontWeight.w700, spacing: 0.4)),
                SizedBox(height: 6 * k),
                Row(
                  children: [
                    for (var i = 0; i < kSettingsPresets.length; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(
                        child: _PresetChip(
                          label: kSettingsPresets[i].name,
                          active: c.activePreset == i,
                          height: math.max(30.0, 26 * k),
                          fontSize: f(9, 8.5),
                          onTap: () => c.applyPreset(kSettingsPresets[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------------------------------------------------
  // right panel
  // ---------------------------------------------------------------------------------------------------------------------

  Widget _panel(SettingsController c, double k, double Function(double, double) f) {
    final cat = kSettingsCategories[c.category];
    final px = 22 * k;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x9E6B270E), Color(0xAD361204), Color(0xC21F0902)],
          stops: [0.0, 0.6, 1.0],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _edge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(px, 12 * k, px, 8 * k),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.title, maxLines: 1, style: Ox.b(f(14, 13), color: _yellow, w: FontWeight.w700, spacing: 0.4)),
                SizedBox(height: 3 * k),
                Text(cat.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.b(f(10, 9.5), color: _sand)),
              ],
            ),
          ),
          Container(height: 1, margin: EdgeInsets.symmetric(horizontal: px), color: const Color(0x24FFFFFF)),
          Expanded(
            child: !c.loaded
                ? const SizedBox.shrink()
                : LayoutBuilder(
                    builder: (context, box) {
                      final controlWidth = math.max(150.0, math.min(300.0, (box.maxWidth - 2 * px) * 0.46));
                      return ListView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.symmetric(horizontal: px, vertical: 2 * k),
                        children: [
                          for (var i = 0; i < cat.items.length; i++) ...[
                            if (i > 0) Container(height: 1, color: _line),
                            _SettingRow(def: cat.items[i], value: c.value(cat.items[i].id), controlWidth: controlWidth, k: k, f: f),
                          ],
                        ],
                      );
                    },
                  ),
          ),
          Container(height: 1, margin: EdgeInsets.symmetric(horizontal: px), color: const Color(0x26FFFFFF)),
          Padding(
            padding: EdgeInsets.fromLTRB(px, 10 * k, px, 12 * k),
            child: Row(
              children: [
                _FooterButton(label: 'RESET DEFAULTS', primary: false, enabled: true, height: math.max(38.0, 34 * k), fontSize: f(10.5, 10), onTap: c.resetDefaults),
                const Spacer(),
                _FooterButton(
                  label: c.hasChanges ? 'APPLY CHANGES' : 'APPLIED',
                  primary: true,
                  enabled: c.hasChanges,
                  height: math.max(38.0, 34 * k),
                  fontSize: f(10.5, 10),
                  onTap: c.apply,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// rail pieces
// =====================================================================================================================

class _RailItem extends StatelessWidget {
  final SettingsCategory category;
  final bool active;
  final double height, fontSize;
  final VoidCallback onTap;
  const _RailItem({required this.category, required this.active, required this.height, required this.fontSize, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? _yellow : _sand;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: active ? const LinearGradient(colors: [Color(0x73FF922B), Color(0x14FF922B)]) : null,
        ),
        child: Row(
          children: [
            Container(width: 4, height: height, color: active ? _yellow : const Color(0x00000000)),
            const SizedBox(width: 12),
            SvgPicture.asset(
              'assets/icons/${category.icon}.svg',
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ox.b(fontSize, color: active ? const Color(0xFFFFFFFF) : _sand, w: active ? FontWeight.w700 : FontWeight.w600, spacing: 0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final bool active;
  final double height, fontSize;
  final VoidCallback onTap;
  const _PresetChip({required this.label, required this.active, required this.height, required this.fontSize, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? const Color(0x47FF922B) : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: active ? _yellow : const Color(0x33FFFFFF)),
        ),
        child: Text(label, maxLines: 1, style: Ox.b(fontSize, color: active ? const Color(0xFFFFFFFF) : _sand, w: FontWeight.w700)),
      ),
    );
  }
}

// =====================================================================================================================
// one setting row + its controls
// =====================================================================================================================

class _SettingRow extends StatelessWidget {
  final SettingDef def;
  final int value;
  final double controlWidth, k;
  final double Function(double, double) f;
  const _SettingRow({required this.def, required this.value, required this.controlWidth, required this.k, required this.f});

  @override
  Widget build(BuildContext context) {
    final c = SettingsController.instance;
    Widget control;
    switch (def.kind) {
      case SettingKind.segmented:
        control = _Segmented(values: def.values, labels: def.labels, value: value, height: math.max(32.0, 30 * k), fontSize: f(10, 9.5), onChanged: (v) => c.set(def.id, v));
        break;
      case SettingKind.slider:
        control = _SliderControl(min: def.min, max: def.max, step: def.step, value: value, fontSize: f(10.5, 10), onChanged: (v) => c.set(def.id, v));
        break;
      case SettingKind.toggle:
        control = _Toggle(on: value != 0, scale: math.max(1.0, k), onChanged: (on) => c.set(def.id, on ? 1 : 0));
        break;
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: math.max(9.0, 11 * k)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(def.label, style: Ox.b(f(12, 11.5), color: const Color(0xFFFFFFFF), w: FontWeight.w600)),
                SizedBox(height: 2 * k),
                Text(def.desc, style: Ox.b(f(9.5, 9.5), color: _sandDim)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: controlWidth,
            child: def.kind == SettingKind.toggle ? Align(alignment: Alignment.centerRight, child: control) : control,
          ),
        ],
      ),
    );
  }
}

/// Pills: LOW | MEDIUM | HIGH style, the chosen one is orange.
class _Segmented extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final int value;
  final double height, fontSize;
  final ValueChanged<int> onChanged;
  const _Segmented({required this.values, required this.labels, required this.value, required this.height, required this.fontSize, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: const Color(0x61000000),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: const Color(0x2EFFFFFF)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(values[i]),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: values[i] == value ? _orange : const Color(0x00000000),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    style: Ox.b(fontSize, color: values[i] == value ? const Color(0xFFFFFFFF) : _sand, w: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Track + white knob + a value badge. Tap or drag.
class _SliderControl extends StatelessWidget {
  final int min, max, step, value;
  final double fontSize;
  final ValueChanged<int> onChanged;
  const _SliderControl({required this.min, required this.max, required this.step, required this.value, required this.fontSize, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = (value - min) / (max - min);
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              void setFrom(double dx) {
                final p = math.max(0.0, math.min(1.0, dx / w));
                final raw = min + p * (max - min);
                final snapped = ((raw / step).round() * step);
                onChanged(math.max(min, math.min(max, snapped)));
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => setFrom(d.localPosition.dx),
                onHorizontalDragStart: (d) => setFrom(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => setFrom(d.localPosition.dx),
                child: SizedBox(
                  height: 34,
                  width: w,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(height: 5, decoration: BoxDecoration(color: const Color(0x73000000), borderRadius: BorderRadius.circular(2.5))),
                      Container(width: w * t, height: 5, decoration: BoxDecoration(color: _orange, borderRadius: BorderRadius.circular(2.5))),
                      Positioned(
                        left: w * t - 8,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFFFFFF),
                            boxShadow: [BoxShadow(color: Color(0x8C000000), blurRadius: 4, offset: Offset(0, 2))],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 48,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0x38FF922B),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0x80FFD43B)),
          ),
          child: Text('$value%', maxLines: 1, style: Ox.b(fontSize, color: _yellow, w: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  final bool on;
  final double scale;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.on, required this.scale, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final w = 46.0 * scale, h = 26.0 * scale;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: w,
        height: h,
        padding: EdgeInsets.all(3 * scale),
        decoration: BoxDecoration(
          color: on ? _orange : const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(h / 2),
          border: on ? null : Border.all(color: const Color(0x40FFFFFF)),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: h - 6 * scale,
            height: h - 6 * scale,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFFFFFF),
              boxShadow: [BoxShadow(color: Color(0x73000000), blurRadius: 3, offset: Offset(0, 1.5))],
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  final String label;
  final bool primary, enabled;
  final double height, fontSize;
  final VoidCallback onTap;
  const _FooterButton({required this.label, required this.primary, required this.enabled, required this.height, required this.fontSize, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: primary
                ? const LinearGradient(colors: [_orange, _orangeDark])
                : const LinearGradient(colors: [Color(0x17FFFFFF), Color(0x17FFFFFF)]),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: primary ? const Color(0x59FFFFFF) : const Color(0x42FFFFFF)),
          ),
          child: Text(label, maxLines: 1, style: Ox.b(fontSize, color: primary ? const Color(0xFFFFFFFF) : const Color(0xFFF5E6D3), w: FontWeight.w700, spacing: 0.4)),
        ),
      ),
    );
  }
}
