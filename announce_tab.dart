import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import '../widgets.dart';
import 'common.dart';

/// Announcements go to the chat of every member (the server does that), this tab edits the 6 lines and sends them.
class AnnounceTab extends StatefulWidget {
  const AnnounceTab({super.key});

  @override
  State<AnnounceTab> createState() => _AnnounceTabState();
}

class _AnnounceTabState extends State<AnnounceTab> {
  static const int maxLine = 90;
  List<String> _draft = List<String>.filled(6, '');
  bool _dirty = false;

  void _saveAll(OrgController c) {
    final st = c.st!;
    for (var i = 0; i < 6; i++) {
      final server = i < st.ann.length ? st.ann[i] : '';
      if (_draft[i] != server) c.send('org:annsave', {'i': i + 1, 't': cleanText(_draft[i], maxLine)});
    }
    _dirty = false;
  }

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      final st = c.st;
      if (st == null) return const SizedBox.shrink();
      if (!_dirty) {
        _draft = List<String>.generate(6, (i) => i < st.ann.length ? st.ann[i] : '');
      }
      final canEdit = c.can(Bit.annEdit), canSend = c.can(Bit.annSend);
      final accent = Ox.accent(st.acc);

      final editor = OCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OCardTitle('pencil', 'Announcement lines'),
            for (var i = 0; i < 6; i++) _line(i, canEdit),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canEdit)
                  OButton('Save lines', icon: 'save', compact: true, onTap: () {
                    _saveAll(c);
                    setState(() {});
                    OrgUi.instance.ok('Lines saved.');
                  }),
                if (canSend)
                  OButton('Announce now', icon: 'megaphone', kind: OKind.primary, compact: true, onTap: () {
                    if (canEdit && _dirty) _saveAll(c);
                    c.send('org:annsend');
                    setState(() {});
                  }),
              ],
            ),
            if (!canEdit && !canSend)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Your rank cannot edit or send announcements.', style: Ox.b(10.5, color: Ox.mute)),
              ),
          ],
        ),
      );

      final lines = _draft.where((t) => t.isNotEmpty).toList();
      final preview = OCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OCardTitle('megaphone', 'Chat preview'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xA6000000),
                border: Border.all(color: Ox.lineSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('[${st.name}] ANNOUNCEMENT from you:', style: Ox.b(11, w: FontWeight.w700, color: accent)),
                  const SizedBox(height: 5),
                  if (lines.isEmpty)
                    Text('(no lines yet)', style: Ox.b(11, color: Ox.dim))
                  else
                    for (var i = 0; i < lines.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('${i + 1}) ${lines[i]}', style: Ox.b(11, w: FontWeight.w600)),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Every member of the organisation receives this in the chat. Empty lines are skipped. One announcement every 30 seconds.',
              style: Ox.b(10, color: Ox.mute),
            ),
          ],
        ),
      );

      return TabPage(children: [OSplit(flexL: 6, flexR: 5, left: editor, right: preview)]);
    });
  }

  Widget _line(int i, bool canEdit) {
    final t = _draft[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: t.isEmpty ? const Color(0x12FFFFFF) : Ox.gold.withOpacity(.16),
              border: Border.all(color: t.isEmpty ? Ox.lineSoft : Ox.gold.withOpacity(.5)),
            ),
            alignment: Alignment.center,
            child: Text('${i + 1}', style: Ox.h(13, color: t.isEmpty ? Ox.mute : Ox.gold)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Pressable(
              pressedScale: .99,
              onTap: !canEdit
                  ? null
                  : () async {
                      final r = await OrgUi.instance.edit('Line ${i + 1}', t, max: maxLine, hint: 'Type the announcement line');
                      if (r != null) {
                        setState(() {
                          _draft[i] = r;
                          _dirty = true;
                        });
                      }
                    },
              builder: (context, down) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: const Color(0x30000000),
                  border: Border.all(color: down ? Ox.gold : Ox.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.isEmpty ? 'Line ${i + 1} (empty)' : t,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ox.b(11.5, w: FontWeight.w600, color: t.isEmpty ? Ox.dim : (canEdit ? Ox.text : Ox.mute)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${maxLine - t.length}', style: Ox.b(9.5, color: Ox.dim)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
