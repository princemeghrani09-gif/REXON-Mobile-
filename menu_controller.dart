import 'package:flutter/widgets.dart';

import '../bridge/game_bridge.dart';
import '../org/controller.dart';
import '../settings/settings_controller.dart';
import '../snow/snow_controller.dart';

// ---- the server command behind each tile (exactly as if the player typed it in chat) ----------------------------------
const String kCmdCharacter = '/gmstats';
const String kCmdFamily = '/family';
const String kCmdAnimations = '/animlist';
const String kCmdPromo = '/gmpromo'; // new command, see server/player_menu.pwn
const String kCmdReport = '/report';
const String kCmdTransport = '/car';
const String kCmdNavigator = '/gps';
const String kCmdInventory = '/gminv';
const String kCmdDonate = '/donate';
const String kCmdSettings = '@settings'; // opens the Flutter settings screen (not a server command)

/// The full-screen player menu (the three-line button). Android calls menuShow / menuClose, see FlutterUiManager.openMenu.
class PlayerMenuController extends ChangeNotifier {
  PlayerMenuController._();
  static final PlayerMenuController instance = PlayerMenuController._();

  bool open = false;

  void attach() {
    GameBridge.instance.menuShowHandler = openMenu;
  }

  void openMenu() {
    if (open) return;
    open = true;
    GameBridge.instance.setCaptureAll(true); // modal: touches must not reach the game
    GameBridge.instance.pushBack(close); // Android back button closes the menu
    notifyListeners();
  }

  void close() {
    if (!open) return;
    open = false;
    GameBridge.instance.popBack(close);
    // other modal screens keep the touches
    if (!OrgController.instance.open && !SettingsController.instance.open && !SnowController.instance.open) {
      GameBridge.instance.setCaptureAll(false);
    }
    notifyListeners();
  }

  /// Tile tapped: close the menu first (the server answers with a dialog), then run the command.
  void run(String command) {
    close();
    if (command == kCmdSettings) {
      SettingsController.instance.openScreen();
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 160), () => GameBridge.instance.command(command));
  }
}
