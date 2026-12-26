/*
 * env_holsters.inc - server side of the REXON environment + holster systems (needs webui.inc).
 *
 *   #include <a_samp>
 *   #include <Pawn.RakNet>
 *   #include <webui>
 *   #include <env_holsters>
 *
 * WEATHER (smooth, in seconds):
 *   Env_Weather(playerid, Float:rain, Float:fog, Float:wet = -1.0, Float:wind = -1.0, Float:cloud = -1.0, blend = 8)
 *   Env_WeatherAll(...same...)          // -1.0 = leave that value to the game
 *   Env_WeatherOff(playerid)            // give control back to the normal GTA weather
 *   Env_Grade(playerid, Float:amount)   // time-of-day look 0.0 (vanilla) .. 1.0, default 0.6
 *
 * AREAS / INTERIORS (presets: warm cold neon horror sunset noir hospital bright dim):
 *   Env_ZoneSphere(playerid, id, Float:x, Float:y, Float:z, Float:radius, Float:fade, const preset[])
 *   Env_ZoneInterior(playerid, id, interior, const preset[])
 *   Env_ZoneCustom(playerid, id, const params[])   // raw: "t=sphere;x=..;y=..;z=..;r=..;fade=..;tint=1,0.9,0.8;bright=0.9"
 *   Env_ZoneRemove(playerid, id)       // id = -1 removes all
 *   (playerid = INVALID_PLAYER_ID sends to everybody)
 *   Call Env_Sync(playerid) from OnPlayerConnect after you set your zones/weather (see Env_OnPlayerConnect).
 *
 * HOLSTERS:
 *   Holster_Init()   in OnGameModeInit, Holster_OnPlayerConnect(playerid) in OnPlayerConnect.
 *   Holster_Tune(playerid, slot, Float:ox, Float:oy, Float:oz, Float:rx, Float:ry, Float:rz)  // live tuning on one client
 *   slots: 0 pistol (right thigh), 1 long gun (back), 2 SMG (left thigh), 3 melee (lower back)
 */
#if defined _ENV_HOLSTERS_INC_
    #endinput
#endif
#define _ENV_HOLSTERS_INC_

#include <webui>

#define ENV_SEND(%0,%1,%2) ((%0) == INVALID_PLAYER_ID ? WebUI_SendAll(%1, %2) : WebUI_Send(%0, %1, %2))

static gEnv_Weather[96];                       // last weather sent to everybody, replayed to new players
static gEnv_Zones[32][160];
static gEnv_ZoneId[32] = {-1, ...};

stock Env_Weather(playerid, Float:rain, Float:fog, Float:wet = -1.0, Float:wind = -1.0, Float:cloud = -1.0, blend = 8)
{
    new s[96];
    format(s, sizeof s, "rain=%.2f;fog=%.2f;blend=%d", rain, fog, blend);
    if (wet   >= 0.0) format(s, sizeof s, "%s;wet=%.2f",   s, wet);
    if (wind  >= 0.0) format(s, sizeof s, "%s;wind=%.2f",  s, wind);
    if (cloud >= 0.0) format(s, sizeof s, "%s;cloud=%.2f", s, cloud);
    if (playerid == INVALID_PLAYER_ID) format(gEnv_Weather, sizeof gEnv_Weather, "%s", s);
    return ENV_SEND(playerid, "env:weather", s);
}
stock Env_WeatherAll(Float:rain, Float:fog, Float:wet = -1.0, Float:wind = -1.0, Float:cloud = -1.0, blend = 8)
    return Env_Weather(INVALID_PLAYER_ID, rain, fog, wet, wind, cloud, blend);

stock Env_WeatherOff(playerid)
{
    if (playerid == INVALID_PLAYER_ID) gEnv_Weather[0] = 0;
    return ENV_SEND(playerid, "env:weather", "off=1");
}

stock Env_Grade(playerid, Float:amount)
{
    new s[32];
    format(s, sizeof s, "amount=%.2f", amount);
    return ENV_SEND(playerid, "env:grade", s);
}

stock Env_ZoneCustom(playerid, id, const params[])
{
    new s[160];
    format(s, sizeof s, "id=%d;%s", id, params);
    if (playerid == INVALID_PLAYER_ID)             // remember it for players who join later
    {
        new free = -1;
        for (new i = 0; i < 32; i++)
        {
            if (gEnv_ZoneId[i] == id) { free = i; break; }
            if (free == -1 && gEnv_ZoneId[i] == -1) free = i;
        }
        if (free != -1) { gEnv_ZoneId[free] = id; format(gEnv_Zones[free], 160, "%s", s); }
    }
    return ENV_SEND(playerid, "env:zone", s);
}

stock Env_ZoneSphere(playerid, id, Float:x, Float:y, Float:z, Float:radius, Float:fade, const preset[])
{
    new p[128];
    format(p, sizeof p, "t=sphere;x=%.1f;y=%.1f;z=%.1f;r=%.1f;fade=%.1f;preset=%s", x, y, z, radius, fade, preset);
    return Env_ZoneCustom(playerid, id, p);
}

stock Env_ZoneInterior(playerid, id, interior, const preset[])
{
    new p[96];
    format(p, sizeof p, "t=int;int=%d;preset=%s", interior, preset);
    return Env_ZoneCustom(playerid, id, p);
}

stock Env_ZoneRemove(playerid, id)
{
    if (playerid == INVALID_PLAYER_ID)
        for (new i = 0; i < 32; i++) if (id < 0 || gEnv_ZoneId[i] == id) gEnv_ZoneId[i] = -1;
    new s[24];
    format(s, sizeof s, "id=%d", id);
    return ENV_SEND(playerid, "env:zone_del", s);
}

// sends the current global weather and all zones to one player (call it from OnPlayerConnect)
stock Env_Sync(playerid)
{
    if (gEnv_Weather[0]) WebUI_Send(playerid, "env:weather", gEnv_Weather);
    for (new i = 0; i < 32; i++) if (gEnv_ZoneId[i] != -1) WebUI_Send(playerid, "env:zone", gEnv_Zones[i]);
    return 1;
}

// ------------------------------------------------------------------ holsters
static gHolster_Str[MAX_PLAYERS][64];

stock Holster_BuildString(playerid, dest[], size = sizeof dest)
{
    new w, a;
    format(dest, size, "pid=%d;w=", playerid);
    new bool:first = true;
    for (new slot = 0; slot < 13; slot++)
    {
        GetPlayerWeaponData(playerid, slot, w, a);
        if (w < 1 || (a < 1 && slot > 1)) continue;        // slots 0-1 are fists / melee
        if (first) format(dest, size, "%s%d", dest, w);
        else       format(dest, size, "%s,%d", dest, w);
        first = false;
    }
    return 1;
}

forward Holster_Timer();
public Holster_Timer()
{
    new s[64];
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)) continue;
        Holster_BuildString(i, s);
        if (strcmp(s, gHolster_Str[i]))                    // changed -> tell everybody
        {
            format(gHolster_Str[i], 64, "%s", s);
            WebUI_SendAll("hol:set", s);
        }
    }
    return 1;
}

stock Holster_Init() { SetTimer("Holster_Timer", 1000, true); }

// give the new player everybody's current weapon list
stock Holster_OnPlayerConnect(playerid)
{
    gHolster_Str[playerid][0] = 0;
    for (new i = 0; i < MAX_PLAYERS; i++)
        if (IsPlayerConnected(i) && gHolster_Str[i][0]) WebUI_Send(playerid, "hol:set", gHolster_Str[i]);
    return 1;
}

stock Holster_Tune(playerid, slot, Float:ox, Float:oy, Float:oz, Float:rx, Float:ry, Float:rz)
{
    new s[120];
    format(s, sizeof s, "slot=%d;ox=%.3f;oy=%.3f;oz=%.3f;rx=%.1f;ry=%.1f;rz=%.1f", slot, ox, oy, oz, rx, ry, rz);
    return WebUI_Send(playerid, "hol:tune", s);
}

// Call this from OnPlayerConnect. The client resets its state when the server's init packet arrives,
// so the data is sent 2 seconds later to be safe.
forward Env_DelayedSync(playerid);
public Env_DelayedSync(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;
    Env_Sync(playerid);
    Holster_OnPlayerConnect(playerid);
    return 1;
}
stock Env_OnPlayerConnect(playerid)
{
    gHolster_Str[playerid][0] = 0;
    SetTimerEx("Env_DelayedSync", 2000, false, "i", playerid);
    return 1;
}
