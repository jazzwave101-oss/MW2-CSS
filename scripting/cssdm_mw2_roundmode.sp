/**
 * CSSDM-MW2 Objective Respawn
 *
 * A lightweight, SourceMod-only replacement for the CSSDM respawn/equipment
 * stack when used with CS:S MW2 Doctrines.
 *
 * - Uses native CS:S team spawn points through CS_RespawnPlayer().
 * - Does not give, strip, select, or menu-pick weapons.
 * - Does not change player health, armor, grenades, money, or inventory.
 * - CT and T players respawn while a bomb-site round is in its pre-plant phase.
 * - Once C4 is planted, pending respawns are cancelled and no new respawns occur.
 * - The native planted-bomb defuse/explosion flow is allowed to end the round.
 * - Early team-elimination round endings are blocked only before the plant.
 *
 * Compatible target: SourceMod 1.13.x, Counter-Strike: Source.
 * This plugin does not require cssdm.ext or the AlliedModders CSSDM plugins.
 *
 * Copyright (C) 2026
 * Licensed under the GNU General Public License v3.0 or later.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <cstrike>

#define TEAM_T CS_TEAM_T
#define TEAM_CT CS_TEAM_CT

public Plugin myinfo =
{
    name = "CSSDM-MW2 Objective Respawn",
    author = "MW2-CSS project",
    description = "Team respawn before C4 plant; native bomb round after plant",
    version = "1.0.0",
    url = "https://github.com/jazzwave101-oss/MW2-CSS"
};

ConVar g_cvEnabled;
ConVar g_cvRespawnDelay;
ConVar g_cvStartMoney;
ConVar g_cvBuyTime;
ConVar g_cvRoundTime;
ConVar g_cvFreezeTime;
ConVar g_cvDebug;

Handle g_hRespawnTimer[MAXPLAYERS + 1];

bool g_bBombObjectiveKnown;
bool g_bHasBombObjective;
bool g_bBombPlanted;
bool g_bRoundEnding;

public void OnPluginStart()
{
    char game[32];
    GetGameFolderName(game, sizeof(game));
    if (!StrEqual(game, "cstrike", false))
    {
        SetFailState("CSSDM-MW2 Objective Respawn is for Counter-Strike: Source only (game folder: %s).", game);
        return;
    }

    g_cvEnabled = CreateConVar(
        "sm_cssdm_mw2_enabled",
        "1",
        "Enable the MW2-compatible objective respawn mode.",
        FCVAR_NONE,
        true, 0.0, true, 1.0
    );

    g_cvRespawnDelay = CreateConVar(
        "sm_cssdm_mw2_respawn_delay",
        "0.75",
        "Seconds after death before a CT/T player is respawned before the C4 plant.",
        FCVAR_NONE,
        true, 0.05, true, 10.0
    );

    g_cvStartMoney = CreateConVar(
        "sm_cssdm_mw2_start_money",
        "800",
        "Native CS:S starting money for a new round.",
        FCVAR_NONE,
        true, 800.0, true, 16000.0
    );

    g_cvBuyTime = CreateConVar(
        "sm_cssdm_mw2_buy_time",
        "9999.0",
        "Native CS:S buy time in minutes. The buy zone itself remains the map's normal spawn buy zone.",
        FCVAR_NONE,
        true, 0.0, true, 9999.0
    );

    g_cvRoundTime = CreateConVar(
        "sm_cssdm_mw2_round_time",
        "60.0",
        "Native CS:S round time in minutes. Pre-plant round-end conditions are separately blocked.",
        FCVAR_NONE,
        true, 1.0, true, 60.0
    );

    g_cvFreezeTime = CreateConVar(
        "sm_cssdm_mw2_freeze_time",
        "0.0",
        "Native CS:S freeze time in seconds.",
        FCVAR_NONE,
        true, 0.0, true, 60.0
    );

    g_cvDebug = CreateConVar(
        "sm_cssdm_mw2_debug",
        "0",
        "Enable diagnostic logging.",
        FCVAR_NONE,
        true, 0.0, true, 1.0
    );

    AutoExecConfig(true, "cssdm_mw2_roundmode");

    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Post);
    HookEvent("round_start", Event_RoundStart, EventHookMode_Post);
    HookEvent("round_end", Event_RoundEnd, EventHookMode_Post);
    HookEvent("bomb_planted", Event_BombPlanted, EventHookMode_Post);
    HookEvent("bomb_defused", Event_BombResolved, EventHookMode_Post);
    HookEvent("bomb_exploded", Event_BombResolved, EventHookMode_Post);

    for (int client = 1; client <= MaxClients; client++)
    {
        g_hRespawnTimer[client] = null;
    }

    LogMessage("[CSSDM-MW2] Loaded. No CSSDM native extension or weapon-equipment plugin is required.");
}

public void OnConfigsExecuted()
{
    ApplyNativeGameSettings();
}

public void OnMapStart()
{
    g_bBombObjectiveKnown = false;
    g_bHasBombObjective = false;
    g_bBombPlanted = false;
    g_bRoundEnding = false;

    CreateTimer(0.25, Timer_DetectBombObjective, _, TIMER_FLAG_NO_MAPCHANGE);
}

public void OnMapEnd()
{
    CancelAllRespawns();
    g_bBombObjectiveKnown = false;
    g_bHasBombObjective = false;
    g_bBombPlanted = false;
    g_bRoundEnding = true;
}

public void OnPluginEnd()
{
    CancelAllRespawns();
}

public void OnClientPutInServer(int client)
{
    CancelClientRespawn(client);
}

public void OnClientDisconnect(int client)
{
    CancelClientRespawn(client);
}

void ApplyNativeGameSettings()
{
    SetNativeConVarInt("mp_startmoney", g_cvStartMoney.IntValue);
    SetNativeConVarFloat("mp_buytime", g_cvBuyTime.FloatValue);
    SetNativeConVarFloat("mp_roundtime", g_cvRoundTime.FloatValue);
    SetNativeConVarFloat("mp_freezetime", g_cvFreezeTime.FloatValue);

    LogMessage(
        "[CSSDM-MW2] Applied native settings: mp_startmoney %d, mp_buytime %.1f, mp_roundtime %.1f, mp_freezetime %.1f.",
        g_cvStartMoney.IntValue,
        g_cvBuyTime.FloatValue,
        g_cvRoundTime.FloatValue,
        g_cvFreezeTime.FloatValue
    );
}

void SetNativeConVarInt(const char[] name, int value)
{
    ConVar cvar = FindConVar(name);
    if (cvar == null)
    {
        LogError("[CSSDM-MW2] Could not find native cvar %s.", name);
        return;
    }
    cvar.SetInt(value);
}

void SetNativeConVarFloat(const char[] name, float value)
{
    ConVar cvar = FindConVar(name);
    if (cvar == null)
    {
        LogError("[CSSDM-MW2] Could not find native cvar %s.", name);
        return;
    }
    cvar.SetFloat(value);
}

public Action Timer_DetectBombObjective(Handle timer, any data)
{
    DetectBombObjective();
    return Plugin_Stop;
}

void DetectBombObjective()
{
    int entity = FindEntityByClassname(-1, "func_bomb_target");
    if (entity == -1)
    {
        entity = FindEntityByClassname(-1, "info_bomb_target");
    }

    g_bHasBombObjective = (entity != -1);
    g_bBombObjectiveKnown = true;

    char map[PLATFORM_MAX_PATH];
    GetCurrentMap(map, sizeof(map));

    if (g_bHasBombObjective)
    {
        LogMessage("[CSSDM-MW2] Bomb objective detected on %s. Pre-plant respawns and bomb-gated round flow are active.", map);
    }
    else
    {
        LogError("[CSSDM-MW2] No func_bomb_target/info_bomb_target found on %s. Objective respawn mode is inactive on this map; use a de_ bomb map.", map);
    }
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    if (!g_bBombObjectiveKnown)
    {
        DetectBombObjective();
    }

    CancelAllRespawns();
    g_bBombPlanted = (FindEntityByClassname(-1, "planted_c4") != -1);
    g_bRoundEnding = false;

    if (g_cvEnabled.BoolValue && g_bHasBombObjective)
    {
        PrintToChatAll("[CSSDM-MW2] Pre-plant phase: CT and T respawn. Plant the C4 to stop respawns; then defend or defuse normally.");
    }

    if (g_cvDebug.BoolValue)
    {
        LogMessage("[CSSDM-MW2] Round start. bombsite=%d planted=%d.", g_bHasBombObjective, g_bBombPlanted);
    }
}

public void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
    g_bRoundEnding = true;
    CancelAllRespawns();
}

public void Event_BombPlanted(Event event, const char[] name, bool dontBroadcast)
{
    g_bHasBombObjective = true;
    g_bBombObjectiveKnown = true;
    g_bBombPlanted = true;

    // A respawn timer may have been queued immediately before the plant.
    // Cancel all such timers so nobody re-enters after the objective is armed.
    CancelAllRespawns();

    PrintToChatAll("[CSSDM-MW2] C4 planted! Respawns are now disabled. Hold the site or defuse the bomb.");
    LogMessage("[CSSDM-MW2] C4 planted; pre-plant respawns stopped.");
}

public void Event_BombResolved(Event event, const char[] name, bool dontBroadcast)
{
    g_bRoundEnding = true;
    CancelAllRespawns();

    if (g_cvDebug.BoolValue)
    {
        LogMessage("[CSSDM-MW2] Bomb resolution event received: %s.", name);
    }
}

public void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    if (!g_cvEnabled.BoolValue || !g_bHasBombObjective || g_bBombPlanted || g_bRoundEnding)
    {
        return;
    }

    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client <= 0 || !IsClientInGame(client))
    {
        return;
    }

    int team = GetClientTeam(client);
    if (team != TEAM_T && team != TEAM_CT)
    {
        return;
    }

    CancelClientRespawn(client);

    float delay = g_cvRespawnDelay.FloatValue;
    g_hRespawnTimer[client] = CreateTimer(
        delay,
        Timer_RespawnClient,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );

    if (g_cvDebug.BoolValue)
    {
        LogMessage("[CSSDM-MW2] Queued pre-plant respawn for %N in %.2f seconds.", client, delay);
    }
}

public Action Timer_RespawnClient(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client <= 0)
    {
        return Plugin_Stop;
    }

    g_hRespawnTimer[client] = null;

    if (!g_cvEnabled.BoolValue
        || !g_bHasBombObjective
        || g_bBombPlanted
        || g_bRoundEnding
        || !IsClientInGame(client)
        || IsPlayerAlive(client))
    {
        return Plugin_Stop;
    }

    int team = GetClientTeam(client);
    if (team != TEAM_T && team != TEAM_CT)
    {
        return Plugin_Stop;
    }

    // Native CS:S respawn: the game chooses a valid spawn point for that team.
    // No custom spawn coordinates or weapon/equipment changes are applied here.
    CS_RespawnPlayer(client);

    if (g_cvDebug.BoolValue)
    {
        LogMessage("[CSSDM-MW2] Respawned %N at a native %s spawn.", client, team == TEAM_CT ? "CT" : "T");
    }

    return Plugin_Stop;
}

void CancelClientRespawn(int client)
{
    if (client < 1 || client > MaxClients)
    {
        return;
    }

    if (g_hRespawnTimer[client] != null)
    {
        KillTimer(g_hRespawnTimer[client]);
        g_hRespawnTimer[client] = null;
    }
}

void CancelAllRespawns()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        CancelClientRespawn(client);
    }
}

/**
 * Suppress ordinary elimination / time-based round termination only while
 * the bomb objective is still in its pre-plant phase. Once planted, native
 * CS:S bomb defuse/explosion and team rules are allowed to terminate the round.
 */
public Action CS_OnTerminateRound(float &delay, CSRoundEndReason &reason)
{
    if (!g_cvEnabled.BoolValue || !g_bHasBombObjective || g_bBombPlanted)
    {
        return Plugin_Continue;
    }

    if (reason == CSRoundEnd_GameStart
        || reason == CSRoundEnd_TargetBombed
        || reason == CSRoundEnd_BombDefused)
    {
        return Plugin_Continue;
    }

    if (g_cvDebug.BoolValue)
    {
        LogMessage("[CSSDM-MW2] Blocked pre-plant round termination (reason %d).", view_as<int>(reason));
    }

    return Plugin_Handled;
}
