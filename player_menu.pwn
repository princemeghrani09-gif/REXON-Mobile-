// ---------------------------------------------------------------------------------------------------------------------
// Player menu (the three-line button) - server side.
// Every tile runs one chat command. All of them already exist in the gamemode except /gmpromo (already added to gold.pwn):
//
//   Character /gmstats    Family /family       Animations /animlist   Promo code /gmpromo   Report /report
//   Transport /car        Navigator /gps       Inventory /gminv       Donate /donate        Settings /gmsettings
//
// Change a command: flutter_ui/lib/menu/menu_controller.dart (kCmd... constants).
// ---------------------------------------------------------------------------------------------------------------------

// Promo code tile: same dialog as /mm > Redeem a promo code
CMD:gmpromo(playerid)
{
    if(!gPlayerLogged[playerid]) return 1;
    ShowPlayerDialog(playerid, 9284, DIALOG_STYLE_LIST, ""SERVER"Select a promo code type", "1. Regular promo code\n2. YouTuber promo code", "Next", "Back");
    return 1;
}
