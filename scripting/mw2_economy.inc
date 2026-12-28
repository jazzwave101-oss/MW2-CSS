// MW2 local Dynamic Weapon Pricing for Counter-Strike: Source.
// Inspired by Valve's 2006 CS:S market: pistols and all other equipment are
// separate markets; high-demand items rise while low-demand items fall.
//
// The retired Valve cross-server telemetry is not available to this plugin.
// This implementation learns from this server's previous rounds/maps, applies
// a small randomized market opening each map, and persists prices locally.
// Native CS:S buy-menu price lookups and purchase commands are hooked below.

#define MARKET_WEAPON_COUNT 27
#define MARKET_MAX_OWNED_WEAPONS 32

enum MarketWeaponId
{
    Market_M4A1 = 0,
    Market_AK47,
    Market_AWP,
    Market_MP5,
    Market_P90,
    Market_XM1014,
    Market_M249,
    Market_Scout,
    Market_AUG,
    Market_Famas,
    Market_Galil,
    Market_SG552,
    Market_G3SG1,
    Market_SG550,
    Market_TMP,
    Market_MAC10,
    Market_UMP45,
    Market_M3,
    Market_DEagle,
    Market_USP,
    Market_Glock,
    Market_FiveSeven,
    Market_P228,
    Market_Elite,
    Market_HE,
    Market_Flash,
    Market_Smoke
};

char g_sMarketWeaponClass[MARKET_WEAPON_COUNT][32] =
{
    "weapon_m4a1",
    "weapon_ak47",
    "weapon_awp",
    "weapon_mp5navy",
    "weapon_p90",
    "weapon_xm1014",
    "weapon_m249",
    "weapon_scout",
    "weapon_aug",
    "weapon_famas",
    "weapon_galil",
    "weapon_sg552",
    "weapon_g3sg1",
    "weapon_sg550",
    "weapon_tmp",
    "weapon_mac10",
    "weapon_ump45",
    "weapon_m3",
    "weapon_deagle",
    "weapon_usp",
    "weapon_glock",
    "weapon_fiveseven",
    "weapon_p228",
    "weapon_elite",
    "weapon_hegrenade",
    "weapon_flashbang",
    "weapon_smokegrenade"
};

char g_sMarketWeaponLabel[MARKET_WEAPON_COUNT][32] =
{
    "M4A1",
    "AK-47",
    "AWP",
    "MP5",
    "P90",
    "XM1014",
    "M249",
    "Scout",
    "AUG",
    "FAMAS",
    "Galil",
    "SG552",
    "G3SG1",
    "SG550",
    "TMP",
    "MAC-10",
    "UMP45",
    "M3",
    "Desert Eagle",
    "USP",
    "Glock",
    "Five-SeveN",
    "P228",
    "Dual Elites",
    "HE Grenade",
    "Flashbang",
    "Smoke Grenade"
};

// Counter-Strike: Source base prices. The market changes these values, not
// the client's weapon scripts or a separate imitation shop.
int g_iMarketBasePrice[MARKET_WEAPON_COUNT] =
{
    3100, 2500, 4750, 1500, 2350, 3000, 5750,
    2750, 3500, 2250, 2000, 3500, 5000, 4200,
    1250, 1400, 1700, 1700,
    650, 500, 400, 750, 600, 800,
    300, 200, 300
};

// Weapon slot: 0 primary, 1 secondary, 3 grenade.
int g_iMarketWeaponSlot[MARKET_WEAPON_COUNT] =
{
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    1, 1, 1, 1, 1, 1,
    3, 3, 3
};

ConVar g_cvMarketStartCash;
ConVar g_cvMarketKillReward;
ConVar g_cvMarketCashCap;
ConVar g_cvMarketDemandDecay;
ConVar g_cvMarketMatchVariance;
ConVar g_cvMarketMatchSensitivity;
ConVar g_cvMarketMaxMatchChange;
ConVar g_cvMarketMinPriceRatio;
ConVar g_cvMarketMaxPriceRatio;
ConVar g_cvMarketUpdateInterval;
ConVar g_cvMarketBotDemandWeight;
ConVar g_cvMarketTeamAmmoCost;

int g_iMarketCurrentPrice[MARKET_WEAPON_COUNT];
int g_iMarketDemand[MARKET_WEAPON_COUNT];
int g_iMarketRoundSpend[MARKET_WEAPON_COUNT];


bool g_bMarketInitialized[MAXPLAYERS + 1];
bool g_bMarketInternalGive[MAXPLAYERS + 1];
int g_iPurchasedWeaponEntRef[MAXPLAYERS + 1][MARKET_MAX_OWNED_WEAPONS];
int g_iPurchasedWeaponSlot[MAXPLAYERS + 1][MARKET_MAX_OWNED_WEAPONS];
int g_iPurchasedWeaponCount[MAXPLAYERS + 1];

bool g_bMarketPendingPurchase[MAXPLAYERS + 1];
int g_iMarketPendingWeapon[MAXPLAYERS + 1];
int g_iMarketPendingPrice[MAXPLAYERS + 1];
int g_iMarketPendingOldEntRef[MAXPLAYERS + 1];

float g_fMarketNextDemandDecay;
float g_fMarketNextUpdate;
char g_sMarketDataPath[PLATFORM_MAX_PATH];

void Market_OnPluginStart()
{
    g_cvMarketStartCash = CreateConVar("sm_cssmw2_market_start_cash", "8000",
        "Starting cash for the MW2 weapon market.", FCVAR_NONE, true, 0.0, true, 16000.0);
    g_cvMarketKillReward = CreateConVar("sm_cssmw2_market_kill_reward", "300",
        "Market cash earned for an enemy kill.", FCVAR_NONE, true, 0.0, true, 3000.0);
    g_cvMarketCashCap = CreateConVar("sm_cssmw2_market_cash_cap", "16000",
        "Maximum market cash balance.", FCVAR_NONE, true, 1000.0, true, 16000.0);
    g_cvMarketDemandDecay = CreateConVar("sm_cssmw2_market_demand_decay", "60.0",
        "Seconds between display-demand decay ticks.", FCVAR_NONE, true, 5.0, true, 600.0);
    g_cvMarketMatchVariance = CreateConVar("sm_cssmw2_market_match_variance", "4.0",
        "Random opening price variation on each map/match, in percent.", FCVAR_NONE, true, 0.0, true, 25.0);
    g_cvMarketMatchSensitivity = CreateConVar("sm_cssmw2_market_match_sensitivity", "35.0",
        "Sensitivity of next-round price updates to weapon spend share, in percent.", FCVAR_NONE, true, 0.0, true, 200.0);
    g_cvMarketMaxMatchChange = CreateConVar("sm_cssmw2_market_max_match_change", "12.0",
        "Maximum price movement for one market update, in percent.", FCVAR_NONE, true, 0.0, true, 50.0);
    g_cvMarketMinPriceRatio = CreateConVar("sm_cssmw2_market_min_price_ratio", "0.70",
        "Market price floor as a fraction of the weapon's base price.", FCVAR_NONE, true, 0.1, true, 1.0);
    g_cvMarketMaxPriceRatio = CreateConVar("sm_cssmw2_market_max_price_ratio", "1.60",
        "Market price ceiling as a fraction of the weapon's base price.", FCVAR_NONE, true, 1.0, true, 4.0);
    g_cvMarketUpdateInterval = CreateConVar("sm_cssmw2_market_update_interval", "180.0",
        "Fallback price update interval for servers/maps without round events.", FCVAR_NONE, true, 30.0, true, 1800.0);
    g_cvMarketBotDemandWeight = CreateConVar("sm_cssmw2_market_bot_demand_weight", "50.0",
        "Percentage weight assigned to managed bot purchases in market demand.", FCVAR_NONE, true, 0.0, true, 100.0);
    g_cvMarketTeamAmmoCost = CreateConVar("sm_cssmw2_market_team_ammo_cost", "350",
        "Flat cash cost paid by the activator for one whole-team ammo resupply.", FCVAR_NONE, true, 0.0, true, 5000.0);

    RegConsoleCmd("sm_buy", Market_CmdBuy, "Open the native Counter-Strike: Source buy HUD.");
    RegConsoleCmd("sm_market", Market_CmdBuy, "Alias for the native CS:S buy HUD.");
    RegConsoleCmd("sm_ammo", Market_CmdAmmo, "Engineer-only whole-team reserve ammunition resupply.");

    BuildPath(Path_SM, g_sMarketDataPath, sizeof(g_sMarketDataPath), "data/cssmw2_market.kv");
    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        g_iMarketCurrentPrice[weaponId] = g_iMarketBasePrice[weaponId];

    g_fMarketNextDemandDecay = GetGameTime() + g_cvMarketDemandDecay.FloatValue;
    g_fMarketNextUpdate = GetGameTime() + g_cvMarketUpdateInterval.FloatValue;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            Market_OnClientPutInServer(client);
    }
}

void Market_OnMapStart()
{
    Market_LoadPrices();
    Market_ApplyOpeningVariance();

    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
    {
        g_iMarketDemand[weaponId] = 0;
        g_iMarketRoundSpend[weaponId] = 0;
    }

    g_fMarketNextDemandDecay = GetGameTime() + g_cvMarketDemandDecay.FloatValue;
    g_fMarketNextUpdate = GetGameTime() + g_cvMarketUpdateInterval.FloatValue;
}

void Market_OnRoundStart()
{
    Market_ApplyDemandCycle();
    g_fMarketNextUpdate = GetGameTime() + g_cvMarketUpdateInterval.FloatValue;
}

void Market_OnMapEnd()
{
    // Apply purchases from the final round/map even if no later round_start fires.
    Market_ApplyDemandCycle();
    Market_SavePrices();
}

void Market_OnPluginEnd()
{
    Market_ApplyDemandCycle();
    Market_SavePrices();
}

void Market_LoadPrices()
{
    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        g_iMarketCurrentPrice[weaponId] = g_iMarketBasePrice[weaponId];

    if (!FileExists(g_sMarketDataPath))
        return;

    KeyValues kv = new KeyValues("MW2Market");
    if (kv.ImportFromFile(g_sMarketDataPath) && kv.JumpToKey("prices", false))
    {
        for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        {
            char key[32];
            Market_GetStorageKey(weaponId, key, sizeof(key));
            int savedPrice = kv.GetNum(key, 0);
            if (savedPrice > 0)
                g_iMarketCurrentPrice[weaponId] = Market_ClampPrice(weaponId, savedPrice);
        }
    }
    delete kv;
}

void Market_SavePrices()
{
    KeyValues kv = new KeyValues("MW2Market");
    kv.JumpToKey("prices", true);
    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
    {
        char key[32];
        Market_GetStorageKey(weaponId, key, sizeof(key));
        kv.SetNum(key, g_iMarketCurrentPrice[weaponId]);
    }

    kv.Rewind();
    kv.JumpToKey("metadata", true);
    char mapName[PLATFORM_MAX_PATH];
    GetCurrentMap(mapName, sizeof(mapName));
    kv.SetString("last_map", mapName);
    kv.SetNum("schema", 2);
    kv.Rewind();
    kv.ExportToFile(g_sMarketDataPath);
    delete kv;
}

void Market_GetStorageKey(int weaponId, char[] key, int maxlen)
{
    strcopy(key, maxlen, g_sMarketWeaponClass[weaponId]);
    ReplaceString(key, maxlen, "weapon_", "", false);
}

void Market_ApplyOpeningVariance()
{
    int variance = RoundToNearest(g_cvMarketMatchVariance.FloatValue);
    if (variance <= 0)
        return;

    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
    {
        int offset = GetRandomInt(-variance, variance);
        float factor = 1.0 + float(offset) / 100.0;
        int varied = RoundToNearest(float(g_iMarketCurrentPrice[weaponId]) * factor);
        g_iMarketCurrentPrice[weaponId] = Market_ClampPrice(weaponId, varied);
    }
}

int Market_ClampPrice(int weaponId, int price)
{
    float floorPrice = float(g_iMarketBasePrice[weaponId]) * g_cvMarketMinPriceRatio.FloatValue;
    float ceilingPrice = float(g_iMarketBasePrice[weaponId]) * g_cvMarketMaxPriceRatio.FloatValue;
    if (price < RoundToNearest(floorPrice))
        price = RoundToNearest(floorPrice);
    if (price > RoundToNearest(ceilingPrice))
        price = RoundToNearest(ceilingPrice);
    if (price < 1)
        price = 1;
    return price;
}

bool Market_IsPistol(int weaponId)
{
    return weaponId >= Market_DEagle && weaponId <= Market_Elite;
}

void Market_ApplyDemandCycle()
{
    float sensitivity = g_cvMarketMatchSensitivity.FloatValue / 100.0;
    float maxChange = g_cvMarketMaxMatchChange.FloatValue / 100.0;

    if (sensitivity <= 0.0 || maxChange <= 0.0)
    {
        for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
            g_iMarketRoundSpend[weaponId] = 0;
        return;
    }

    // Two separate pools reproduce the important Valve design: pistol demand
    // cannot make the entire rifle/SMG/shotgun market unaffordable.
    for (int market = 0; market < 2; market++)
    {
        int ids[MARKET_WEAPON_COUNT];
        int count = 0;
        int totalSpend = 0;

        for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        {
            bool pistol = Market_IsPistol(weaponId);
            if ((market == 1) != pistol)
                continue;

            ids[count++] = weaponId;
            totalSpend += g_iMarketRoundSpend[weaponId];
        }

        if (totalSpend <= 0)
            continue;

        // Descending spend order, followed by a 50%-of-market-spend split.
        for (int i = 0; i < count - 1; i++)
        {
            for (int j = i + 1; j < count; j++)
            {
                if (g_iMarketRoundSpend[ids[j]] > g_iMarketRoundSpend[ids[i]])
                {
                    int swap = ids[i];
                    ids[i] = ids[j];
                    ids[j] = swap;
                }
            }
        }

        int cumulativeSpend = 0;
        for (int position = 0; position < count; position++)
        {
            int weaponId = ids[position];
            int spent = g_iMarketRoundSpend[weaponId];
            float share = float(spent) / float(totalSpend);
            float change = share * sensitivity;
            if (change > maxChange)
                change = maxChange;

            // Items accounting for the higher-demand half of the pool rise;
            // items below the 50% spend line fall. Unpurchased items stay level.
            bool highDemand = cumulativeSpend < (totalSpend / 2);
            float multiplier = highDemand ? (1.0 + change) : (1.0 - change);
            int nextPrice = RoundToNearest(float(g_iMarketCurrentPrice[weaponId]) * multiplier);
            g_iMarketCurrentPrice[weaponId] = Market_ClampPrice(weaponId, nextPrice);
            cumulativeSpend += spent;
        }
    }

    for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        g_iMarketRoundSpend[weaponId] = 0;
}

void Market_RecordPurchase(int client, int weaponId, int price)
{
    if (weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT || price <= 0)
        return;

    float weight = 1.0;
    if (client > 0 && client <= MaxClients && IsClientInGame(client) && IsFakeClient(client))
        weight = g_cvMarketBotDemandWeight.FloatValue / 100.0;

    int weightedSpend = RoundToNearest(float(price) * weight);
    if (weightedSpend <= 0)
        return;

    g_iMarketRoundSpend[weaponId] += weightedSpend;
    g_iMarketDemand[weaponId]++;
}

void Market_Tick(float now)
{
    if (g_cvMarketDemandDecay != null && now >= g_fMarketNextDemandDecay)
    {
        for (int weaponId = 0; weaponId < MARKET_WEAPON_COUNT; weaponId++)
        {
            if (g_iMarketDemand[weaponId] > 0)
                g_iMarketDemand[weaponId]--;
        }
        g_fMarketNextDemandDecay = now + g_cvMarketDemandDecay.FloatValue;
    }

    // Fallback for CSS:DM or other maps where round_start is not emitted.
    if (g_cvMarketUpdateInterval != null && now >= g_fMarketNextUpdate)
    {
        Market_ApplyDemandCycle();
        g_fMarketNextUpdate = now + g_cvMarketUpdateInterval.FloatValue;
    }
}

int Market_GetPrice(int weaponId)
{
    if (weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return 0;
    if (g_iMarketCurrentPrice[weaponId] <= 0)
        g_iMarketCurrentPrice[weaponId] = g_iMarketBasePrice[weaponId];
    return g_iMarketCurrentPrice[weaponId];
}

void Market_ResetClientState(int client)
{
    g_bMarketInitialized[client] = false;
    g_bMarketInternalGive[client] = false;
    g_bMarketPendingPurchase[client] = false;
    g_iMarketPendingWeapon[client] = -1;
    g_iMarketPendingPrice[client] = 0;
    g_iMarketPendingOldEntRef[client] = INVALID_ENT_REFERENCE;
    g_iPurchasedWeaponCount[client] = 0;
    for (int i = 0; i < MARKET_MAX_OWNED_WEAPONS; i++)
    {
        g_iPurchasedWeaponEntRef[client][i] = INVALID_ENT_REFERENCE;
        g_iPurchasedWeaponSlot[client][i] = -1;
    }
}

void Market_OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_WeaponCanUse, Market_OnWeaponCanUse);
    g_bMarketPendingPurchase[client] = false;
    g_iMarketPendingWeapon[client] = -1;
    g_iMarketPendingPrice[client] = 0;
    g_iMarketPendingOldEntRef[client] = INVALID_ENT_REFERENCE;
}

void Market_InitializeClient(int client)
{
    if (!IsValidClient(client) || g_bMarketInitialized[client])
        return;

    // Fake clients can enter OnClientPutInServer before CS:S has finished
    // creating m_iAccount. Do not latch "initialized" until the property exists;
    // the delayed spawn loadout will retry once the player is fully spawned.
    if (!HasEntProp(client, Prop_Send, "m_iAccount"))
        return;

    int startCash = (g_cvMarketStartCash != null) ? g_cvMarketStartCash.IntValue : 8000;
    Market_SetCash(client, startCash);
    g_bMarketInitialized[client] = true;
}

int Market_GetCash(int client)
{
    if (!IsValidClient(client) || !HasEntProp(client, Prop_Send, "m_iAccount"))
        return 0;
    return GetEntProp(client, Prop_Send, "m_iAccount");
}

void Market_SetCash(int client, int amount)
{
    if (!IsValidClient(client) || !HasEntProp(client, Prop_Send, "m_iAccount"))
        return;
    int cap = (g_cvMarketCashCap != null) ? g_cvMarketCashCap.IntValue : 16000;
    if (amount < 0)
        amount = 0;
    if (amount > cap)
        amount = cap;
    SetEntProp(client, Prop_Send, "m_iAccount", amount);
}

void Market_AddCash(int client, int amount)
{
    if (!IsValidClient(client) || amount <= 0)
        return;
    Market_InitializeClient(client);
    Market_SetCash(client, Market_GetCash(client) + amount);
}

void Market_AwardKill(int client)
{
    if (!IsValidClient(client))
        return;
    int reward = (g_cvMarketKillReward != null) ? g_cvMarketKillReward.IntValue : 300;
    if (reward <= 0)
        return;
    Market_AddCash(client, reward);
    if (!IsFakeClient(client))
        PrintToChat(client, "\x04[MW2 Market]\x01 +$%d for the kill. Balance: $%d.", reward, Market_GetCash(client));
}

void Market_ClearOwnedWeapons(int client)
{
    if (client < 1 || client > MaxClients)
        return;
    g_iPurchasedWeaponCount[client] = 0;
    g_bMarketInternalGive[client] = false;
    g_bMarketPendingPurchase[client] = false;
    g_iMarketPendingWeapon[client] = -1;
    g_iMarketPendingPrice[client] = 0;
    g_iMarketPendingOldEntRef[client] = INVALID_ENT_REFERENCE;
    for (int i = 0; i < MARKET_MAX_OWNED_WEAPONS; i++)
    {
        g_iPurchasedWeaponEntRef[client][i] = INVALID_ENT_REFERENCE;
        g_iPurchasedWeaponSlot[client][i] = -1;
    }
}

void Market_RemoveClaimsForSlot(int client, int slot)
{
    int write = 0;
    for (int i = 0; i < g_iPurchasedWeaponCount[client]; i++)
    {
        int weapon = EntRefToEntIndex(g_iPurchasedWeaponEntRef[client][i]);
        if (g_iPurchasedWeaponSlot[client][i] == slot)
        {
            if (weapon > MaxClients && IsValidEntity(weapon))
            {
                RemovePlayerItem(client, weapon);
                RemoveEntity(weapon);
            }
            continue;
        }

        g_iPurchasedWeaponEntRef[client][write] = g_iPurchasedWeaponEntRef[client][i];
        g_iPurchasedWeaponSlot[client][write] = g_iPurchasedWeaponSlot[client][i];
        write++;
    }

    for (int i = write; i < MARKET_MAX_OWNED_WEAPONS; i++)
    {
        g_iPurchasedWeaponEntRef[client][i] = INVALID_ENT_REFERENCE;
        g_iPurchasedWeaponSlot[client][i] = -1;
    }
    g_iPurchasedWeaponCount[client] = write;
}

bool Market_StoreOwnedWeapon(int client, int weapon, int slot)
{
    if (client < 1 || client > MaxClients || weapon <= MaxClients || !IsValidEntity(weapon))
        return false;
    if (g_iPurchasedWeaponCount[client] >= MARKET_MAX_OWNED_WEAPONS)
        return false;
    if (Market_IsOwnedWeaponEntity(client, weapon))
        return true;

    int index = g_iPurchasedWeaponCount[client]++;
    g_iPurchasedWeaponEntRef[client][index] = EntIndexToEntRef(weapon);
    g_iPurchasedWeaponSlot[client][index] = slot;
    return true;
}

bool Market_IsOwnedWeaponEntity(int client, int weapon)
{
    for (int i = 0; i < g_iPurchasedWeaponCount[client]; i++)
    {
        if (EntRefToEntIndex(g_iPurchasedWeaponEntRef[client][i]) == weapon)
            return true;
    }
    return false;
}

int Market_FindWeaponIdByClass(const char[] classname)
{
    // Do not call CS_GetTranslatedWeaponAlias here. On this Windows x64 CS:S
    // build the CSTRIKE extension cannot resolve that optional signature, and
    // the native logs an error every time the price/purchase hooks ask for it.
    // Our own weapon catalogue already maps classnames and buy aliases.
    char normalized[64];
    strcopy(normalized, sizeof(normalized), classname);
    ReplaceString(normalized, sizeof(normalized), "weapon_", "", false);

    // Legacy CS:S buy aliases are translated locally rather than calling
    // the CSTRIKE GetTranslatedWeaponAlias signature.
    if (StrEqual(normalized, "cv47", false)) strcopy(normalized, sizeof(normalized), "ak47");
    else if (StrEqual(normalized, "defender", false)) strcopy(normalized, sizeof(normalized), "galil");
    else if (StrEqual(normalized, "krieg552", false)) strcopy(normalized, sizeof(normalized), "sg552");
    else if (StrEqual(normalized, "magnum", false)) strcopy(normalized, sizeof(normalized), "awp");
    else if (StrEqual(normalized, "d3au1", false)) strcopy(normalized, sizeof(normalized), "g3sg1");
    else if (StrEqual(normalized, "clarion", false)) strcopy(normalized, sizeof(normalized), "famas");
    else if (StrEqual(normalized, "bullpup", false)) strcopy(normalized, sizeof(normalized), "aug");
    else if (StrEqual(normalized, "krieg550", false)) strcopy(normalized, sizeof(normalized), "sg550");
    else if (StrEqual(normalized, "9x19mm", false)) strcopy(normalized, sizeof(normalized), "glock");
    else if (StrEqual(normalized, "km45", false)) strcopy(normalized, sizeof(normalized), "usp");
    else if (StrEqual(normalized, "228compact", false)) strcopy(normalized, sizeof(normalized), "p228");
    else if (StrEqual(normalized, "nighthawk", false)) strcopy(normalized, sizeof(normalized), "deagle");
    else if (StrEqual(normalized, "elites", false)) strcopy(normalized, sizeof(normalized), "elite");
    else if (StrEqual(normalized, "fn57", false)) strcopy(normalized, sizeof(normalized), "fiveseven");
    else if (StrEqual(normalized, "12gauge", false)) strcopy(normalized, sizeof(normalized), "m3");
    else if (StrEqual(normalized, "autoshotgun", false)) strcopy(normalized, sizeof(normalized), "xm1014");
    else if (StrEqual(normalized, "mp", false)) strcopy(normalized, sizeof(normalized), "tmp");
    else if (StrEqual(normalized, "smg", false) || StrEqual(normalized, "mp5", false)) strcopy(normalized, sizeof(normalized), "mp5navy");
    else if (StrEqual(normalized, "c90", false)) strcopy(normalized, sizeof(normalized), "p90");

    for (int i = 0; i < MARKET_WEAPON_COUNT; i++)
    {
        if (StrEqual(classname, g_sMarketWeaponClass[i], false))
            return i;

        char alias[32];
        strcopy(alias, sizeof(alias), g_sMarketWeaponClass[i]);
        ReplaceString(alias, sizeof(alias), "weapon_", "", false);
        if (StrEqual(normalized, alias, false))
            return i;
    }
    return -1;
}

bool Market_IsDefaultStarterPistol(int client, const char[] classname)
{
    if (!IsValidClient(client))
        return false;

    int team = GetClientTeam(client);
    if (team == CS_TEAM_CT && StrEqual(classname, "weapon_usp", false))
        return true;
    if (team == CS_TEAM_T && StrEqual(classname, "weapon_glock", false))
        return true;
    return false;
}

int Market_FindInventoryWeapon(int client, int weaponId)
{
    if (!IsValidClient(client) || weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return -1;
    if (!HasEntProp(client, Prop_Send, "m_hMyWeapons"))
        return -1;

    int size = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");
    for (int i = 0; i < size; i++)
    {
        int weapon = GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i);
        if (weapon <= MaxClients || !IsValidEntity(weapon))
            continue;

        char classname[64];
        if (!GetEntityClassname(weapon, classname, sizeof(classname)))
            continue;
        if (Market_FindWeaponIdByClass(classname) == weaponId)
            return weapon;
    }
    return -1;
}

int Market_FindWeaponSlot(int weaponId)
{
    if (weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return -1;
    return g_iMarketWeaponSlot[weaponId];
}

public Action CS_OnGetWeaponPrice(int client, const char[] weapon, int &price)
{
    int weaponId = Market_FindWeaponIdByClass(weapon);
    if (weaponId < 0)
        return Plugin_Continue;

    // The CS:S buy menu asks the game for the weapon price; this forward changes
    // that price before the game displays/charges it.
    price = Market_GetPrice(weaponId);
    return Plugin_Changed;
}

public Action CS_OnBuyCommand(int client, const char[] weapon)
{
    if (!IsValidClient(client))
        return Plugin_Continue;

    int weaponId = Market_FindWeaponIdByClass(weapon);
    if (weaponId < 0)
        return Plugin_Continue;

    Market_InitializeClient(client);
    g_bMarketPendingPurchase[client] = true;
    g_iMarketPendingWeapon[client] = weaponId;
    g_iMarketPendingPrice[client] = Market_GetPrice(weaponId);

    int existingWeapon = Market_FindInventoryWeapon(client, weaponId);
    g_iMarketPendingOldEntRef[client] = (existingWeapon > MaxClients)
        ? EntIndexToEntRef(existingWeapon) : INVALID_ENT_REFERENCE;

    // The game creates/equips the purchased entity after this forward returns.
    // Claim it next frame so the pickup guard permits only this pending purchase.
    RequestFrame(Market_FrameClaimPurchase, GetClientUserId(client));
    return Plugin_Continue;
}

public void Market_FrameClaimPurchase(any userId)
{
    int client = GetClientOfUserId(userId);
    if (!IsValidClient(client) || !g_bMarketPendingPurchase[client])
        return;

    int weaponId = g_iMarketPendingWeapon[client];
    int paid = g_iMarketPendingPrice[client];
    int oldRef = g_iMarketPendingOldEntRef[client];

    g_bMarketPendingPurchase[client] = false;
    g_iMarketPendingWeapon[client] = -1;
    g_iMarketPendingPrice[client] = 0;
    g_iMarketPendingOldEntRef[client] = INVALID_ENT_REFERENCE;

    int weapon = Market_FindInventoryWeapon(client, weaponId);
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return;
    if (EntIndexToEntRef(weapon) == oldRef)
        return; // No new weapon entity: the native purchase did not complete.

    if (!Market_StoreOwnedWeapon(client, weapon, Market_FindWeaponSlot(weaponId)))
        return;

    Market_RecordPurchase(client, weaponId, paid);
}

public Action Market_OnWeaponCanUse(int client, int weapon)
{
    if (!IsValidClient(client) || weapon <= MaxClients || !IsValidEntity(weapon))
        return Plugin_Continue;
    if (g_bMarketInternalGive[client])
        return Plugin_Continue;

    char classname[64];
    if (!GetEntityClassname(weapon, classname, sizeof(classname)))
        return Plugin_Handled;

    // Knife and objective C4 remain native/free. The default CS:S buy commands
    // remain enabled; all other inventory entries must be owned by this player.
    if (StrEqual(classname, "weapon_knife", false) || StrEqual(classname, "weapon_c4", false)
        || Market_IsDefaultStarterPistol(client, classname))
        return Plugin_Continue;

    int weaponId = Market_FindWeaponIdByClass(classname);
    if (weaponId >= 0 && g_bMarketPendingPurchase[client]
        && weaponId == g_iMarketPendingWeapon[client])
        return Plugin_Continue;

    return Market_IsOwnedWeaponEntity(client, weapon) ? Plugin_Continue : Plugin_Handled;
}

bool Market_BuyWeapon(int client, int weaponId, bool quiet = false)
{
    if (!IsValidClient(client, true) || weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return false;

    Market_InitializeClient(client);
    int price = Market_GetPrice(weaponId);
    int cash = Market_GetCash(client);
    if (cash < price)
    {
        if (!quiet)
            PrintToChat(client, "\x04[MW2 Market]\x01 Not enough cash for %s. Cost: $%d; balance: $%d.",
                g_sMarketWeaponLabel[weaponId], price, cash);
        return false;
    }

    int slot = g_iMarketWeaponSlot[weaponId];
    // Primaries and sidearms replace their own slot. Different grenade types
    // are independent purchases and may be carried together.
    if (slot == 0 || slot == 1)
        Market_RemoveClaimsForSlot(client, slot);

    // A native CT/T starter pistol is not a market-owned weapon. Remove it
    // only when the player buys a replacement sidearm.
    if (slot == 1)
    {
        int starter = GetPlayerWeaponSlot(client, 1);
        if (starter > MaxClients && IsValidEntity(starter))
        {
            char currentClass[64];
            if (GetEntityClassname(starter, currentClass, sizeof(currentClass))
                && Market_IsDefaultStarterPistol(client, currentClass))
            {
                RemovePlayerItem(client, starter);
                RemoveEntity(starter);
            }
        }
    }

    g_bMarketInternalGive[client] = true;
    int weapon = GivePlayerItem(client, g_sMarketWeaponClass[weaponId]);
    g_bMarketInternalGive[client] = false;

    if (weapon <= MaxClients || !IsValidEntity(weapon))
    {
        if (!quiet)
            PrintToChat(client, "\x04[MW2 Market]\x01 Purchase failed; you were not charged.");
        return false;
    }

    if (!Market_StoreOwnedWeapon(client, weapon, slot))
    {
        RemovePlayerItem(client, weapon);
        RemoveEntity(weapon);
        if (!quiet)
            PrintToChat(client, "\x04[MW2 Market]\x01 Purchase failed: inventory tracking is full.");
        return false;
    }

    EquipPlayerWeapon(client, weapon);
    Market_SetCash(client, cash - price);
    Market_RecordPurchase(client, weaponId, price);

    if (!quiet)
    {
        PrintToChat(client, "\x04[MW2 Market]\x01 Purchased %s for $%d. New balance: $%d.",
            g_sMarketWeaponLabel[weaponId], price, Market_GetCash(client));
    }
    return true;
}

bool Market_BuyByClass(int client, const char[] classname, bool quiet = true)
{
    int weaponId = Market_FindWeaponIdByClass(classname);
    if (weaponId < 0)
        return false;
    bool bought = Market_BuyWeapon(client, weaponId, quiet);
    if (!bought && IsValidClient(client, true) && IsFakeClient(client))
        bought = Market_GiveBotFallbackWeapon(client, weaponId);
    return bought;
}

bool Market_GiveBotFallbackWeapon(int client, int weaponId)
{
    if (!IsValidClient(client, true) || !IsFakeClient(client)
        || weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return false;

    int slot = g_iMarketWeaponSlot[weaponId];
    int existing = GetPlayerWeaponSlot(client, slot);
    if (existing > MaxClients && IsValidEntity(existing))
        return true;

    // A bot should never be left with only a knife because its money property
    // or native purchase path was not ready on its first spawn frame.
    g_bMarketInternalGive[client] = true;
    int weapon = GivePlayerItem(client, g_sMarketWeaponClass[weaponId]);
    g_bMarketInternalGive[client] = false;

    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    if (!Market_StoreOwnedWeapon(client, weapon, slot))
    {
        RemovePlayerItem(client, weapon);
        RemoveEntity(weapon);
        return false;
    }

    return true;
}

void Market_EquipBotRole(int client, int role)
{
    if (!IsValidClient(client, true) || !IsFakeClient(client))
        return;

    int primary = Market_MP5;
    int secondary = (GetClientTeam(client) == CS_TEAM_T) ? Market_Glock : Market_USP;
    switch (role)
    {
        case Role_Soldier: primary = Market_M4A1;
        case Role_Pyro: primary = Market_MP5;
        case Role_Sniper: primary = Market_AWP;
        case Role_Medic: primary = Market_M4A1;
        case Role_Heavy: primary = Market_AK47;
        case Role_Demoman: primary = Market_AK47;
        case Role_Engineer: primary = Market_M249;
        case Role_Scout: primary = Market_Scout;
    }

    Market_InitializeClient(client);
    if (!Market_BuyWeapon(client, secondary, true))
        Market_GiveBotFallbackWeapon(client, secondary);
    if (!Market_BuyWeapon(client, primary, true))
        Market_GiveBotFallbackWeapon(client, primary);

    // Prefer the role's primary as the active weapon. If its market purchase
    // failed and its direct fallback could not be created, give the bot an MP5.
    int primaryEnt = GetPlayerWeaponSlot(client, 0);
    if (primaryEnt <= MaxClients || !IsValidEntity(primaryEnt))
    {
        if (!Market_GiveBotFallbackWeapon(client, Market_MP5))
            LogError("[CSS-MW2] Could not give bot %N a primary weapon (role %d).", client, role);
        primaryEnt = GetPlayerWeaponSlot(client, 0);
    }

    if (primaryEnt > MaxClients && IsValidEntity(primaryEnt))
        EquipPlayerWeapon(client, primaryEnt);
}

int Market_GetTeamAmmoCost()
{
    return (g_cvMarketTeamAmmoCost != null) ? g_cvMarketTeamAmmoCost.IntValue : 350;
}

int Market_GiveAmmoForSlots(int client, int primaryAmount, int secondaryAmount)
{
    if (!IsValidClient(client, true))
        return 0;

    int totalGiven = 0;
    for (int slot = 0; slot <= 1; slot++)
    {
        int weapon = GetPlayerWeaponSlot(client, slot);
        if (weapon <= MaxClients || !IsValidEntity(weapon)
            || !HasEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType"))
            continue;

        int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
        if (ammoType < 0)
            continue;

        int amount = (slot == 0) ? primaryAmount : secondaryAmount;
        if (amount > 0)
            totalGiven += GivePlayerAmmo(client, amount, ammoType, true);
    }
    return totalGiven;
}

int Market_GiveDispenserAmmo(int client)
{
    // The dispenser supplies small reserve top-ups on each one-second service tick.
    return Market_GiveAmmoForSlots(client, 12, 6);
}

bool Market_RefillTeamAmmo(int client)
{
    if (!IsValidClient(client, true))
        return false;

    if (view_as<RoleType>(GetClientRole(client)) != Role_Engineer)
    {
        PrintToChat(client, "\x04[MW2 Market]\x01 Whole-team ammo resupply is an Engineer-only service.");
        return false;
    }

    int team = GetClientTeam(client);
    if (team != CS_TEAM_T && team != CS_TEAM_CT)
        return false;

    int price = Market_GetTeamAmmoCost();
    Market_InitializeClient(client);
    int cash = Market_GetCash(client);
    if (cash < price)
    {
        PrintToChat(client, "\x04[MW2 Market]\x01 Whole-team ammo resupply costs $%d; your balance is $%d.",
            price, cash);
        return false;
    }

    int totalGiven = 0;
    int recipients = 0;
    for (int ally = 1; ally <= MaxClients; ally++)
    {
        if (!IsValidClient(ally, true) || GetClientTeam(ally) != team)
            continue;

        int given = Market_GiveAmmoForSlots(ally, 90, 45);
        if (given > 0)
        {
            totalGiven += given;
            recipients++;
        }
    }

    if (totalGiven <= 0)
    {
        PrintToChat(client, "\x04[MW2 Market]\x01 Your living teammates have no purchased primary/sidearm reserve ammo to replenish.");
        return false;
    }

    // One flat charge to the activator supplies every living teammate who has a weapon to refill.
    Market_SetCash(client, cash - price);
    for (int ally = 1; ally <= MaxClients; ally++)
    {
        if (!IsValidClient(ally, true) || GetClientTeam(ally) != team)
            continue;
        PrintToChat(ally, "\x04[MW2 Market]\x01 Team ammo resupply activated by %N: %d teammate(s), %d reserve rounds supplied. %N paid $%d.",
            client, recipients, totalGiven, client, price);
    }
    return true;
}

bool Market_RefillAmmo(int client)
{
    // Backward-compatible helper: !ammo now supplies the whole living team.
    return Market_RefillTeamAmmo(client);
}

public Action Market_CmdAmmo(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    Market_RefillTeamAmmo(client);
    return Plugin_Handled;
}

public Action Market_CmdBuy(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    Market_InitializeClient(client);

    // Delegate to the game's own VGUI buy menu. Dynamic prices are supplied by
    // CS_OnGetWeaponPrice; this plugin does not draw a substitute shopping UI.
    FakeClientCommand(client, "buymenu");
    return Plugin_Handled;
}
