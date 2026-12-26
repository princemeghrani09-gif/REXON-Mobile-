/*
 * webui.inc - HTML UI bridge for the server (needs Pawn.RakNet).
 *
 *   #include <a_samp>
 *   #include <Pawn.RakNet>
 *   #include <webui>
 *
 *   WebUI_Send(playerid, "event", "{json}")      -> JS: Game.on('event', fn)
 *   WebUI_Open(playerid, "shop", "{json}")       -> opens screen 'shop' (data = json)
 *   WebUI_Close(playerid, "shop")
 *   public OnWebUiEvent(playerid, const event[], const data[])   <- JS: Game.send('event', {..})
 *
 * Treat everything from OnWebUiEvent like player input: it can be forged. Always validate on the server.
 */
#if defined _WEBUI_INC_
    #endinput
#endif
#define _WEBUI_INC_

#include <Pawn.RakNet>

#define WEBUI_RPC_ID        (220)       // must match RPC_WebUi in the app (SAMPRPC.cpp)
#define WEBUI_MAX_EVENT     (64)
#define WEBUI_MAX_DATA      (2048)      // characters per message (the app accepts up to 16384)
#define WEBUI_MAX_PER_SEC   (20)        // incoming events per player per second

forward OnWebUiEvent(playerid, const event[], const data[]);

static gWebUI_Count[MAX_PLAYERS], gWebUI_Tick[MAX_PLAYERS];

stock WebUI_Send(playerid, const event[], const data[] = "")
{
    new elen = strlen(event), dlen = strlen(data);
    if (!IsPlayerConnected(playerid) || elen < 1 || elen > WEBUI_MAX_EVENT || dlen > 16384) return 0;
    new BitStream:bs = BS_New();
    BS_WriteValue(bs, PR_UINT8, elen, PR_STRING, event, PR_UINT32, dlen, PR_STRING, data);
    BS_RPC(bs, playerid, WEBUI_RPC_ID, PR_HIGH_PRIORITY, PR_RELIABLE_ORDERED);
    BS_Delete(bs);
    return 1;
}

stock WebUI_SendAll(const event[], const data[] = "")
{
    for (new i = 0; i < MAX_PLAYERS; i++) if (IsPlayerConnected(i)) WebUI_Send(i, event, data);
}

stock WebUI_Open(playerid, const name[], const data[] = "{}")
{
    static buf[WEBUI_MAX_DATA + 64];
    format(buf, sizeof buf, "{\"name\":\"%s\",\"data\":%s}", name, data);
    return WebUI_Send(playerid, "ui.open", buf);
}

stock WebUI_Close(playerid, const name[])
{
    new buf[96];
    format(buf, sizeof buf, "{\"name\":\"%s\"}", name);
    return WebUI_Send(playerid, "ui.close", buf);
}

// escapes " and \ so text can be placed inside a JSON string
stock WebUI_Escape(const src[], dest[], size = sizeof dest)
{
    new j = 0;
    for (new i = 0; src[i] && j < size - 2; i++)
    {
        if (src[i] == '"' || src[i] == '\\') dest[j++] = '\\';
        dest[j++] = (src[i] < ' ') ? ' ' : src[i];
    }
    dest[j] = 0;
    return j;
}

// --- tiny helpers for FLAT json like {"id":5,"name":"abc","ok":true} (no nesting) ---
stock WebUI_JsonFind(const json[], const key[])
{
    new pattern[WEBUI_MAX_EVENT + 4];
    format(pattern, sizeof pattern, "\"%s\"", key);
    new pos = strfind(json, pattern);
    if (pos == -1) return -1;
    pos += strlen(pattern);
    while (json[pos] == ' ') pos++;
    if (json[pos] != ':') return -1;
    pos++;
    while (json[pos] == ' ') pos++;
    return pos;
}

stock WebUI_JsonGetInt(const json[], const key[], defvalue = 0)
{
    new p = WebUI_JsonFind(json, key);
    if (p == -1) return defvalue;
    if (json[p] == 't') return 1;
    if (json[p] == 'f') return 0;
    return strval(json[p]);
}

stock WebUI_JsonGetString(const json[], const key[], dest[], size = sizeof dest)
{
    dest[0] = 0;
    new p = WebUI_JsonFind(json, key);
    if (p == -1 || json[p] != '"') return 0;
    p++;
    new i = 0;
    while (json[p] && json[p] != '"' && i < size - 1)
    {
        if (json[p] == '\\' && json[p + 1]) p++;
        dest[i++] = json[p++];
    }
    dest[i] = 0;
    return 1;
}

public OnIncomingRPC(playerid, rpcid, BitStream:bs)
{
    if (rpcid == WEBUI_RPC_ID)
    {
        static event[WEBUI_MAX_EVENT + 1], data[WEBUI_MAX_DATA + 1];
        new elen = 0, dlen = 0, now = GetTickCount();

        if (now - gWebUI_Tick[playerid] >= 1000) { gWebUI_Tick[playerid] = now; gWebUI_Count[playerid] = 0; }
        if (++gWebUI_Count[playerid] > WEBUI_MAX_PER_SEC) return 0;     // flood protection

        BS_ReadValue(bs, PR_UINT8, elen);
        if (elen < 1 || elen > WEBUI_MAX_EVENT) return 0;
        BS_ReadValue(bs, PR_STRING, event, elen);
        event[elen] = 0;
        BS_ReadValue(bs, PR_UINT32, dlen);
        if (dlen < 0 || dlen > WEBUI_MAX_DATA) return 0;                // too big: dropped
        data[0] = 0;
        if (dlen > 0) { BS_ReadValue(bs, PR_STRING, data, dlen); data[dlen] = 0; }

        #if defined WEBUI_DEBUG
            printf("[WebUI] <- %d %s %s", playerid, event, data);
        #endif
        CallLocalFunction("OnWebUiEvent", "dss", playerid, event, data);
        return 0;                                                       // handled, do not process further
    }
    #if defined WebUI_OnIncomingRPC
        return WebUI_OnIncomingRPC(playerid, rpcid, bs);
    #else
        return 1;
    #endif
}

#if defined _ALS_OnIncomingRPC
    #undef OnIncomingRPC
#else
    #define _ALS_OnIncomingRPC
#endif
#define OnIncomingRPC WebUI_OnIncomingRPC
#if defined WebUI_OnIncomingRPC
    forward WebUI_OnIncomingRPC(playerid, rpcid, BitStream:bs);
#endif
