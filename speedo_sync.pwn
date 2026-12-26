// speedo_sync.pwn - feeds the HTML speedometer with engine / lights / lock / fuel.
// (The game client does NOT know these values, so the server must send them. Speed and vehicle health are real.)
//
// 1) paste this into gold.pwn (after #include <webui>), or put it in an .inc and include it
// 2) in OnGameModeInit add:      SetTimer("Speedo_Tick", 1000, true);
// 3) optional, for instant updates: call Speedo_Sync(playerid); right after /en, /light and /lock change something

// Fuel 0-100 for the vehicle, or -1 if unknown (the speedometer then shows "--").
// Your gamemode stores fuel in veh_info[vehicleid - 1][v_fuel] (float). If that is the live fuel for ALL your vehicles,
// replace the body with:   return floatround(veh_info[vehicleid - 1][v_fuel]);
stock Speedo_GetFuel(vehicleid)
{
    #pragma unused vehicleid
    return -1;
}

stock Speedo_Sync(playerid)
{
    new vid = GetPlayerVehicleID(playerid);
    if (!vid) return 0;
    new engine, lights, alarm, doors, bonnet, boot, objective, buf[80];
    GetVehicleParamsEx(vid, engine, lights, alarm, doors, bonnet, boot, objective);
    format(buf, sizeof buf, "{\"engine\":%d,\"light\":%d,\"lock\":%d,\"fuel\":%d}",
        (engine == 1) ? 1 : 0, (lights == 1) ? 1 : 0, (doors == 1) ? 1 : 0, Speedo_GetFuel(vid));
    return WebUI_Send(playerid, "speedo:state", buf);
}

forward Speedo_Tick();
public Speedo_Tick()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i) && GetPlayerState(i) == PLAYER_STATE_DRIVER) Speedo_Sync(i);
    }
    return 1;
}
