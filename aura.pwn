// ---------------------------------------------------------------------------------------------------------------------
// aura.pwn - player auras, server side. The app draws them (cpp/multiplayer/game/Auras.cpp): flames around the body,
// lightning cracks or a magic circle on the ground, rising sparks. Everyone near the player sees them.
// The server only says who has which aura; nothing is checked on the client. Docs: docs/AURA.md
//
// Install (gold.pwn):
//   1) paste this file after   #include <webui>   (or save it as an .inc and #include it)
//   2) OnPlayerConnect:      Aura_OnConnect(playerid);
//      OnPlayerDisconnect:   Aura_OnDisconnect(playerid);
//   3) set AURA_CAN_USE / AURA_IS_ADMIN below to your admin / VIP check
//
// Use from your own code:   Aura_Set(playerid, AURA_VOID);   Aura_Set(playerid, AURA_NONE);   Aura_Get(playerid)
// Commands:   /aura [name]                 your own aura (list without a name)
//             /setaura <id> <name|off>     admin: give / remove a player's aura
//
// Auras are not saved: give them again after login from your own saved data, e.g. Aura_Set(playerid, pInfo[playerid][pAura]);
// ---------------------------------------------------------------------------------------------------------------------

#define AURA_NONE       (0)
#define AURA_VOID       (1)     // blue-violet flames + lightning cracks
#define AURA_INFERNO    (2)     // fire + fire magic circle
#define AURA_FROST      (3)     // ice flames + frost magic circle
#define AURA_ROYAL      (4)     // gold flames + gold magic circle (VIP look)
#define AURA_TOXIC      (5)     // green flames + green lightning
#define AURA_BLOOD      (6)     // red flames + red lightning
#define AURA_CIRCLE     (7)     // only a gold magic circle + sparks (subtle)
#define AURA_STORM      (8)     // only lightning cracks + sparks
#define AURA_COUNT      (9)

// who may use /aura for themselves, and /setaura for others. Change to your admin level / VIP check, e.g.
//   #define AURA_CAN_USE(%0)   (pInfo[%0][pAdmin] >= 1 || pInfo[%0][pVip] >= 1)
#define AURA_CAN_USE(%0)    (IsPlayerAdmin(%0))
#define AURA_IS_ADMIN(%0)   (IsPlayerAdmin(%0))

static const gAuraNames[AURA_COUNT][] = {"off", "void", "inferno", "frost", "royal", "toxic", "blood", "circle", "storm"};
static gAura[MAX_PLAYERS];

// gives / removes an aura; every player is told (players far away simply do not draw it)
stock Aura_Set(playerid, type)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS) return 0;
    if (type < 0 || type >= AURA_COUNT) type = AURA_NONE;
    gAura[playerid] = type;
    new buf[48];
    format(buf, sizeof buf, "{\"id\":%d,\"t\":%d}", playerid, type);
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i)) WebUI_Send(i, "fx:aura", buf);
    }
    return 1;
}

stock Aura_Get(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS) return AURA_NONE;
    return gAura[playerid];
}

// "void" / "1" -> 1, unknown -> -1
stock Aura_Parse(const text[])
{
    if (text[0] >= '0' && text[0] <= '9')
    {
        new n = strval(text);
        return (n >= 0 && n < AURA_COUNT) ? n : -1;
    }
    for (new i = 0; i < AURA_COUNT; i++)
    {
        if (!strcmp(text, gAuraNames[i], true)) return i;
    }
    if (!strcmp(text, "none", true)) return AURA_NONE;
    return -1;
}

stock Aura_OnConnect(playerid)
{
    gAura[playerid] = AURA_NONE;
    SetTimerEx("Aura_SyncTo", 1500, false, "d", playerid);   // the new player gets everyone's aura
    return 1;
}

stock Aura_OnDisconnect(playerid)
{
    if (gAura[playerid] != AURA_NONE) Aura_Set(playerid, AURA_NONE);
    gAura[playerid] = AURA_NONE;
    return 1;
}

forward Aura_SyncTo(playerid);
public Aura_SyncTo(playerid)
{
    if (!IsPlayerConnected(playerid)) return 0;
    static buf[8192];
    new item[16];
    format(buf, sizeof buf, "{\"reset\":1,\"all\":\"");
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (gAura[i] == AURA_NONE || !IsPlayerConnected(i)) continue;
        format(item, sizeof item, "%d:%d,", i, gAura[i]);
        strcat(buf, item);
    }
    strcat(buf, "\"}");
    WebUI_Send(playerid, "fx:auras", buf);
    return 1;
}

stock Aura_IsEmpty(const params[])
{
    return params[0] == 0 || (params[0] == 1 && params[1] == 0);   // zcmd passes "\1" for no parameters
}

CMD:aura(playerid, params[])
{
    if (!AURA_CAN_USE(playerid)) return SendClientMessage(playerid, 0xFF6B6BFF, "You cannot use auras.");
    if (Aura_IsEmpty(params))
    {
        SendClientMessage(playerid, 0xFFC53DFF, "Auras: void, inferno, frost, royal, toxic, blood, circle, storm  -  /aura <name>  or  /aura off");
        return 1;
    }
    new type = Aura_Parse(params);
    if (type == -1) return SendClientMessage(playerid, 0xFF6B6BFF, "Unknown aura. Type /aura for the list.");
    Aura_Set(playerid, type);
    new msg[64];
    if (type == AURA_NONE) format(msg, sizeof msg, "Aura removed.");
    else format(msg, sizeof msg, "Aura: %s", gAuraNames[type]);
    SendClientMessage(playerid, 0xFFC53DFF, msg);
    return 1;
}

CMD:setaura(playerid, params[])
{
    if (!AURA_IS_ADMIN(playerid)) return 1;
    if (Aura_IsEmpty(params)) return SendClientMessage(playerid, 0xFFC53DFF, "Usage: /setaura <playerid> <aura name | off>");
    new target = strval(params), p = 0;
    while (params[p] && params[p] != ' ') p++;
    while (params[p] == ' ') p++;
    if (!IsPlayerConnected(target) || !params[p]) return SendClientMessage(playerid, 0xFFC53DFF, "Usage: /setaura <playerid> <aura name | off>");
    new type = Aura_Parse(params[p]);
    if (type == -1) return SendClientMessage(playerid, 0xFF6B6BFF, "Unknown aura: void, inferno, frost, royal, toxic, blood, circle, storm, off");
    Aura_Set(target, type);
    new msg[96], name[MAX_PLAYER_NAME + 1];
    GetPlayerName(target, name, sizeof name);
    format(msg, sizeof msg, "%s now has aura: %s", name, gAuraNames[type]);
    SendClientMessage(playerid, 0xFFC53DFF, msg);
    return 1;
}
