// MW2 dynamic weapon market for Counter-Strike: Source.
// Weapon demand is shared globally: popular purchases temporarily become more expensive.
// Weapons and grenades are granted only by this market (knife and objective C4 remain native).

#define MARKET_WEAPON_COUNT 15
#define MARKET_MAX_OWNED_WEAPONS 16

enum MarketWeaponId
{
    Market_M4A1 = 0,
    Market_AK47,
    Market_AWP,
    Market_MP5,
    Market_P90,
    Market_XM1014,
    Market_M249,
    Market_DEagle,
    Market_USP,
    Market_Glock,
    Market_FiveSeven,
    Market_HE,
    Market_Flash,
    Market_Smoke,
    Market_Scout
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
    "weapon_deagle",
    "weapon_usp",
    "weapon_glock",
    "weapon_fiveseven",
    "weapon_hegrenade",
    "weapon_flashbang",
    "weapon_smokegrenade",
    "weapon_scout"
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
    "Desert Eagle",
    "USP",
    "Glock",
    "Five-SeveN",
    "HE Grenade",
    "Flashbang",
    "Smoke Grenade",
    "Scout"
};

int g_iMarketBasePrice[MARKET_WEAPON_COUNT] =
{
    3100, 2700, 4750, 1500, 2350, 3000, 5750,
    650, 500, 400, 750, 300, 200, 300, 2750
};

// Weapon slot: 0 primary, 1 secondary, 3 grenade.
int g_iMarketWeaponSlot[MARKET_WEAPON_COUNT] =
{
    0, 0, 0, 0, 0, 0, 0,
    1, 1, 1, 1,
    3, 3, 3,
    0
};

ConVar g_cvMarketStartCash;
ConVar g_cvMarketKillReward;
ConVar g_cvMarketPriceStep;
ConVar g_cvMarketInflationCap;
ConVar g_cvMarketCashCap;
ConVar g_cvMarketDemandDecay;

int g_iMarketDemand[MARKET_WEAPON_COUNT];
bool g_bMarketInitialized[MAXPLAYERS + 1];
bool g_bMarketInternalGive[MAXPLAYERS + 1];
int g_iPurchasedWeaponEntRef[MAXPLAYERS + 1][MARKET_MAX_OWNED_WEAPONS];
int g_iPurchasedWeaponSlot[MAXPLAYERS + 1][MARKET_MAX_OWNED_WEAPONS];
int g_iPurchasedWeaponCount[MAXPLAYERS + 1];
float g_fMarketNextDemandDecay;

void Market_OnPluginStart()
{
    g_cvMarketStartCash = CreateConVar("sm_cssmw2_market_start_cash", "8000",
        "Starting cash for the MW2 weapon market.", FCVAR_NONE, true, 0.0, true, 16000.0);
    g_cvMarketKillReward = CreateConVar("sm_cssmw2_market_kill_reward", "300",
        "Market cash earned for an enemy kill.", FCVAR_NONE, true, 0.0, true, 3000.0);
    g_cvMarketPriceStep = CreateConVar("sm_cssmw2_market_price_step", "8.0",
        "Weapon price inflation percentage per active demand point.", FCVAR_NONE, true, 0.0, true, 50.0);
    g_cvMarketInflationCap = CreateConVar("sm_cssmw2_market_inflation_cap", "100.0",
        "Maximum market price inflation percentage.", FCVAR_NONE, true, 0.0, true, 500.0);
    g_cvMarketCashCap = CreateConVar("sm_cssmw2_market_cash_cap", "16000",
        "Maximum market cash balance.", FCVAR_NONE, true, 1000.0, true, 16000.0);
    g_cvMarketDemandDecay = CreateConVar("sm_cssmw2_market_demand_decay", "60.0",
        "Seconds between one-point demand decay ticks.", FCVAR_NONE, true, 5.0, true, 600.0);

    RegConsoleCmd("sm_buy", Market_CmdBuy, "Open the MW2 demand-priced weapon market.");
    RegConsoleCmd("sm_market", Market_CmdBuy, "Alias for !buy.");
    RegConsoleCmd("sm_ammo", Market_CmdAmmo, "Purchase ammunition for your current primary and sidearm.");

    AddCommandListener(Market_BlockDefaultBuy, "buy");
    AddCommandListener(Market_BlockDefaultBuy, "buyequip");
    AddCommandListener(Market_BlockDefaultBuy, "buyammo1");
    AddCommandListener(Market_BlockDefaultBuy, "buyammo2");

    g_fMarketNextDemandDecay = GetGameTime() + g_cvMarketDemandDecay.FloatValue;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            Market_OnClientPutInServer(client);
    }
}

void Market_ResetClientState(int client)
{
    g_bMarketInitialized[client] = false;
    g_bMarketInternalGive[client] = false;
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
}

void Market_InitializeClient(int client)
{
    if (!IsValidClient(client) || g_bMarketInitialized[client])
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
    if (amount < 0) amount = 0;
    if (amount > cap) amount = cap;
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

void Market_Tick(float now)
{
    if (g_cvMarketDemandDecay == null || now < g_fMarketNextDemandDecay)
        return;

    for (int i = 0; i < MARKET_WEAPON_COUNT; i++)
    {
        if (g_iMarketDemand[i] > 0)
            g_iMarketDemand[i]--;
    }
    g_fMarketNextDemandDecay = now + g_cvMarketDemandDecay.FloatValue;
}

int Market_GetPrice(int weaponId)
{
    if (weaponId < 0 || weaponId >= MARKET_WEAPON_COUNT)
        return 0;

    float inflation = float(g_iMarketDemand[weaponId]) * g_cvMarketPriceStep.FloatValue;
    if (inflation > g_cvMarketInflationCap.FloatValue)
        inflation = g_cvMarketInflationCap.FloatValue;
    return RoundToNearest(float(g_iMarketBasePrice[weaponId]) * (1.0 + inflation / 100.0));
}

void Market_ClearOwnedWeapons(int client)
{
    if (client < 1 || client > MaxClients)
        return;
    g_iPurchasedWeaponCount[client] = 0;
    g_bMarketInternalGive[client] = false;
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

public Action Market_OnWeaponCanUse(int client, int weapon)
{
    if (!IsValidClient(client) || weapon <= MaxClients || !IsValidEntity(weapon))
        return Plugin_Continue;
    if (g_bMarketInternalGive[client])
        return Plugin_Continue;

    char classname[64];
    if (!GetEntityClassname(weapon, classname, sizeof(classname)))
        return Plugin_Handled;

    // Knife and objective C4 are the only free weapon entities.
    if (StrEqual(classname, "weapon_knife", false) || StrEqual(classname, "weapon_c4", false))
        return Plugin_Continue;

    return Market_IsOwnedWeaponEntity(client, weapon) ? Plugin_Continue : Plugin_Handled;
}

public Action Market_BlockDefaultBuy(int client, const char[] command, int argc)
{
    if (!IsValidClient(client))
        return Plugin_Continue;

    PrintToChat(client, "\x04[MW2 Market]\x01 Use !buy for weapons or !ammo for ammunition. The standard CS:S buy menu is disabled.");
    return Plugin_Handled;
}

int Market_FindWeaponIdByClass(const char[] classname)
{
    for (int i = 0; i < MARKET_WEAPON_COUNT; i++)
    {
        if (StrEqual(classname, g_sMarketWeaponClass[i], false))
            return i;
    }
    return -1;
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
    g_iMarketDemand[weaponId]++;

    if (!quiet)
    {
        PrintToChat(client, "\x04[MW2 Market]\x01 Purchased %s for $%d. New balance: $%d. Demand: %d.",
            g_sMarketWeaponLabel[weaponId], price, Market_GetCash(client), g_iMarketDemand[weaponId]);
    }
    return true;
}

bool Market_BuyByClass(int client, const char[] classname, bool quiet = true)
{
    int weaponId = Market_FindWeaponIdByClass(classname);
    if (weaponId < 0)
        return false;
    return Market_BuyWeapon(client, weaponId, quiet);
}

void Market_EquipBotRole(int client, int role)
{
    if (!IsValidClient(client, true) || !IsFakeClient(client))
        return;

    int primary = Market_MP5;
    int secondary = Market_USP;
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

    Market_BuyWeapon(client, secondary, true);
    Market_BuyWeapon(client, primary, true);
}

bool Market_RefillAmmo(int client)
{
    if (!IsValidClient(client, true))
        return false;

    const int price = 350;
    Market_InitializeClient(client);
    int cash = Market_GetCash(client);
    if (cash < price)
    {
        PrintToChat(client, "\\x04[MW2 Market]\\x01 Ammo resupply costs $%d; your balance is $%d.", price, cash);
        return false;
    }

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

        int amount = (slot == 0) ? 90 : 45;
        totalGiven += GivePlayerAmmo(client, amount, ammoType, true);
    }

    if (totalGiven <= 0)
    {
        PrintToChat(client, "\\x04[MW2 Market]\\x01 Your primary and sidearm reserve ammo are already full, or you have no purchased guns.");
        return false;
    }

    Market_SetCash(client, cash - price);
    PrintToChat(client, "\\x04[MW2 Market]\\x01 Ammo resupplied for $%d (%d rounds added). Balance: $%d.",
        price, totalGiven, Market_GetCash(client));
    return true;
}

public Action Market_CmdAmmo(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    Market_RefillAmmo(client);
    return Plugin_Handled;
}

void Market_ShowMenu(int client)
{
    if (!IsValidClient(client, true))
        return;

    Menu menu = new Menu(Market_MenuHandler);
    menu.SetTitle("MW2 Weapon Market | Cash: $%d", Market_GetCash(client));
    for (int i = 0; i < MARKET_WEAPON_COUNT; i++)
    {
        char info[12], label[96];
        IntToString(i, info, sizeof(info));
        Format(label, sizeof(label), "%s  |  $%d  |  demand %d",
            g_sMarketWeaponLabel[i], Market_GetPrice(i), g_iMarketDemand[i]);
        menu.AddItem(info, label);
    }
    menu.AddItem("ammo", "Ammo resupply  |  $350");
    menu.ExitButton = true;
    menu.Display(client, MENU_TIME_FOREVER);
}

public Action Market_CmdBuy(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    Market_InitializeClient(client);
    Market_ShowMenu(client);
    return Plugin_Handled;
}

public int Market_MenuHandler(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_End)
    {
        delete menu;
    }
    else if (action == MenuAction_Select)
    {
        char info[12];
        menu.GetItem(item, info, sizeof(info));
        if (StrEqual(info, "ammo", false))
            Market_RefillAmmo(client);
        else
        {
            int weaponId = StringToInt(info);
            Market_BuyWeapon(client, weaponId, false);
        }
        if (IsValidClient(client, true))
            Market_ShowMenu(client);
    }
    return 0;
}
