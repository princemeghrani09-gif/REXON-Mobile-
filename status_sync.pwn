// status_sync.pwn - feeds the HTML hunger bar. (Health and armour are real values read by the game itself.)
//
// 1) paste this into gold.pwn (after #include <webui>), or put it in an .inc and include it
// 2) in Status_GetHunger below, return YOUR hunger / fullness value 0-100 for the player
//    (while it returns -1 the bar shows "--")
// 3) in OnGameModeInit add:      SetTimer("Status_Tick", 2000, true);
// 4) optional, for instant updates: call Status_Sync(playerid); right after the player eats / is hungry

stock Status_GetHunger(playerid)
{
    #pragma unused playerid
    return -1;      // <- replace, example:   return floatround(pInfo[playerid][pHunger]);
}

stock Status_Sync(playerid)
{
    new buf[32];
    format(buf, sizeof buf, "{\"hunger\":%d}", Status_GetHunger(playerid));
    return WebUI_Send(playerid, "status:state", buf);
}

forward Status_Tick();
public Status_Tick()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i) && GetPlayerState(i) != PLAYER_STATE_NONE && GetPlayerState(i) != PLAYER_STATE_SPECTATING) Status_Sync(i);
    }
    return 1;
}
