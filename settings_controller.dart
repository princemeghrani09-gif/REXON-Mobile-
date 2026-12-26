import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';
import '../menu/menu_controller.dart';
import '../org/controller.dart';
import '../snow/snow_controller.dart';

/// Setting ids. The same numbers as eGameSetting (gamesettings.h) and GameSettings.java.
class GS {
  static const int fpsLimit = 1;
  static const int drawDistance = 2;
  static const int shadows = 3;
  static const int fpsCounter = 4;
  static const int sfxVolume = 5;
  static const int musicVolume = 6;
  static const int androidKeyboard = 7;
  static const int nameTags = 8;
  static const int vibration = 9;
  static const int invertLook = 10;
  static const int customPause = 11;
  static const int auras = 12;
}

enum SettingKind { segmented, slider, toggle }

class SettingDef {
  final int id;
  final String label, desc;
  final SettingKind kind;
  final List<int> values; // segmented: the values
  final List<String> labels; // segmented: the texts
  final int min, max, step; // slider
  final int def; // value shown when the setting was never changed
  const SettingDef({
    required this.id,
    required this.label,
    required this.desc,
    required this.kind,
    this.values = const <int>[],
    this.labels = const <String>[],
    this.min = 0,
    this.max = 100,
    this.step = 5,
    required this.def,
  });
}

class SettingsCategory {
  final String name, icon, title, subtitle;
  final List<SettingDef> items;
  const SettingsCategory({required this.name, required this.icon, required this.title, required this.subtitle, required this.items});
}

/// Everything that can be changed. To add a setting: a new id here, in gamesettings.h and in gamesettings.cpp.
const List<SettingsCategory> kSettingsCategories = <SettingsCategory>[
  SettingsCategory(
    name: 'GRAPHICS',
    icon: 'settings_gfx',
    title: 'GRAPHICS SETTINGS',
    subtitle: 'Tune visual quality and frame rate to match your phone',
    items: [
      SettingDef(
        id: GS.fpsLimit,
        label: 'Frame rate limit (FPS)',
        desc: 'Lower values save battery and keep the phone cooler',
        kind: SettingKind.segmented,
        values: [30, 60, 90, 120],
        labels: ['30', '60', '90', '120'],
        def: 60,
      ),
      SettingDef(
        id: GS.drawDistance,
        label: 'Draw distance',
        desc: 'How far you can see. Lower = more FPS',
        kind: SettingKind.slider,
        min: 40,
        max: 100,
        step: 5,
        def: 100,
      ),
      SettingDef(
        id: GS.shadows,
        label: 'Dynamic shadows',
        desc: 'Real-time shadows of players and vehicles',
        kind: SettingKind.toggle,
        def: 1,
      ),
      SettingDef(
        id: GS.auras,
        label: 'Aura effects',
        desc: 'Flames, lightning and magic circles around players. Off = more FPS',
        kind: SettingKind.toggle,
        def: 1,
      ),
    ],
  ),
  SettingsCategory(
    name: 'AUDIO',
    icon: 'settings_audio',
    title: 'AUDIO SETTINGS',
    subtitle: 'Set how loud the game sounds are',
    items: [
      SettingDef(
        id: GS.sfxVolume,
        label: 'Effects volume',
        desc: 'Engines, gunshots and the sounds around you',
        kind: SettingKind.slider,
        def: 100,
      ),
      SettingDef(
        id: GS.musicVolume,
        label: 'Radio and music volume',
        desc: 'Car radio and game music',
        kind: SettingKind.slider,
        def: 100,
      ),
    ],
  ),
  SettingsCategory(
    name: 'CONTROLS',
    icon: 'settings_controls',
    title: 'CONTROL SETTINGS',
    subtitle: 'How the game reacts to your touch',
    items: [
      SettingDef(
        id: GS.vibration,
        label: 'Vibration',
        desc: 'Vibrate the phone during the game',
        kind: SettingKind.toggle,
        def: 1,
      ),
      SettingDef(
        id: GS.invertLook,
        label: 'Invert look',
        desc: 'Invert the up / down camera movement',
        kind: SettingKind.toggle,
        def: 0,
      ),
    ],
  ),
  SettingsCategory(
    name: 'INTERFACE',
    icon: 'settings_interface',
    title: 'INTERFACE SETTINGS',
    subtitle: 'What is shown on your screen',
    items: [
      SettingDef(
        id: GS.fpsCounter,
        label: 'FPS counter',
        desc: 'Show the current frame rate on screen',
        kind: SettingKind.toggle,
        def: 0,
      ),
      SettingDef(
        id: GS.nameTags,
        label: 'Name tags',
        desc: 'Show player names above their heads',
        kind: SettingKind.toggle,
        def: 1,
      ),
      SettingDef(
        id: GS.customPause,
        label: 'Custom pause menu',
        desc: 'Radar tap / pause opens our menu. Off = the game\'s own menu',
        kind: SettingKind.toggle,
        def: 1,
      ),
      SettingDef(
        id: GS.androidKeyboard,
        label: 'System keyboard',
        desc: 'Use the Android keyboard for chat and typing',
        kind: SettingKind.toggle,
        def: 0,
      ),
    ],
  ),
];

/// Quick presets (graphics only): fps limit, draw distance, dynamic shadows.
class SettingsPreset {
  final String name;
  final int fps, draw, shadows;
  const SettingsPreset(this.name, this.fps, this.draw, this.shadows);
}

const List<SettingsPreset> kSettingsPresets = <SettingsPreset>[
  SettingsPreset('FPS', 90, 50, 0),
  SettingsPreset('BALANCED', 60, 75, 1),
  SettingsPreset('ULTRA', 60, 100, 1),
];

/// State of the settings screen. Changes are kept as "pending" until the player presses APPLY CHANGES.
class SettingsController extends ChangeNotifier {
  SettingsController._();
  static final SettingsController instance = SettingsController._();

  bool open = false;
  bool loaded = false;
  int category = 0;

  final Map<int, int> _applied = <int, int>{}; // what the game has now
  final Map<int, int> _pending = <int, int>{}; // what the screen shows

  static List<SettingDef> get _all => [for (final c in kSettingsCategories) ...c.items];

  int _default(int id) => _all.firstWhere((s) => s.id == id).def;
  int value(int id) => _pending[id] ?? _default(id);

  bool get hasChanges {
    for (final s in _all) {
      if ((_applied[s.id] ?? s.def) != (_pending[s.id] ?? s.def)) return true;
    }
    return false;
  }

  /// The preset that matches the pending graphics values, or -1.
  int get activePreset {
    for (var i = 0; i < kSettingsPresets.length; i++) {
      final p = kSettingsPresets[i];
      if (value(GS.fpsLimit) == p.fps && value(GS.drawDistance) == p.draw && value(GS.shadows) == p.shadows) return i;
    }
    return -1;
  }

  Future<void> openScreen() async {
    if (open) return;
    open = true;
    loaded = false;
    category = 0;
    GameBridge.instance.setCaptureAll(true); // modal
    GameBridge.instance.pushBack(close); // Android back button
    notifyListeners();
    final saved = await GameBridge.instance.settingsGet();
    _applied
      ..clear()
      ..addAll(saved);
    _pending
      ..clear()
      ..addAll(saved);
    loaded = true;
    if (open) notifyListeners();
  }

  void close() {
    if (!open) return;
    open = false;
    GameBridge.instance.popBack(close);
    if (!OrgController.instance.open && !PlayerMenuController.instance.open && !SnowController.instance.open) {
      GameBridge.instance.setCaptureAll(false);
    }
    notifyListeners();
  }

  void selectCategory(int i) {
    category = i;
    notifyListeners();
  }

  void set(int id, int v) {
    if (_pending[id] == v) return;
    _pending[id] = v;
    notifyListeners();
  }

  void applyPreset(SettingsPreset p) {
    _pending[GS.fpsLimit] = p.fps;
    _pending[GS.drawDistance] = p.draw;
    _pending[GS.shadows] = p.shadows;
    notifyListeners();
  }

  /// Back to the default values (not saved until APPLY CHANGES).
  void resetDefaults() {
    _pending.clear();
    notifyListeners();
  }

  /// Saves and sends every changed value to the game. A reset setting is sent with its default value.
  void apply() {
    for (final s in _all) {
      final now = _pending[s.id] ?? s.def;
      final before = _applied[s.id] ?? s.def;
      if (now != before || (_applied[s.id] == null && _pending[s.id] != null)) {
        GameBridge.instance.settingsSet(s.id, now);
      }
      _applied[s.id] = now;
    }
    notifyListeners();
  }
}
