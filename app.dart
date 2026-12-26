import 'package:flutter/widgets.dart';

import 'bridge/game_bridge.dart';
import 'map/map_frame.dart';
import 'menu/menu_screen.dart';
import 'org/org_screen.dart';
import 'settings/settings_screen.dart';
import 'snow/snow_screen.dart';
import 'org/theme.dart';
import 'widgets/touch_region.dart';

/// Flutter draws only the occasional screens (menus, settings, org, Snow Catcher event, map frame). SA-MP dialogs are native Java. The always-on HUD
/// (speedometer, status bars, money, top buttons, R logo) is native Java: app/.../ui/hud/ + hud.xml.
///
/// Root widget. NO Scaffold / MaterialApp background: it must stay fully transparent so the game shows through.
///
/// Add a new UI in 3 steps:
///   1. create lib/screens/my_screen.dart
///   2. add it to the Stack in _Layers below
///   3. wrap anything the player can tap in `TouchRegion` (everything else goes to the game)
class GameUiApp extends StatelessWidget {
  const GameUiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Localizations(
        locale: const Locale('en', 'US'),
        delegates: <LocalizationsDelegate<dynamic>>[DefaultWidgetsLocalizations.delegate],
        child: MediaQuery.fromView(
          view: View.of(context),
          child: DefaultTextStyle(
            style: Ox.base,
            // Backspace / delete / arrows / enter on a key event are mapped to text editing here. Without this the delete key
            // of the keyboard did nothing in the text fields (the game's native code swallowed the unhandled key).
            child: const DefaultTextEditingShortcuts(child: TouchRegionHost(child: _OverlayHost())),
          ),
        ),
      ),
    );
  }
}

/// Text inputs (EditableText) need an Overlay above them.
class _OverlayHost extends StatefulWidget {
  const _OverlayHost();

  @override
  State<_OverlayHost> createState() => _OverlayHostState();
}

class _OverlayHostState extends State<_OverlayHost> {
  late final OverlayEntry _entry = OverlayEntry(builder: (context) => const _Layers());

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: <OverlayEntry>[_entry]);
}

class _Layers extends StatelessWidget {
  const _Layers();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        _PauseHide(child: OrgScreen()), // organisation menu (replaces screens/org.js while FlutterUiManager.REPLACE_ORG = true)
        _PauseHide(child: PlayerMenuScreen()), // player menu (three-line button)
        _PauseHide(child: SettingsScreen()), // settings (player menu > Settings)
        _PauseHide(child: SnowScreen()), // Snow Catcher event (HUD event logo): hub, mini-game, reward shop
        MapFrame(), // frame around the game's own map, only while the map is open (keep LAST)
      ],
    );
  }
}

/// Hides a modal screen while the game pause menu / map is open (it is shown again when the map closes, state is kept).
class _PauseHide extends StatelessWidget {
  final Widget child;
  const _PauseHide({required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: GameBridge.instance.paused,
      builder: (context, paused, child) => Offstage(offstage: paused, child: child),
      child: child,
    );
  }
}
