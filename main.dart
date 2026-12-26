import 'package:flutter/widgets.dart';

import 'app.dart';
import 'bridge/game_bridge.dart';
import 'menu/menu_controller.dart';
import 'org/controller.dart';
import 'snow/snow_controller.dart';

/// Entry point. The Android side runs this once (FlutterUiManager) and draws the result
/// over the game with a transparent background.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GameBridge.instance.init(); // async, fire and forget
  OrgController.instance.attach(); // organisation menu: listens to the server (org:* events)
  PlayerMenuController.instance.attach(); // player menu: menu/menu_screen.dart
  SnowController.instance.attach(); // Snow Catcher event: snow/snow_screen.dart (HUD event logo, fl:snow:* events)
  runApp(const GameUiApp());
}
