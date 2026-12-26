import 'dart:async';

import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'theme.dart';
import 'widgets.dart';

enum ToastKind { info, ok, error }

class ModalEntry {
  final int id;
  final Alignment align;
  final bool dismissible;
  final Widget Function(BuildContext context, void Function([Object? value]) close) builder;
  final Completer<Object?> done = Completer<Object?>();
  ModalEntry(this.id, this.align, this.dismissible, this.builder);
}

/// Modal dialogs + toast of the organisation menu (there is no Navigator: the menu is one transparent overlay).
class OrgUi extends ChangeNotifier {
  OrgUi._();
  static final OrgUi instance = OrgUi._();

  final List<ModalEntry> modals = <ModalEntry>[];
  String toastText = '';
  ToastKind toastKind = ToastKind.info;
  bool toastOn = false;
  Timer? _timer;
  int _ids = 0;

  Future<T?> show<T>(
    Widget Function(BuildContext context, void Function([Object? value]) close) builder, {
    Alignment align = Alignment.center,
    bool dismissible = true,
  }) async {
    final e = ModalEntry(++_ids, align, dismissible, builder);
    modals.add(e);
    notifyListeners();
    final r = await e.done.future;
    if (r is T) return r;
    return null;
  }

  void closeEntry(ModalEntry e, [Object? value]) {
    if (!modals.remove(e)) return;
    if (!e.done.isCompleted) e.done.complete(value);
    notifyListeners();
  }

  void closeAllModals() {
    for (final e in List<ModalEntry>.from(modals)) {
      closeEntry(e, null);
    }
  }

  void toast(String text, {ToastKind kind = ToastKind.info}) {
    toastText = text;
    toastKind = kind;
    toastOn = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 2600), () {
      toastOn = false;
      notifyListeners();
    });
    notifyListeners();
  }

  void ok(String t) => toast(t, kind: ToastKind.ok);
  void error(String t) => toast(t, kind: ToastKind.error);

  // ---- ready-made dialogs ------------------------------------------------------------------------------------------

  /// Text editor anchored to the TOP of the screen (the keyboard covers the bottom half in landscape).
  Future<String?> edit(String title, String initial, {int max = 90, String hint = '', bool multiline = false}) {
    return show<String>(
      (ctx, close) => _EditDialog(title: title, initial: initial, max: max, hint: hint, multiline: multiline, close: close),
      align: Alignment.topCenter,
    );
  }

  /// Amount with an on-screen keypad. Returns null if cancelled.
  Future<int?> amount(String title, {String confirmLabel = 'Confirm', String icon = 'coin', String? note, int? max}) {
    return show<int>((ctx, close) => _AmountDialog(title: title, confirmLabel: confirmLabel, icon: icon, note: note, max: max, close: close));
  }

  Future<bool> confirm(
    String title,
    String message, {
    String confirmLabel = 'Confirm',
    String icon = 'alert',
    bool danger = false,
    bool hold = false,
    Widget? extra,
  }) async {
    final r = await show<bool>(
      (ctx, close) => _ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        icon: icon,
        danger: danger,
        hold: hold,
        extra: extra,
        close: close,
      ),
    );
    return r == true;
  }
}

// =====================================================================================================================
// dialog frame
// =====================================================================================================================

class ODialog extends StatelessWidget {
  final String title;
  final String icon;
  final Widget child;
  final List<Widget> actions;
  final double width;
  final VoidCallback onClose;
  const ODialog({
    super.key,
    required this.title,
    required this.child,
    required this.onClose,
    this.icon = 'info',
    this.actions = const <Widget>[],
    this.width = 440,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: OPanel(
        strong: true,
        glow: Ox.amber,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), gradient: Ox.brand),
                  alignment: Alignment.center,
                  child: OIcon(icon, size: 16, color: const Color(0xFF1B1100)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: Ox.h(15, spacing: 1))),
                OIconButton('x', onTap: onClose, size: 28),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: child)),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: 8), actions[i]],
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

// =====================================================================================================================
// edit
// =====================================================================================================================

class _EditDialog extends StatefulWidget {
  final String title, initial, hint;
  final int max;
  final bool multiline;
  final void Function([Object? value]) close;
  const _EditDialog({
    required this.title,
    required this.initial,
    required this.max,
    required this.hint,
    required this.multiline,
    required this.close,
  });

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _c = TextEditingController(text: cleanText(widget.initial, widget.max));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() => widget.close(cleanText(_c.text, widget.max).trim());

  @override
  Widget build(BuildContext context) {
    return ODialog(
      title: widget.title,
      icon: 'pencil',
      width: 520,
      onClose: () => widget.close(null),
      actions: [
        OButton('Cancel', compact: true, onTap: () => widget.close(null)),
        OButton('Save', icon: 'check', kind: OKind.primary, compact: true, onTap: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: widget.multiline ? 10 : 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: const Color(0x40000000),
              border: Border.all(color: Ox.gold.withOpacity(.6)),
            ),
            child: OTextInput(
              controller: _c,
              hint: widget.hint,
              maxLength: widget.max,
              maxLines: widget.multiline ? 3 : 1,
              autofocus: true,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _c,
              builder: (context, v, _) => Text('${widget.max - v.text.length} left', style: Ox.b(9.5, color: Ox.mute)),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// amount
// =====================================================================================================================

class _AmountDialog extends StatefulWidget {
  final String title, confirmLabel, icon;
  final String? note;
  final int? max;
  final void Function([Object? value]) close;
  const _AmountDialog({
    required this.title,
    required this.confirmLabel,
    required this.icon,
    required this.note,
    required this.max,
    required this.close,
  });

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  int _v = 0;

  void _set(int v) {
    var n = v < 0 ? 0 : v;
    if (n > 999999999) n = 999999999;
    final m = widget.max;
    if (m != null && n > m) n = m;
    setState(() => _v = n);
  }

  @override
  Widget build(BuildContext context) {
    final quick = <int>[1000, 5000, 10000, 50000];
    return ODialog(
      title: widget.title,
      icon: widget.icon,
      width: 470,
      onClose: () => widget.close(null),
      actions: [
        OButton('Cancel', compact: true, onTap: () => widget.close(null)),
        OButton('${widget.confirmLabel} ${_v > 0 ? money(_v) : ''}'.trim(), icon: 'check', kind: OKind.primary, compact: true, onTap: _v > 0 ? () => widget.close(_v) : null),
      ],
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0x40000000),
                    border: Border.all(color: Ox.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AMOUNT', style: Ox.label()),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(money(_v), style: Ox.h(30, color: _v > 0 ? Ox.gold : Ox.dim)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final q in quick) OChip('+${money(q)}', onTap: () => _set(_v + q))],
                ),
                if (widget.note != null) ...[
                  const SizedBox(height: 10),
                  Text(widget.note!, style: Ox.b(10, color: Ox.mute)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 176,
            child: OKeypad(
              onDigit: (d) => _set(_v * 10 + d),
              onClear: () => _set(0),
              onBack: () => _set(_v ~/ 10),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================================================================
// confirm
// =====================================================================================================================

class _ConfirmDialog extends StatelessWidget {
  final String title, message, confirmLabel, icon;
  final bool danger, hold;
  final Widget? extra;
  final void Function([Object? value]) close;
  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.icon,
    required this.danger,
    required this.hold,
    required this.extra,
    required this.close,
  });

  @override
  Widget build(BuildContext context) {
    final Widget ok = hold
        ? HoldButton(label: 'Hold: $confirmLabel', icon: icon, onConfirm: () => close(true))
        : OButton(confirmLabel, icon: icon, kind: danger ? OKind.danger : OKind.primary, compact: true, onTap: () => close(true));
    return ODialog(
      title: title,
      icon: icon,
      width: 420,
      onClose: () => close(false),
      actions: [OButton('Cancel', compact: true, onTap: () => close(false)), ok],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: Ox.b(12.5, color: Ox.text)),
          if (extra != null) ...[const SizedBox(height: 10), extra!],
        ],
      ),
    );
  }
}
