// ---------------------------------------------------------------------------------------------------------------------
// snow_event.pwn - Snow Catcher winter event, server side.
// The app side is flutter_ui/lib/snow/ (opened by the Snow Catcher logo on the HUD, top right, or by /snow).
// The server keeps every item and pays every reward: the app only shows. Docs: docs/SNOW_EVENT.md
//
// Install (gold.pwn):
//   1) paste this file after   #include <webui>   (or save it as an .inc and #include it)
//   2) create the folder        scriptfiles/snow_event/
//   3) at the TOP of            public OnWebUiEvent(playerid, const event[], const data[])
//          if (Snow_OnWebUiEvent(playerid, event, data)) return 1;
//   4) OnPlayerConnect:         Snow_OnConnect(playerid);
//      OnPlayerDisconnect:      Snow_OnDisconnect(playerid);
//   5) check the 3 marked lines below: SNOW_IS_LOGGED, SNOW_GIVE_MONEY and Snow_GiveSkin (skin save)
//   6) set the skin IDs of the 4 outfits in gSnowShop (101 / 170 / 188 / 250 are placeholders)
//
// Messages (app <-> server):
//   snow:open                -> fl:snow:state  {flakes,candy,ice,diamond,gift,best,runs,maxRuns,owned:[ids],shop:[...]}
//   snow:start               -> fl:snow:start  {ok,msg}
//   snow:result {score,caught,seconds,flakes,candy,ice,diamond,gift}   -> fl:snow:run {ok,msg} + fl:snow:state
//   snow:buy {id}            -> fl:snow:buy {ok,id,msg} + fl:snow:state
//   snow:wear {id}           -> fl:snow:toast {msg}           (puts an owned outfit on again)
//   server -> app:  fl:snow:open {} opens the event,  hud:event {"snow":0|1} hides / shows the HUD logo
// ---------------------------------------------------------------------------------------------------------------------

#define SNOW_EVENT_ACTIVE       (1)     // 0 = event over: the logo hides and the event does not open
#define SNOW_FILE               "snow_event/%s.txt"     // scriptfiles/snow_event/<name>.txt
#define SNOW_MAX_RUNS_PER_DAY   (20)    // 0 = no limit
#define SNOW_RUN_COOLDOWN       (3)     // seconds between two runs

// Most one run can bring (the app drops at most this many: _kSpawnCap in flutter_ui/lib/snow/snow_game.dart).
// A result above them is cut down to them.
#define SNOW_CAP_FLAKES         (250)
#define SNOW_CAP_CANDY          (8)
#define SNOW_CAP_ICE            (6)
#define SNOW_CAP_DIAMOND        (2)
#define SNOW_CAP_GIFT           (2)
#define SNOW_MAX_SECONDS        (80)    // 60 s + 3 hot cocoas x 5 s + slack

// (1) is the player logged in? (items are saved by player name)
#define SNOW_IS_LOGGED(%0)      (gPlayerLogged[%0])
// (2) money reward: use your gamemode's money function if it has one (anti-cheat / saving)
#define SNOW_GIVE_MONEY(%0,%1)  GivePlayerMoney(%0, %1)

// (3) skin reward: SetPlayerSkin changes it now. Also save it in your account data so it stays after relog.
stock Snow_GiveSkin(playerid, skinid)
{
    SetPlayerSkin(playerid, skinid);
    // pInfo[playerid][pSkin] = skinid;      <- example: your gamemode's saved skin
    return 1;
}

// ---- reward shop. Same list as kDefaultShop in flutter_ui/lib/snow/snow_models.dart (the app shows this one when sent).
// srSkin: 1 = outfit (srValue = skin id), 0 = money (srValue = amount). srIcon = picture in flutter_ui/assets/snow/.
// At most 32 rewards (owned outfits are bits of one number).
enum E_SNOW_REWARD
{
    srId,
    srSkin,
    srName[24],
    srDesc[28],
    srIcon[20],
    srValue,
    srFlakes,
    srCandy,
    srIce,
    srDiamond,
    srGift
};

static const gSnowShop[][E_SNOW_REWARD] =
{
    // id skin  name              desc                     icon                  value    flakes candy ice diamond gift
    {  1, 0,   "$5,000",         "Cash to your pocket",   "sc_cash",             5000,     60,    0,   0,   0,     0 },
    {  2, 0,   "$25,000",        "Cash to your pocket",   "sc_cash",            25000,    220,    0,   4,   0,     0 },
    {  3, 0,   "$100,000",       "Cash to your pocket",   "sc_cash",           100000,    600,    0,  10,   2,     0 },
    {  4, 0,   "$250,000",       "Cash to your pocket",   "sc_cash",           250000,      0,   20,   0,   5,     3 },
    { 11, 1,   "Frost Outfit",   "Winter skin",           "sc_outfit_frost",      101,    350,    8,   0,   0,     0 },
    { 12, 1,   "Polar Outfit",   "Winter skin",           "sc_outfit_polar",      170,      0,    0,  14,   2,     0 },
    { 13, 1,   "Holiday Outfit", "Winter skin",           "sc_outfit_holiday",    188,      0,   15,   0,   0,     3 },
    { 14, 1,   "Glacier Outfit", "Legendary winter skin", "sc_outfit_glacier",    250,      0,    0,   0,   8,     5 }
};

// ---- per player
enum E_SNOW_PLAYER
{
    bool:spLoaded,
    spFlakes,
    spCandy,
    spIce,
    spDiamond,
    spGift,
    spBest,
    spRuns,         // runs started today
    spDay,          // yyyymmdd of spRuns
    spOwned,        // bit i = outfit gSnowShop[i] owned
    bool:spRunOpen,
    spRunStart,     // GetTickCount() at snow:start
    spLastStart     // gettime() at snow:start
};
static gSnowP[MAX_PLAYERS][E_SNOW_PLAYER];

forward bool:Snow_CanPay(playerid, i);

stock Snow_OnConnect(playerid)
{
    new reset[E_SNOW_PLAYER];
    gSnowP[playerid] = reset;
    return 1;
}

stock Snow_OnDisconnect(playerid)
{
    if (gSnowP[playerid][spLoaded]) Snow_Save(playerid);
    new reset[E_SNOW_PLAYER];
    gSnowP[playerid] = reset;
    return 1;
}

// /snow opens the event (same as the HUD logo)
CMD:snow(playerid)
{
    if (!SNOW_IS_LOGGED(playerid)) return 1;
    WebUI_Send(playerid, "fl:snow:open", "{}");
    return 1;
}

// ---------------------------------------------------------------------------------------------------------------------
// call at the top of OnWebUiEvent: returns 1 for snow:* events (handled), 0 for everything else
stock Snow_OnWebUiEvent(playerid, const event[], const data[])
{
    if (strcmp(event, "snow:", false, 5)) return 0;
    if (!SNOW_IS_LOGGED(playerid)) return 1;
    if (!gSnowP[playerid][spLoaded]) Snow_Load(playerid);

    if (!strcmp(event, "snow:open"))
    {
        #if SNOW_EVENT_ACTIVE == 0
            WebUI_Send(playerid, "hud:event", "{\"snow\":0}");
            Snow_Toast(playerid, "The Snow Catcher event is over. Thanks for playing!");
        #endif
        Snow_SendState(playerid);
        return 1;
    }

    if (!strcmp(event, "snow:start"))
    {
        #if SNOW_EVENT_ACTIVE == 0
            return Snow_Reply(playerid, "fl:snow:start", 0, "The event is over");
        #else
            new now = gettime();
            Snow_CheckDay(playerid);
            #if SNOW_MAX_RUNS_PER_DAY > 0
                if (gSnowP[playerid][spRuns] >= SNOW_MAX_RUNS_PER_DAY)
                    return Snow_Reply(playerid, "fl:snow:start", 0, "No plays left today. Come back tomorrow!");
            #endif
            if (now - gSnowP[playerid][spLastStart] < SNOW_RUN_COOLDOWN)
                return Snow_Reply(playerid, "fl:snow:start", 0, "Wait a moment before the next run");
            gSnowP[playerid][spLastStart] = now;
            gSnowP[playerid][spRunStart] = GetTickCount();
            gSnowP[playerid][spRunOpen] = true;
            gSnowP[playerid][spRuns]++;
            Snow_Save(playerid);
            Snow_Reply(playerid, "fl:snow:start", 1, "");
            Snow_SendState(playerid);
            return 1;
        #endif
    }

    if (!strcmp(event, "snow:result"))
    {
        if (!gSnowP[playerid][spRunOpen]) return Snow_Reply(playerid, "fl:snow:run", 0, "This run was not started on the server");
        gSnowP[playerid][spRunOpen] = false;

        new elapsed = (GetTickCount() - gSnowP[playerid][spRunStart]) / 1000;
        new seconds = WebUI_JsonGetInt(data, "seconds");
        if (seconds < 0 || seconds > SNOW_MAX_SECONDS || seconds > elapsed + 2)
            return Snow_Reply(playerid, "fl:snow:run", 0, "Run not saved (time does not match)");

        new flakes = Snow_Clamp(WebUI_JsonGetInt(data, "flakes"), 0, SNOW_CAP_FLAKES);
        new candy = Snow_Clamp(WebUI_JsonGetInt(data, "candy"), 0, SNOW_CAP_CANDY);
        new ice = Snow_Clamp(WebUI_JsonGetInt(data, "ice"), 0, SNOW_CAP_ICE);
        new diamond = Snow_Clamp(WebUI_JsonGetInt(data, "diamond"), 0, SNOW_CAP_DIAMOND);
        new gift = Snow_Clamp(WebUI_JsonGetInt(data, "gift"), 0, SNOW_CAP_GIFT);
        if (flakes > (seconds + 3) * 5) flakes = (seconds + 3) * 5;      // no more than ~5 snowflakes a second

        // score = points of what was caught, x2 at most (golden bell)
        new score = Snow_Clamp(WebUI_JsonGetInt(data, "score"), 0, 2 * (flakes + 3 * candy + 8 * ice + 20 * diamond + 15 * gift));

        gSnowP[playerid][spFlakes] += flakes;
        gSnowP[playerid][spCandy] += candy;
        gSnowP[playerid][spIce] += ice;
        gSnowP[playerid][spDiamond] += diamond;
        gSnowP[playerid][spGift] += gift;
        if (score > gSnowP[playerid][spBest]) gSnowP[playerid][spBest] = score;
        Snow_Save(playerid);

        Snow_Reply(playerid, "fl:snow:run", 1, "Items saved to your bag!");
        Snow_SendState(playerid);
        return 1;
    }

    if (!strcmp(event, "snow:buy"))
    {
        new id = WebUI_JsonGetInt(data, "id"), i = Snow_FindReward(id);
        if (i == -1) return Snow_BuyReply(playerid, 0, id, "This reward is not available");
        new skin = gSnowShop[i][srSkin];
        if (skin && (gSnowP[playerid][spOwned] & (1 << i))) return Snow_BuyReply(playerid, 0, id, "You already have this outfit");
        if (skin && IsPlayerInAnyVehicle(playerid)) return Snow_BuyReply(playerid, 0, id, "Get out of the vehicle first");
        if (!Snow_CanPay(playerid, i)) return Snow_BuyReply(playerid, 0, id, "Not enough event items");

        gSnowP[playerid][spFlakes] -= gSnowShop[i][srFlakes];
        gSnowP[playerid][spCandy] -= gSnowShop[i][srCandy];
        gSnowP[playerid][spIce] -= gSnowShop[i][srIce];
        gSnowP[playerid][spDiamond] -= gSnowShop[i][srDiamond];
        gSnowP[playerid][spGift] -= gSnowShop[i][srGift];
        if (skin)
        {
            gSnowP[playerid][spOwned] |= (1 << i);
            Snow_GiveSkin(playerid, gSnowShop[i][srValue]);
        }
        else
        {
            SNOW_GIVE_MONEY(playerid, gSnowShop[i][srValue]);
        }
        Snow_Save(playerid);

        new name[MAX_PLAYER_NAME + 1];
        GetPlayerName(playerid, name, sizeof name);
        printf("[snow] %s (%d) exchanged reward %d (%s)", name, playerid, id, gSnowShop[i][srName]);

        Snow_BuyReply(playerid, 1, id, "");
        Snow_SendState(playerid);
        return 1;
    }

    if (!strcmp(event, "snow:wear"))
    {
        new i = Snow_FindReward(WebUI_JsonGetInt(data, "id"));
        if (i == -1 || !gSnowShop[i][srSkin] || !(gSnowP[playerid][spOwned] & (1 << i))) return Snow_Toast(playerid, "You do not have this outfit");
        if (IsPlayerInAnyVehicle(playerid)) return Snow_Toast(playerid, "Get out of the vehicle first");
        Snow_GiveSkin(playerid, gSnowShop[i][srValue]);
        new msg[64];
        format(msg, sizeof msg, "You are wearing the %s", gSnowShop[i][srName]);
        Snow_Toast(playerid, msg);
        return 1;
    }
    return 1;
}

// ---------------------------------------------------------------------------------------------------------------------
stock Snow_SendState(playerid)
{
    static buf[3072], item[320], name[48], desc[56];
    Snow_CheckDay(playerid);
    format(buf, sizeof buf,
        "{\"flakes\":%d,\"candy\":%d,\"ice\":%d,\"diamond\":%d,\"gift\":%d,\"best\":%d,\"runs\":%d,\"maxRuns\":%d,\"owned\":[",
        gSnowP[playerid][spFlakes], gSnowP[playerid][spCandy], gSnowP[playerid][spIce], gSnowP[playerid][spDiamond],
        gSnowP[playerid][spGift], gSnowP[playerid][spBest], gSnowP[playerid][spRuns], SNOW_MAX_RUNS_PER_DAY);

    new first = 1;
    for (new i = 0; i < sizeof gSnowShop; i++)
    {
        if (!gSnowShop[i][srSkin] || !(gSnowP[playerid][spOwned] & (1 << i))) continue;
        format(item, sizeof item, "%s%d", first ? ("") : (","), gSnowShop[i][srId]);
        strcat(buf, item);
        first = 0;
    }
    strcat(buf, "],\"shop\":[");
    for (new i = 0; i < sizeof gSnowShop; i++)
    {
        WebUI_Escape(gSnowShop[i][srName], name);
        WebUI_Escape(gSnowShop[i][srDesc], desc);
        format(item, sizeof item,
            "%s{\"id\":%d,\"type\":\"%s\",\"name\":\"%s\",\"desc\":\"%s\",\"icon\":\"%s\",\"value\":%d,\"cost\":{\"flakes\":%d,\"candy\":%d,\"ice\":%d,\"diamond\":%d,\"gift\":%d}}",
            i ? (",") : (""), gSnowShop[i][srId], gSnowShop[i][srSkin] ? ("skin") : ("money"), name, desc, gSnowShop[i][srIcon],
            gSnowShop[i][srValue], gSnowShop[i][srFlakes], gSnowShop[i][srCandy], gSnowShop[i][srIce], gSnowShop[i][srDiamond],
            gSnowShop[i][srGift]);
        strcat(buf, item);
    }
    strcat(buf, "]}");
    return WebUI_Send(playerid, "fl:snow:state", buf);
}

stock Snow_Reply(playerid, const event[], ok, const msg[])
{
    new buf[220], esc[180];
    WebUI_Escape(msg, esc);
    format(buf, sizeof buf, "{\"ok\":%d,\"msg\":\"%s\"}", ok, esc);
    WebUI_Send(playerid, event, buf);
    return 1;
}

stock Snow_BuyReply(playerid, ok, id, const msg[])
{
    new buf[220], esc[180];
    WebUI_Escape(msg, esc);
    format(buf, sizeof buf, "{\"ok\":%d,\"id\":%d,\"msg\":\"%s\"}", ok, id, esc);
    WebUI_Send(playerid, "fl:snow:buy", buf);
    return 1;
}

stock Snow_Toast(playerid, const msg[])
{
    new buf[220], esc[180];
    WebUI_Escape(msg, esc);
    format(buf, sizeof buf, "{\"msg\":\"%s\"}", esc);
    WebUI_Send(playerid, "fl:snow:toast", buf);
    return 1;
}

stock Snow_FindReward(id)
{
    for (new i = 0; i < sizeof gSnowShop; i++) if (gSnowShop[i][srId] == id) return i;
    return -1;
}

stock bool:Snow_CanPay(playerid, i)
{
    return gSnowP[playerid][spFlakes] >= gSnowShop[i][srFlakes]
        && gSnowP[playerid][spCandy] >= gSnowShop[i][srCandy]
        && gSnowP[playerid][spIce] >= gSnowShop[i][srIce]
        && gSnowP[playerid][spDiamond] >= gSnowShop[i][srDiamond]
        && gSnowP[playerid][spGift] >= gSnowShop[i][srGift];
}

stock Snow_Clamp(value, lo, hi)
{
    if (value < lo) return lo;
    if (value > hi) return hi;
    return value;
}

stock Snow_CheckDay(playerid)
{
    new y, m, d;
    getdate(y, m, d);
    new today = y * 10000 + m * 100 + d;
    if (gSnowP[playerid][spDay] != today)
    {
        gSnowP[playerid][spDay] = today;
        gSnowP[playerid][spRuns] = 0;
    }
}

// ---- file: one line "flakes candy ice diamond gift best runs day owned"
stock Snow_Load(playerid)
{
    new path[64], name[MAX_PLAYER_NAME + 1], line[160];
    GetPlayerName(playerid, name, sizeof name);
    format(path, sizeof path, SNOW_FILE, name);
    gSnowP[playerid][spLoaded] = true;
    if (!fexist(path)) return 1;
    new File:f = fopen(path, io_read);
    if (!f) return 1;
    if (fread(f, line))
    {
        new v[9], k = 0, p = 0;
        while (k < sizeof v && line[p])
        {
            while (line[p] == ' ') p++;
            if (!line[p] || line[p] == '\r' || line[p] == '\n') break;
            v[k++] = strval(line[p]);
            while (line[p] && line[p] != ' ') p++;
        }
        gSnowP[playerid][spFlakes] = v[0];
        gSnowP[playerid][spCandy] = v[1];
        gSnowP[playerid][spIce] = v[2];
        gSnowP[playerid][spDiamond] = v[3];
        gSnowP[playerid][spGift] = v[4];
        gSnowP[playerid][spBest] = v[5];
        gSnowP[playerid][spRuns] = v[6];
        gSnowP[playerid][spDay] = v[7];
        gSnowP[playerid][spOwned] = v[8];
    }
    fclose(f);
    return 1;
}

stock Snow_Save(playerid)
{
    if (!gSnowP[playerid][spLoaded]) return 0;
    new path[64], name[MAX_PLAYER_NAME + 1], line[160];
    GetPlayerName(playerid, name, sizeof name);
    format(path, sizeof path, SNOW_FILE, name);
    new File:f = fopen(path, io_write);
    if (!f)
    {
        printf("[snow] cannot write %s - create the folder scriptfiles/snow_event/", path);
        return 0;
    }
    format(line, sizeof line, "%d %d %d %d %d %d %d %d %d\r\n",
        gSnowP[playerid][spFlakes], gSnowP[playerid][spCandy], gSnowP[playerid][spIce], gSnowP[playerid][spDiamond],
        gSnowP[playerid][spGift], gSnowP[playerid][spBest], gSnowP[playerid][spRuns], gSnowP[playerid][spDay],
        gSnowP[playerid][spOwned]);
    fwrite(f, line);
    fclose(f);
    return 1;
}
