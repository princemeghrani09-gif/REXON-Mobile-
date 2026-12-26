import 'package:flutter/widgets.dart';

import '../controller.dart';
import '../icons.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String _about = '', _motd = '';
  bool _rec = false;
  int _acc = 0;
  bool _dirty = false;

  @override
  Widget build(BuildContext context) {
    return OrgBuilder(builder: (context, c) {
      final st = c.st;
      if (st == null) return const SizedBox.shrink();
      if (!_dirty) {
        _about = st.about;
        _rec = st.rec;
        _acc = st.acc;
        _motd = st.motd;
      }
      final canInfo = c.can(Bit.info), canMotd = c.can(Bit.motd);

      return TabPage(
        children: [
          if (canInfo)
            OCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const OCardTitle('sliders', 'Organisation details'),
                  OField(label: 'About', value: _about, hint: 'Short description', max: 120, multiline: true, onChanged: (v) => setState(() {
                        _about = v;
                        _dirty = true;
                      })),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Ox.teal.withOpacity(.14), border: Border.all(color: Ox.teal.withOpacity(.4))),
                        alignment: Alignment.center,
                        child: const OIcon('userplus', size: 16, color: Ox.teal),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Recruiting', style: Ox.b(12, w: FontWeight.w700)),
                            Text('Show that new members are welcome', style: Ox.b(10, color: Ox.mute)),
                          ],
                        ),
                      ),
                      OToggle(value: _rec, onChanged: (v) => setState(() {
                            _rec = v;
                            _dirty = true;
                          })),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('ORGANISATION COLOUR', style: Ox.label()),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      OEmblem(st.name, accent: Ox.accent(_acc), size: 46),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Wrap(
                          spacing: 9,
                          runSpacing: 9,
                          children: [
                            for (var i = 0; i < Ox.accents.length; i++)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() {
                                  _acc = i;
                                  _dirty = true;
                                }),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Ox.accents[i],
                                    border: Border.all(color: _acc == i ? const Color(0xFFFFFFFF) : const Color(0x33FFFFFF), width: _acc == i ? 2.5 : 1),
                                    boxShadow: _acc == i ? [BoxShadow(color: Ox.accents[i].withOpacity(.7), blurRadius: 10)] : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: _acc == i ? const OIcon('check', size: 15, color: Color(0xFF111111)) : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OButton('Save details', icon: 'save', kind: OKind.primary, onTap: () {
                      c.send('org:setinfo', {'about': cleanText(_about, 120), 'rec': _rec ? 1 : 0, 'acc': _acc});
                      setState(() => _dirty = false);
                    }),
                  ),
                ],
              ),
            ),
          if (canInfo && canMotd) const SizedBox(height: 12),
          if (canMotd)
            OCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const OCardTitle('bell', 'Message of the day'),
                  OField(label: 'Shown to members when they open the menu', value: _motd, hint: 'Write a message', max: 100, onChanged: (v) => setState(() {
                        _motd = v;
                        _dirty = true;
                      })),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OButton('Save message', icon: 'save', kind: canInfo ? OKind.ghost : OKind.primary, compact: canInfo, onTap: () {
                      c.send('org:setmotd', {'t': cleanText(_motd, 100)});
                      setState(() => _dirty = false);
                    }),
                  ),
                ],
              ),
            ),
          if (!canInfo && !canMotd) const OEmpty('Your rank has no settings to change.', icon: 'lock'),
        ],
      );
    });
  }
}
