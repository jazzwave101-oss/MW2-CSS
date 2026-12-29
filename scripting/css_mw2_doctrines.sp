/**
 * CS:S MW2 Doctrines - First Playtest Refinement 0.6.0
 *
 * A fresh Counter-Strike: Source implementation inspired by the user's
 * TF2 x MW2 Killstreaks project. This is NOT a port of the TF2 binary/source.
 *
 * Team roster:
 *   CT: Soldier, Pyro, Sniper, Medic
 *   T : Heavy, Demoman, Engineer, Scout
 *
 * Foundation features:
 *   - Team-restricted role and doctrine selection.
 *   - Conventional killstreak progression (3 / 5 / 7 / 10 kills by default).
 *   - Support War Credit progression (free / 3 / 6 / 10 credits).
 *   - Per-role reward stock and killstreak progression retained across lives.
 *   - Bombsite target menus on de_ maps when func_bomb_target entities exist.
 *   - Crosshair-to-ground targeting on hostage maps and as a general fallback.
 *   - Native CS:S stat modifier backend (no TF2Attributes dependency).
 *   - Skin-matched reinforcement squads: SEALS M4A1, GIGN MP5/Five-SeveN + flash, GSG-9 MP5,
 *     SAS XM1014 + HE/flash/smoke, Elite Crew M249 and Arctic Avengers AWP.
 *   - Managed reinforcement bots use native CS:S AI, health scaling and timed cleanup.
 *   - Optional NPCs-in-CS:S extension integration for a real allied Antlion Guard and
 *     15 real HL2 classic zombies with team-specific relationships.
 *   - Signature Support mechanics: Trolldier blast immunity + four HE grenades,
 *     Pybro incendiary hits, Battle Medic healing aura, Fat Scout shotgun blasts,
 *     Demoknight fall-damage immunity, and SMG Scout movement bonus.
 *   - Skin-driven role selection using the eight standard CS:S player models.
 *   - HL2 APC, Combine Helicopter, Combine Gunship, RPG missile and grenade visuals.
 *   - Scripted APC convoy movement from team spawn toward a selected defensive point.
 *   - Scripted anti-aircraft damage: players can shoot down aircraft and payloads.
 *   - Bombsite targeting on de_ maps; crosshair ground targeting on hostage/other maps.
 *   - 17-page in-game help guide.
 *
 * v0.2.2 fixes CS:S bot identity handling: bot_add_* name arguments select
 * existing BotProfile templates, so the manager now spawns without a custom
 * profile name, snapshots existing fake clients, renames the newly connected
 * bot with SetClientName, and removes it by client userid while balancing quota.
 * It also clears stale movement modifiers on role/team changes and blocks
 * friendly-fire doctrine procs.
 *
 * v0.2.1 hardens the reinforcement lifecycle: managed bots receive their custom
 * role loadout after every respawn, late/orphaned MW2R_ bots are cleaned up,
 * and expiry retries until the native bot disconnect is observed. Demoknight
 * now uses knife + HE instead of a conventional firearm. Passive Medic healing
 * no longer emits chat messages every second.
 *
 * Compatibility approach:
 *   - Uses SourceMod player_spawn/player_death/player_hurt/weapon_fire events.
 *   - Delays doctrine loadout application after player_spawn so CSS:DM's own
 *     spawn/equipment work has time to finish. It does not require cssdm.inc.
 *
 * v0.4.0 replaces generic slot-4 bot rewards with skin-matched squads, adds a
 *     frontal GIGN flash prop/damage filter, and adds optional true HL2 NPC call-ins.
 *     npc_antlionguard and npc_zombie require a runtime-ready native Monster NPC extension; the Windows x64 port is still compile-only.
 * v0.5.0 carries kill progress/reward stocks/War Credits across round transitions;
 *     adds stationary APC sentries, Emergency Recall, a persistent healing field,
 *     Stim/Overheal, incendiary zones, Hunter-Killer direct shots and a manual
 *     five-shell Scout War Machine. Conventional rewards now have distinct effects.
 *     Normal live-round deaths remove half of the Conventional kills earned since the current spawn.
 * v0.5.1 fixes Support switch-case statement blocks and reserved-word vector naming.
 * v0.5.3 fixes SourcePawn GetClientWeapon() void-return usage.
 * v0.6.0 is the first live-playtest refinement: CSS:DM loadout timing, round
 *     doctrine prompts, current-life-only death penalty, reinforcement reliability,
 *     team recon markers, support tuning, AWP economy, bomber sweep trajectories,
 *     APC movement and dedicated Engineer floor-turret visuals.
 * v0.6.0 applies first-playtest fixes: delayed CSS:DM loadouts, round doctrine prompt,
 *     current-life-only streak death penalty, clearer !ks status, more reliable native bot call-ins,
 *     300-HP squads without shield props, safer swept air payloads, support buffs,
 *     team resupply, dedicated turret model, and improved APC step traversal.
 * v0.4.2 tightens Scout's SMG-only active perk, resets movement buffs on death,
 * bounds NPC lifetime for roundless CSS:DM, and diagnoses rejected NPC relationship I/O.
 * v0.4.1 fixes pending HL2 NPC wave refunds on round/map/plugin teardown and
 *     refreshes NPC team relationships after each player spawn. The eight
 *     requested reinforcement templates and their health/weapon payloads are
 *     documented in docs/REINFORCEMENT_ROSTER.md.
 *     Without it, those two call-ins fail safely and refund their reward.
 *
 * v0.3.0 adds skin-to-role assignment and scripted HL2/CS:S vehicle visuals. The
 * Combine Gunship/Helicopter are client-side model props, not npc_combinegunship
 * instances: CS:S does not contain HL2 NPC AI code. APC route movement uses hull
 * traces and local obstacle steering, not a true navmesh pathfinder. If blocked,
 * it guards from its last reachable position. Air assets and payload props are
 * damageable via SDKHooks; bullet shoot-down must be validated in live CS:S.
 *
 * TF2 world models/projectile models can be copied into cstrike with their
 * materials and companion files, but TF2 projectile entity classes, particles,
 * attributes and CTFBot/MvM AI are game-DLL systems and must be reimplemented.
 *
 * HL2 NPC note: CS:S does not ship HL2 NPC AI. The optional third-party NPCs-in-CS:S
 * extension registers those NPC classes. Its original Windows project targets Win32; our x64 port is not runtime-ready yet.
 * The plugin does not redistribute that extension or Valve game assets.
 *
 * Build note:
 *   Source is written for modern SourceMod (1.12/1.13) and must be compiled
 *   with the SourceMod compiler matching the server's installed version.
 */

#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <cstrike>
#include <sdktools>
#include <sdktools_tempents>
#include <sdktools_tempents_stocks>
#include <sdkhooks>

// Optional NPCs-in-CS:S native extension. The bundled include declares it as
// optional and autoloadable; Doctrines still runs normally when the DLL is absent.
#tryinclude <monster>

#define PLUGIN_VERSION "0.7.6-dev14"
#define ROLE_COUNT 9
#define REWARD_SLOTS 4
#define BOMBSITE_COUNT 2
#define MAX_STRIKE_RANGE 3000.0
#define MW2_MAX_ASSET_ENTS 2049
#define APC_MOVE_INTERVAL 0.15
#define AIR_ASSET_INTERVAL 0.05

#define SENTRY_ANIM_IDLE 0
#define SENTRY_BASIC_INTERVAL 0.10
#define SENTRY_BASIC_SWEEP 65.0

#define TEAM_T 2
#define TEAM_CT 3

#define SUPPORT_COOLDOWN 45.0
#define MAX_ACTIVE_ZONES 32
#define ZONE_HEALING 1
#define ZONE_INCENDIARY 2
#define HEAVY_SHOT_WINDOW 0.18
#define HEAVY_BLAST_DEDUPE 0.10

// SourcePawn does not provide generic Min()/Max() stock functions.
// These integer helpers keep health, armor, grenade and payload bounds portable.
stock int MinInt(int a, int b)
{
    return (a < b) ? a : b;
}

stock int MaxInt(int a, int b)
{
    return (a > b) ? a : b;
}

// Role ids are also the indexes used by progression/loadout tables.
enum RoleType
{
    Role_None = 0,
    Role_Soldier,
    Role_Pyro,
    Role_Sniper,
    Role_Medic,
    Role_Heavy,
    Role_Demoman,
    Role_Engineer,
    Role_Scout
};

enum DoctrineType
{
    Doctrine_None = 0,
    Doctrine_Conventional,
    Doctrine_Support
};

enum ManagedAssetType
{
    Asset_None = 0,
    Asset_APC,
    Asset_Sentry,
    Asset_Dispenser,
    Asset_Chopper,
    Asset_Gunship,
    Asset_Rocket,
    Asset_Grenade
};

enum ReinforcementKind
{
    Reinforce_None = 0,
    Reinforce_SEALS_M4A1,
    Reinforce_GIGN_Flash,
    Reinforce_GSG9_MP5,
    Reinforce_SAS_Shotgun,
    Reinforce_EliteCrew_M249,
    Reinforce_Arctic_AWP,
    Reinforce_GIGN_Shield,
    Reinforce_Combine_SMG,
    Reinforce_Combine_Shotgun
};

enum ManagedHL2NPCType
{
    HL2NPC_None = 0,
    HL2NPC_AntlionGuard,
    HL2NPC_ClassicZombie
};

enum AirAttackType
{
    AirAttack_None = 0,
    AirAttack_StrafingRun,
    AirAttack_HarrierRockets,
    AirAttack_BomberGrenades,
    AirAttack_IncendiaryBombs,
    AirAttack_MixedAssault,
    AirAttack_Suppressive,
    AirAttack_Loitering
};

ConVar g_cvEnabled;
ConVar g_cvKillThreshold[REWARD_SLOTS];
ConVar g_cvAssistDamage;
ConVar g_cvStrikeRadius;
ConVar g_cvStrikeDamage;
ConVar g_cvTargetRange;
ConVar g_cvScoutSpeed;
ConVar g_cvLoadoutDelay;
ConVar g_cvHeavyBlastRadius;
ConVar g_cvHeavyBlastDamage;
ConVar g_cvTrolldierGrenades;
ConVar g_cvReinforcementsEnabled;
ConVar g_cvReinforcementMaxActive;
ConVar g_cvReinforcementLifetime;
ConVar g_cvReinforcementReserveSlots;
ConVar g_cvReinforcementDifficulty;
ConVar g_cvReinforcementLiveSpawn;
ConVar g_cvBotSupportChance;
ConVar g_cvGIGNShieldWeapon;
ConVar g_cvHL2NPCEnabled;
ConVar g_cvHL2NPCMaxActive;
ConVar g_cvHL2NPCLifetime;
ConVar g_cvHL2NPCZombieHealth;
ConVar g_cvHL2NPCAntlionHealth;
ConVar g_cvBotQuotaMode;
ConVar g_cvBotQuota;
ConVar g_cvSkinAutoAssign;
ConVar g_cvSkinRoleMap[8];
ConVar g_cvAPCModel;
ConVar g_cvAPCModelScale;
ConVar g_cvAPCJumpHeight;
ConVar g_cvAPCJumpDistance;
ConVar g_cvAPCJumpDuration;
ConVar g_cvSentryModel;
ConVar g_cvTurretModel;
ConVar g_cvChopperModel;
ConVar g_cvGunshipModel;
ConVar g_cvDropshipModel;
ConVar g_cvBarrelModel;
ConVar g_cvCombineSMGModel;
ConVar g_cvCombineShotgunModel;
ConVar g_cvRocketModel;
ConVar g_cvGrenadeModel;
ConVar g_cvAPCHealth;
ConVar g_cvAPCSpeed;
ConVar g_cvAPCFireDamage;
ConVar g_cvAPCRange;
ConVar g_cvAPCLifetime;
ConVar g_cvAircraftHealth;
ConVar g_cvAircraftAltitude;
ConVar g_cvAirPayloadDamage;
ConVar g_cvAirPayloadRadius;
ConVar g_cvAirPayloadCount;
ConVar g_cvAssetTeamTint;
ConVar g_cvSentry3Range;
ConVar g_cvSentry3BulletDamage;
ConVar g_cvSentry3FireInterval;
ConVar g_cvSentry3RocketDamage;
ConVar g_cvSentry3RocketRadius;
ConVar g_cvSentry3RocketAmmo;
ConVar g_cvSentry3RocketInterval;
ConVar g_cvSentry3ShellAmmo;
ConVar g_cvSentry3RearmShells;
ConVar g_cvSentry3RearmRockets;
ConVar g_cvDispenserModel;
ConVar g_cvDispenserHealth;
ConVar g_cvDispenserRadius;
ConVar g_cvDispenserHealPerTick;
ConVar g_cvDispenserArmorPerTick;
ConVar g_cvDispenserAmmoInterval;
ConVar g_cvDispenserLifetime;
ConVar g_cvDispenserCooldown;
ConVar g_cvEngineerTeamAmmoCooldown;
ConVar g_cvDisableEngineAutobalance;
ConVar g_cvNativeAutoBalance;
ConVar g_cvNativeLimitTeams;
bool g_bNativeBalanceCaptured;
int g_iOriginalAutoBalance;
int g_iOriginalLimitTeams;

int g_iRole[MAXPLAYERS + 1];
int g_iDoctrine[MAXPLAYERS + 1];
float g_fKillProgress[MAXPLAYERS + 1]; // Persistent Conventional progress; only current-life kills are penalized on death
int g_iLifeKillCount[MAXPLAYERS + 1]; // Conventional kills earned since the latest player_spawn
int g_iRewardStock[MAXPLAYERS + 1][ROLE_COUNT][REWARD_SLOTS];
int g_iWarCredits[MAXPLAYERS + 1][ROLE_COUNT];
int g_iHERemaining[MAXPLAYERS + 1];
int g_iWarMachineAmmo[MAXPLAYERS + 1];
int g_iPendingRewardSlot[MAXPLAYERS + 1];

float g_fDamageByAttacker[MAXPLAYERS + 1][MAXPLAYERS + 1];
float g_fDamageTotal[MAXPLAYERS + 1];
float g_fLastHeavyShot[MAXPLAYERS + 1];
float g_fLastHeavyBlast[MAXPLAYERS + 1];
float g_fSupportCooldown[MAXPLAYERS + 1];
float g_fDamageBoostUntil[MAXPLAYERS + 1];
bool g_bHeavyArmorCacheActive[MAXPLAYERS + 1];
float g_fWarMachineNextShot[MAXPLAYERS + 1];
float g_fNextDispenserDeploy[MAXPLAYERS + 1];
float g_fNextEngineerTeamAmmo[MAXPLAYERS + 1];
float g_fSpeedBuffUntil[MAXPLAYERS + 1];
float g_fNextMedicAura[MAXPLAYERS + 1];
float g_fVSATActiveUntil[4];
float g_fVSATSpottedUntil[4][MAXPLAYERS + 1];
float g_fNextVSATVisualTick;
int g_iVSATGlowSprite;
int g_iRadarSpotOffset;
bool g_bRadarManagerHooked;
float g_fScoutRageUntil[MAXPLAYERS + 1];
float g_fInvisibilityUntil[MAXPLAYERS + 1];
bool g_bScoutDoubleJumpUsed[MAXPLAYERS + 1];
bool g_bScoutJumpHeld[MAXPLAYERS + 1];
bool g_bTacticalC4ActiveThisRound;
bool g_bTacticalC4Issued[MAXPLAYERS + 1];
float g_vRecentTeamSpawn[4][3];
bool g_bRecentTeamSpawnValid[4];
char g_sLastWeapon[MAXPLAYERS + 1][32];
bool g_bRoundEnding;
float g_fRoundStartTime;
float g_fRoundStartGameTime;
ConVar g_cvNativeBuyTime;
bool g_bAgentHintShown[MAXPLAYERS + 1];
bool g_bPendingAgentModel[MAXPLAYERS + 1];
char g_sPendingAgentModel[MAXPLAYERS + 1][PLATFORM_MAX_PATH];

int g_iBombSiteCount;
float g_vBombSite[BOMBSITE_COUNT][3];
char g_sBombSiteName[BOMBSITE_COUNT][32];
bool g_bHostageMap;
bool g_bBombSiteValid[BOMBSITE_COUNT];
int g_iExplosionSprite;
int g_iSmokeSprite;
int g_iAPCTracerSprite;
int g_iAPCModelIndex;
int g_iSentryModelIndex;
int g_iTurretModelIndex;
int g_iDispenserModelIndex;
int g_iChopperModelIndex;
bool g_bTF2SentryModelActive;
int g_iGunshipModelIndex;
int g_iDropshipModelIndex;
int g_iBarrelModelIndex;
int g_iCombineSMGModelIndex;
int g_iCombineShotgunModelIndex;
int g_iRocketModelIndex;
int g_iGrenadeModelIndex;
char g_sAPCModel[PLATFORM_MAX_PATH];
char g_sSentryModel[PLATFORM_MAX_PATH];
char g_sTurretModel[PLATFORM_MAX_PATH];
char g_sDispenserModel[PLATFORM_MAX_PATH];
char g_sChopperModel[PLATFORM_MAX_PATH];
char g_sGunshipModel[PLATFORM_MAX_PATH];
char g_sDropshipModel[PLATFORM_MAX_PATH];
char g_sBarrelModel[PLATFORM_MAX_PATH];
char g_sCombineSMGModel[PLATFORM_MAX_PATH];
char g_sCombineShotgunModel[PLATFORM_MAX_PATH];
char g_sRocketModel[PLATFORM_MAX_PATH];
char g_sGrenadeModel[PLATFORM_MAX_PATH];

// Server-managed model entities: APCs, aircraft and scripted payload props.
bool g_bManagedAsset[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetType[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetOwnerUserId[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetTeam[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetAttackMode[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetPayloadCount[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetHealth[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetExpires[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetNextThink[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetNextAttack[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetNextGrenade[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetStuckSince[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetDamage[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetRadius[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetAttackInterval[MW2_MAX_ASSET_ENTS];
bool g_bManagedAssetAttackStarted[MW2_MAX_ASSET_ENTS];
bool g_bManagedAssetIncendiary[MW2_MAX_ASSET_ENTS];
bool g_bManagedAPCDropping[MW2_MAX_ASSET_ENTS];
bool g_bManagedAPCGuarding[MW2_MAX_ASSET_ENTS];
bool g_bManagedAPCJumping[MW2_MAX_ASSET_ENTS];
float g_fManagedAPCJumpStartTime[MW2_MAX_ASSET_ENTS];
float g_fManagedAPCJumpHeight[MW2_MAX_ASSET_ENTS];
float g_vManagedAPCJumpStart[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAPCJumpEnd[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAPCJumpAngles[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAPCLanding[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAssetTarget[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAssetHomeTarget[MW2_MAX_ASSET_ENTS][3];
float g_vManagedAssetVelocity[MW2_MAX_ASSET_ENTS][3];
float g_fManagedAssetNextTargetScan[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetHuntUntil[MW2_MAX_ASSET_ENTS];
float g_fBotAssetNextFire[MAXPLAYERS + 1];
float g_fNextBotAssetScan;
int g_iManagedAssetSentryLevel[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetSentryShellAmmo[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetSentryRocketAmmo[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetSentryNextRocket[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetSentryBaseYaw[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetSentryYaw[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetSentryPitch[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetSentrySweepDirection[MW2_MAX_ASSET_ENTS];
float g_fManagedAssetSentryNextService[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetSentryTarget[MW2_MAX_ASSET_ENTS];
bool g_bManagedAssetTF2SentryVisual[MW2_MAX_ASSET_ENTS];
bool g_bManagedAssetAnimationWarned[MW2_MAX_ASSET_ENTS];
int g_iManagedAssetSentryAnimation[MW2_MAX_ASSET_ENTS];
bool g_bManagedAssetSentryRocketPayload[MW2_MAX_ASSET_ENTS];
Handle g_hManagedAssetTimer;
bool g_bPendingSupportAPCTarget[MAXPLAYERS + 1];
int g_iPendingSupportAction[MAXPLAYERS + 1];
float g_vPendingReinforcementDropPoint[3];
bool g_bPendingReinforcementAirDrop;
bool g_bManagedBotAirDropping[MAXPLAYERS + 1];
float g_vManagedBotDropPoint[MAXPLAYERS + 1][3];

// Persistent ground zones created by Medical Field and incendiary abilities.
bool g_bManagedZoneActive[MAX_ACTIVE_ZONES];
int g_iManagedZoneType[MAX_ACTIVE_ZONES];
int g_iManagedZoneOwnerUserId[MAX_ACTIVE_ZONES];
int g_iManagedZoneTeam[MAX_ACTIVE_ZONES];
float g_vManagedZoneOrigin[MAX_ACTIVE_ZONES][3];
float g_fManagedZoneRadius[MAX_ACTIVE_ZONES];
float g_fManagedZoneExpires[MAX_ACTIVE_ZONES];
float g_fManagedZoneNextTick[MAX_ACTIVE_ZONES];
Handle g_hManagedZoneTimer;

// CS:S reinforcement manager. Unlike TF2's bot_generator, these are ordinary
// native CS:S bots created by bot_add_ct/bot_add_t, then tagged with unique
// runtime names after they connect (the add-command name arg is a profile selector).
bool g_bManagedBot[MAXPLAYERS + 1];
bool g_bManagedBotLoadoutQueued[MAXPLAYERS + 1];
int g_iManagedBotOwnerUserId[MAXPLAYERS + 1];
int g_iManagedBotGroup[MAXPLAYERS + 1];
int g_iManagedBotRole[MAXPLAYERS + 1];
int g_iManagedBotKind[MAXPLAYERS + 1];
float g_fManagedBotExpires[MAXPLAYERS + 1];
float g_fManagedBotNextSupport[MAXPLAYERS + 1];
float g_fManagedBotNextKillstreak[MAXPLAYERS + 1];
char g_sManagedBotName[MAXPLAYERS + 1][32];

bool g_bReinforcementPending;
bool g_bWaitingForPendingBot;
int g_iNextReinforcementGroup;
int g_iPendingReinforcementGroup;
int g_iPendingReinforcementOwnerUserId;
int g_iPendingReinforcementRole;
int g_iPendingReinforcementKind;
int g_iPendingReinforcementTeam;
int g_iPendingReinforcementExpected;
int g_iPendingReinforcementSpawned;
int g_iPendingReinforcementRemaining;
int g_iPendingReinforcementRewardSlot;
int g_iPendingBotPollCount;
int g_iPendingPreExistingBotUserId[MAXPLAYERS + 1];
float g_fNextReinforcementBotAt;
float g_fReinforcementNextKickAttempt[MAXPLAYERS + 1];
bool g_bReinforcementKickIssued[MAXPLAYERS + 1];
char g_sPendingBotName[32];
Handle g_hReinforcementManagerTimer;

// HL2 NPC manager. These entities are created only when the optional
// NPCs-in-CS:S extension has registered the corresponding NPC classes.
bool g_bManagedHL2NPC[MW2_MAX_ASSET_ENTS];
int g_iManagedHL2NPCType[MW2_MAX_ASSET_ENTS];
int g_iManagedHL2NPCEntRef[MW2_MAX_ASSET_ENTS];
int g_iManagedHL2NPCGroup[MW2_MAX_ASSET_ENTS];
int g_iManagedHL2NPCOwnerUserId[MW2_MAX_ASSET_ENTS];
int g_iManagedHL2NPCTeam[MW2_MAX_ASSET_ENTS];
float g_fManagedHL2NPCExpires[MW2_MAX_ASSET_ENTS];
bool g_bHL2NPCWavePending;
int g_iNextHL2NPCGroup;
int g_iPendingHL2NPCGroup;
int g_iPendingHL2NPCOwnerUserId;
int g_iPendingHL2NPCRole;
int g_iPendingHL2NPCRewardSlot;
int g_iPendingHL2NPCType;
int g_iPendingHL2NPCExpected;
int g_iPendingHL2NPCSpawned;
int g_iPendingHL2NPCRemaining;
float g_fNextHL2NPCSpawnAt;

public Plugin myinfo =
{
    name = "CS:S MW2 Doctrines",
    author = "OpenAI / user-directed project",
    description = "MW2 doctrine playtest refinement with CSS:DM loadout coordination, killstreaks and reinforcements.",
    version = PLUGIN_VERSION,
    url = ""
};

public void OnPluginStart()
{
    // Set sprite-index sentinels here rather than in static global initializers.
    // This keeps initialization bytecode simple on the 1.13 SourcePawn VM.
    g_iVSATGlowSprite = -1;
    g_iRadarSpotOffset = -1;
    g_iExplosionSprite = -1;
    g_iSmokeSprite = -1;
    g_iAPCTracerSprite = -1;

    g_cvEnabled = CreateConVar("sm_cssmw2_enabled", "1", "Enable the CS:S MW2 doctrine plugin.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvKillThreshold[0] = CreateConVar("sm_cssmw2_kill_tier1", "3", "Kills required for Conventional reward 1.", FCVAR_NONE, true, 1.0, true, 50.0);
    g_cvKillThreshold[1] = CreateConVar("sm_cssmw2_kill_tier2", "5", "Kills required for Conventional reward 2.", FCVAR_NONE, true, 1.0, true, 50.0);
    g_cvKillThreshold[2] = CreateConVar("sm_cssmw2_kill_tier3", "7", "Kills required for Conventional reward 3.", FCVAR_NONE, true, 1.0, true, 50.0);
    g_cvKillThreshold[3] = CreateConVar("sm_cssmw2_kill_tier4", "10", "Kills required for Conventional reward 4.", FCVAR_NONE, true, 1.0, true, 50.0);
    g_cvAssistDamage = CreateConVar("sm_cssmw2_assist_damage", "45.0", "Damage dealt to a victim required for one Support assist credit.", FCVAR_NONE, true, 1.0, true, 500.0);
    g_cvStrikeRadius = CreateConVar("sm_cssmw2_strike_radius", "240.0", "Default killstreak strike radius.", FCVAR_NONE, true, 32.0, true, 1200.0);
    g_cvStrikeDamage = CreateConVar("sm_cssmw2_strike_damage", "68.0", "Default killstreak strike damage at the center.", FCVAR_NONE, true, 1.0, true, 500.0);
    g_cvTargetRange = CreateConVar("sm_cssmw2_target_range", "2200.0", "Maximum crosshair deployment distance on non-bomb maps.", FCVAR_NONE, true, 128.0, true, MAX_STRIKE_RANGE);
    g_cvScoutSpeed = CreateConVar("sm_cssmw2_scout_speed", "1.30", "SMG Scout movement multiplier while holding an SMG.", FCVAR_NONE, true, 1.0, true, 1.6);
    g_cvLoadoutDelay = CreateConVar("sm_cssmw2_loadout_delay", "1.00", "Seconds to wait after player_spawn before role and doctrine state are applied.", FCVAR_NONE, true, 0.1, true, 3.0);
    g_cvHeavyBlastRadius = CreateConVar("sm_cssmw2_heavy_blast_radius", "150.0", "Guerilla Support explosive-shell blast radius.", FCVAR_NONE, true, 16.0, true, 500.0);
    g_cvHeavyBlastDamage = CreateConVar("sm_cssmw2_heavy_blast_damage", "36.0", "Guerilla Support explosive-shell splash damage.", FCVAR_NONE, true, 1.0, true, 150.0);
    g_cvTrolldierGrenades = CreateConVar("sm_cssmw2_trolldier_he_grenades", "4", "HE grenades granted per Trolldier life.", FCVAR_NONE, true, 1.0, true, 8.0);
    g_cvReinforcementsEnabled = CreateConVar("sm_cssmw2_reinforcements_enabled", "1", "Enable native CS:S bot reinforcement call-ins.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvReinforcementMaxActive = CreateConVar("sm_cssmw2_reinforcement_max_active", "6", "Maximum simultaneously managed reinforcement bots across both teams.", FCVAR_NONE, true, 1.0, true, 16.0);
    g_cvReinforcementLifetime = CreateConVar("sm_cssmw2_reinforcement_lifetime", "180.0", "Lifetime in seconds for a managed reinforcement bot; survives round transitions.", FCVAR_NONE, true, 10.0, true, 240.0);
    g_cvReinforcementReserveSlots = CreateConVar("sm_cssmw2_reinforcement_reserve_slots", "2", "Player slots to leave free for incoming human players before adding reinforcement bots.", FCVAR_NONE, true, 0.0, true, 8.0);
    g_cvReinforcementDifficulty = CreateConVar("sm_cssmw2_reinforcement_difficulty", "2", "CS:S bot skill: 0 easy, 1 normal, 2 hard, 3 expert.", FCVAR_NONE, true, 0.0, true, 3.0);
    g_cvReinforcementLiveSpawn = CreateConVar("sm_cssmw2_reinforcement_live_spawn", "1", "Force newly called reinforcement bots to spawn immediately during an active round.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvBotSupportChance = CreateConVar("sm_cssmw2_bot_support_chance", "50", "Percent chance that each MW2 reinforcement bot selects Support doctrine instead of Conventional.", FCVAR_NONE, true, 0.0, true, 100.0);
    g_cvGIGNShieldWeapon = CreateConVar("sm_cssmw2_gign_shield_weapon", "weapon_elite", "Weapon entity classname supplied to GIGN reinforcements by the external shield mod; change to that mod's exact class if different.");
    g_cvHL2NPCEnabled = CreateConVar("sm_cssmw2_hl2npc_enabled", "0", "Enable real HL2 NPC reinforcements only after the native Monster extension and matching x64 gamedata pass runtime validation. The current Windows x64 build is compile-only.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvHL2NPCMaxActive = CreateConVar("sm_cssmw2_hl2npc_max_active", "24", "Maximum simultaneously managed HL2 NPCs (15 zombies + one Antlion Guard by default).", FCVAR_NONE, true, 1.0, true, 64.0);
    g_cvHL2NPCLifetime = CreateConVar("sm_cssmw2_hl2npc_lifetime", "180.0", "HL2 NPC lifetime in seconds; 0 means no timed expiry. NPCs persist across round transitions.", FCVAR_NONE, true, 0.0, true, 900.0);
    g_cvHL2NPCZombieHealth = CreateConVar("sm_cssmw2_hl2npc_zombie_health", "300", "Classic HL2 zombie health; 300 = six times the standard 50 HP.", FCVAR_NONE, true, 50.0, true, 2000.0);
    g_cvHL2NPCAntlionHealth = CreateConVar("sm_cssmw2_hl2npc_antlionguard_health", "1000", "Phoenix Antlion Guard health; requires the optional native Monster extension and validated server-specific gamedata.", FCVAR_NONE, true, 100.0, true, 5000.0);
    g_cvSkinAutoAssign = CreateConVar("sm_cssmw2_skin_auto_assign", "1", "Assign doctrine roles from the player's selected CS:S player model.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvSkinRoleMap[0] = CreateConVar("sm_cssmw2_skin_ct_gign_role", "4", "Role for CT GIGN skin: 1 SEAL, 2 Pyro, 3 SAS, 4 GIGN.", FCVAR_NONE, true, 1.0, true, 4.0);
    g_cvSkinRoleMap[1] = CreateConVar("sm_cssmw2_skin_ct_gsg9_role", "2", "Role for CT GSG9/Pyro skin: 1 SEAL, 2 Pyro, 3 SAS, 4 GIGN.", FCVAR_NONE, true, 1.0, true, 4.0);
    g_cvSkinRoleMap[2] = CreateConVar("sm_cssmw2_skin_ct_sas_role", "3", "Role for CT SAS skin: 1 SEAL, 2 Pyro, 3 SAS, 4 GIGN.", FCVAR_NONE, true, 1.0, true, 4.0);
    g_cvSkinRoleMap[3] = CreateConVar("sm_cssmw2_skin_ct_urban_role", "1", "Role for CT Urban/SEAL skin: 1 SEAL, 2 Pyro, 3 SAS, 4 GIGN.", FCVAR_NONE, true, 1.0, true, 4.0);
    g_cvSkinRoleMap[4] = CreateConVar("sm_cssmw2_skin_t_arctic_role", "5", "Role for T Arctic skin: 5 Heavy, 6 Demoman, 7 Engineer, 8 Scout.", FCVAR_NONE, true, 5.0, true, 8.0);
    g_cvSkinRoleMap[5] = CreateConVar("sm_cssmw2_skin_t_guerilla_role", "6", "Role for T Guerilla skin: 5 Heavy, 6 Demoman, 7 Engineer, 8 Scout.", FCVAR_NONE, true, 5.0, true, 8.0);
    g_cvSkinRoleMap[6] = CreateConVar("sm_cssmw2_skin_t_leet_role", "7", "Role for T Leet skin: 5 Heavy, 6 Demoman, 7 Engineer, 8 Scout.", FCVAR_NONE, true, 5.0, true, 8.0);
    g_cvSkinRoleMap[7] = CreateConVar("sm_cssmw2_skin_t_phoenix_role", "8", "Role for T Phoenix skin: 5 Heavy, 6 Demoman, 7 Engineer, 8 Scout.", FCVAR_NONE, true, 5.0, true, 8.0);
    g_cvAPCModel = CreateConVar("sm_cssmw2_model_apc", "models/props/cs_militia/van.mdl", "APC convoy visual; stock CS:S Militia van model.");
    g_cvAPCModelScale = CreateConVar("sm_cssmw2_apc_model_scale", "0.35", "APC model scale; 0.35 approximates a large Militia crate footprint.", FCVAR_NONE, true, 0.15, true, 1.0);
    g_cvAPCJumpHeight = CreateConVar("sm_cssmw2_apc_jump_height", "84.0", "APC scripted jump arc height in units.", FCVAR_NONE, true, 24.0, true, 160.0);
    g_cvAPCJumpDistance = CreateConVar("sm_cssmw2_apc_jump_distance", "128.0", "APC scripted jump travel distance in units.", FCVAR_NONE, true, 48.0, true, 256.0);
    g_cvAPCJumpDuration = CreateConVar("sm_cssmw2_apc_jump_duration", "0.58", "APC jump arc duration in seconds.", FCVAR_NONE, true, 0.20, true, 1.50);
    g_cvSentryModel = CreateConVar("sm_cssmw2_model_sentry", "models/buildables/sentry3.mdl", "TF2 Level 3 sentry model; install under cstrike/models/buildables with matching materials.");
    g_cvTurretModel = CreateConVar("sm_cssmw2_model_turret", "models/combine_turrets/floor_turret.mdl", "Basic Engineer field turret; install the HL2 floor turret model under cstrike/models/combine_turrets.");
    g_cvChopperModel = CreateConVar("sm_cssmw2_model_chopper", "models/combine_helicopter.mdl", "HL2 Combine Helicopter model path; copy HL2 assets into cstrike/models.");
    g_cvGunshipModel = CreateConVar("sm_cssmw2_model_gunship", "models/gunship.mdl", "HL2 Combine Gunship model path; copy HL2 assets into cstrike/models.");
    g_cvDropshipModel = CreateConVar("sm_cssmw2_model_dropship", "models/combine_dropship.mdl", "Optional HL2 Combine Dropship visual; install model and companion files in CS:S.");
    g_cvBarrelModel = CreateConVar("sm_cssmw2_model_explosive_barrel", "models/props_c17/oildrum001_explosive.mdl", "Optional HL2 explosive barrel visual for the Guerilla Support drop.");
    g_cvCombineSMGModel = CreateConVar("sm_cssmw2_model_combine_smg_soldier", "models/combine_soldier.mdl", "Optional HL2 Combine SMG soldier player model and companions for Alien Invasion.");
    g_cvCombineShotgunModel = CreateConVar("sm_cssmw2_model_combine_shotgun_soldier", "models/combine_soldier_prisonguard.mdl", "Optional HL2 Combine shotgun soldier player model and companions for Alien Invasion.");
    g_cvRocketModel = CreateConVar("sm_cssmw2_model_rocket", "models/weapons/w_missile.mdl", "HL2 RPG missile world model path; may be replaced with a compatible TF2 projectile model.");
    g_cvGrenadeModel = CreateConVar("sm_cssmw2_model_grenade", "models/w_hegrenade.mdl", "CS:S HE grenade world model path for scripted payloads.");
    g_cvAPCHealth = CreateConVar("sm_cssmw2_apc_health", "10000.0", "APC hit points; the convoy is a heavily armored objective.", FCVAR_NONE, true, 100.0, true, 50000.0);
    g_cvAPCSpeed = CreateConVar("sm_cssmw2_apc_speed", "260.0", "APC scripted ground movement speed in units per second.", FCVAR_NONE, true, 60.0, true, 500.0);
    g_cvAPCFireDamage = CreateConVar("sm_cssmw2_apc_bullet_damage", "8.0", "APC small-caliber turret damage per burst.", FCVAR_NONE, true, 1.0, true, 40.0);
    g_cvAPCRange = CreateConVar("sm_cssmw2_apc_range", "3000.0", "APC turret acquisition and target pursuit range.", FCVAR_NONE, true, 200.0, true, 3000.0);
    g_cvAPCLifetime = CreateConVar("sm_cssmw2_apc_lifetime", "65.0", "APC deployment lifetime after spawn.", FCVAR_NONE, true, 10.0, true, 240.0);
    g_cvAircraftHealth = CreateConVar("sm_cssmw2_aircraft_health", "300.0", "Combine aircraft hit points; bullets can shoot them down.", FCVAR_NONE, true, 50.0, true, 2000.0);
    g_cvAircraftAltitude = CreateConVar("sm_cssmw2_aircraft_altitude", "720.0", "Scripted aircraft altitude above target ground position.", FCVAR_NONE, true, 250.0, true, 1600.0);
    g_cvAirPayloadDamage = CreateConVar("sm_cssmw2_air_payload_damage", "58.0", "Rocket / grenade payload center damage.", FCVAR_NONE, true, 5.0, true, 250.0);
    g_cvAirPayloadRadius = CreateConVar("sm_cssmw2_air_payload_radius", "190.0", "Rocket / grenade payload blast radius.", FCVAR_NONE, true, 50.0, true, 600.0);
    g_cvAirPayloadCount = CreateConVar("sm_cssmw2_air_payload_count", "4", "Payload count for standard rocket and bomber attacks.", FCVAR_NONE, true, 1.0, true, 10.0);
    g_cvAssetTeamTint = CreateConVar("sm_cssmw2_asset_team_tint", "1", "Tint T aircraft red and CT aircraft blue.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvSentry3Range = CreateConVar("sm_cssmw2_sentry3_range", "1100.0", "Level 3 TF2-style sentry target range.", FCVAR_NONE, true, 128.0, true, 3000.0);
    g_cvSentry3BulletDamage = CreateConVar("sm_cssmw2_sentry3_bullet_damage", "16.0", "Level 3 sentry minigun damage per bullet.", FCVAR_NONE, true, 1.0, true, 100.0);
    g_cvSentry3FireInterval = CreateConVar("sm_cssmw2_sentry3_fire_interval", "0.10", "Seconds between Level 3 sentry minigun rounds.", FCVAR_NONE, true, 0.05, true, 1.0);
    g_cvSentry3RocketDamage = CreateConVar("sm_cssmw2_sentry3_rocket_damage", "100.0", "Level 3 sentry rocket blast damage.", FCVAR_NONE, true, 1.0, true, 500.0);
    g_cvSentry3RocketRadius = CreateConVar("sm_cssmw2_sentry3_rocket_radius", "180.0", "Level 3 sentry rocket blast radius.", FCVAR_NONE, true, 32.0, true, 600.0);
    g_cvSentry3RocketAmmo = CreateConVar("sm_cssmw2_sentry3_rocket_ammo", "20", "Rocket ammunition carried by a Level 3 sentry.", FCVAR_NONE, true, 0.0, true, 100.0);
    g_cvSentry3RocketInterval = CreateConVar("sm_cssmw2_sentry3_rocket_interval", "3.0", "Seconds between Level 3 sentry rockets.", FCVAR_NONE, true, 0.5, true, 30.0);
    g_cvSentry3ShellAmmo = CreateConVar("sm_cssmw2_sentry3_shell_ammo", "200", "Shell ammunition carried by a Level 3 sentry.", FCVAR_NONE, true, 0.0, true, 1000.0);
    g_cvSentry3RearmShells = CreateConVar("sm_cssmw2_sentry3_rearm_shells", "40", "Shells restored by one friendly sentry service hit.", FCVAR_NONE, true, 1.0, true, 200.0);
    g_cvSentry3RearmRockets = CreateConVar("sm_cssmw2_sentry3_rearm_rockets", "8", "Rockets restored by one friendly sentry service hit.", FCVAR_NONE, true, 0.0, true, 20.0);
    g_cvDispenserModel = CreateConVar("sm_cssmw2_model_dispenser", "models/buildables/dispenser_lvl3.mdl", "TF2 Level 3 Engineer dispenser model; requires local model and material files.");
    g_cvDispenserHealth = CreateConVar("sm_cssmw2_dispenser_health", "300.0", "Engineer dispenser health.", FCVAR_NONE, true, 50.0, true, 2000.0);
    g_cvDispenserRadius = CreateConVar("sm_cssmw2_dispenser_radius", "320.0", "Radius of the Engineer dispenser's healing and ammo aura.", FCVAR_NONE, true, 64.0, true, 1000.0);
    g_cvDispenserHealPerTick = CreateConVar("sm_cssmw2_dispenser_heal", "8", "Health restored per second to each nearby teammate.", FCVAR_NONE, true, 1.0, true, 50.0);
    g_cvDispenserArmorPerTick = CreateConVar("sm_cssmw2_dispenser_armor", "4", "Armor restored per second to each nearby teammate.", FCVAR_NONE, true, 0.0, true, 25.0);
    g_cvDispenserAmmoInterval = CreateConVar("sm_cssmw2_dispenser_ammo_interval", "1.0", "Seconds between dispenser reserve-ammo top-ups.", FCVAR_NONE, true, 0.25, true, 10.0);
    g_cvDispenserLifetime = CreateConVar("sm_cssmw2_dispenser_lifetime", "180.0", "Lifetime of a deployed Engineer dispenser.", FCVAR_NONE, true, 15.0, true, 900.0);
    g_cvDispenserCooldown = CreateConVar("sm_cssmw2_dispenser_cooldown", "45.0", "Seconds between Engineer dispenser deployments.", FCVAR_NONE, true, 1.0, true, 300.0);
    g_cvEngineerTeamAmmoCooldown = CreateConVar("sm_cssmw2_engineer_team_ammo_cooldown", "60.0", "Cooldown between free whole-team ammo resupplies by an Engineer.", FCVAR_NONE, true, 5.0, true, 600.0);
    g_cvDisableEngineAutobalance = CreateConVar("sm_cssmw2_disable_engine_autobalance", "1", "Disable mp_autoteambalance and mp_limitteams to preserve MW2 reinforcement teams.", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvNativeBuyTime = FindConVar("mp_buytime");
    g_cvNativeAutoBalance = FindConVar("mp_autoteambalance");
    g_cvNativeLimitTeams = FindConVar("mp_limitteams");
    g_cvBotQuotaMode = FindConVar("bot_quota_mode");
    g_cvBotQuota = FindConVar("bot_quota");
    g_iRadarSpotOffset = FindSendPropOffs("CCSPlayerResource", "m_bPlayerSpotted");
    if (g_iRadarSpotOffset < 0)
        LogError("[CSS-MW2] CS:S radar player-spot property was not found; VSAT needs runtime validation.");
    RegConsoleCmd("sm_ammo", CmdEngineerTeamAmmo, "Engineer-only free team ammo resupply.");
    AutoExecConfig(true, "css_mw2_doctrines");

    RegConsoleCmd("sm_class", Cmd_Class, "Show the doctrine role mapped to your current CS:S player skin.");
    RegConsoleCmd("sm_doctrine", Cmd_Doctrine, "Choose Conventional or Support doctrine.");
    RegConsoleCmd("sm_ks", Cmd_Killstreak, "Open killstreak menu or activate a stocked reward: !ks <1-4>.");
    RegConsoleCmd("sm_loadout", Cmd_Loadout, "Show current doctrine, progression and reward stock.");
    RegConsoleCmd("sm_perks", Cmd_Killstreak, "Alias for the doctrine-aware !ks menu.");
    RegConsoleCmd("sm_kshelp", Cmd_Help, "Open the MW2 doctrine guide.");
    RegConsoleCmd("sm_mw2help", Cmd_Help, "Alias for sm_kshelp.");
    RegConsoleCmd("sm_mw2_botdiag", Cmd_ReinforcementDiagnostics, "Show CS:S native bot reinforcement status.");
    RegConsoleCmd("sm_mw2_npcdiag", Cmd_HL2NPCDiagnostics, "Show optional HL2 NPC extension and managed NPC status.");
    RegConsoleCmd("sm_mw2_assetdiag", Cmd_AssetDiagnostics, "Show local model availability and precache status.");
    RegConsoleCmd("sm_mw2_sentrydiag", Cmd_SentryDiagnostics, "Show active sentry/turret targeting and animation state.");
    AddCommandListener(Command_JoinClass, "joinclass");
    AddCommandListener(Command_BlockBuytimeSuicide, "kill");
    AddCommandListener(Command_BlockBuytimeSuicide, "explode");

    RegConsoleCmd("say", Cmd_Say);
    RegConsoleCmd("say_team", Cmd_Say);

    HookEvent("player_spawn", Event_PlayerSpawn, EventHookMode_Post);
    HookEvent("player_death", Event_PlayerDeath, EventHookMode_Post);
    HookEvent("player_team", Event_PlayerTeam, EventHookMode_Post);
    HookEvent("player_hurt", Event_PlayerHurt, EventHookMode_Post);
    HookEvent("weapon_fire", Event_WeaponFire, EventHookMode_Post);
    HookEvent("player_blind", Event_PlayerBlind, EventHookMode_Post);
    HookEvent("round_end", Event_RoundEnd, EventHookMode_Post);
    HookEvent("round_start", Event_RoundStart, EventHookMode_Post);

    CreateTimer(0.25, Timer_SupportEffects, _, TIMER_REPEAT);
    CreateTimer(0.20, Timer_VSATVisuals, _, TIMER_REPEAT);
    g_hReinforcementManagerTimer = CreateTimer(0.25, Timer_ReinforcementManager, _, TIMER_REPEAT);
    g_hManagedAssetTimer = CreateTimer(AIR_ASSET_INTERVAL, Timer_ManagedAssets, _, TIMER_REPEAT);
    g_hManagedZoneTimer = CreateTimer(1.0, Timer_ManagedZones, _, TIMER_REPEAT);
    // A plugin reload loses SourcePawn arrays. Remove only bots using our
    // reserved MW2R_ name prefix so they cannot become unmanaged leftovers.
    CreateTimer(1.0, Timer_CleanupOrphanedBots, _, TIMER_FLAG_NO_MAPCHANGE);

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
        {
            SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
            SDKHook(client, SDKHook_TraceAttack, OnTraceAttack);
        }
    }

    PrintToServer("[CSS-MW2] CS:S MW2 Doctrines %s loaded. Real HL2 antlion/zombie call-ins require the native Monster extension and validated game-specific gamedata. The current Windows x64 build is compile-only; use sm_mw2_npcdiag after a runtime-ready build.", PLUGIN_VERSION);
}

public void OnConfigsExecuted()
{
    if (g_cvDisableEngineAutobalance == null || !g_cvDisableEngineAutobalance.BoolValue)
        return;
    if (g_cvNativeAutoBalance == null) g_cvNativeAutoBalance = FindConVar("mp_autoteambalance");
    if (g_cvNativeLimitTeams == null) g_cvNativeLimitTeams = FindConVar("mp_limitteams");
    if (!g_bNativeBalanceCaptured)
    {
        g_iOriginalAutoBalance = (g_cvNativeAutoBalance != null) ? g_cvNativeAutoBalance.IntValue : 1;
        g_iOriginalLimitTeams = (g_cvNativeLimitTeams != null) ? g_cvNativeLimitTeams.IntValue : 2;
        g_bNativeBalanceCaptured = true;
    }
    if (g_cvNativeAutoBalance != null) g_cvNativeAutoBalance.SetInt(0);
    if (g_cvNativeLimitTeams != null) g_cvNativeLimitTeams.SetInt(0);
    LogMessage("[CSS-MW2] Disabled native CS:S team autobalance and team-size limits for reinforcement stability.");
}

public void OnMapStart()
{
    g_fRoundStartTime = GetGameTime();
    g_fRoundStartGameTime = GetGameTime();
    g_fNextBotAssetScan = 0.0;
    for (int client = 1; client <= MaxClients; client++)
        g_fBotAssetNextFire[client] = 0.0;
    PrecacheSound("ambient/overhead/hel1.wav", true);
    PrecacheSound("ambient/overhead/hel2.wav", true);
    PrecacheSound("ambient/overhead/plane1.wav", true);
    PrecacheSound("ambient/overhead/plane2.wav", true);
    PrecacheSound("ambient/overhead/plane3.wav", true);
    if (FileExists("sound/npc/combine_gunship/gunship_engine_loop3.wav", true))
        PrecacheSound("npc/combine_gunship/gunship_engine_loop3.wav", true);
    PrecacheSound("weapons/m249/m249-1.wav", true);
    PrecacheSound("weapons/hegrenade/explode5.wav", true);
    for (int team = 0; team < 4; team++)
    {
        g_fVSATActiveUntil[team] = 0.0;
        for (int target = 1; target <= MaxClients; target++)
            g_fVSATSpottedUntil[team][target] = 0.0;
    }
    for (int team = 0; team < 4; team++)
    {
        g_bRecentTeamSpawnValid[team] = false;
        for (int axis = 0; axis < 3; axis++)
            g_vRecentTeamSpawn[team][axis] = 0.0;
    }
    g_iBombSiteCount = 0;
    g_bHostageMap = false;
    g_iExplosionSprite = PrecacheModel("sprites/zerogxplode.spr", true);
    g_iSmokeSprite = PrecacheModel("sprites/steam1.vmt", true);
    g_iAPCTracerSprite = PrecacheModel("materials/sprites/laserbeam.vmt", true);
    g_iVSATGlowSprite = PrecacheModel("sprites/glow01.vmt", true);
    PrecacheMW2Models();
    LoadModelMaterialDownloadManifest();
    CreateTimer(0.25, Timer_ScanMapTargets, _, TIMER_FLAG_NO_MAPCHANGE);
    // VSAT is now delivered as team-only, first-person glow markers rather than radar spotting.
    g_bRadarManagerHooked = false;
    g_fNextVSATVisualTick = 0.0;
}

public void OnMapEnd()
{
    g_fRoundStartTime = 0.0;
    g_fRoundStartGameTime = 0.0;
    for (int zone = 0; zone < MAX_ACTIVE_ZONES; zone++) g_bManagedZoneActive[zone] = false;
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedAsset[entity])
            RemoveManagedAsset(entity);
    }
    if (g_bHL2NPCWavePending)
        FailPendingHL2NPCWave("map ended during deployment");
    if (g_bReinforcementPending)
        FailPendingReinforcementCall("map ended during deployment");
    CleanupAllManagedHL2NPCs();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_bManagedBot[client] && IsClientInGame(client))
            KickReinforcementBot(client, "MW2 reinforcement map ended");
    }
}

public void OnClientPutInServer(int client)
{
    ResetClientState(client);
    g_bAgentHintShown[client] = false;
    ResetManagedBotState(client);
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
    SDKHook(client, SDKHook_TraceAttack, OnTraceAttack);
    CreateTimer(0.25, Timer_SetHL2PlayerTargetName, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

public void OnClientDisconnect(int client)
{
    ResetClientState(client);
    g_bAgentHintShown[client] = false;
    ResetManagedBotState(client);
    for (int victim = 1; victim <= MaxClients; victim++)
    {
        g_fDamageByAttacker[client][victim] = 0.0;
        g_fDamageByAttacker[victim][client] = 0.0;
    }
}

void ResetClientState(int client)
{
    g_bPendingAgentModel[client] = false;
    g_sPendingAgentModel[client][0] = '\0';
    g_iRole[client] = Role_None;
    g_iDoctrine[client] = Doctrine_None;
    g_fKillProgress[client] = 0;
    g_iLifeKillCount[client] = 0;
    g_fBotAssetNextFire[client] = 0.0;
    g_iHERemaining[client] = 0;
    g_iWarMachineAmmo[client] = 0;
    g_iPendingRewardSlot[client] = -1;
    g_bPendingSupportAPCTarget[client] = false;
    g_fDamageTotal[client] = 0.0;
    g_fLastHeavyShot[client] = 0.0;
    g_fLastHeavyBlast[client] = 0.0;
    g_fSupportCooldown[client] = 0.0;
    g_fDamageBoostUntil[client] = 0.0;
    g_bHeavyArmorCacheActive[client] = false;
    g_fWarMachineNextShot[client] = 0.0;
    g_fNextDispenserDeploy[client] = 0.0;
    g_fNextEngineerTeamAmmo[client] = 0.0;
    g_fSpeedBuffUntil[client] = 0.0;
    g_fNextMedicAura[client] = 0.0;
    g_fScoutRageUntil[client] = 0.0;
    g_fInvisibilityUntil[client] = 0.0;
    g_bScoutDoubleJumpUsed[client] = false;
    g_bScoutJumpHeld[client] = false;
    g_bTacticalC4Issued[client] = false;
    g_sLastWeapon[client][0] = '\0';

    for (int role = 0; role < ROLE_COUNT; role++)
    {
        g_iWarCredits[client][role] = 0;
        for (int slot = 0; slot < REWARD_SLOTS; slot++)
            g_iRewardStock[client][role][slot] = 0;
    }

    for (int attacker = 1; attacker <= MaxClients; attacker++)
        g_fDamageByAttacker[attacker][client] = 0.0;
}

bool IsValidClient(int client, bool requireAlive = false)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;
    if (requireAlive && !IsPlayerAlive(client))
        return false;
    return true;
}

bool IsDoctrineEnabled()
{
    return g_cvEnabled.BoolValue;
}

int GetClientRole(int client)
{
    if (!IsValidClient(client))
        return Role_None;
    int role = g_iRole[client];
    if (role <= Role_None || role >= ROLE_COUNT)
        return Role_None;
    if (!RoleMatchesTeam(role, GetClientTeam(client)))
        return Role_None;
    return role;
}

bool RoleMatchesTeam(int role, int team)
{
    if (team == TEAM_CT)
        return role >= Role_Soldier && role <= Role_Medic;
    if (team == TEAM_T)
        return role >= Role_Heavy && role <= Role_Scout;
    return false;
}

void GetRoleName(int role, char[] buffer, int maxlen)
{
    switch (role)
    {
        case Role_Soldier: strcopy(buffer, maxlen, "SEAL");
        case Role_Pyro: strcopy(buffer, maxlen, "Pyro");
        case Role_Sniper: strcopy(buffer, maxlen, "SAS");
        case Role_Medic: strcopy(buffer, maxlen, "GIGN");
        case Role_Heavy: strcopy(buffer, maxlen, "Heavy");
        case Role_Demoman: strcopy(buffer, maxlen, "Demoman");
        case Role_Engineer: strcopy(buffer, maxlen, "Engineer");
        case Role_Scout: strcopy(buffer, maxlen, "Scout");
        default: strcopy(buffer, maxlen, "Unselected");
    }
}

void GetDoctrineName(int doctrine, char[] buffer, int maxlen)
{
    if (doctrine == Doctrine_Conventional)
        strcopy(buffer, maxlen, "Conventional");
    else if (doctrine == Doctrine_Support)
        strcopy(buffer, maxlen, "Support");
    else
        strcopy(buffer, maxlen, "Unselected");
}

void GetSupportTreeName(int role, char[] buffer, int maxlen)
{
    switch (role)
    {
        case Role_Soldier: strcopy(buffer, maxlen, "SEAL Assault Support");
        case Role_Pyro: strcopy(buffer, maxlen, "Pybro");
        case Role_Sniper: strcopy(buffer, maxlen, "SAS Air Support");
        case Role_Medic: strcopy(buffer, maxlen, "GIGN Field Medic");
        case Role_Heavy: strcopy(buffer, maxlen, "Arctic Demoknight");
        case Role_Demoman: strcopy(buffer, maxlen, "Guerilla Fat Scout");
        case Role_Engineer: strcopy(buffer, maxlen, "Battle Engineer");
        case Role_Scout: strcopy(buffer, maxlen, "SMG Scout");
        default: strcopy(buffer, maxlen, "Support");
    }
}

void GetConventionalRewardName(int role, int slot, char[] buffer, int maxlen)
{
    switch (role)
    {
        case Role_Soldier:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Assault APC");
                case 1: strcopy(buffer, maxlen, "Precision Airstrike");
                case 2: strcopy(buffer, maxlen, "Attack Helicopter Run");
                case 3: strcopy(buffer, maxlen, "SEAL M4A1 Reinforcements");
            }
        }
        case Role_Pyro:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Incendiary Canister");
                case 1: strcopy(buffer, maxlen, "Firebomb Strike");
                case 2: strcopy(buffer, maxlen, "Inferno Rage");
                case 3: strcopy(buffer, maxlen, "GSG-9 MP5 Assault Team");
            }
        }
        case Role_Sniper:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Hunter-Killer Strike");
                case 1: strcopy(buffer, maxlen, "High-Precision Strike");
                case 2: strcopy(buffer, maxlen, "Level 3 Sentry Deployment");
                case 3: strcopy(buffer, maxlen, "SAS Shotgun Team");
            }
        }
        case Role_Medic:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Medical Field");
                case 1: strcopy(buffer, maxlen, "Combat Stim Package");
                case 2: strcopy(buffer, maxlen, "Team Overheal");
                case 3: strcopy(buffer, maxlen, "GIGN Shield Reinforcements");
            }
        }
        case Role_Heavy:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Suppressive Barrage");
                case 1: strcopy(buffer, maxlen, "Heavy Armor Cache");
                case 2: strcopy(buffer, maxlen, "Explosive Barrage");
                case 3: strcopy(buffer, maxlen, "Arctic Avengers AWP Team");
            }
        }
        case Role_Demoman:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Grenade Barrage");
                case 1: strcopy(buffer, maxlen, "Demolition Strike");
                case 2: strcopy(buffer, maxlen, "APC Support Convoy");
                case 3: strcopy(buffer, maxlen, "Guerilla Zombie Swarm");
            }
        }
        case Role_Engineer:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Sentry Beacon");
                case 1: strcopy(buffer, maxlen, "Tactical Invisibility");
                case 2: strcopy(buffer, maxlen, "Emergency Recall");
                case 3: strcopy(buffer, maxlen, "Elite Crew M249 Team");
            }
        }
        case Role_Scout:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Tactical C4 Distribution");
                case 1: strcopy(buffer, maxlen, "War Machine");
                case 2: strcopy(buffer, maxlen, "CT Primary Ammo Blackout");
                case 3: strcopy(buffer, maxlen, "Phoenix Antlion Guardian");
            }
        }
        default: strcopy(buffer, maxlen, "Killstreak Reward");
    }
}

void GetConventionalRewardDescription(int role, int slot, char[] buffer, int maxlen)
{
    if (IsReinforcementReward(role, slot))
    {
        switch (role)
        {
            case Role_Soldier: strcopy(buffer, maxlen, "Calls in two 300-HP SEAL reinforcement bots equipped with M4A1 rifles.");
            case Role_Pyro: strcopy(buffer, maxlen, "Calls in three 300-HP GSG-9 bots equipped with MP5s, USPs and flashbangs.");
            case Role_Sniper: strcopy(buffer, maxlen, "Calls in two 300-HP SAS bots equipped with M3 shotguns, USPs and smoke grenades.");
            case Role_Medic: strcopy(buffer, maxlen, "Calls in two 300-HP GIGN reinforcement bots equipped with the shield-mod weapon slot; the shield plugin is a separate client/server dependency.");
            case Role_Heavy: strcopy(buffer, maxlen, "Calls in two 300-HP Arctic Avengers bots equipped with AWPs, Desert Eagles and flashbangs.");
            case Role_Demoman: strcopy(buffer, maxlen, "Unleashes 15 classic HL2 zombies with 300 HP each; hostile to CT players. Requires NPCs-in-CS:S on Linux.");
            case Role_Engineer: strcopy(buffer, maxlen, "Calls in two 300-HP Elite Crew bots equipped with M249s, Desert Eagles and HE grenades.");
            case Role_Scout: strcopy(buffer, maxlen, "Calls in one 1000-HP HL2 Antlion Guard allied to T and hostile to CT. Requires NPCs-in-CS:S on Linux; unavailable on the current Windows setup.");
            default: strcopy(buffer, maxlen, "Calls in a skin-matched reinforcement unit.");
        }
        return;
    }

    switch (role)
    {
        case Role_Soldier:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Call a mobile APC from the SEAL spawn; it drops into the spawn area, then drives toward the selected position and engages enemies.");
                case 1: strcopy(buffer, maxlen, "Select a bombsite or crosshair point for a Combine Gunship precision rocket strike.");
                case 2: strcopy(buffer, maxlen, "A Combine Helicopter strafes the target and drops a 12-bomb sweep across the area.");
            }
        }
        case Role_Pyro:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Throw an incendiary canister at a selected point; enemies inside the 10-second, 360-unit fire zone take repeated burn damage.");
                case 1: strcopy(buffer, maxlen, "A Combine Helicopter drops a 12-payload incendiary sweep over the selected point.");
                case 2: strcopy(buffer, maxlen, "Restore health and armor, gain 9 seconds of speed and damage bonuses, and ignite nearby enemies.");
            }
        }
        case Role_Sniper:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Launch a Hunter-Killer missile at a selected position; its blast damages enemies in a larger radius.");
                case 1: strcopy(buffer, maxlen, "Call in a precision Combine Gunship rocket strike at a bombsite or crosshair point.");
                case 2: strcopy(buffer, maxlen, "Deploy a Level 3 automatic sentry at the selected bombsite or crosshair point.");
            }
        }
        case Role_Medic:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Place a 10-second medical field that restores 9 health and 6 armor each second to teammates inside.");
                case 1: strcopy(buffer, maxlen, "Give nearby teammates +25 health, full armor, 9 seconds of increased movement and 25% bonus damage.");
                case 2: strcopy(buffer, maxlen, "Nearby teammates gain up to 45 health and full armor, up to the 150 HP cap.");
            }
        }
        case Role_Heavy:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "An overhead helicopter blankets the selected area with repeated flash bursts and dense smoke. No explosive damage.");
                case 1: strcopy(buffer, maxlen, "All connected teammates, including you, receive full armor, up to +20 health and 25% less incoming damage until their next death.");
                case 2: strcopy(buffer, maxlen, "A Combine Gunship delivers an eighteen-payload mixed rocket and grenade assault.");
            }
        }
        case Role_Demoman:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "A Combine Helicopter drops eighteen explosive grenade payloads across a wide bombing lane.");
                case 1: strcopy(buffer, maxlen, "A Combine Gunship launches an eighteen-payload mixed demolition strike.");
                case 2: strcopy(buffer, maxlen, "An APC drives from T spawn to the selected point and guards it with an automatic machine gun.");
            }
        }
        case Role_Engineer:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Deploy a stationary Combine floor-turret sentry at the selected point. Its turret automatically attacks visible enemies.");
                case 1: strcopy(buffer, maxlen, "Become completely invisible for 3 seconds, then reappear.");
                case 2: strcopy(buffer, maxlen, "Recall living teammates into safe positions around you; recalled allies gain +25 health and full armor.");
            }
        }
        case Role_Scout:
        {
            switch (slot)
            {
                case 0: strcopy(buffer, maxlen, "Give every connected Terrorist a C4: living players receive it immediately, and dead players receive it on their next spawn this round.");
                case 1: strcopy(buffer, maxlen, "Arms five explosive shells. While armed, aim at a surface and hold primary fire (M1); it fires on a 0.65-second cooldown.");
                case 2: strcopy(buffer, maxlen, "Empty every CT's primary weapon clip and reserve ammunition for a short tactical blackout.");
            }
        }
        default:
            strcopy(buffer, maxlen, "A class-specific Conventional killstreak effect.");
    }
}
void GetSupportTierName(int role, int tier, char[] buffer, int maxlen)
{
    if (role == Role_Soldier)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Blast-Hardened Frame");
            case 2: strcopy(buffer, maxlen, "Combat Fortitude");
            case 3: strcopy(buffer, maxlen, "Combat Conditioning");
            case 4: strcopy(buffer, maxlen, "Grenadier Resupply");
        }
    }
    else if (role == Role_Pyro)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Incendiary Ammunition");
            case 2: strcopy(buffer, maxlen, "Blast-Hardened Suit");
            case 3: strcopy(buffer, maxlen, "Thermal Fortitude");
            case 4: strcopy(buffer, maxlen, "Flame Trap Pulse");
        }
    }
    else if (role == Role_Sniper)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Marksman Training");
            case 2: strcopy(buffer, maxlen, "High Caliber");
            case 3: strcopy(buffer, maxlen, "Recon Tagging");
            case 4: strcopy(buffer, maxlen, "Helicopter Support");
        }
    }
    else if (role == Role_Medic)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Field Dressing");
            case 2: strcopy(buffer, maxlen, "Combat Medicine");
            case 3: strcopy(buffer, maxlen, "Light Weight");
            case 4: strcopy(buffer, maxlen, "Team Recovery Pulse");
        }
    }
    else if (role == Role_Heavy)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Fireproof Assault");
            case 2: strcopy(buffer, maxlen, "Light Weight");
            case 3: strcopy(buffer, maxlen, "Demolition Charge");
            case 4: strcopy(buffer, maxlen, "Alien Invasion");
        }
    }
    else if (role == Role_Demoman)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Grenade Carrier");
            case 2: strcopy(buffer, maxlen, "Explosive Shells");
            case 3: strcopy(buffer, maxlen, "Juggernaut");
            case 4: strcopy(buffer, maxlen, "Explosive Volley");
        }
    }
    else if (role == Role_Engineer)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Battle Engineer Frame");
            case 2: strcopy(buffer, maxlen, "Reinforced Armor");
            case 3: strcopy(buffer, maxlen, "Portable Supply");
            case 4: strcopy(buffer, maxlen, "APC Forward Post");
        }
    }
    else if (role == Role_Scout)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "SMG Specialist");
            case 2: strcopy(buffer, maxlen, "Adrenaline Movement");
            case 3: strcopy(buffer, maxlen, "Headshot Immunity");
            case 4: strcopy(buffer, maxlen, "Adrenaline Rush");
        }
    }
    else
        strcopy(buffer, maxlen, "Support Perk");
}

void GetSupportTierDescription(int role, int tier, char[] buffer, int maxlen)
{
    if (role == Role_Soldier)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Explosive blast damage is negated; Trolldier receives four HE grenades per life.");
            case 2: strcopy(buffer, maxlen, "Restores +25 HP on spawn, up to the 150 HP cap.");
            case 3: strcopy(buffer, maxlen, "Spawns with full armor.");
            case 4: strcopy(buffer, maxlen, "Use the perk menu to replenish your HE reserve, up to the per-life limit.");
        }
    }
    else if (role == Role_Pyro)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Your bullet hits ignite enemies briefly.");
            case 2: strcopy(buffer, maxlen, "Reduces incoming explosive damage by 30% and halves flash duration / reduces flash brightness.");
            case 3: strcopy(buffer, maxlen, "Restores +25 HP on spawn, up to the 150 HP cap.");
            case 4: strcopy(buffer, maxlen, "Use the perk menu to ignite enemies near your crosshair target.");
        }
    }
    else if (role == Role_Sniper)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "All sniper rifles and assault rifles deal 18% additional damage; earn $1000 for each enemy kill.");
            case 2: strcopy(buffer, maxlen, "Raises the bonus to 30% for all rifles; earn an additional $1500 at each round start.");
            case 3: strcopy(buffer, maxlen, "Hits with any weapon mark the target for your team for 4 seconds.");
            case 4: strcopy(buffer, maxlen, "Call a helicopter to patrol and provide area fire for 90 seconds; 180-second cooldown.");
        }
    }
    else if (role == Role_Medic)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Nearby living teammates slowly recover health.");
            case 2: strcopy(buffer, maxlen, "Your healing aura reaches farther.");
            case 3: strcopy(buffer, maxlen, "Move 10% faster.");
            case 4: strcopy(buffer, maxlen, "Use the perk menu to heal nearby teammates in a burst.");
        }
    }
    else if (role == Role_Heavy)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Immune to fire damage and receive full armor while Support is active.");
            case 2: strcopy(buffer, maxlen, "Move 10% faster.");
            case 3: strcopy(buffer, maxlen, "Permanent while Support is selected: move 20% faster and take 20% less incoming damage.");
            case 4: strcopy(buffer, maxlen, "Call a Combine Dropship over bombsite A/B or your crosshair point; it drops two SMG troops and two shotgun troops allied to T (180-second cooldown).");
        }
    }
    else if (role == Role_Demoman)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Carry a full HE, flashbang and smoke-grenade inventory.");
            case 2: strcopy(buffer, maxlen, "All firearm hits create a larger, more damaging blast once per shot.");
            case 3: strcopy(buffer, maxlen, "150 HP with headshot protection; no bonus armor.");
            case 4: strcopy(buffer, maxlen, "Call a Combine Dropship to drop seven explosive barrels over a selected area (180-second cooldown; HL2 barrel model required for barrel visuals).");
        }
    }
    else if (role == Role_Engineer)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Spawns with full armor and unlocks a free Sentry Beacon deployment in !perks (45-second cooldown).");
            case 2: strcopy(buffer, maxlen, "Restores +25 HP on spawn, up to the 150 HP cap.");
            case 3: strcopy(buffer, maxlen, "Select this tier in !perks to resupply all living teammates with primary/secondary reserve ammo, armor and HE/flash grenades (45s cooldown).");
            case 4: strcopy(buffer, maxlen, "Call an APC from your spawn room to guard a bombsite or your crosshair target; it fires small-caliber rounds and can be destroyed by enemy bullets.");
        }
    }
    else if (role == Role_Scout)
    {
        switch (tier)
        {
            case 1: strcopy(buffer, maxlen, "Gain a movement bonus only while holding an SMG.");
            case 2: strcopy(buffer, maxlen, "Adds a further 5% movement speed while using an SMG; Adrenaline Rush refills clip/reserve ammo and suppresses recoil/spread.");
            case 3: strcopy(buffer, maxlen, "Headshots deal normal body-shot damage; the headshot multiplier is negated.");
            case 4: strcopy(buffer, maxlen, "Use the perk menu for an 8-second SMG-only speed surge with reserve/clip refill and recoil/accuracy suppression; also grants one mid-air jump.");
        }
    }
    else
        strcopy(buffer, maxlen, "A class-specific Support perk.");
}

int GetSupportTierForCredits(int credits)
{
    if (credits >= 10) return 4;    if (credits >= 6) return 3;
    if (credits >= 3) return 2;
    return 1;
}

int GetSupportCreditThreshold(int tier)
{
    switch (tier)
    {
        case 1: return 0;
        case 2: return 3;
        case 3: return 6;
        case 4: return 10;
    }
    return 999;
}

int GetKillThreshold(int slot)
{
    if (slot < 0 || slot >= REWARD_SLOTS)
        return 999;
    return g_cvKillThreshold[slot].IntValue;
}

bool IsTargetReward(int role, int slot)
{
    // Slot 4 is always a skin-specific reinforcement call-in. All other
    // targeted rewards use bombsites on de_ maps or crosshair ground traces.
    switch (role)
    {
        case Role_Soldier: return slot == 0 || slot == 1 || slot == 2;
        case Role_Pyro: return slot == 0 || slot == 1;
        case Role_Sniper: return slot == 0 || slot == 1 || slot == 2;
        case Role_Medic: return slot == 0;
        case Role_Heavy: return slot == 0 || slot == 2;
        case Role_Demoman: return slot == 0 || slot == 1 || slot == 2;
        case Role_Engineer: return slot == 0;
    }
    return false;
}

bool IsReinforcementReward(int role, int slot)
{
    return slot == 3 && role >= Role_Soldier && role <= Role_Scout;
}

int GetReinforcementCount(int role)
{
    switch (role)
    {
        case Role_Soldier: return 2;  // SEAL M4A1 bots.
        case Role_Pyro: return 3;     // GSG-9 MP5 bots.
        case Role_Sniper: return 2;   // SAS shotgun bots.
        case Role_Medic: return 2;    // GIGN shield-mod bots.
        case Role_Heavy: return 2;    // Arctic Avengers AWP bots.
        case Role_Engineer: return 2; // Elite Crew M249 bots.
    }
    return 0; // Scout and Demoman use actual HL2 NPC entities, not CS:S bots.
}

int GetReinforcementKindForRole(int role)
{
    switch (role)
    {
        case Role_Medic: return Reinforce_GIGN_Shield;
        case Role_Soldier: return Reinforce_SEALS_M4A1;
        case Role_Pyro: return Reinforce_GSG9_MP5;
        case Role_Sniper: return Reinforce_SAS_Shotgun;
        case Role_Engineer: return Reinforce_EliteCrew_M249;
        case Role_Heavy: return Reinforce_Arctic_AWP;
    }
    return Reinforce_None;
}

// -----------------------------------------------------------------------------
// Menu commands and role/doctrine selection
// -----------------------------------------------------------------------------

public Action Cmd_Class(int client, int args)
{
    if (!IsValidClient(client) || !IsDoctrineEnabled())
        return Plugin_Handled;
    if (AssignRoleFromPlayerSkin(client, true))
    {
        if (g_iDoctrine[client] == Doctrine_None)
            ShowDoctrineMenu(client);
    }
    else
    {
        char model[PLATFORM_MAX_PATH];
        GetClientModel(client, model, sizeof(model));
        PrintToChat(client, "\x04[MW2]\x01 Could not map player model '%s'. Choose a standard CS:S team skin (GIGN/GSG9/SAS/Urban or Arctic/Guerilla/Leet/Phoenix).", model);
    }
    return Plugin_Handled;
}

public Action Cmd_Doctrine(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    if (GetClientRole(client) == Role_None)
    {
        PrintToChat(client, "\x04[MW2]\x01 Select a standard CS:S player skin first, then use !class to detect its role.");
        ShowClassMenu(client);
        return Plugin_Handled;
    }
    ShowDoctrineMenu(client);
    return Plugin_Handled;
}

public Action Cmd_Killstreak(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;

    int role = GetClientRole(client);
    int doctrine = g_iDoctrine[client];
    if (role == Role_None)
    {
        PrintToChat(client, "\x04[MW2]\x01 Choose a standard CS:S skin first, then use !class.");
        ShowClassMenu(client);
        return Plugin_Handled;
    }
    if (doctrine == Doctrine_None)
    {
        PrintToChat(client, "\x04[MW2]\x01 Choose Conventional or Support before opening your reward menu.");
        ShowDoctrineMenu(client);
        return Plugin_Handled;
    }

    if (args < 1)
    {
        if (doctrine == Doctrine_Conventional)
            ShowKillstreakMenu(client);
        else
            ShowPerksMenu(client);
        return Plugin_Handled;
    }

    char arg[24];
    GetCmdArg(1, arg, sizeof(arg));
    if (StrEqual(arg, "ammo", false) || StrEqual(arg, "resupply", false))
    {
        RefillEngineerTeamAmmo(client);
        return Plugin_Handled;
    }
    if (StrEqual(arg, "dispenser", false))
    {
        DeployEngineerDispenser(client);
        return Plugin_Handled;
    }
    int selection = StringToInt(arg);
    if (selection < 1 || selection > REWARD_SLOTS)
    {
        PrintToChat(client, "\x04[MW2]\x01 Use !ks with a number from 1 to 4, or open the menu with !ks.");
        return Plugin_Handled;
    }

    if (doctrine == Doctrine_Conventional)
    {
        char targetArg[24];
        targetArg[0] = '\0';
        if (args >= 2)
            GetCmdArg(2, targetArg, sizeof(targetArg));
        UseKillstreak(client, selection - 1, targetArg);
    }
    else
    {
        UseSupportTier(client, selection);
    }
    return Plugin_Handled;
}

public Action Cmd_Loadout(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    ShowLoadout(client);
    return Plugin_Handled;
}

public Action Cmd_Help(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    ShowHelpPage(client, 0);
    return Plugin_Handled;
}

public Action Cmd_Say(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Continue;
    char message[192];
    GetCmdArgString(message, sizeof(message));
    StripQuotes(message);
    TrimString(message);

    if (StrEqual(message, "!help", false) || StrEqual(message, "/help", false)
        || StrEqual(message, "!mw2help", false) || StrEqual(message, "/mw2help", false)
        || StrEqual(message, "!kshelp", false) || StrEqual(message, "/kshelp", false))
    {
        ShowHelpPage(client, 0);
        return Plugin_Handled;
    }
    return Plugin_Continue;
}

void ShowClassMenu(int client)
{
    if (!IsValidClient(client))
        return;
    char model[PLATFORM_MAX_PATH], roleName[48];
    GetClientModel(client, model, sizeof(model));
    int role = RoleFromPlayerModel(model, GetClientTeam(client));
    if (role != Role_None)
    {
        GetRoleName(role, roleName, sizeof(roleName));
        PrintToChat(client, "\x04[MW2]\x01 Your current CS:S skin maps to %s. Change your player model with the normal CS:S class/skin selection, then respawn.", roleName);
    }
    else
    {
        PrintToChat(client, "\x04[MW2]\x01 Choose a standard team skin: CT GIGN/GSG9/SAS/Urban; T Arctic/Guerilla/Leet/Phoenix. Each skin maps to a doctrine role.");
    }
}

public int MenuHandler_Class(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_End)
        delete menu;
    return 0;
}

void ShowDoctrineMenu(int client, bool roundPrompt = false)
{
    int role = GetClientRole(client);
    if (role == Role_None)
        return;

    char roleName[48], supportName[48], title[128];
    GetRoleName(role, roleName, sizeof(roleName));
    GetSupportTreeName(role, supportName, sizeof(supportName));
    Format(title, sizeof(title), "%s - CHOOSE DOCTRINE", roleName);
    Menu menu = new Menu(MenuHandler_Doctrine);
    if (roundPrompt && g_iDoctrine[client] != Doctrine_None)
    {
        char currentDoctrine[32], keepLabel[96];
        GetDoctrineName(g_iDoctrine[client], currentDoctrine, sizeof(currentDoctrine));
        Format(keepLabel, sizeof(keepLabel), "Keep current doctrine (%s)", currentDoctrine);
        char roundTitle[160];
        Format(roundTitle, sizeof(roundTitle), "%s\nRound loadout", title);
        menu.SetTitle(roundTitle);
        menu.AddItem("0", keepLabel);
    }
    else
        menu.SetTitle(title);
    menu.AddItem("1", "Conventional - MW2 Killstreak Warfare");
    char supportLabel[96];
    Format(supportLabel, sizeof(supportLabel), "Support - %s", supportName);
    menu.AddItem("2", supportLabel);
    menu.ExitButton = true;
    menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Doctrine(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client))
    {
        char info[8];
        menu.GetItem(item, info, sizeof(info));
        int choice = StringToInt(info);
        if (choice == 0)
        {
            PrintToChat(client, "\x04[MW2]\x01 Keeping your current doctrine.");
        }
        else if (choice == 1 || choice == 2)
        {
            int role = GetClientRole(client);
            if (role == Role_None)
            {
                PrintToChat(client, "\x04[MW2]\x01 Your team changed. Select a standard skin for that team, then use !class again.");
            }
            else
            {
                g_iDoctrine[client] = (choice == 1) ? Doctrine_Conventional : Doctrine_Support;
                g_fKillProgress[client] = 0;
                g_iLifeKillCount[client] = 0;
                if (choice == 1)
                    PrintToChat(client, "\x04[MW2]\x01 Conventional doctrine selected. Consecutive kills unlock four killstreak rewards.");
                else
                    PrintToChat(client, "\x04[MW2]\x01 Support doctrine selected. Earn War Credits through kills and assists to unlock perks.");

                if (IsPlayerAlive(client))
                    CreateTimer(0.1, Timer_ApplyLoadout, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
            }
        }
    }
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

void FormatKillProgress(float kills, char[] buffer, int maxlen)
{
    Format(buffer, maxlen, "%.2f", kills);
    int length = strlen(buffer);
    while (length > 0 && buffer[length - 1] == '0')
        buffer[--length] = '\0';
    if (length > 0 && buffer[length - 1] == '.')
        buffer[--length] = '\0';
}

void ShowKillstreakMenu(int client)
{
    int role = GetClientRole(client);
    if (role == Role_None)
        return;

    char roleName[48], title[128], progress[16];
    GetRoleName(role, roleName, sizeof(roleName));
    FormatKillProgress(g_fKillProgress[client], progress, sizeof(progress));
    Format(title, sizeof(title), "%s CONVENTIONAL KILLSTREAKS\nProgress: %s kills (cycle resets after reward 4)", roleName, progress);
    Menu menu = new Menu(MenuHandler_Killstreak);
    menu.SetTitle(title);

    for (int slot = 0; slot < REWARD_SLOTS; slot++)
    {
        char name[64], info[8], label[128];
        GetConventionalRewardName(role, slot, name, sizeof(name));
        float remainingKills = float(GetKillThreshold(slot)) - g_fKillProgress[client];
        char remaining[24];
        if (remainingKills <= 0.0)
            strcopy(remaining, sizeof(remaining), "threshold reached");
        else
            FormatKillProgress(remainingKills, remaining, sizeof(remaining));
        if (remainingKills > 0.0)
            Format(label, sizeof(label), "%s | %s left | stock %d", name, remaining, g_iRewardStock[client][role][slot]);
        else
            Format(label, sizeof(label), "%s | %s | stock %d", name, remaining, g_iRewardStock[client][role][slot]);
        IntToString(slot, info, sizeof(info));
        menu.AddItem(info, label, g_iRewardStock[client][role][slot] > 0 ? ITEMDRAW_DEFAULT : ITEMDRAW_DISABLED);
    }
    if (role == Role_Engineer)
    {
        char ammoInfo[24], ammoLabel[96];
        strcopy(ammoInfo, sizeof(ammoInfo), "team_ammo");
        Format(ammoLabel, sizeof(ammoLabel), "ENGINEER TEAM AMMO | free | %.0fs cooldown", g_cvEngineerTeamAmmoCooldown.FloatValue);
        menu.AddItem(ammoInfo, ammoLabel);
    }

    if (role == Role_Engineer)
    {
        char dispenserLabel[96];
        Format(dispenserLabel, sizeof(dispenserLabel), "Deploy LEVEL 3 DISPENSER | free | %.0fs cooldown", g_cvDispenserCooldown.FloatValue);
        menu.AddItem("dispenser", dispenserLabel);
    }
    menu.ExitButton = true;
    menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Killstreak(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client))
    {
        char info[24];
        menu.GetItem(item, info, sizeof(info));
        if (StrEqual(info, "team_ammo", false))
            RefillEngineerTeamAmmo(client);
        else if (StrEqual(info, "dispenser", false))
            DeployEngineerDispenser(client);
        else
            UseKillstreak(client, StringToInt(info), "");
    }
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

void ShowPerksMenu(int client)
{
    int role = GetClientRole(client);
    if (role == Role_None || g_iDoctrine[client] != Doctrine_Support)
        return;

    char tree[48], title[128];
    GetSupportTreeName(role, tree, sizeof(tree));
    int credits = g_iWarCredits[client][role];
    int unlocked = GetSupportTierForCredits(credits);
    Format(title, sizeof(title), "%s SUPPORT\nWar Credits: %d | Tier %d/4", tree, credits, unlocked);

    Menu menu = new Menu(MenuHandler_Perks);
    menu.SetTitle(title);
    for (int tier = 1; tier <= 4; tier++)
    {
        char perk[64], info[8], label[128];
        GetSupportTierName(role, tier, perk, sizeof(perk));
        if (tier <= unlocked)
            Format(label, sizeof(label), "[UNLOCKED] Tier %d - %s", tier, perk);
        else
            Format(label, sizeof(label), "[LOCKED: %d credits] Tier %d - %s", GetSupportCreditThreshold(tier), tier, perk);
        IntToString(tier, info, sizeof(info));
        menu.AddItem(info, label, tier <= unlocked ? ITEMDRAW_DEFAULT : ITEMDRAW_DISABLED);
    }
    if (role == Role_Engineer && unlocked >= 1)
        menu.AddItem("free_sentry", "BATTLE ENGINEER FREE SENTRY BEACON | 45s cooldown");

    if (role == Role_Engineer)
    {
        char ammoLabel[96];
        Format(ammoLabel, sizeof(ammoLabel), "ENGINEER TEAM AMMO | free | %.0fs cooldown", g_cvEngineerTeamAmmoCooldown.FloatValue);
        menu.AddItem("team_ammo", ammoLabel);
    }

    if (role == Role_Engineer)
    {
        char dispenserLabel[96];
        Format(dispenserLabel, sizeof(dispenserLabel), "Deploy LEVEL 3 DISPENSER | free | %.0fs cooldown", g_cvDispenserCooldown.FloatValue);
        menu.AddItem("dispenser", dispenserLabel);
    }
    menu.ExitButton = true;
    menu.Display(client, MENU_TIME_FOREVER);
}

void UseSupportTier(int client, int tier)
{
    if (!IsValidClient(client))
        return;

    int role = GetClientRole(client);
    if (role == Role_None || g_iDoctrine[client] != Doctrine_Support)
        return;
    if (tier < 1 || tier > 4)
        return;

    int credits = g_iWarCredits[client][role];
    int unlocked = GetSupportTierForCredits(credits);
    if (tier > unlocked)
    {
        PrintToChat(client, "\x04[MW2]\x01 Tier %d is locked. You have %d War Credits; this tier needs %d.",
            tier, credits, GetSupportCreditThreshold(tier));
        return;
    }

    char perk[64], desc[160];
    GetSupportTierName(role, tier, perk, sizeof(perk));
    GetSupportTierDescription(role, tier, desc, sizeof(desc));
    PrintToChat(client, "\x04[MW2]\x01 %s: %s", perk, desc);
    if (tier == 4 || (role == Role_Engineer && tier == 3))
    {
        if (!IsPlayerAlive(client))
        {
            PrintToChat(client, "\x04[MW2]\x01 You must be alive to activate this Support ability.");
            return;
        }
        if (tier == 4)
            ActivateSupportUltimate(client, role);
        else
            ActivateEngineerSelfSupply(client);
    }
    else
        PrintToChat(client, "\x04[MW2]\x01 This tier is passive and is applied automatically.");
}

public int MenuHandler_Perks(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client))
    {
        char info[24];
        menu.GetItem(item, info, sizeof(info));
        if (StrEqual(info, "team_ammo", false))
            RefillEngineerTeamAmmo(client);
        else if (StrEqual(info, "dispenser", false))
            DeployEngineerDispenser(client);
        else if (StrEqual(info, "free_sentry", false))
            ActivateEngineerFreeSentry(client);
        else
            UseSupportTier(client, StringToInt(info));
    }
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

// -----------------------------------------------------------------------------
// Help guide: one command page + two pages for each of eight roles.
// -----------------------------------------------------------------------------

void ShowHelpPage(int client, int page)
{
    if (!IsValidClient(client))
        return;
    const int pageCount = 17;
    if (page < 0) page = 0;
    if (page >= pageCount) page = pageCount - 1;

    Menu menu = new Menu(MenuHandler_Help);
    char title[160];
    if (page == 0)
        Format(title, sizeof(title), "QUICK START & COMMANDS\nCommands | Page 1/%d", pageCount);
    else
    {
        int role = (page - 1) / 2 + 1;
        bool support = ((page - 1) % 2) == 1;
        char roleName[48], tree[48];
        GetRoleName(role, roleName, sizeof(roleName));
        GetSupportTreeName(role, tree, sizeof(tree));
        Format(title, sizeof(title), "%s - %s\nPage %d/%d", roleName, support ? tree : "Conventional", page + 1, pageCount);
    }
    menu.SetTitle(title);

    if (page == 0)
    {
        menu.AddItem("INFO", "!ks - open the shared doctrine menu: Conventional rewards or Support perks.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "!ks 1-4 - use a Conventional reward or inspect/activate a Support tier.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Engineer only: !ks ammo or !ammo - free team reserve ammo (60-second cooldown).", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "!ks dispenser - Engineer: deploy your Level 3 dispenser (also listed in the !ks menu).", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "B - open the standard CS:S buy menu; native buy-zone and buy-time rules apply.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Scout War Machine: while armed, aim and hold M1. Five explosive shells, 0.65-second cooldown.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Allied Level 3 sentry: hit it with bullets or your knife to repair it and restore shells/rockets for free.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "!help or !kshelp - open this guide.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "!class detects your role from your current CS:S skin; !doctrine changes doctrine.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "!loadout shows your current role, doctrine, progress and reward stock.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Targeted killstreaks: choose A/B on detected de_ bombsites; other maps use your crosshair.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "After all 4 rewards are reached, progress resets for another cycle. Death removes half of current-life kills in the active cycle; earned stock remains.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Weapons, pickups, buying rules and cash are controlled by native CS:S.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Managed reinforcements last 180 seconds and survive round transitions; map changes clean them up.", ITEMDRAW_DISABLED);
        menu.AddItem("INFO", "Diagnostics: !mw2_botdiag | optional NPC extension: !mw2_npcdiag", ITEMDRAW_DISABLED);
    }
    else
    {
        int role = (page - 1) / 2 + 1;
        bool support = ((page - 1) % 2) == 1;
        for (int index = 0; index < 4; index++)
        {
            char name[80], desc[160], label[240], info[8];
            if (!support)
            {
                GetConventionalRewardName(role, index, name, sizeof(name));
                GetConventionalRewardDescription(role, index, desc, sizeof(desc));
                Format(label, sizeof(label), "%d kills - %s: %s", GetKillThreshold(index), name, desc);
            }
            else
            {
                GetSupportTierName(role, index + 1, name, sizeof(name));
                GetSupportTierDescription(role, index + 1, desc, sizeof(desc));
                Format(label, sizeof(label), "Tier %d - %d credits: %s - %s", index + 1, GetSupportCreditThreshold(index + 1), name, desc);
            }
            IntToString(index, info, sizeof(info));
            menu.AddItem("INFO", label, ITEMDRAW_DISABLED);
        }
    }

    if (page > 0)
    {
        char info[8], label[96];
        IntToString(page - 1, info, sizeof(info));
        if (page == 1)
            strcopy(label, sizeof(label), "Previous: Commands");
        else
        {
            int role = (page - 1) / 2 + 1;
            if (((page - 1) % 2) == 1)
            {
                char roleName[48];
                GetRoleName(role, roleName, sizeof(roleName));
                Format(label, sizeof(label), "Previous: %s Conventional", roleName);
            }
            else
            {
                int previousRole = role - 1;
                char previousName[48], previousTree[48];
                GetRoleName(previousRole, previousName, sizeof(previousName));
                GetSupportTreeName(previousRole, previousTree, sizeof(previousTree));
                Format(label, sizeof(label), "Previous: %s %s", previousName, previousTree);
            }
        }
        menu.AddItem(info, label);
    }
    if (page < pageCount - 1)
    {
        char info[8], label[96];
        IntToString(page + 1, info, sizeof(info));
        if (page == 0)
            strcopy(label, sizeof(label), "Next: Soldier Conventional");
        else
        {
            int role = (page - 1) / 2 + 1;
            if (((page - 1) % 2) == 0)
            {
                char roleName[48], tree[48];
                GetRoleName(role, roleName, sizeof(roleName));
                GetSupportTreeName(role, tree, sizeof(tree));
                Format(label, sizeof(label), "Next: %s %s", roleName, tree);
            }
            else
            {
                int nextRole = role + 1;
                char nextName[48];
                GetRoleName(nextRole, nextName, sizeof(nextName));
                Format(label, sizeof(label), "Next: %s Conventional", nextName);
            }
        }
        menu.AddItem(info, label);
    }

    menu.ExitButton = true;
    menu.Display(client, MENU_TIME_FOREVER);
}

public int MenuHandler_Help(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client))
    {
        char info[8];
        menu.GetItem(item, info, sizeof(info));
        ShowHelpPage(client, StringToInt(info));
    }
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

bool GetCrosshairEnemy(int client, int &target)
{
    target = 0;
    if (!IsValidClient(client, true))
        return false;
    float eye[3], angles[3];
    GetClientEyePosition(client, eye);
    GetClientEyeAngles(client, angles);
    Handle trace = TR_TraceRayFilterEx(eye, angles, MASK_SHOT, RayType_Infinite, TraceFilter_Projectile, client);
    if (trace == INVALID_HANDLE)
        return false;
    int hit = TR_GetEntityIndex(trace);
    delete trace;
    if (hit >= 1 && hit <= MaxClients && IsValidClient(hit, true) && GetClientTeam(hit) != GetClientTeam(client))
    {
        target = hit;
        return true;
    }
    return false;
}

void ActivateHunterKiller(int client)
{
    int targetClient = 0;
    bool playerTarget = GetCrosshairEnemy(client, targetClient);
    float start[3], impact[3], direction[3];
    GetClientEyePosition(client, start);
    if (playerTarget)
        GetClientEyePosition(targetClient, impact);
    else if (!GetCrosshairGroundPoint(client, impact))
    {
        PrintToChat(client, "\x04[MW2]\x01 Aim at an enemy or visible ground surface before activating Hunter-Killer.");
        return;
    }

    MakeVectorFromPoints(start, impact, direction);
    float distance = GetVectorLength(direction);
    if (distance < 1.0)
        return;

    float damage = playerTarget ? 155.0 : 110.0;
    float radius = playerTarget ? 72.0 : 185.0;
    float angles[3];
    GetVectorAngles(direction, angles);
    int missile = -1;
    if (g_iRocketModelIndex > 0)
        missile = CreateManagedModelAsset(g_sRocketModel, Asset_Rocket, GetClientUserId(client),
            GetClientTeam(client), start, angles, 18.0, 5.0);

    if (missile > MaxClients && missile < MW2_MAX_ASSET_ENTS && IsValidEntity(missile))
    {
        SetPayloadData(missile, impact, direction, damage, radius, false);
        PrintToChatAll("\x04[MW2]\x03 %N\x01 launched a HUNTER-KILLER missile!", client);
    }
    else
    {
        // Keep gameplay working when the configured missile model is unavailable.
        int color[4] = {255, 166, 42, 255};
        if (g_iAPCTracerSprite > 0)
        {
            TE_SetupBeamPoints(start, impact, g_iAPCTracerSprite, 0, 0, 0,
                0.35, 5.0, 1.5, 0, 0.0, color, 0);
            TE_SendToAll(0.0);
        }
        float travel = distance / 1550.0;
        if (travel < 0.35) travel = 0.35;
        if (travel > 1.75) travel = 1.75;
        CreateTimer(travel, Timer_DelayedPayloadImpact,
            CreateDataPackForPayload(GetClientUserId(client), GetClientTeam(client), impact, damage, radius, false),
            TIMER_FLAG_NO_MAPCHANGE);
        PrintToChatAll("\x04[MW2]\x03 %N\x01 launched a HUNTER-KILLER strike (missile model unavailable).", client);
    }
}

bool FireWarMachineShell(int client)
{
    if (!IsValidClient(client, true) || GetClientRole(client) != Role_Scout
        || g_iDoctrine[client] != Doctrine_Conventional || g_iWarMachineAmmo[client] <= 0)
        return false;

    float now = GetGameTime();
    if (now < g_fWarMachineNextShot[client])
        return false;

    float target[3];
    if (!GetCrosshairGroundPoint(client, target))
    {
        // Do not flood chat while M1 is held at the skybox.
        g_fWarMachineNextShot[client] = now + 0.20;
        return false;
    }

    float start[3], angles[3], direction[3];
    GetClientEyePosition(client, start);
    MakeVectorFromPoints(start, target, direction);
    GetVectorAngles(direction, angles);
    int projectile = -1;
    if (g_iRocketModelIndex > 0)
        projectile = CreateManagedModelAsset(g_sRocketModel, Asset_Rocket, GetClientUserId(client),
            GetClientTeam(client), start, angles, 18.0, 5.0);
    if (projectile > MaxClients && projectile < MW2_MAX_ASSET_ENTS)
        SetPayloadData(projectile, target, direction, 105.0, 220.0, false);
    else
        CreateTimer(0.55, Timer_DelayedPayloadImpact,
            CreateDataPackForPayload(GetClientUserId(client), GetClientTeam(client), target, 105.0, 220.0, false), TIMER_FLAG_NO_MAPCHANGE);

    g_iWarMachineAmmo[client]--;
    g_fWarMachineNextShot[client] = now + 0.65;
    if (g_iWarMachineAmmo[client] > 0)
        PrintToChat(client, "\x04[MW2]\x01 War Machine fired! %d explosive shell(s) remain.", g_iWarMachineAmmo[client]);
    else
        PrintToChat(client, "\x04[MW2]\x01 War Machine depleted. Your normal primary fire is restored.");
    return true;
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon)
{
    if (!IsValidClient(client, true))
        return Plugin_Continue;

    // Phoenix tier 4 keeps the existing SMG rush and adds one extra mid-air jump.
    bool phoenixDoubleJump = GetClientRole(client) == Role_Scout
        && g_iDoctrine[client] == Doctrine_Support
        && GetSupportTierForCredits(g_iWarCredits[client][Role_Scout]) >= 4;
    bool onGround = (GetEntityFlags(client) & FL_ONGROUND) != 0;
    bool jumpHeld = (buttons & IN_JUMP) != 0;
    if (!phoenixDoubleJump)
    {
        g_bScoutDoubleJumpUsed[client] = false;
        g_bScoutJumpHeld[client] = jumpHeld;
    }
    else
    {
        if (onGround)
            g_bScoutDoubleJumpUsed[client] = false;
        if (!onGround && jumpHeld && !g_bScoutJumpHeld[client] && !g_bScoutDoubleJumpUsed[client])
        {
            float velocity[3];
            GetEntPropVector(client, Prop_Data, "m_vecVelocity", velocity);
            velocity[2] = 285.0;
            TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, velocity);
            g_bScoutDoubleJumpUsed[client] = true;
        }
        g_bScoutJumpHeld[client] = jumpHeld;
    }

    // While armed, primary-fire becomes the War Machine trigger. Holding M1
    // fires on the 0.65-second cooldown and temporarily replaces gunfire.
    if (g_iWarMachineAmmo[client] > 0 && GetClientRole(client) == Role_Scout
        && g_iDoctrine[client] == Doctrine_Conventional && (buttons & IN_ATTACK) != 0)
    {
        buttons &= ~IN_ATTACK;
        FireWarMachineShell(client);
    }
    return Plugin_Continue;
}

// -----------------------------------------------------------------------------
// Progression, rewards and support abilities
// -----------------------------------------------------------------------------

void UseKillstreak(int client, int slot, const char[] targetArg)
{
    int role = GetClientRole(client);
    if (!IsValidClient(client, true) || role == Role_None || g_iDoctrine[client] != Doctrine_Conventional)
        return;
    if (slot < 0 || slot >= REWARD_SLOTS)
        return;
    if (g_iRewardStock[client][role][slot] <= 0)
    {
        PrintToChat(client, "\x04[MW2]\x01 You do not have that reward in stock.");
        return;
    }

    if (IsReinforcementReward(role, slot))
    {
        if (role == Role_Scout || role == Role_Demoman)
            StartHL2NPCReinforcementCall(client, role, slot);
        else
            StartManagedReinforcementCall(client, role, slot, GetReinforcementCount(role));
        return;
    }

    if (IsTargetReward(role, slot))
    {
        if (targetArg[0] != '\0')
        {
            if (StrEqual(targetArg, "a", false) || StrEqual(targetArg, "sitea", false))
            {
                if (g_bBombSiteValid[0])
                    ExecuteKillstreakAtPoint(client, slot, g_vBombSite[0]);
                else
                    PrintToChat(client, "\x04[MW2]\x01 No bombsite A was detected. Use !ks %d without a target to choose a valid point.", slot + 1);
                return;
            }
            if (StrEqual(targetArg, "b", false) || StrEqual(targetArg, "siteb", false))
            {
                if (g_bBombSiteValid[1])
                    ExecuteKillstreakAtPoint(client, slot, g_vBombSite[1]);
                else
                    PrintToChat(client, "\x04[MW2]\x01 No bombsite B was detected.");
                return;
            }
            if (StrEqual(targetArg, "aim", false) || StrEqual(targetArg, "crosshair", false))
            {
                float point[3];
                if (GetCrosshairGroundPoint(client, point))
                    ExecuteKillstreakAtPoint(client, slot, point);
                else
                    PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground surface within range.");
                return;
            }
        }
        OpenTargetMenu(client, slot);
        return;
    }

    g_iRewardStock[client][role][slot]--;
    ExecuteNonTargetReward(client, role, slot);
}

void OpenTargetMenu(int client, int slot)
{
    g_iPendingRewardSlot[client] = slot;
    if (g_iBombSiteCount > 0)
    {
        Menu menu = new Menu(MenuHandler_Target);
        menu.SetTitle("SELECT STRIKE DEPLOYMENT SITE");
        for (int i = 0; i < BOMBSITE_COUNT; i++)
        {
            if (!g_bBombSiteValid[i])
                continue;
            char info[8], label[96];
            IntToString(i, info, sizeof(info));
            Format(label, sizeof(label), "%s - deploy strike here", g_sBombSiteName[i]);
            menu.AddItem(info, label);
        }
        menu.AddItem("aim", "Use crosshair ground point instead");
        menu.ExitButton = true;
        menu.Display(client, MENU_TIME_FOREVER);
    }
    else
    {
        float point[3];
        if (GetCrosshairGroundPoint(client, point))
            ExecuteKillstreakAtPoint(client, slot, point);
        else
            PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground surface within range, then use !ks %d again.", slot + 1);
    }
}

public int MenuHandler_Target(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client, true))
    {
        char info[16];
        menu.GetItem(item, info, sizeof(info));
        int slot = g_iPendingRewardSlot[client];
        if (StrEqual(info, "aim", false))
        {
            float point[3];
            if (GetCrosshairGroundPoint(client, point))
                ExecuteKillstreakAtPoint(client, slot, point);
            else
                PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground surface within range.");
        }
        else
        {
            int site = StringToInt(info);
            if (site >= 0 && site < BOMBSITE_COUNT && g_bBombSiteValid[site])
                ExecuteKillstreakAtPoint(client, slot, g_vBombSite[site]);
        }
    }
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

void ExecuteKillstreakAtPoint(int client, int slot, const float point[3])
{
    int role = GetClientRole(client);
    if (role == Role_None || g_iRewardStock[client][role][slot] <= 0)
        return;
    g_iRewardStock[client][role][slot]--;

    char reward[80];
    GetConventionalRewardName(role, slot, reward, sizeof(reward));

    // Vehicles and aircraft announce themselves after their visual/scripted
    // deployment has actually been started. Failed deployment refunds stock.
    if (role == Role_Soldier && slot == 0)
    {
        if (!StartAPCConvoy(client, point, false))
            g_iRewardStock[client][role][slot]++;
        return;
    }
    if (role == Role_Sniper && slot == 0)
    {
        LaunchHunterKillerAtPoint(client, point, 155.0, 300.0);
        return;
    }
    if (role == Role_Sniper && slot == 2)
    {
        if (!StartStationaryAPCSentry(client, point, true))
            g_iRewardStock[client][role][slot]++;
        return;
    }
    if (role == Role_Demoman && slot == 2)
    {
        if (!StartAPCConvoy(client, point, false))
            g_iRewardStock[client][role][slot]++;
        return;
    }
    if (role == Role_Engineer && slot == 0)
    {
        if (!StartStationaryAPCSentry(client, point, false))
            g_iRewardStock[client][role][slot]++;
        return;
    }
    if (role == Role_Medic && slot == 0)
    {
        if (!CreateManagedZone(ZONE_HEALING, GetClientUserId(client), GetClientTeam(client), point, 430.0, 10.0))
            g_iRewardStock[client][role][slot]++;
        else
            PrintToChatAll("\x04[MW2]\x03 %N\x01 deployed a MEDICAL FIELD! Teammates inside recover health and armor.", client);
        return;
    }
    if (role == Role_Pyro && slot == 0)
    {
        if (!CreateManagedZone(ZONE_INCENDIARY, GetClientUserId(client), GetClientTeam(client), point, 360.0, 10.0))
            g_iRewardStock[client][role][slot]++;
        else
            PrintToChatAll("\x04[MW2]\x03 %N\x01 dropped an INCENDIARY CANISTER! Clear the burning area.", client);
        return;
    }
    if (role == Role_Soldier && slot == 2)
    {
        StartAirAttack(client, point, AirAttack_StrafingRun, true);
        return;
    }
    if ((role == Role_Soldier && slot == 1) || (role == Role_Sniper && slot == 1))
    {
        StartAirAttack(client, point, AirAttack_HarrierRockets, false,
            role == Role_Sniper ? 5 : 4, role == Role_Sniper ? 105.0 : 78.0, role == Role_Sniper ? 185.0 : 210.0);
        return;
    }
    if (role == Role_Pyro && slot == 1)
    {
        StartAirAttack(client, point, AirAttack_IncendiaryBombs, true, 12, 72.0, 320.0);
        return;
    }
    if (role == Role_Heavy && slot == 0)
    {
        StartAirAttack(client, point, AirAttack_Suppressive, true, 0, 0.0, 0.0);
        return;
    }
    if (role == Role_Heavy && slot == 2)
    {
        StartAirAttack(client, point, AirAttack_MixedAssault, false, 18, 108.0, 330.0);
        return;
    }
    if (role == Role_Demoman && slot == 0)
    {
        StartAirAttack(client, point, AirAttack_BomberGrenades, true, 18, 90.0, 320.0);
        return;
    }
    if (role == Role_Demoman && slot == 1)
    {
        StartAirAttack(client, point, AirAttack_MixedAssault, false, 18, 112.0, 340.0);
        return;
    }
    PrintToChatAll("\x04[MW2]\x03 %N\x01 called in %s!", client, reward);
    float radius = g_cvStrikeRadius.FloatValue;
    float damage = g_cvStrikeDamage.FloatValue;
    if (slot == 3)
    {
        radius *= 1.20;
        damage *= 1.30;
    }
    ApplyBlastAtPoint(client, point, radius, damage, true);
}

bool GiveTacticalC4ToClient(int client)
{
    if (!IsValidClient(client, true) || GetClientTeam(client) != TEAM_T
        || !g_bTacticalC4ActiveThisRound || g_bTacticalC4Issued[client])
        return false;

    int existing = GetPlayerWeaponSlot(client, 4);
    if (existing > MaxClients && IsValidEntity(existing))
    {
        g_bTacticalC4Issued[client] = true;
        return false;
    }

    int bomb = GivePlayerItem(client, "weapon_c4");
    if (bomb <= MaxClients || !IsValidEntity(bomb))
        return false;

    g_bTacticalC4Issued[client] = true;
    return true;
}

public Action Timer_GiveTacticalC4(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);
    if (IsValidClient(client, true))
        GiveTacticalC4ToClient(client);
    return Plugin_Stop;
}

int GrantBombsToTerrorists()
{
    g_bTacticalC4ActiveThisRound = true;
    int recipients = 0;
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsClientInGame(target) || GetClientTeam(target) != TEAM_T)
            continue;

        int existing = GetPlayerWeaponSlot(target, 4);
        if (existing > MaxClients && IsValidEntity(existing))
        {
            g_bTacticalC4Issued[target] = true;
            recipients++;
        }
        else if (IsPlayerAlive(target))
        {
            if (GiveTacticalC4ToClient(target))
                recipients++;
        }
        else
        {
            // Dead Terrorists receive their C4 on their next spawn this round.
            recipients++;
        }
    }
    return recipients;
}

int StripCTPrimaryAmmo()
{
    int affected = 0;
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsValidClient(target, true) || GetClientTeam(target) != TEAM_CT)
            continue;
        int primary = GetPlayerWeaponSlot(target, 0);
        if (primary > MaxClients && IsValidEntity(primary))
        {
            if (HasEntProp(primary, Prop_Send, "m_iClip1"))
                SetEntProp(primary, Prop_Send, "m_iClip1", 0);
            if (HasEntProp(primary, Prop_Send, "m_iPrimaryAmmoType"))
            {
                int ammoType = GetEntProp(primary, Prop_Send, "m_iPrimaryAmmoType");
                if (ammoType >= 0 && HasEntProp(target, Prop_Send, "m_iAmmo"))
                    SetEntProp(target, Prop_Send, "m_iAmmo", 0, 4, ammoType);
            }
            affected++;
        }
    }
    return affected;
}

void SetClientInvisible(int client, bool invisible)
{
    if (!IsValidClient(client))
        return;

    int alpha = invisible ? 0 : 255;
    SetEntityRenderMode(client, invisible ? RENDER_TRANSCOLOR : RENDER_NORMAL);
    SetEntityRenderColor(client, 255, 255, 255, alpha);

    // Hide the attached weapon models too, otherwise the invisible player can
    // still be tracked by their floating rifle/pistol. Restore their normal alpha
    // when the three-second effect ends.
    for (int slot = 0; slot <= 4; slot++)
    {
        int weapon = GetPlayerWeaponSlot(client, slot);
        if (weapon <= MaxClients || !IsValidEntity(weapon))
            continue;
        SetEntityRenderMode(weapon, invisible ? RENDER_TRANSCOLOR : RENDER_NORMAL);
        SetEntityRenderColor(weapon, 255, 255, 255, alpha);
    }
}

void ExecuteNonTargetReward(int client, int role, int slot)
{
    char reward[80];
    GetConventionalRewardName(role, slot, reward, sizeof(reward));
    PrintToChatAll("\x04[MW2]\x03 %N\x01 activated %s!", client, reward);

    if (role == Role_Pyro && slot == 2)
    {
        float origin[3];
        GetClientAbsOrigin(client, origin);
        SetEntityHealth(client, MinInt(GetClientHealth(client) + 35, 150));
        SetArmorValue(client, 100);
        g_fSpeedBuffUntil[client] = GetGameTime() + 9.0;
        g_fDamageBoostUntil[client] = GetGameTime() + 9.0;
        IgniteEnemiesInRadius(client, origin, 245.0, 6.0);
        PrintToChat(client, "\x04[MW2]\x01 Inferno Rage: self-repair, full armor, enhanced damage and a 9-second speed surge.");
    }
    else if (role == Role_Medic && slot == 1)
    {
        GrantTeamStim(client);
    }
    else if (role == Role_Medic && slot == 2)
    {
        GrantTeamOverheal(client, 45, 950.0);
    }
    else if (role == Role_Heavy && slot == 1)
    {
        int team = GetClientTeam(client);
        int recipients = 0;
        for (int ally = 1; ally <= MaxClients; ally++)
        {
            if (!IsValidClient(ally) || GetClientTeam(ally) != team)
                continue;

            g_bHeavyArmorCacheActive[ally] = true;
            if (IsPlayerAlive(ally))
            {
                SetArmorValue(ally, 100);
                SetEntityHealth(ally, MinInt(GetClientHealth(ally) + 20, 150));
            }
            PrintToChat(ally, "\x04[MW2]\x01 Heavy Armor Cache: full armor and 25% damage reduction until your next death.");
            recipients++;
        }
        PrintToChat(client, "\x04[MW2]\x01 Heavy Armor Cache applied to your whole team (%d player(s)).", recipients);
    }
    else if (role == Role_Engineer && slot == 2)
    {
        ActivateEmergencyRecall(client);
    }
    else if (role == Role_Engineer && slot == 1)
    {
        g_fInvisibilityUntil[client] = GetGameTime() + 3.0;
        SetClientInvisible(client, true);
        PrintToChat(client, "\x04[MW2]\x01 Tactical Invisibility active for 3 seconds.");
    }
    else if (role == Role_Scout && slot == 0)
    {
        int granted = GrantBombsToTerrorists();
        PrintToChatAll("\x04[MW2]\x03 %N\x01 distributed C4 to %d Terrorist(s).", client, granted);
    }
    else if (role == Role_Scout && slot == 1)
    {
        g_iWarMachineAmmo[client] = 5;
        g_fWarMachineNextShot[client] = 0.0;
        PrintToChat(client, "\x04[MW2]\x01 WAR MACHINE armed: five explosive shells. Aim and hold M1 to fire; 0.65-second cycling cooldown.");
    }
    else if (role == Role_Scout && slot == 2)
    {
        int affected = StripCTPrimaryAmmo();
        PrintToChatAll("\x04[MW2]\x03 %N\x01 triggered PRIMARY AMMO BLACKOUT! %d CT player(s) lost primary ammunition.", client, affected);
    }
    else if (role == Role_Demoman)
    {
        GiveGrenade(client, "weapon_hegrenade", 2);
        g_fSpeedBuffUntil[client] = GetGameTime() + 7.0;
    }
    else
    {
        SetEntityHealth(client, MinInt(GetClientHealth(client) + 30, 150));
        SetArmorValue(client, 100);
        g_fSpeedBuffUntil[client] = GetGameTime() + 6.0;
    }
}

void AwardConventionalKill(int client)
{
    int role = GetClientRole(client);
    if (role == Role_None || g_iDoctrine[client] != Doctrine_Conventional)
        return;

    float previousProgress = g_fKillProgress[client];
    g_iLifeKillCount[client]++;
    g_fKillProgress[client] += 1.0;
    bool completedCycle = true;

    for (int slot = 0; slot < REWARD_SLOTS; slot++)
    {
        float threshold = float(GetKillThreshold(slot));
        if (previousProgress < threshold && g_fKillProgress[client] >= threshold)
        {
            char reward[80];
            GetConventionalRewardName(role, slot, reward, sizeof(reward));
            if (g_iRewardStock[client][role][slot] < 3)
            {
                g_iRewardStock[client][role][slot]++;
                PrintToChat(client, "\x04[MW2]\x01 Killstreak unlocked: %s (%d/3 stock). Use !ks to activate it.", reward, g_iRewardStock[client][role][slot]);
            }
            else
            {
                PrintToChat(client, "\x04[MW2]\x01 %s threshold reached, but its stock is already full (3/3).", reward);
            }
        }
        if (g_fKillProgress[client] < threshold)
            completedCycle = false;
    }

    if (completedCycle)
    {
        // The fourth/highest configured threshold completes one full reward
        // cycle. Preserve earned reward stock, but start progress afresh.
        g_fKillProgress[client] = 0.0;
        // Kills from the completed cycle are no longer pending death-penalty
        // progress; only kills in the new cycle count against the next one.
        g_iLifeKillCount[client] = 0;
        PrintToChat(client, "\x04[MW2]\x01 FULL KILLSTREAK CYCLE COMPLETE! Progress reset. Your earned reward stock is preserved; start the next cycle!");
    }

    char progress[16];
    FormatKillProgress(g_fKillProgress[client], progress, sizeof(progress));
    PrintToChat(client, "\x04[MW2]\x01 Killstreak progress: %s kills. Progress resets after all 4 rewards are reached; death removes half of this life's current-cycle kills.", progress);
}

void AwardWarCredits(int client, int amount)
{
    if (!IsValidClient(client) || amount <= 0)
        return;
    int role = GetClientRole(client);
    if (role == Role_None || g_iDoctrine[client] != Doctrine_Support)
        return;

    int oldTier = GetSupportTierForCredits(g_iWarCredits[client][role]);
    g_iWarCredits[client][role] += amount;
    int newTier = GetSupportTierForCredits(g_iWarCredits[client][role]);
    if (newTier > oldTier)
    {
        char perk[64];
        GetSupportTierName(role, newTier, perk, sizeof(perk));
        PrintToChat(client, "\x04[MW2]\x01 Support Tier %d unlocked: %s! Use !perks to review it.", newTier, perk);
    }
    else
    {
        PrintToChat(client, "\x04[MW2]\x01 +%d War Credit(s). Total: %d.", amount, g_iWarCredits[client][role]);
    }
}

void ActivateEngineerFreeSentry(int client)
{
    if (!IsValidClient(client, true) || GetClientRole(client) != Role_Engineer
        || g_iDoctrine[client] != Doctrine_Support
        || GetSupportTierForCredits(g_iWarCredits[client][Role_Engineer]) < 1)
        return;
    float now = GetGameTime();
    if (now < g_fSupportCooldown[client])
    {
        PrintToChat(client, "\x04[MW2]\x01 Engineer ability cooling down: %.0f seconds.", g_fSupportCooldown[client] - now);
        return;
    }
    float point[3];
    if (!GetCrosshairGroundPoint(client, point))
    {
        PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground surface to deploy the free sentry beacon.");
        return;
    }
    if (StartStationaryAPCSentry(client, point, false))
    {
        g_fSupportCooldown[client] = now + SUPPORT_COOLDOWN;
        PrintToChatAll("\x04[MW2]\x03 %N\x01 deployed a free Battle Engineer sentry beacon!", client);
    }
}

void ActivateEngineerSelfSupply(int client)
{
    float now = GetGameTime();
    if (now < g_fSupportCooldown[client])
    {
        PrintToChat(client, "\x04[MW2]\x01 Support ability cooling down: %.0f seconds.", g_fSupportCooldown[client] - now);
        return;
    }
    if (!IsPlayerAlive(client))
    {
        PrintToChat(client, "\x04[MW2]\x01 You must be alive to use Portable Supply.");        return;
    }

    g_fSupportCooldown[client] = now + SUPPORT_COOLDOWN;
    RefillTeamSupply(client);

}

void ActivateSupportUltimate(int client, int role)
{
    float now = GetGameTime();
    if (now < g_fSupportCooldown[client])
    {
        PrintToChat(client, "\x04[MW2]\x01 Support ability cooling down: %.0f seconds.", g_fSupportCooldown[client] - now);
        return;
    }
    if (!IsPlayerAlive(client))
    {
        PrintToChat(client, "\x04[MW2]\x01 You must be alive to activate this ability.");
        return;
    }

    // Every Scout Support movement effect is SMG-dependent. Reject the active
    // Adrenaline Rush before starting its cooldown if the player has another
    // weapon equipped; the passive timer also removes the speed bonus off-SMG.
    if (role == Role_Heavy || role == Role_Demoman || role == Role_Sniper)
    {
        OpenSupportAPCTargetMenu(client);
        return;
    }
    if (role == Role_Scout)
    {
        char activeWeapon[32];
        GetClientWeapon(client, activeWeapon, sizeof(activeWeapon));
        if (!IsSMGWeapon(activeWeapon))
        {
            PrintToChat(client, "\x04[MW2]\x01 Adrenaline Rush requires an SMG in your hands. Switch to an SMG and try again.");
            return;
        }
    }

    if (role == Role_Engineer)
    {
        OpenSupportAPCTargetMenu(client);
        return;
    }
    g_fSupportCooldown[client] = now + SUPPORT_COOLDOWN;
    switch (role)
    {
        case Role_Soldier:
        {
            int remaining = g_iHERemaining[client];
            int maxGrenades = g_cvTrolldierGrenades.IntValue;
            g_iHERemaining[client] = MinInt(maxGrenades, remaining + 1);
            SetClientHEAmmo(client, g_iHERemaining[client]);
            PrintToChat(client, "\x04[MW2]\x01 Trolldier resupply: %d HE grenade(s) remain.", g_iHERemaining[client]);
        }
        case Role_Pyro:
        {
            float point[3];
            if (!GetCrosshairGroundPoint(client, point))
            {
                g_fSupportCooldown[client] = now;
                PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground surface to place the flame pulse.");
                return;
            }
            if (!CreateManagedZone(ZONE_INCENDIARY, GetClientUserId(client), GetClientTeam(client), point, 245.0, 5.0))
            {
                g_fSupportCooldown[client] = now;
                PrintToChat(client, "\x04[MW2]\x01 No free zone slots. Try again shortly.");
                return;
            }
            PrintToChatAll("\x04[MW2]\x03 %N\x01 triggered a PYBRO FLAME ZONE!", client);
        }
        case Role_Sniper:
        {
            ActivateTeamVSAT(client, 10.0);
        }
        case Role_Medic:
        {
            GrantTeamOverheal(client, 38, 950.0);
        }
        case Role_Heavy:
        {
            g_fSpeedBuffUntil[client] = now + 10.0;
            PrintToChat(client, "\x04[MW2]\x01 Explosive Volley active for 10 seconds.");
        }
        case Role_Demoman:
        {
            g_fSpeedBuffUntil[client] = now + 7.0;
            PrintToChat(client, "\x04[MW2]\x01 Demolition Charge: movement boost active for 7 seconds.");
        }
        case Role_Engineer:
        {
            PrintToChat(client, "\x04[MW2]\x01 APC target menu was already opened.");
        }
        case Role_Scout:
        {
            g_fSpeedBuffUntil[client] = now + 8.0;
            g_fScoutRageUntil[client] = now + 8.0;
            PrintToChat(client, "\x04[MW2]\x01 ADRENALINE RUSH: +25% SMG speed, infinite-feeling clip/reserve refill and recoil/accuracy suppression for 8 seconds.");
        }
    }
}

void ShowLoadout(int client)
{
    int role = GetClientRole(client);
    if (role == Role_None)
    {
        PrintToChat(client, "\x04[MW2]\x01 No role selected. Use !class.");
        return;
    }
    char roleName[48], doctrineName[32], tree[48];
    GetRoleName(role, roleName, sizeof(roleName));
    GetDoctrineName(g_iDoctrine[client], doctrineName, sizeof(doctrineName));
    GetSupportTreeName(role, tree, sizeof(tree));
    PrintToChat(client, "\x04[MW2]\x01 Role: %s | Doctrine: %s (%s)", roleName, doctrineName, tree);
    if (g_iDoctrine[client] == Doctrine_Conventional)
    {
        char progress[16];
        FormatKillProgress(g_fKillProgress[client], progress, sizeof(progress));
        PrintToChat(client, "\x04[MW2]\x01 Killstreak progress: %s kills", progress);
        for (int slot = 0; slot < REWARD_SLOTS; slot++)
        {
            char reward[64];
            GetConventionalRewardName(role, slot, reward, sizeof(reward));
            PrintToChat(client, "\x04[MW2]\x01 %d. %s - %d stock (unlocks at %d kills)", slot + 1, reward, g_iRewardStock[client][role][slot], GetKillThreshold(slot));
        }
    }
    else if (g_iDoctrine[client] == Doctrine_Support)
    {
        PrintToChat(client, "\x04[MW2]\x01 War Credits: %d | Support Tier: %d/4", g_iWarCredits[client][role], GetSupportTierForCredits(g_iWarCredits[client][role]));
    }
    else
        PrintToChat(client, "\x04[MW2]\x01 Choose a doctrine with !doctrine.");
}

// -----------------------------------------------------------------------------
// Loadouts and support passives
// -----------------------------------------------------------------------------

public void Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    if (!IsDoctrineEnabled())
        return;
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client))
        return;

    // A new life starts here; the persistent streak total is intentionally kept.
    g_iLifeKillCount[client] = 0;

    if (g_bTacticalC4ActiveThisRound && GetClientTeam(client) == TEAM_T && !g_bTacticalC4Issued[client])
        CreateTimer(0.10, Timer_GiveTacticalC4, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);

    if (SetHL2NPCPlayerTargetName(client))
        RefreshManagedHL2NPCRelationships();

    if (g_bManagedBot[client])
    {
        // Managed bots may be spawned immediately during a live round or by
        // the normal CS:S round lifecycle. Queue one loadout for each spawn.
        QueueManagedBotLoadout(client);
        return;
    }
    // Humans and ordinary CS:S bots both receive a role from their current
    // CT/T player model. Bots default to Conventional because they cannot
    // interact with the doctrine menu; managed reinforcements use their
    // explicitly assigned role/model path above.
    CreateTimer(0.15, Timer_StoreTeamSpawn, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
    CreateTimer(g_cvLoadoutDelay.FloatValue, Timer_ApplyLoadout, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_StoreTeamSpawn(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);
    if (!IsValidClient(client, true))
        return Plugin_Stop;
    int team = GetClientTeam(client);
    if (team == TEAM_CT || team == TEAM_T)
    {
        GetClientAbsOrigin(client, g_vRecentTeamSpawn[team]);
        g_bRecentTeamSpawnValid[team] = true;
    }
    return Plugin_Stop;
}

public Action Timer_ApplyLoadout(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);
    if (!IsValidClient(client, true) || !IsDoctrineEnabled())
        return Plugin_Stop;

    bool pendingAgentChanged = false;
    if (g_bPendingAgentModel[client])
    {
        if (!IsModelPrecached(g_sPendingAgentModel[client]))
            PrecacheModel(g_sPendingAgentModel[client], true);
        SetEntityModel(client, g_sPendingAgentModel[client]);
        g_bPendingAgentModel[client] = false;
        g_sPendingAgentModel[client][0] = '\0';
        pendingAgentChanged = true;
    }
    if (g_cvSkinAutoAssign.BoolValue)
        AssignRoleFromPlayerSkin(client, pendingAgentChanged);
    if (GetClientRole(client) == Role_None)
    {
        if (IsFakeClient(client))
        {
            int team = GetClientTeam(client);
            if (team == TEAM_CT)
                g_iRole[client] = GetRandomInt(view_as<int>(Role_Soldier), view_as<int>(Role_Medic));
            else if (team == TEAM_T)
                g_iRole[client] = GetRandomInt(view_as<int>(Role_Heavy), view_as<int>(Role_Scout));
            else
                return Plugin_Stop;

            LogMessage("[CSS-MW2] Assigned fallback role %d to bot %N because its player model did not map to a role.", g_iRole[client], client);
        }
        else
        {
            ShowClassMenu(client);
            return Plugin_Stop;
        }
    }

    if (g_iDoctrine[client] == Doctrine_None)
    {
        if (IsFakeClient(client))
            g_iDoctrine[client] = Doctrine_Conventional;
        else
        {
            ShowDoctrineMenu(client);
            return Plugin_Stop;
        }
    }

    // Clear any movement multiplier left by a previous role/doctrine before
    // the Support timer reapplies the currently selected passive bonus.
    SetClientMoveMultiplier(client, 1.0);
    ApplyRoleLoadout(client);
    if (IsFakeClient(client))
    {
        g_fManagedBotNextKillstreak[client] = GetGameTime() + GetRandomFloat(5.0, 10.0);
    }
    ApplySpawnPassives(client);
    return Plugin_Stop;
}

bool IsPlayerWithinBuyWindow()
{
    if (g_fRoundStartGameTime <= 0.0)
        return false;
    float buyMinutes = (g_cvNativeBuyTime != null) ? g_cvNativeBuyTime.FloatValue : 1.5;
    return buyMinutes > 0.0 && GetGameTime() <= g_fRoundStartGameTime + buyMinutes * 60.0;
}

bool GetJoinClassModel(int team, int classIndex, char[] model, int maxlen)
{
    // CS:S team class indices: CT Urban/GSG9/SAS/GIGN; T Phoenix/Leet/Arctic/Guerilla.
    if (team == TEAM_CT)
    {
        switch (classIndex)
        {
            case 1: strcopy(model, maxlen, "models/player/ct_urban.mdl");
            case 2: strcopy(model, maxlen, "models/player/ct_gsg9.mdl");
            case 3: strcopy(model, maxlen, "models/player/ct_sas.mdl");
            case 4: strcopy(model, maxlen, "models/player/ct_gign.mdl");
            default: return false;
        }
        return true;
    }
    if (team == TEAM_T)
    {
        switch (classIndex)
        {
            case 1: strcopy(model, maxlen, "models/player/t_phoenix.mdl");
            case 2: strcopy(model, maxlen, "models/player/t_leet.mdl");
            case 3: strcopy(model, maxlen, "models/player/t_arctic.mdl");
            case 4: strcopy(model, maxlen, "models/player/t_guerilla.mdl");
            default: return false;
        }
        return true;
    }
    return false;
}

public Action Command_JoinClass(int client, const char[] command, int args)
{
    if (!IsValidClient(client) || !IsPlayerAlive(client))
        return Plugin_Continue;
    if (!IsPlayerWithinBuyWindow())
    {
        PrintToChat(client, "\x04[MW2]\x01 Agent selection is only available during buying time. Your current agent remains active this round.");
        return Plugin_Handled;
    }
    if (args < 1)
        return Plugin_Continue;

    char classArg[8], model[PLATFORM_MAX_PATH];
    GetCmdArg(1, classArg, sizeof(classArg));
    if (!GetJoinClassModel(GetClientTeam(client), StringToInt(classArg), model, sizeof(model)))
        return Plugin_Continue;

    strcopy(g_sPendingAgentModel[client], sizeof(g_sPendingAgentModel[]), model);
    g_bPendingAgentModel[client] = true;
    PrintToChat(client, "\x04[MW2]\x01 Agent change queued for next round. You do NOT need to kill yourself or respawn manually.");
    return Plugin_Handled;
}

public Action Command_BlockBuytimeSuicide(int client, const char[] command, int args)
{
    if (IsValidClient(client, true) && IsPlayerWithinBuyWindow())
    {
        PrintToChat(client, "\x04[MW2]\x01 Suicide is disabled during buying time. Agent changes apply safely next round.");
        return Plugin_Handled;
    }
    return Plugin_Continue;
}

void ApplyRoleLoadout(int client)
{
    if (!IsValidClient(client, true))
        return;

    // Role selection changes gameplay abilities only. Do not grant an
    // assault suit, defuse kit, firearm or grenade as a free class loadout.
    // CS:S supplies the normal knife and team starter pistol itself.
    g_iHERemaining[client] = 0;
}

void GiveGrenade(int client, const char[] classname, int count)
{
    if (count <= 0)
        return;
    int grenade = GivePlayerItem(client, classname);
    if (grenade <= MaxClients || !IsValidEntity(grenade))
        return;
    int ammoType = -1;
    if (HasEntProp(grenade, Prop_Send, "m_iPrimaryAmmoType"))
        ammoType = GetEntProp(grenade, Prop_Send, "m_iPrimaryAmmoType");
    if (ammoType >= 0 && HasEntProp(client, Prop_Send, "m_iAmmo"))
        SetEntProp(client, Prop_Send, "m_iAmmo", count, 4, ammoType);
}

void SetClientHEAmmo(int client, int count)
{
    int grenade = GetPlayerWeaponSlot(client, 3);
    if (grenade <= MaxClients || !IsValidEntity(grenade))
        return;
    if (!HasEntProp(grenade, Prop_Send, "m_iPrimaryAmmoType") || !HasEntProp(client, Prop_Send, "m_iAmmo"))
        return;
    int ammoType = GetEntProp(grenade, Prop_Send, "m_iPrimaryAmmoType");
    if (ammoType >= 0)
        SetEntProp(client, Prop_Send, "m_iAmmo", count, 4, ammoType);
}

void ApplySpawnPassives(int client)
{
    int role = GetClientRole(client);
    if (role == Role_None)
        return;

    if (g_bHeavyArmorCacheActive[client])
        SetArmorValue(client, 100);

    bool guerillaJuggernaut = g_iDoctrine[client] == Doctrine_Support
        && role == Role_Demoman
        && GetSupportTierForCredits(g_iWarCredits[client][role]) >= 3;
    SetClientMaximumHealth(client, guerillaJuggernaut ? 150 : 100);

    if (g_iDoctrine[client] == Doctrine_Support)
    {
        int credits = g_iWarCredits[client][role];
        int tier = GetSupportTierForCredits(credits);

        if ((role == Role_Soldier && tier >= 2) || (role == Role_Pyro && tier >= 3))
            SetEntityHealth(client, MinInt(GetClientHealth(client) + 25, 150));
        if ((role == Role_Soldier && tier >= 3) || (role == Role_Heavy && tier >= 1) || (role == Role_Engineer && tier >= 1))
            SetArmorValue(client, 100);
        if (role == Role_Engineer && tier >= 2)
            SetEntityHealth(client, MinInt(GetClientHealth(client) + 25, 150));
        if (guerillaJuggernaut)
            SetEntityHealth(client, 150);
        if (role == Role_Demoman && tier >= 1)
        {
            GiveGrenade(client, "weapon_hegrenade", 1);
            GiveGrenade(client, "weapon_flashbang", 2);
            GiveGrenade(client, "weapon_smokegrenade", 1);
        }
    }
}

void SetClientMaximumHealth(int client, int maximum)
{
    if (HasEntProp(client, Prop_Data, "m_iMaxHealth"))
        SetEntProp(client, Prop_Data, "m_iMaxHealth", maximum);
    if (HasEntProp(client, Prop_Send, "m_iMaxHealth"))
        SetEntProp(client, Prop_Send, "m_iMaxHealth", maximum);
}

void SetArmorValue(int client, int value)
{
    if (HasEntProp(client, Prop_Send, "m_ArmorValue"))
        SetEntProp(client, Prop_Send, "m_ArmorValue", value);
    if (HasEntProp(client, Prop_Send, "m_bHasHelmet"))
        SetEntProp(client, Prop_Send, "m_bHasHelmet", 1);
}

// -----------------------------------------------------------------------------
// Player events and combat hooks
// -----------------------------------------------------------------------------

public void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client))
        return;
    int team = event.GetInt("team");
    g_iLifeKillCount[client] = 0;
    if (team != TEAM_T)
        g_bTacticalC4Issued[client] = false;
    g_bHeavyArmorCacheActive[client] = false;
    SetHL2NPCPlayerTargetName(client);
    RefreshManagedHL2NPCRelationships();
    int role = g_iRole[client];
    if (role != Role_None && !RoleMatchesTeam(role, team))
    {
        g_iRole[client] = Role_None;
        g_iDoctrine[client] = Doctrine_None;
        g_fKillProgress[client] = 0;
        g_iHERemaining[client] = 0;
        g_iWarMachineAmmo[client] = 0;
        g_fDamageBoostUntil[client] = 0.0;
        g_fSpeedBuffUntil[client] = 0.0;
        g_fScoutRageUntil[client] = 0.0;
        g_fInvisibilityUntil[client] = 0.0;
        SetClientInvisible(client, false);
        g_bScoutDoubleJumpUsed[client] = false;
        g_bScoutJumpHeld[client] = false;
        SetClientMoveMultiplier(client, 1.0);
        PrintToChat(client, "\x04[MW2]\x01 Your team changed; select a standard skin for that team, then use !class.");
    }
}

public void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    if (IsValidClient(victim))
    {
        // Only kills earned since this player's latest spawn are penalized.
        // Progress carried from earlier lives, earned reward stock, Support War
        // Credits and unused War Machine shells remain untouched.
        int currentLifeKills = g_iLifeKillCount[victim];
        if (g_iDoctrine[victim] == Doctrine_Conventional && currentLifeKills > 0)
        {
            char previousProgress[16], remainingProgress[16];
            FormatKillProgress(g_fKillProgress[victim], previousProgress, sizeof(previousProgress));

            float lostProgress = float(currentLifeKills) * 0.5;
            if (lostProgress > g_fKillProgress[victim])
                lostProgress = g_fKillProgress[victim];
            g_fKillProgress[victim] -= lostProgress;

            FormatKillProgress(g_fKillProgress[victim], remainingProgress, sizeof(remainingProgress));
            PrintToChat(victim, "\x04[MW2]\x01 Death penalty: half of your %d current-life kills removed (%.1f progress; %s -> %s). Earlier progress and earned reward stock are preserved.",
                currentLifeKills, lostProgress, previousProgress, remainingProgress);
        }
        g_iLifeKillCount[victim] = 0;

        g_iHERemaining[victim] = 0;
        g_bHeavyArmorCacheActive[victim] = false;
        g_fDamageBoostUntil[victim] = 0.0;
        g_fSpeedBuffUntil[victim] = 0.0;
        g_fScoutRageUntil[victim] = 0.0;
        g_fInvisibilityUntil[victim] = 0.0;
        SetClientInvisible(victim, false);
        g_bScoutDoubleJumpUsed[victim] = false;
        g_bScoutJumpHeld[victim] = false;
        SetClientMoveMultiplier(victim, 1.0);
    }

    if (IsValidClient(attacker) && IsValidClient(victim) && attacker != victim
        && GetClientTeam(attacker) != GetClientTeam(victim))
    {
        // Ordinary bot_quota clients are real match participants too. The old
        // filter ignored their deaths unless they were our MW2R_ reinforcements,
        // so human players never earned progress by killing normal CS:S bots.
        AwardConventionalKill(attacker);
            AwardWarCredits(attacker, 1);
        AwardAssistCredits(victim, attacker);
    }
    ClearDamageForVictim(victim);
}

public Action Timer_ClearRoundEndingFlag(Handle timer)
{
    g_bRoundEnding = false;
    return Plugin_Stop;
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    g_bRoundEnding = false;
    g_bTacticalC4ActiveThisRound = false;
    for (int client = 1; client <= MaxClients; client++)
        g_bTacticalC4Issued[client] = false;
    g_fRoundStartGameTime = GetGameTime();
    // Progress carries through rounds. Show a one-time agent-change tip rather than opening the doctrine menu repeatedly.
    CreateTimer(1.0, Timer_ShowAgentChangeHint, _, TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_ShowAgentChangeHint(Handle timer)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client) || IsFakeClient(client) || g_bAgentHintShown[client])
            continue;
        PrintToChat(client, "\x04[MW2]\x01 Want a different role? Choose another agent/skin during buying time. The change applies next round without suicide.");
        g_bAgentHintShown[client] = true;
    }
    return Plugin_Stop;
}

public void Event_PlayerBlind(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client) || GetClientRole(client) != Role_Pyro
        || g_iDoctrine[client] != Doctrine_Support
        || GetSupportTierForCredits(g_iWarCredits[client][Role_Pyro]) < 2)
        return;

    if (HasEntProp(client, Prop_Send, "m_flFlashDuration"))
    {
        float duration = GetEntPropFloat(client, Prop_Send, "m_flFlashDuration");
        SetEntPropFloat(client, Prop_Send, "m_flFlashDuration", duration * 0.50);
    }
    if (HasEntProp(client, Prop_Send, "m_flFlashMaxAlpha"))
    {
        float alpha = GetEntPropFloat(client, Prop_Send, "m_flFlashMaxAlpha");
        SetEntPropFloat(client, Prop_Send, "m_flFlashMaxAlpha", alpha * 0.65);
    }
}

void ClearDamageForVictim(int victim)
{
    if (victim < 1 || victim > MaxClients)
        return;
    g_fDamageTotal[victim] = 0.0;
    for (int attacker = 1; attacker <= MaxClients; attacker++)
        g_fDamageByAttacker[attacker][victim] = 0.0;
}

void AwardAssistCredits(int victim, int killer)
{
    float threshold = g_cvAssistDamage.FloatValue;
    float total = g_fDamageTotal[victim];
    if (total <= 0.0)
        return;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (client == killer || !IsValidClient(client) || GetClientTeam(client) != GetClientTeam(killer))
            continue;
        float contribution = g_fDamageByAttacker[client][victim];
        if (contribution >= threshold && contribution >= total * 0.20)
            AwardWarCredits(client, 1);
    }
}

public void Event_PlayerHurt(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    if (!IsValidClient(victim) || !IsValidClient(attacker) || victim == attacker)
        return;

    if (g_bManagedBot[attacker] && g_iManagedBotRole[attacker] == Role_Pyro
        && GetClientTeam(attacker) != GetClientTeam(victim))
        IgniteEntity(victim, 4.5);

    // Role procs are hostile-only even on servers that enable friendly fire.
    if (GetClientTeam(attacker) == GetClientTeam(victim))
        return;

    int damage = event.GetInt("dmg_health");
    if (damage > 0 && GetClientTeam(attacker) != GetClientTeam(victim))
    {
        g_fDamageByAttacker[attacker][victim] += float(damage);
        g_fDamageTotal[victim] += float(damage);
    }

    int role = GetClientRole(attacker);
    if (role == Role_Pyro && g_iDoctrine[attacker] == Doctrine_Support)
    {
        if (GetSupportTierForCredits(g_iWarCredits[attacker][role]) >= 1)
            IgniteEntity(victim, 4.5);
    }
    else if (role == Role_Sniper && g_iDoctrine[attacker] == Doctrine_Support)
    {
        if (GetSupportTierForCredits(g_iWarCredits[attacker][role]) >= 3)
            MarkVSATContact(attacker, victim, 10.0);
    }
    else if (role == Role_Scout && g_iDoctrine[attacker] == Doctrine_Support)
    {
        char weapon[32];
        GetClientWeapon(attacker, weapon, sizeof(weapon));
        if (IsSMGWeapon(weapon)
            && GetSupportTierForCredits(g_iWarCredits[attacker][role]) >= 3)
            MarkVSATContact(attacker, victim, 10.0);
    }

    // Fat Scout: one small blast for the first damage event of each firearm
    // shot. The short dedupe window prevents one blast per pellet or target.
    if (role == Role_Demoman && g_iDoctrine[attacker] == Doctrine_Support)
    {
        char eventWeapon[32];
        event.GetString("weapon", eventWeapon, sizeof(eventWeapon));
        if (GetSupportTierForCredits(g_iWarCredits[attacker][role]) >= 2
            && IsExplosiveRoundWeapon(eventWeapon) && GetGameTime() - g_fLastHeavyShot[attacker] <= HEAVY_SHOT_WINDOW
            && GetGameTime() - g_fLastHeavyBlast[attacker] >= HEAVY_BLAST_DEDUPE)
        {
            g_fLastHeavyBlast[attacker] = GetGameTime();
            float origin[3];
            GetClientAbsOrigin(victim, origin);
            float radius = g_cvHeavyBlastRadius.FloatValue;
            float damageBlast = g_cvHeavyBlastDamage.FloatValue;
            if (GetGameTime() < g_fSpeedBuffUntil[attacker])
                damageBlast *= 1.75;
            ApplyBlastAtPoint(attacker, origin, radius, damageBlast, false);
        }
    }
}

public void Event_WeaponFire(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client))
        return;

    event.GetString("weapon", g_sLastWeapon[client], sizeof(g_sLastWeapon[]));
    if (GetClientRole(client) == Role_Demoman && g_iDoctrine[client] == Doctrine_Support
        && GetSupportTierForCredits(g_iWarCredits[client][Role_Demoman]) >= 2
        && IsExplosiveRoundWeapon(g_sLastWeapon[client]))
    {
        g_fLastHeavyShot[client] = GetGameTime();
    }

    if (GetClientRole(client) == Role_Soldier && g_iDoctrine[client] == Doctrine_Support
        && StrEqual(g_sLastWeapon[client], "hegrenade", false))
    {
        if (g_iHERemaining[client] > 0)
            g_iHERemaining[client]--;
        CreateTimer(0.05, Timer_ResetTrolldierAmmo, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
    }
}

public Action Timer_ResetTrolldierAmmo(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);
    if (IsValidClient(client) && GetClientRole(client) == Role_Soldier && g_iDoctrine[client] == Doctrine_Support)
        SetClientHEAmmo(client, g_iHERemaining[client]);
    return Plugin_Stop;
}

public Action OnTraceAttack(int victim, int &attacker, int &inflictor, float &damage,
    int &damagetype, int &ammotype, int hitbox, int hitgroup)
{
    if (!IsValidClient(victim) || damage <= 0.0 || hitgroup != 1)
        return Plugin_Continue;

    if (g_iDoctrine[victim] == Doctrine_Support
        && GetClientRole(victim) == Role_Demoman
        && GetSupportTierForCredits(g_iWarCredits[victim][Role_Demoman]) >= 3)
    {
        // Reduce the pre-multiplied headshot hit so its final damage is body-shot level.
        damage *= 0.25;
        return Plugin_Changed;
    }
    if (g_iDoctrine[victim] == Doctrine_Support
        && GetClientRole(victim) == Role_Scout
        && GetSupportTierForCredits(g_iWarCredits[victim][Role_Scout]) >= 3)
    {
        // Phoenix tier 3 is full headshot immunity.
        damage = 0.0;
        return Plugin_Changed;
    }
    return Plugin_Continue;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if (!IsValidClient(victim) || damage <= 0.0)
        return Plugin_Continue;

    int role = GetClientRole(victim);
    bool changed = false;
    if (g_iDoctrine[victim] == Doctrine_Support)
    {
        if (role == Role_Soldier && (damagetype & DMG_BLAST) != 0)
        {
            damage = 0.0;
            return Plugin_Changed;
        }
        if (role == Role_Heavy && GetSupportTierForCredits(g_iWarCredits[victim][role]) >= 1
            && (damagetype & (DMG_BURN | DMG_SLOWBURN)) != 0)
        {
            damage = 0.0;
            return Plugin_Changed;
        }
        if (role == Role_Pyro && GetSupportTierForCredits(g_iWarCredits[victim][role]) >= 2
            && (damagetype & DMG_BLAST) != 0)
        {
            damage *= 0.70; // 30% explosive resistance; flash duration/brightness are also reduced
            changed = true;
        }
    }

    if (g_bHeavyArmorCacheActive[victim])
    {
        damage *= 0.75; // Team-wide Heavy Armor Cache: 25% damage reduction.
        changed = true;
    }
    bool arcticDemolitionCharge = g_iDoctrine[victim] == Doctrine_Support
        && role == Role_Heavy
        && GetSupportTierForCredits(g_iWarCredits[victim][role]) >= 3;
    if (arcticDemolitionCharge)
    {
        damage *= 0.80;
        changed = true;
    }
    if (!arcticDemolitionCharge && g_iDoctrine[victim] == Doctrine_Support
        && HasEntProp(victim, Prop_Send, "m_ArmorValue")
        && GetEntProp(victim, Prop_Send, "m_ArmorValue") >= 50)
    {
        damage *= 0.85;
        changed = true;
    }
    if (IsValidClient(attacker) && attacker != victim
        && GetClientTeam(attacker) != GetClientTeam(victim))
    {
        if (g_fDamageBoostUntil[attacker] > GetGameTime())
        {
            damage *= 1.25;
            changed = true;
        }
        int attackerRole = GetClientRole(attacker);
        if (g_iDoctrine[attacker] == Doctrine_Support && attackerRole == Role_Sniper)
        {
            char weapon[32];
            GetClientWeapon(attacker, weapon, sizeof(weapon));
            if (IsRifleWeapon(weapon))
            {
                int tier = GetSupportTierForCredits(g_iWarCredits[attacker][attackerRole]);
                damage *= (tier >= 2) ? 1.30 : 1.18;
                changed = true;
            }
        }
    }
    return changed ? Plugin_Changed : Plugin_Continue;
}

void ApplyScoutRageWeaponEffects(int client)
{
    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (weapon <= MaxClients || !IsValidEntity(weapon)
        || !HasEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType"))
        return;
    int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
    if (ammoType >= 0)
        GivePlayerAmmo(client, 24, ammoType, true);
    if (HasEntProp(weapon, Prop_Send, "m_iMaxClip1") && HasEntProp(weapon, Prop_Send, "m_iClip1"))
        SetEntProp(weapon, Prop_Send, "m_iClip1", GetEntProp(weapon, Prop_Send, "m_iMaxClip1"));
    if (HasEntProp(weapon, Prop_Send, "m_fAccuracyPenalty"))
        SetEntPropFloat(weapon, Prop_Send, "m_fAccuracyPenalty", 0.0);
    else if (HasEntProp(weapon, Prop_Data, "m_fAccuracyPenalty"))
        SetEntPropFloat(weapon, Prop_Data, "m_fAccuracyPenalty", 0.0);

    float zero[3] = {0.0, 0.0, 0.0};
    if (HasEntProp(client, Prop_Send, "m_aimPunchAngle"))
        SetEntPropVector(client, Prop_Send, "m_aimPunchAngle", zero);
    if (HasEntProp(client, Prop_Send, "m_aimPunchAngleVel"))
        SetEntPropVector(client, Prop_Send, "m_aimPunchAngleVel", zero);
}

public Action Timer_SupportEffects(Handle timer)
{
    if (!IsDoctrineEnabled())
        return Plugin_Continue;

    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true))
            continue;
        if (g_fInvisibilityUntil[client] > 0.0 && now >= g_fInvisibilityUntil[client])
        {
            g_fInvisibilityUntil[client] = 0.0;
            SetClientInvisible(client, false);
        }
        if (g_iDoctrine[client] != Doctrine_Support)
        {
            int conventionalRole = GetClientRole(client);
            if (conventionalRole == Role_Scout)
            {
                char activeWeapon[32];
                GetClientWeapon(client, activeWeapon, sizeof(activeWeapon));
                bool holdingSMG = IsSMGWeapon(activeWeapon);
                bool raging = now < g_fScoutRageUntil[client] && holdingSMG;
                SetClientMoveMultiplier(client, raging ? 1.55 : 1.0);
                if (raging)
                    ApplyScoutRageWeaponEffects(client);
            }
            else
                SetClientMoveMultiplier(client, g_fSpeedBuffUntil[client] > now ? 1.38 : 1.0);
            continue;
        }
        int role = GetClientRole(client);
        if (role == Role_None)
            continue;

        if (role == Role_Scout)
        {
            char weapon[32];
            GetClientWeapon(client, weapon, sizeof(weapon));
            bool holdingSMG = IsSMGWeapon(weapon);
            int tier = GetSupportTierForCredits(g_iWarCredits[client][role]);
            float multiplier = 1.0;
            if (holdingSMG && tier >= 1)
                multiplier = g_cvScoutSpeed.FloatValue + (tier >= 2 ? 0.05 : 0.0);
            if (now < g_fSpeedBuffUntil[client])
                multiplier += 0.25;
            SetClientMoveMultiplier(client, multiplier);
            if (now < g_fScoutRageUntil[client] && holdingSMG)
                ApplyScoutRageWeaponEffects(client);
        }
        else if (role == Role_Heavy)
        {
            int tier = GetSupportTierForCredits(g_iWarCredits[client][role]);
            float multiplier = (tier >= 3) ? 1.20 : ((tier >= 2) ? 1.10 : 1.0);
            SetClientMoveMultiplier(client, multiplier);
        }
        else if (role == Role_Demoman)
        {
            SetClientMoveMultiplier(client, 1.0);
        }
        else if (role == Role_Medic)
        {
            int tier = GetSupportTierForCredits(g_iWarCredits[client][role]);
            // Tier 3 is a persistent 10% movement bonus; Combat Stim stacks for its duration.
            float multiplier = (tier >= 3) ? 1.10 : 1.0;
            if (now < g_fSpeedBuffUntil[client]) multiplier += 0.15;
            SetClientMoveMultiplier(client, multiplier);
            if (now >= g_fNextMedicAura[client])
            {
                HealNearbyTeammates(client, tier >= 2 ? 3 : 2, tier >= 2 ? 450.0 : 320.0, false);
                g_fNextMedicAura[client] = now + 1.0;
            }
        }
        else if (role == Role_Soldier || role == Role_Engineer)
        {
            if (now < g_fSpeedBuffUntil[client])
                SetClientMoveMultiplier(client, 1.15);
            else if (role == Role_Engineer && GetSupportTierForCredits(g_iWarCredits[client][role]) >= 1)
                SetClientMoveMultiplier(client, 1.0);
        }
        if (g_fSpeedBuffUntil[client] <= now && role != Role_Scout && role != Role_Demoman && role != Role_Heavy
            && !(role == Role_Medic && GetSupportTierForCredits(g_iWarCredits[client][role]) >= 3))
            SetClientMoveMultiplier(client, 1.0);
    }
    return Plugin_Continue;
}

// CS:S has no TF2Attrib system. This is the local modifier backend: movement
// is represented as a multiplier; conditional damage/weapon modifiers are
// applied in SDKHooks_OnTakeDamage; max health, armor and ammunition are set
// through the player's normal CS:S properties and ammo pool.
void SetClientMoveMultiplier(int client, float multiplier)
{
    if (!IsValidClient(client))
        return;
    if (HasEntProp(client, Prop_Send, "m_flLaggedMovementValue"))
        SetEntPropFloat(client, Prop_Send, "m_flLaggedMovementValue", multiplier);
    else if (HasEntProp(client, Prop_Data, "m_flLaggedMovementValue"))
        SetEntPropFloat(client, Prop_Data, "m_flLaggedMovementValue", multiplier);
}

bool IsSMGWeapon(const char[] weapon)
{
    return StrEqual(weapon, "weapon_mac10", false) || StrEqual(weapon, "mac10", false)
        || StrEqual(weapon, "weapon_tmp", false) || StrEqual(weapon, "tmp", false)
        || StrEqual(weapon, "weapon_mp5navy", false) || StrEqual(weapon, "mp5navy", false)
        || StrEqual(weapon, "weapon_ump45", false) || StrEqual(weapon, "ump45", false)
        || StrEqual(weapon, "weapon_p90", false) || StrEqual(weapon, "p90", false);
}

bool IsShotgunWeapon(const char[] weapon)
{
    return StrEqual(weapon, "weapon_m3", false) || StrEqual(weapon, "m3", false)
        || StrEqual(weapon, "weapon_xm1014", false) || StrEqual(weapon, "xm1014", false);
}

bool IsSniperWeapon(const char[] weapon)
{
    return StrEqual(weapon, "weapon_awp", false) || StrEqual(weapon, "awp", false)
        || StrEqual(weapon, "weapon_scout", false) || StrEqual(weapon, "scout", false)
        || StrEqual(weapon, "weapon_g3sg1", false) || StrEqual(weapon, "g3sg1", false)
        || StrEqual(weapon, "weapon_sg550", false) || StrEqual(weapon, "sg550", false);
}

bool IsExplosiveRoundWeapon(const char[] weapon)
{
    if (weapon[0] == '\0')
        return false;

    // All firearms, including custom weapon plugins; exclude melee and explosives.
    return !StrEqual(weapon, "knife", false)
        && !StrEqual(weapon, "weapon_knife", false)
        && !StrEqual(weapon, "hegrenade", false)
        && !StrEqual(weapon, "weapon_hegrenade", false)
        && !StrEqual(weapon, "flashbang", false)
        && !StrEqual(weapon, "weapon_flashbang", false)
        && !StrEqual(weapon, "smokegrenade", false)
        && !StrEqual(weapon, "weapon_smokegrenade", false)
        && !StrEqual(weapon, "c4", false)
        && !StrEqual(weapon, "weapon_c4", false)
        && !StrEqual(weapon, "world", false)
        && !StrEqual(weapon, "worldspawn", false);
}

bool IsRifleWeapon(const char[] weapon)
{
    return StrEqual(weapon, "weapon_m4a1", false) || StrEqual(weapon, "m4a1", false)
        || StrEqual(weapon, "weapon_ak47", false) || StrEqual(weapon, "ak47", false)
        || StrEqual(weapon, "weapon_aug", false) || StrEqual(weapon, "aug", false)
        || StrEqual(weapon, "weapon_sg552", false) || StrEqual(weapon, "sg552", false)
        || StrEqual(weapon, "weapon_famas", false) || StrEqual(weapon, "famas", false)
        || StrEqual(weapon, "weapon_galil", false) || StrEqual(weapon, "galil", false)
        || StrEqual(weapon, "weapon_g3sg1", false) || StrEqual(weapon, "g3sg1", false)
        || StrEqual(weapon, "weapon_sg550", false) || StrEqual(weapon, "sg550", false)
        || StrEqual(weapon, "weapon_awp", false) || StrEqual(weapon, "awp", false)
        || StrEqual(weapon, "weapon_scout", false) || StrEqual(weapon, "scout", false);
}

void PrintToChatTeam(int sender, const char[] message, any ...)
{
    if (!IsValidClient(sender))
        return;
    char buffer[192];
    VFormat(buffer, sizeof(buffer), message, 3);
    int team = GetClientTeam(sender);
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsValidClient(client) && GetClientTeam(client) == team)
            PrintToChat(client, "%s", buffer);
    }
}


// -----------------------------------------------------------------------------
// CS:S player-skin role mapping
// -----------------------------------------------------------------------------

int RoleFromPlayerModel(const char[] model, int team)
{
    if (team == TEAM_CT)
    {
        if (StrContains(model, "ct_gign", false) != -1) return g_cvSkinRoleMap[0].IntValue;
        if (StrContains(model, "ct_gsg9", false) != -1) return g_cvSkinRoleMap[1].IntValue;
        if (StrContains(model, "ct_sas", false) != -1) return g_cvSkinRoleMap[2].IntValue;
        if (StrContains(model, "ct_urban", false) != -1) return g_cvSkinRoleMap[3].IntValue;
    }
    else if (team == TEAM_T)
    {
        if (StrContains(model, "t_arctic", false) != -1) return g_cvSkinRoleMap[4].IntValue;
        if (StrContains(model, "t_guerilla", false) != -1) return g_cvSkinRoleMap[5].IntValue;
        if (StrContains(model, "t_leet", false) != -1) return g_cvSkinRoleMap[6].IntValue;
        if (StrContains(model, "t_phoenix", false) != -1) return g_cvSkinRoleMap[7].IntValue;
    }
    return Role_None;
}

void GetRolePlayerModel(int role, char[] model, int maxlen)
{
    switch (role)
    {
        case Role_Soldier: strcopy(model, maxlen, "models/player/ct_urban.mdl");
        case Role_Pyro: strcopy(model, maxlen, "models/player/ct_gsg9.mdl");
        case Role_Sniper: strcopy(model, maxlen, "models/player/ct_sas.mdl");
        case Role_Medic: strcopy(model, maxlen, "models/player/ct_gign.mdl");
        case Role_Heavy: strcopy(model, maxlen, "models/player/t_arctic.mdl");
        case Role_Demoman: strcopy(model, maxlen, "models/player/t_guerilla.mdl");
        case Role_Engineer: strcopy(model, maxlen, "models/player/t_leet.mdl");
        case Role_Scout: strcopy(model, maxlen, "models/player/t_phoenix.mdl");
        default: model[0] = '\0';
    }
}

bool AssignRoleFromPlayerSkin(int client, bool announce)
{
    if (!IsValidClient(client) || !g_cvSkinAutoAssign.BoolValue)
        return false;
    char model[PLATFORM_MAX_PATH], roleName[48];
    GetClientModel(client, model, sizeof(model));
    int detected = RoleFromPlayerModel(model, GetClientTeam(client));
    if (!RoleMatchesTeam(detected, GetClientTeam(client)))
        return false;

    bool changed = g_iRole[client] != detected;
    if (changed)
    {
        g_iRole[client] = detected;
        g_iDoctrine[client] = Doctrine_None;
        g_fKillProgress[client] = 0;
        g_iLifeKillCount[client] = 0;
        g_iHERemaining[client] = 0;
        g_iWarMachineAmmo[client] = 0;
        g_fDamageBoostUntil[client] = 0.0;
        g_fSpeedBuffUntil[client] = 0.0;
        SetClientMoveMultiplier(client, 1.0);

    }
    if (announce)
    {
        GetRoleName(detected, roleName, sizeof(roleName));
        PrintToChat(client, "\x04[MW2]\x01 Skin detected: %s (%s).", roleName, model);
        if (changed)
        {
            g_bAgentHintShown[client] = true;
            PrintToChat(client, "\x04[MW2]\x01 Agent changed. Your role is now %s; select a doctrine with !doctrine if prompted.", roleName);
        }
    }
    return true;
}

// -----------------------------------------------------------------------------
// HL2 / CS:S model precache and download registration
// -----------------------------------------------------------------------------

int PrecacheMW2ModelPath(const char[] path, const char[] label)
{
    if (path[0] == '\0' || !FileExists(path, true))
    {
        LogError("[CSS-MW2] %s model is unavailable: %s. Copy the model and its materials into cstrike before using it.", label, path);
        return 0;
    }

    int index = PrecacheModel(path, true);
    if (index <= 0)
    {
        LogError("[CSS-MW2] PrecacheModel failed for %s: %s", label, path);
        return 0;
    }

    // Register the model and the common compiled StudioModel companions.
    AddFileToDownloadsTable(path);
    char base[PLATFORM_MAX_PATH], candidate[PLATFORM_MAX_PATH];
    strcopy(base, sizeof(base), path);
    ReplaceString(base, sizeof(base), ".mdl", "", false);
    static const char extensions[][] = {"vvd", "dx90.vtx", "dx80.vtx", "sw.vtx", "phy", "ani"};
    for (int i = 0; i < sizeof(extensions); i++)
    {
        Format(candidate, sizeof(candidate), "%s.%s", base, extensions[i]);
        if (FileExists(candidate, true))
            AddFileToDownloadsTable(candidate);
    }
    return index;
}

void LoadModelMaterialDownloadManifest()
{
    char manifestPath[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, manifestPath, sizeof(manifestPath), "configs/css_mw2_model_downloads.txt");
    if (!FileExists(manifestPath))
    {
        LogMessage("[CSS-MW2] Optional material download manifest not found: %s", manifestPath);
        return;
    }

    File manifest = OpenFile(manifestPath, "r");    if (manifest == null)
    {
        LogError("[CSS-MW2] Could not open material download manifest: %s", manifestPath);
        return;
    }

    int added = 0;
    int missingTextures = 0;
    int missingOptionalFiles = 0;
    int precachedModels = 0;
    char resource[PLATFORM_MAX_PATH];
    while (!manifest.EndOfFile() && manifest.ReadLine(resource, sizeof(resource)))
    {
        TrimString(resource);
        if (resource[0] == '\0' || resource[0] == ';' || resource[0] == '#')
            continue;
        if (StrContains(resource, "..", false) != -1)
        {
            LogError("[CSS-MW2] Rejected unsafe download-manifest path: %s", resource);
            continue;
        }
        if (!FileExists(resource, true))
        {
            // Optional texture/model/sound files may not be installed on every
            // client/server. Count missing entries rather than flooding logs.
            if (StrContains(resource, ".vtf", false) != -1)
                missingTextures++;
            else
                missingOptionalFiles++;
            continue;
        }
        if (StrContains(resource, ".mdl", false) != -1)
        {
            int modelIndex = PrecacheModel(resource, true);
            if (modelIndex <= 0)
            {
                missingOptionalFiles++;
                continue;
            }
            precachedModels++;
        }
        AddFileToDownloadsTable(resource);
        added++;
    }
    delete manifest;
    LogMessage("[CSS-MW2] Registered %d extra model/material/sound downloads (%d models precached) from %s; missing locally: %d VTF textures and %d other optional files.",
        added, precachedModels, manifestPath, missingTextures, missingOptionalFiles);
}

void PrecacheMW2Models()
{
    g_cvAPCModel.GetString(g_sAPCModel, sizeof(g_sAPCModel));
    g_cvSentryModel.GetString(g_sSentryModel, sizeof(g_sSentryModel));
    g_cvTurretModel.GetString(g_sTurretModel, sizeof(g_sTurretModel));
    g_cvDispenserModel.GetString(g_sDispenserModel, sizeof(g_sDispenserModel));
    g_cvChopperModel.GetString(g_sChopperModel, sizeof(g_sChopperModel));
    g_cvGunshipModel.GetString(g_sGunshipModel, sizeof(g_sGunshipModel));
    g_cvDropshipModel.GetString(g_sDropshipModel, sizeof(g_sDropshipModel));
    g_cvBarrelModel.GetString(g_sBarrelModel, sizeof(g_sBarrelModel));
    g_cvCombineSMGModel.GetString(g_sCombineSMGModel, sizeof(g_sCombineSMGModel));
    g_cvCombineShotgunModel.GetString(g_sCombineShotgunModel, sizeof(g_sCombineShotgunModel));
    g_cvRocketModel.GetString(g_sRocketModel, sizeof(g_sRocketModel));
    g_cvGrenadeModel.GetString(g_sGrenadeModel, sizeof(g_sGrenadeModel));

    // Upgrade the old stock fallback automatically when the TF2 sentry model is
    // already present. An explicitly custom model path is always respected.
    if (StrEqual(g_sSentryModel, "models/combine_turrets/floor_turret.mdl", false)
        && FileExists("models/buildables/sentry3.mdl", true))
    {
        strcopy(g_sSentryModel, sizeof(g_sSentryModel), "models/buildables/sentry3.mdl");
        g_cvSentryModel.SetString(g_sSentryModel);
    }

    g_iAPCModelIndex = PrecacheMW2ModelPath(g_sAPCModel, "APC");
    g_iSentryModelIndex = PrecacheMW2ModelPath(g_sSentryModel, "TF2 Level 3 Engineer sentry");
    g_iTurretModelIndex = PrecacheMW2ModelPath(g_sTurretModel, "Basic Engineer field turret");
    if (g_iTurretModelIndex <= 0 && g_iSentryModelIndex > 0)
    {
        strcopy(g_sTurretModel, sizeof(g_sTurretModel), g_sSentryModel);
        g_cvTurretModel.SetString(g_sTurretModel);
        g_iTurretModelIndex = g_iSentryModelIndex;
        LogMessage("[CSS-MW2] HL2 floor turret unavailable; using the local TF2 sentry model for the basic field turret.");
    }
    g_bTF2SentryModelActive = (g_iSentryModelIndex > 0
        && StrEqual(g_sSentryModel, "models/buildables/sentry3.mdl", false));
    if (g_iSentryModelIndex <= 0)
    {
        // Keep the plugin playable without TF2 content.
        strcopy(g_sSentryModel, sizeof(g_sSentryModel), "models/combine_turrets/floor_turret.mdl");
        g_iSentryModelIndex = PrecacheMW2ModelPath(g_sSentryModel, "Fallback Engineer floor turret");
        g_bTF2SentryModelActive = false;
    }
    if (g_iSentryModelIndex <= 0)
        LogError("[CSS-MW2] Level 3 sentry model unavailable: %s; check MDL/VVD/VTX/PHY and materials.", g_sSentryModel);
    if (g_iTurretModelIndex <= 0)
        LogError("[CSS-MW2] Basic field turret model unavailable: %s; check MDL/VVD/VTX/PHY files.", g_sTurretModel);
    g_iDispenserModelIndex = PrecacheMW2ModelPath(g_sDispenserModel, "TF2 Engineer dispenser");
    g_iChopperModelIndex = PrecacheMW2ModelPath(g_sChopperModel, "Combine Helicopter");
    g_iGunshipModelIndex = PrecacheMW2ModelPath(g_sGunshipModel, "Combine Gunship");
    g_iDropshipModelIndex = PrecacheMW2ModelPath(g_sDropshipModel, "Combine Dropship");
    g_iBarrelModelIndex = PrecacheMW2ModelPath(g_sBarrelModel, "HL2 explosive barrel");
    g_iCombineSMGModelIndex = PrecacheMW2ModelPath(g_sCombineSMGModel, "Combine SMG soldier");
    g_iCombineShotgunModelIndex = PrecacheMW2ModelPath(g_sCombineShotgunModel, "Combine shotgun soldier");
    g_iRocketModelIndex = PrecacheMW2ModelPath(g_sRocketModel, "HL2 RPG missile");
    g_iGrenadeModelIndex = PrecacheMW2ModelPath(g_sGrenadeModel, "HL2 grenade");
    // The stock CS:S grenade world model is a recognizable fallback for missing HL2 missile/grenade assets.
    if (g_iRocketModelIndex <= 0 && FileExists("models/w_hegrenade.mdl", true))
    {
        strcopy(g_sRocketModel, sizeof(g_sRocketModel), "models/w_hegrenade.mdl");
        g_iRocketModelIndex = PrecacheMW2ModelPath(g_sRocketModel, "CS:S grenade fallback for rocket payloads");
    }
    if (g_iGrenadeModelIndex <= 0 && FileExists("models/w_hegrenade.mdl", true))
    {
        strcopy(g_sGrenadeModel, sizeof(g_sGrenadeModel), "models/w_hegrenade.mdl");
        g_iGrenadeModelIndex = PrecacheMW2ModelPath(g_sGrenadeModel, "CS:S grenade fallback for bomber payloads");
    }

    LogMessage("[CSS-MW2] Models ready: APC=%d sentry=%d field=%d dispenser=%d chopper=%d gunship=%d dropship=%d barrel=%d CombineSMG=%d CombineShotgun=%d rocket=%d grenade=%d.",
        g_iAPCModelIndex, g_iSentryModelIndex, g_iTurretModelIndex, g_iDispenserModelIndex,
        g_iChopperModelIndex, g_iGunshipModelIndex, g_iDropshipModelIndex, g_iBarrelModelIndex,
        g_iCombineSMGModelIndex, g_iCombineShotgunModelIndex, g_iRocketModelIndex, g_iGrenadeModelIndex);
}

// -----------------------------------------------------------------------------
// Managed asset creation, bullet damage and destruction
// -----------------------------------------------------------------------------

int CreateManagedModelAsset(const char[] modelPath, int type, int ownerUserId, int team,
    const float origin[3], const float angles[3], float health, float lifetime)
{
    int entity = CreateEntityByName("prop_dynamic_override");
    if (entity == -1)
        return -1;

    DispatchKeyValue(entity, "model", modelPath);
    char originText[96], angleText[96];
    Format(originText, sizeof(originText), "%.1f %.1f %.1f", origin[0], origin[1], origin[2]);
    Format(angleText, sizeof(angleText), "%.1f %.1f %.1f", angles[0], angles[1], angles[2]);
    DispatchKeyValue(entity, "origin", originText);
    DispatchKeyValue(entity, "angles", angleText);
    if (type == Asset_Sentry && StrEqual(modelPath, "models/buildables/sentry3.mdl", false))
        DispatchKeyValue(entity, "DefaultAnim", "idle_off");
    DispatchKeyValue(entity, "solid", "2"); // SOLID_BBOX: bullet hit registration uses StudioModel bounds; no .phy required
    char healthValue[16];
    Format(healthValue, sizeof(healthValue), "%.0f", health);
    DispatchKeyValue(entity, "health", healthValue);
    DispatchSpawn(entity);
    if (!IsValidEntity(entity))
    {
        RemoveEntity(entity);
        return -1;
    }
    // Managed entity state is stored in fixed-size arrays. Never leave an
    // untracked prop in the world if the engine entity index exceeds capacity.
    if (entity >= MW2_MAX_ASSET_ENTS)
    {
        RemoveEntity(entity);
        LogError("[CSS-MW2] Managed asset capacity exceeded (entity %d, capacity %d).", entity, MW2_MAX_ASSET_ENTS);
        return -1;
    }
    ActivateEntity(entity);
    TeleportEntity(entity, origin, angles, NULL_VECTOR);
    SetEntityRenderMode(entity, RENDER_TRANSCOLOR);
    SetManagedAssetTint(entity, team);
    if (type == Asset_Rocket)
        SetEntityRenderColor(entity, 255, 166, 42, 255);
    else if (type == Asset_Grenade)
        SetEntityRenderColor(entity, 255, 205, 80, 255);

    if (HasEntProp(entity, Prop_Data, "m_takedamage"))
        SetEntProp(entity, Prop_Data, "m_takedamage", 2);
    if (HasEntProp(entity, Prop_Data, "m_iHealth"))
        SetEntProp(entity, Prop_Data, "m_iHealth", RoundToNearest(health));
    SDKHook(entity, SDKHook_OnTakeDamage, OnManagedAssetTakeDamage);

    if (entity < MW2_MAX_ASSET_ENTS)
    {
        g_bManagedAsset[entity] = true;
        g_iManagedAssetType[entity] = type;
        g_iManagedAssetOwnerUserId[entity] = ownerUserId;
        g_iManagedAssetTeam[entity] = team;
        g_fManagedAssetHealth[entity] = health;
        g_fManagedAssetExpires[entity] = GetGameTime() + lifetime;
        g_fManagedAssetNextThink[entity] = GetGameTime();
        g_fManagedAssetNextAttack[entity] = GetGameTime() + ((type == Asset_APC) ? 0.08 : 0.8);
        g_fManagedAssetNextGrenade[entity] = 0.0;
        g_fManagedAssetNextTargetScan[entity] = GetGameTime();
        g_iManagedAssetSentryLevel[entity] = 0;
        g_iManagedAssetSentryShellAmmo[entity] = 0;
        g_iManagedAssetSentryRocketAmmo[entity] = 0;
        g_fManagedAssetSentryNextRocket[entity] = 0.0;
        g_fManagedAssetSentryNextService[entity] = 0.0;
        g_iManagedAssetSentryTarget[entity] = 0;
        g_bManagedAssetTF2SentryVisual[entity] = (type == Asset_Sentry && StrEqual(modelPath, "models/buildables/sentry3.mdl", false));
        g_bManagedAssetAnimationWarned[entity] = false;
        g_iManagedAssetSentryAnimation[entity] = -1;
        g_bManagedAssetSentryRocketPayload[entity] = false;
        g_fManagedAssetSentryBaseYaw[entity] = angles[1];
        g_fManagedAssetSentryYaw[entity] = angles[1];
        g_fManagedAssetSentryPitch[entity] = 0.0;
        g_iManagedAssetSentrySweepDirection[entity] = 1;
        g_fManagedAssetHuntUntil[entity] = 0.0;
        g_fManagedAssetStuckSince[entity] = 0.0;
        g_bManagedAPCDropping[entity] = false;
        g_bManagedAPCGuarding[entity] = false;
        for (int axis = 0; axis < 3; axis++)
            g_vManagedAPCLanding[entity][axis] = origin[axis];
        g_bManagedAssetAttackStarted[entity] = false;
        g_bManagedAssetIncendiary[entity] = false;
        g_iManagedAssetAttackMode[entity] = AirAttack_None;
        g_iManagedAssetPayloadCount[entity] = 0;
        g_fManagedAssetDamage[entity] = (type == Asset_APC || type == Asset_Sentry) ? g_cvAPCFireDamage.FloatValue : g_cvAirPayloadDamage.FloatValue;
        g_fManagedAssetRadius[entity] = (type == Asset_APC || type == Asset_Sentry) ? g_cvAPCRange.FloatValue : g_cvAirPayloadRadius.FloatValue;
        g_fManagedAssetAttackInterval[entity] = (type == Asset_APC) ? 0.12 : ((type == Asset_Sentry) ? 0.28 : 0.50);
        for (int axis = 0; axis < 3; axis++)
        {
            g_vManagedAssetTarget[entity][axis] = origin[axis];
            g_vManagedAssetHomeTarget[entity][axis] = origin[axis];
            g_vManagedAssetVelocity[entity][axis] = 0.0;
        }
    }
    return entity;
}

void SetTF2SentryAnimation(int entity, const char[] sequence)
{
    // The imported TF2 firing sequences contain unstable full-prop motion in CS:S.
    // Keep the stable idle pose; scripted hitscan, sound and tracers show firing.
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS
        || !g_bManagedAssetTF2SentryVisual[entity] || !IsValidEntity(entity)
        || !StrEqual(sequence, "idle_off", false))
        return;
    if (g_iManagedAssetSentryAnimation[entity] == SENTRY_ANIM_IDLE)
        return;

    SetVariantString("idle_off");
    bool accepted = AcceptEntityInput(entity, "SetAnimation");
    if (!accepted && !g_bManagedAssetAnimationWarned[entity])
    {
        LogError("[CSS-MW2] Entity %d rejected sentry SetAnimation input 'idle_off'. Check models/buildables/sentry3.mdl.", entity);
        g_bManagedAssetAnimationWarned[entity] = true;
    }
    if (accepted)
        g_iManagedAssetSentryAnimation[entity] = SENTRY_ANIM_IDLE;
}

void SetManagedAssetTint(int entity, int team)
{
    if (!g_cvAssetTeamTint.BoolValue)
    {
        SetEntityRenderColor(entity, 255, 255, 255, 255);
        return;
    }
    if (team == TEAM_T)
        SetEntityRenderColor(entity, 255, 72, 72, 255);
    else if (team == TEAM_CT)
        SetEntityRenderColor(entity, 72, 132, 255, 255);
    else
        SetEntityRenderColor(entity, 255, 255, 255, 255);
}

void ServiceManagedSentry(int entity, int client)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS
        || !g_bManagedAsset[entity] || g_iManagedAssetType[entity] != Asset_Sentry
        || g_iManagedAssetSentryLevel[entity] < 3 || !IsValidClient(client, true))
        return;

    float now = GetGameTime();
    if (now < g_fManagedAssetSentryNextService[entity])
        return;
    g_fManagedAssetSentryNextService[entity] = now + 0.75;

    int maxShells = g_cvSentry3ShellAmmo.IntValue;
    int maxRockets = g_cvSentry3RocketAmmo.IntValue;
    int oldShells = g_iManagedAssetSentryShellAmmo[entity];
    int oldRockets = g_iManagedAssetSentryRocketAmmo[entity];
    float oldHealth = g_fManagedAssetHealth[entity];
    bool needsService = oldShells < maxShells || oldRockets < maxRockets || oldHealth < 216.0;
    if (!needsService)
        return;

    g_iManagedAssetSentryShellAmmo[entity] = MinInt(maxShells,
        oldShells + g_cvSentry3RearmShells.IntValue);
    g_iManagedAssetSentryRocketAmmo[entity] = MinInt(maxRockets,
        oldRockets + g_cvSentry3RearmRockets.IntValue);
    g_fManagedAssetHealth[entity] = (oldHealth + 45.0 > 216.0) ? 216.0 : oldHealth + 45.0;
    if (HasEntProp(entity, Prop_Data, "m_iHealth"))
        SetEntProp(entity, Prop_Data, "m_iHealth", RoundToCeil(g_fManagedAssetHealth[entity]));

    PrintToChat(client, "\x04[MW2 Sentry]\x01 Sentry serviced: %d/%d shells, %d/%d rockets, %.0f/216 HP.",
        g_iManagedAssetSentryShellAmmo[entity], maxShells,
        g_iManagedAssetSentryRocketAmmo[entity], maxRockets,
        g_fManagedAssetHealth[entity]);
}

public Action OnManagedAssetTakeDamage(int entity, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS || !g_bManagedAsset[entity] || damage <= 0.0)
        return Plugin_Continue;

    int type = g_iManagedAssetType[entity];
    bool bulletHit = (damagetype & (DMG_BULLET | DMG_BUCKSHOT)) != 0;
    bool serviceHit = (damagetype & (DMG_BULLET | DMG_BUCKSHOT | DMG_SLASH | DMG_CLUB)) != 0;

    // Friendly weapon hits on a Level 3 sentry are its new wrench interaction:
    // bullets ("ammo") and knife swings both rearm and repair it.
    if (type == Asset_Sentry && serviceHit
        && attacker > 0 && attacker <= MaxClients && IsClientInGame(attacker)
        && GetClientTeam(attacker) == g_iManagedAssetTeam[entity])
    {
        damage = 0.0;
        ServiceManagedSentry(entity, attacker);
        return Plugin_Changed;
    }

    // Other managed structures ignore friendly small-arms fire.
    if (bulletHit && attacker > 0 && attacker <= MaxClients && IsClientInGame(attacker)
        && GetClientTeam(attacker) == g_iManagedAssetTeam[entity])
        return Plugin_Handled;

    // Aircraft, APCs, sentries and dispensers are vulnerable to enemy bullets.
    if (!bulletHit)
        return Plugin_Continue;

    g_fManagedAssetHealth[entity] -= damage;
    if (HasEntProp(entity, Prop_Data, "m_iHealth"))
    {
        int remaining = RoundToCeil(g_fManagedAssetHealth[entity]);
        SetEntProp(entity, Prop_Data, "m_iHealth", remaining > 0 ? remaining : 1);
    }
    damage = 0.0;
    if (g_fManagedAssetHealth[entity] <= 0.0)
    {
        int shooter = attacker;
        if (type == Asset_APC)
            PrintToChatAll("\x04[MW2]\x01 An APC convoy vehicle was destroyed by small-arms fire!");
        else if (type == Asset_Sentry)
            PrintToChatAll("\x04[MW2]\x01 An Engineer Level 3 sentry was destroyed!");
        else if (type == Asset_Dispenser)
            PrintToChatAll("\x04[MW2]\x01 An Engineer dispenser was destroyed!");
        else if (type == Asset_Chopper || type == Asset_Gunship)
            PrintToChatAll("\x04[MW2]\x01 An enemy aircraft was shot down!");
        else
            PrintToChatAll("\x04[MW2]\x01 An incoming air payload was intercepted!");
        if (shooter > 0 && shooter <= MaxClients && IsClientInGame(shooter))
            PrintToChat(shooter, "\x04[MW2]\x01 Target destroyed.");
        RemoveManagedAsset(entity);
    }
    return Plugin_Changed;
}

void RemoveManagedAsset(int entity)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS)
        return;
    g_bManagedAsset[entity] = false;
    g_iManagedAssetType[entity] = Asset_None;
    g_fManagedAssetHuntUntil[entity] = 0.0;
    g_fManagedAssetNextTargetScan[entity] = 0.0;
    g_fManagedAssetNextGrenade[entity] = 0.0;
    g_bManagedAPCDropping[entity] = false;
    g_bManagedAPCJumping[entity] = false;
    g_fManagedAPCJumpStartTime[entity] = 0.0;
    g_fManagedAPCJumpHeight[entity] = 0.0;
    g_iManagedAssetSentryLevel[entity] = 0;
    g_iManagedAssetSentryTarget[entity] = 0;
    g_bManagedAssetTF2SentryVisual[entity] = false;
    g_bManagedAssetAnimationWarned[entity] = false;
    g_iManagedAssetSentryShellAmmo[entity] = 0;
    g_iManagedAssetSentryRocketAmmo[entity] = 0;
    g_fManagedAssetSentryNextService[entity] = 0.0;
    g_iManagedAssetSentryAnimation[entity] = -1;
    g_bManagedAssetSentryRocketPayload[entity] = false;
    if (IsValidEntity(entity))
        RemoveEntity(entity);
}

// -----------------------------------------------------------------------------
// APC convoy deployment and simple collision-aware ground steering
// -----------------------------------------------------------------------------

bool FindTeamSpawnRoomAnchor(int team, float spawn[3], float spawnAngles[3])
{
    // CSS:DM preset spawns are plugin-managed and may not correspond to the
    // map's info_player_* entities. Prefer the most recently observed live
    // team spawn location, then fall back to the map's team spawn cluster.
    if ((team == TEAM_CT || team == TEAM_T) && g_bRecentTeamSpawnValid[team])
    {
        for (int axis = 0; axis < 3; axis++)
            spawn[axis] = g_vRecentTeamSpawn[team][axis];
        spawnAngles[0] = spawnAngles[1] = spawnAngles[2] = 0.0;
        return true;
    }

    char classname[48];
    strcopy(classname, sizeof(classname), team == TEAM_CT ? "info_player_counterterrorist" : "info_player_terrorist");

    // Find the centre of the team's spawn cluster first. Selecting the spawn
    // point nearest this centroid is more reliable than selecting the point
    // nearest the caller (who may be fighting at the opposite end of the map).
    float centroid[3] = {0.0, 0.0, 0.0};
    int count = 0;
    int ent = -1;
    while ((ent = FindEntityByClassname(ent, classname)) != -1)
    {
        float candidate[3];
        GetEntPropVector(ent, Prop_Data, "m_vecOrigin", candidate);
        for (int axis = 0; axis < 3; axis++)
            centroid[axis] += candidate[axis];
        count++;
    }
    if (count <= 0)
        return false;
    for (int axis = 0; axis < 3; axis++)
        centroid[axis] /= float(count);

    float best = 999999999.0;
    bool found = false;
    ent = -1;
    while ((ent = FindEntityByClassname(ent, classname)) != -1)
    {
        float candidate[3], angles[3];
        GetEntPropVector(ent, Prop_Data, "m_vecOrigin", candidate);
        GetEntPropVector(ent, Prop_Data, "m_angRotation", angles);
        float distance = GetVectorDistance(centroid, candidate);
        if (distance < best)
        {
            best = distance;
            for (int axis = 0; axis < 3; axis++)
            {
                spawn[axis] = candidate[axis];
                spawnAngles[axis] = angles[axis];
            }
            found = true;
        }
    }
    return found;
}

// Keep collision/navigation bounds separate from the model's studio hitboxes.
// This compact hull represents the crate-sized APC body used by the scripted controller.
void GetAPCCollisionHull(float mins[3], float maxs[3])
{
    mins[0] = -22.0;
    mins[1] = -14.0;
    mins[2] = 0.0;
    maxs[0] = 22.0;
    maxs[1] = 14.0;
    maxs[2] = 36.0;
}

bool TryStartAPCJump(int entity, const float origin[3], const float direction[3], float now)
{
    float jumpHeight = g_cvAPCJumpHeight.FloatValue;
    float jumpDistance = g_cvAPCJumpDistance.FloatValue;
    static const float jumpTurnOffsets[9] =
    {
        0.0, 0.349066, -0.349066, 0.785398, -0.785398,
        1.22173, -1.22173, 1.74533, -1.74533
    };

    for (int attempt = 0; attempt < sizeof(jumpTurnOffsets); attempt++)
    {
        float yaw = jumpTurnOffsets[attempt];
        float dir[3], raisedStart[3], raisedFinish[3];
        dir[0] = direction[0] * Cosine(yaw) - direction[1] * Sine(yaw);
        dir[1] = direction[0] * Sine(yaw) + direction[1] * Cosine(yaw);
        dir[2] = 0.0;
        NormalizeVector(dir, dir);

        for (int axis = 0; axis < 3; axis++)
        {
            raisedStart[axis] = origin[axis];
            raisedFinish[axis] = origin[axis] + dir[axis] * jumpDistance;
        }
        raisedStart[2] += jumpHeight;
        raisedFinish[2] += jumpHeight;

        // Check the vertical lift and the elevated travel segment before starting the arc.
        if (!APCStepIsClear(entity, origin, raisedStart)
            || !APCStepIsClear(entity, raisedStart, raisedFinish))
            continue;

        float floorStart[3], floorEnd[3], normal[3], landed[3];
        floorStart[0] = raisedFinish[0];
        floorStart[1] = raisedFinish[1];
        floorStart[2] = raisedFinish[2] + 96.0;
        floorEnd[0] = raisedFinish[0];
        floorEnd[1] = raisedFinish[1];
        floorEnd[2] = origin[2] - 96.0;
        Handle floorTrace = TR_TraceRayFilterEx(floorStart, floorEnd, MASK_SOLID,
            RayType_EndPoint, TraceFilter_APCPath, entity);
        bool floorFound = floorTrace != INVALID_HANDLE && TR_DidHit(floorTrace);
        if (floorFound)
        {
            TR_GetPlaneNormal(floorTrace, normal);
            TR_GetEndPosition(landed, floorTrace);
        }
        if (floorTrace != INVALID_HANDLE)
            delete floorTrace;
        if (!floorFound || normal[2] < 0.60)
            continue;

        landed[2] += 4.0;
        if (!APCStepIsClear(entity, landed, landed))
            continue;

        float jumpAngles[3];
        GetVectorAngles(dir, jumpAngles);
        jumpAngles[0] = 0.0;
        jumpAngles[2] = 0.0;
        for (int axis = 0; axis < 3; axis++)
        {
            g_vManagedAPCJumpStart[entity][axis] = origin[axis];
            g_vManagedAPCJumpEnd[entity][axis] = landed[axis];
            g_vManagedAPCJumpAngles[entity][axis] = jumpAngles[axis];
        }
        g_fManagedAPCJumpStartTime[entity] = now;
        g_fManagedAPCJumpHeight[entity] = jumpHeight;
        g_bManagedAPCJumping[entity] = true;
        g_fManagedAssetStuckSince[entity] = 0.0;
        return true;
    }
    return false;
}

bool FindOpenAPCSpawn(int team, float spawn[3], float spawnAngles[3])
{
    float anchor[3], anchorAngles[3];
    if (!FindTeamSpawnRoomAnchor(team, anchor, anchorAngles)) return false;
    static const float rings[5] = {0.0, 128.0, 224.0, 320.0, 416.0};
    float bestScore = -999999.0;
    bool found = false;
    for (int ring = 0; ring < sizeof(rings); ring++)
    {
        int steps = ring == 0 ? 1 : 12;
        for (int k = 0; k < steps; k++)
        {
            float radians = float(k) * (6.283185 / float(steps));
            float candidate[3], rayStart[3], rayEnd[3];
            candidate[0] = anchor[0] + Cosine(radians) * rings[ring];
            candidate[1] = anchor[1] + Sine(radians) * rings[ring];
            candidate[2] = anchor[2];
            rayStart[0] = candidate[0]; rayStart[1] = candidate[1]; rayStart[2] = anchor[2] + 300.0;
            rayEnd[0] = candidate[0]; rayEnd[1] = candidate[1]; rayEnd[2] = anchor[2] - 520.0;
            Handle floorTrace = TR_TraceRayFilterEx(rayStart, rayEnd, MASK_SOLID, RayType_EndPoint, TraceFilter_APCPath, -1);
            bool groundFound = floorTrace != INVALID_HANDLE && TR_DidHit(floorTrace);
            if (groundFound)
            {
                float hit[3]; TR_GetEndPosition(hit, floorTrace); candidate[2] = hit[2] + 5.0;
            }
            if (floorTrace != INVALID_HANDLE) delete floorTrace;
            if (!groundFound) continue;
            // Match the compact visual with a separate navigation hull.
            float mins[3], maxs[3];
            GetAPCCollisionHull(mins, maxs);
            Handle atPoint = TR_TraceHullFilterEx(candidate, candidate, mins, maxs, MASK_SOLID, TraceFilter_APCPath, -1);
            bool clear = atPoint != INVALID_HANDLE && !TR_DidHit(atPoint) && !TR_StartSolid(atPoint);
            if (atPoint != INVALID_HANDLE) delete atPoint;
            if (!clear) continue;
            int open = 0;
            for (int direction = 0; direction < 8; direction++)
            {
                float angle = float(direction) * (6.283185 / 8.0), end[3];
                end[0] = candidate[0] + Cosine(angle) * 160.0;
                end[1] = candidate[1] + Sine(angle) * 160.0;
                end[2] = candidate[2];
                Handle probe = TR_TraceHullFilterEx(candidate, end, mins, maxs, MASK_SOLID, TraceFilter_APCPath, -1);
                if (probe != INVALID_HANDLE && !TR_DidHit(probe) && !TR_StartSolid(probe)) open++;
                if (probe != INVALID_HANDLE) delete probe;
            }
            float score = float(open) * 1000.0 - rings[ring];
            if (score > bestScore)
            {
                bestScore = score;
                for (int axis = 0; axis < 3; axis++) spawn[axis] = candidate[axis];
                spawnAngles[0] = 0.0; spawnAngles[1] = anchorAngles[1]; spawnAngles[2] = 0.0;
                found = true;
            }
        }
    }
    return found;
}

bool StartAPCConvoy(int owner, const float target[3], bool supportCall)
{
    if (!IsValidClient(owner, true))
        return false;
    if (g_iAPCModelIndex <= 0)
    {
        PrintToChat(owner, "\x04[MW2]\x01 APC model is missing. Check the configured CS:S Militia van model path on the server and clients.");
        return false;
    }

    float spawn[3], angles[3];
    if (!FindOpenAPCSpawn(GetClientTeam(owner), spawn, angles))
    {
        PrintToChat(owner, "\x04[MW2]\x01 No clear APC deployment area found near team spawn; call-in returned.");
        return false;
    }
    // Stage the vehicle above a known clear landing point. It descends under script control,
    // then starts its ground route; this avoids a prop being initialized inside the floor.
    float airSpawn[3];
    airSpawn[0] = spawn[0];
    airSpawn[1] = spawn[1];
    airSpawn[2] = spawn[2] + 720.0;
    int apc = CreateManagedModelAsset(g_sAPCModel, Asset_APC, GetClientUserId(owner), GetClientTeam(owner),
        airSpawn, angles, g_cvAPCHealth.FloatValue, g_cvAPCLifetime.FloatValue);
    if (apc <= MaxClients || apc >= MW2_MAX_ASSET_ENTS || !IsValidEntity(apc))
    {
        PrintToChat(owner, "\x04[MW2]\x01 APC creation failed. Check model collision data and server console errors.");
        return false;
    }
    float modelScale = g_cvAPCModelScale.FloatValue;
    if (modelScale < 0.15) modelScale = 0.15;
    if (modelScale > 1.0) modelScale = 1.0;
    if (HasEntProp(apc, Prop_Send, "m_flModelScale"))
        SetEntPropFloat(apc, Prop_Send, "m_flModelScale", modelScale);
    float apcMins[3], apcMaxs[3];
    GetAPCCollisionHull(apcMins, apcMaxs);
    if (HasEntProp(apc, Prop_Data, "m_vecMins")) SetEntPropVector(apc, Prop_Data, "m_vecMins", apcMins);
    if (HasEntProp(apc, Prop_Data, "m_vecMaxs")) SetEntPropVector(apc, Prop_Data, "m_vecMaxs", apcMaxs);
    g_bManagedAPCDropping[apc] = true;
    for (int axis = 0; axis < 3; axis++)
        g_vManagedAPCLanding[apc][axis] = spawn[axis];
    for (int axis = 0; axis < 3; axis++)
    {
        g_vManagedAssetTarget[apc][axis] = target[axis];
        g_vManagedAssetHomeTarget[apc][axis] = target[axis];
    }
    g_fManagedAssetNextTargetScan[apc] = GetGameTime() + 0.05;
    g_fManagedAssetStuckSince[apc] = 0.0;
    g_fManagedAssetNextThink[apc] = GetGameTime();
    PrintToChatAll("\x04[MW2]\x03 %N\x01 deployed an APC convoy. It is moving from team spawn to the marked defensive position!", owner);
    if (supportCall)
        g_fSupportCooldown[owner] = GetGameTime() + SUPPORT_COOLDOWN;
    return true;
}

public bool TraceFilter_APCPath(int entity, int contentsMask, any data)
{
    if (entity == data || (entity >= 1 && entity <= MaxClients))
        return false;
    return true;
}

bool APCStepIsClear(int entity, const float start[3], const float finish[3])
{
    // Small van-sized chassis clearance envelope, deliberately independent of model hitboxes.
    float mins[3], maxs[3];
    GetAPCCollisionHull(mins, maxs);
    Handle trace = TR_TraceHullFilterEx(start, finish, mins, maxs, MASK_SOLID, TraceFilter_APCPath, entity);
    if (trace == INVALID_HANDLE)
        return false;
    bool clear = !TR_DidHit(trace) && !TR_StartSolid(trace);
    delete trace;
    return clear;
}

// Skeleton-inspired behavior adapter. This does not instantiate TF2's
// native Skeleton entity; it recreates the useful target-acquisition behavior
// for the CS:S APC and aircraft controllers using native player positions.
bool FindNearestVehicleEnemy(int team, const float origin[3], float radius, float point[3])
{
    int best = 0;
    float bestDistance = radius;
    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;

        float enemyOrigin[3];
        GetClientAbsOrigin(enemy, enemyOrigin);
        float distance = GetVectorDistance(origin, enemyOrigin);
        if (distance < bestDistance)
        {
            bestDistance = distance;
            best = enemy;
            for (int axis = 0; axis < 3; axis++)
                point[axis] = enemyOrigin[axis];
        }
    }
    return best > 0;
}

bool FindVehicleEnemyCluster(int team, const float anchor[3], float radius, float point[3])
{
    float sum[3] = {0.0, 0.0, 0.0};
    int count = 0;
    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;

        float enemyOrigin[3];
        GetClientAbsOrigin(enemy, enemyOrigin);
        if (GetVectorDistance(anchor, enemyOrigin) > radius)
            continue;

        for (int axis = 0; axis < 3; axis++)
            sum[axis] += enemyOrigin[axis];
        count++;
    }

    if (count <= 0)
        return false;

    for (int axis = 0; axis < 3; axis++)
        point[axis] = sum[axis] / float(count);
    point[2] = anchor[2];
    return true;
}

void UpdateAPCSkeletonPursuit(int entity, const float origin[3], float now)
{
    // Once the convoy falls back to guarding its last reachable position, do not
    // let the nearby-enemy scanner retarget it and restart the blocked route.
    if (g_bManagedAPCGuarding[entity])
        return;
    if (now < g_fManagedAssetNextTargetScan[entity])
        return;
    g_fManagedAssetNextTargetScan[entity] = now + 0.10;

    float enemyPoint[3];
    if (FindNearestVehicleEnemy(g_iManagedAssetTeam[entity], origin, g_cvAPCRange.FloatValue, enemyPoint))
    {
        for (int axis = 0; axis < 3; axis++)
            g_vManagedAssetTarget[entity][axis] = enemyPoint[axis];
        g_fManagedAssetHuntUntil[entity] = now + 2.75;
        return;
    }

    if (now >= g_fManagedAssetHuntUntil[entity])
    {
        for (int axis = 0; axis < 3; axis++)
            g_vManagedAssetTarget[entity][axis] = g_vManagedAssetHomeTarget[entity][axis];
    }
}

void UpdateBomberSkeletonPursuit(int entity, const float origin[3], float now)
{
    if (g_bManagedAssetAttackStarted[entity] || now < g_fManagedAssetNextTargetScan[entity])
        return;
    g_fManagedAssetNextTargetScan[entity] = now + 0.55;

    float home[3], cluster[3];
    for (int axis = 0; axis < 3; axis++)
        home[axis] = g_vManagedAssetHomeTarget[entity][axis];

    if (FindVehicleEnemyCluster(g_iManagedAssetTeam[entity], home, 950.0, cluster))
    {
        // Smoothly bias the strike point toward the live enemy cluster rather
        // than snapping the bomber to a single moving player's position.
        for (int axis = 0; axis < 2; axis++)
            g_vManagedAssetTarget[entity][axis] = home[axis] * 0.55 + cluster[axis] * 0.45;
        g_vManagedAssetTarget[entity][2] = home[2];
    }
    else
    {
        for (int axis = 0; axis < 3; axis++)
            g_vManagedAssetTarget[entity][axis] = home[axis];
    }

    float desired[3], current[3], steered[3];
    MakeVectorFromPoints(origin, g_vManagedAssetTarget[entity], desired);
    desired[2] = 0.0;
    if (GetVectorLength(desired) < 0.01)
        return;
    NormalizeVector(desired, desired);

    for (int axis = 0; axis < 3; axis++)
        current[axis] = g_vManagedAssetVelocity[entity][axis];
    current[2] = 0.0;
    if (GetVectorLength(current) < 0.01)
    {
        current[0] = desired[0];
        current[1] = desired[1];
        current[2] = desired[2];
    }
    else
        NormalizeVector(current, current);

    for (int axis = 0; axis < 3; axis++)
        steered[axis] = current[axis] * 0.78 + desired[axis] * 0.22;
    NormalizeVector(steered, steered);
    for (int axis = 0; axis < 3; axis++)
        g_vManagedAssetVelocity[entity][axis] = steered[axis] * 700.0;
}

void TickAPC(int entity, float now)
{
    float origin[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);
    if (g_bManagedAPCDropping[entity])
    {
        float landing[3];
        for (int axis = 0; axis < 3; axis++)
            landing[axis] = g_vManagedAPCLanding[entity][axis];
        float stepDown = 950.0 * APC_MOVE_INTERVAL;
        if (origin[2] - landing[2] > stepDown)
        {
            origin[2] -= stepDown;
            TeleportEntity(entity, origin, NULL_VECTOR, NULL_VECTOR);
            return;
        }
        origin[2] = landing[2];
        TeleportEntity(entity, origin, NULL_VECTOR, NULL_VECTOR);
        g_bManagedAPCDropping[entity] = false;
        g_fManagedAssetStuckSince[entity] = 0.0;
        PrintToChatAll("\x04[MW2]\x03 An APC has landed and is joining the fight!");
        return;
    }
    if (g_bManagedAPCJumping[entity])
    {
        float duration = g_cvAPCJumpDuration.FloatValue;
        float progress = (now - g_fManagedAPCJumpStartTime[entity]) / duration;
        if (progress >= 1.0)
        {
            float landed[3];
            for (int axis = 0; axis < 3; axis++)
                landed[axis] = g_vManagedAPCJumpEnd[entity][axis];
            TeleportEntity(entity, landed, g_vManagedAPCJumpAngles[entity], NULL_VECTOR);
            g_bManagedAPCJumping[entity] = false;
            g_fManagedAssetStuckSince[entity] = 0.0;
            return;
        }
        if (progress < 0.0) progress = 0.0;
        float jumpPosition[3];
        for (int axis = 0; axis < 3; axis++)
            jumpPosition[axis] = g_vManagedAPCJumpStart[entity][axis]
                + (g_vManagedAPCJumpEnd[entity][axis] - g_vManagedAPCJumpStart[entity][axis]) * progress;
        jumpPosition[2] += Sine(progress * 3.14159265) * g_fManagedAPCJumpHeight[entity];
        TeleportEntity(entity, jumpPosition, g_vManagedAPCJumpAngles[entity], NULL_VECTOR);
        return;
    }
    UpdateAPCSkeletonPursuit(entity, origin, now);
    if (now >= g_fManagedAssetNextAttack[entity])
        FireAPCTurret(entity, origin, now);
    float target[3];
    for (int axis = 0; axis < 3; axis++) target[axis] = g_vManagedAssetTarget[entity][axis];
    float delta[3];
    MakeVectorFromPoints(origin, target, delta);
    delta[2] = 0.0;
    float distance = GetVectorLength(delta);

    if (distance > 100.0 && now < g_fManagedAssetExpires[entity] - 0.1)
    {
        NormalizeVector(delta, delta);
        static const float turnOffsets[13] = {0.0, 0.349066, -0.349066, 0.785398, -0.785398, 1.22173, -1.22173, 1.74533, -1.74533, 2.26893, -2.26893, 2.79253, -2.79253};
        bool moved = false;
        float step = g_cvAPCSpeed.FloatValue * APC_MOVE_INTERVAL;
        if (step > distance) step = distance;
        for (int attempt = 0; attempt < sizeof(turnOffsets); attempt++)
        {
            float dir[3], candidate[3], yaw;
            yaw = turnOffsets[attempt];
            dir[0] = delta[0] * Cosine(yaw) - delta[1] * Sine(yaw);
            dir[1] = delta[0] * Sine(yaw) + delta[1] * Cosine(yaw);
            dir[2] = 0.0;
            candidate[0] = origin[0] + dir[0] * step;
            candidate[1] = origin[1] + dir[1] * step;
            candidate[2] = origin[2];
            if (!APCStepIsClear(entity, origin, candidate))
                continue;

            float look[3];
            look[0] = candidate[0]; look[1] = candidate[1]; look[2] = candidate[2] + 120.0;
            float floorEnd[3];
            floorEnd[0] = candidate[0]; floorEnd[1] = candidate[1]; floorEnd[2] = candidate[2] - 260.0;
            Handle groundTrace = TR_TraceRayFilterEx(look, floorEnd, MASK_SOLID, RayType_EndPoint, TraceFilter_APCPath, entity);
            if (groundTrace != INVALID_HANDLE)
            {
                if (TR_DidHit(groundTrace))
                {
                    float hit[3];
                    TR_GetEndPosition(hit, groundTrace);
                    candidate[2] = hit[2] + 6.0;
                }
                delete groundTrace;
            }
            float angles[3];
            GetVectorAngles(dir, angles);
            TeleportEntity(entity, candidate, angles, NULL_VECTOR);
            g_fManagedAssetStuckSince[entity] = 0.0;
            moved = true;
            break;
        }
        if (!moved && TryStartAPCJump(entity, origin, delta, now))
            return;
        if (!moved)
        {
            if (g_fManagedAssetStuckSince[entity] <= 0.0)
                g_fManagedAssetStuckSince[entity] = now;
            else if (now - g_fManagedAssetStuckSince[entity] >= 1.25)
            {
                // Try a lateral escape before abandoning the convoy route.
                bool recovered = false;
                static const float escapeAngles[8] = {0.785398, -0.785398, 1.570796, -1.570796, 2.356194, -2.356194, 3.141593, 0.0};
                for (int escape = 0; escape < sizeof(escapeAngles) && !recovered; escape++)
                {
                    float direction[3], candidate[3];
                    direction[0] = delta[0] * Cosine(escapeAngles[escape]) - delta[1] * Sine(escapeAngles[escape]);
                    direction[1] = delta[0] * Sine(escapeAngles[escape]) + delta[1] * Cosine(escapeAngles[escape]);
                    direction[2] = 0.0;
                    candidate[0] = origin[0] + direction[0] * 128.0;
                    candidate[1] = origin[1] + direction[1] * 128.0;
                    candidate[2] = origin[2];
                    if (!APCStepIsClear(entity, origin, candidate)) continue;
                    float floorStart[3], floorEnd[3], ground[3];
                    floorStart[0] = candidate[0]; floorStart[1] = candidate[1]; floorStart[2] = candidate[2] + 180.0;
                    floorEnd[0] = candidate[0]; floorEnd[1] = candidate[1]; floorEnd[2] = candidate[2] - 300.0;
                    Handle recoveryTrace = TR_TraceRayFilterEx(floorStart, floorEnd, MASK_SOLID, RayType_EndPoint, TraceFilter_APCPath, entity);
                    bool groundFound = recoveryTrace != INVALID_HANDLE && TR_DidHit(recoveryTrace);
                    if (groundFound) TR_GetEndPosition(ground, recoveryTrace);
                    if (recoveryTrace != INVALID_HANDLE) delete recoveryTrace;
                    if (!groundFound) continue;
                    candidate[2] = ground[2] + 8.0;
                    if (!APCStepIsClear(entity, candidate, candidate)) continue;
                    float recoveryAngles[3];
                    GetVectorAngles(direction, recoveryAngles);
                    TeleportEntity(entity, candidate, recoveryAngles, NULL_VECTOR);
                    g_fManagedAssetStuckSince[entity] = 0.0;
                    recovered = true;
                }
                if (recovered) return;
                if (now - g_fManagedAssetStuckSince[entity] >= 9.0)
                {
                    // This SourcePawn controller cannot reproduce TF2 native NextBot/navmesh movement.
                    // Latch a stationary guard state: nearby enemies must not restart the blocked route.
                    g_bManagedAPCGuarding[entity] = true;
                    g_vManagedAssetTarget[entity][0] = origin[0];
                    g_vManagedAssetTarget[entity][1] = origin[1];
                    g_vManagedAssetTarget[entity][2] = origin[2];
                    g_vManagedAssetHomeTarget[entity][0] = origin[0];
                    g_vManagedAssetHomeTarget[entity][1] = origin[1];
                    g_vManagedAssetHomeTarget[entity][2] = origin[2];
                    PrintToChatAll("\x04[MW2]\x01 APC route remains blocked after recovery attempts; it will guard the last reachable position.");
                }
            }
        }
    }
    else
    {
        g_vManagedAssetTarget[entity][0] = origin[0];
        g_vManagedAssetTarget[entity][1] = origin[1];
        g_vManagedAssetTarget[entity][2] = origin[2];
    }
}

public bool TraceFilter_APCFire(int entity, int contentsMask, any data)
{
    return entity != data;
}

bool IsManagedCombatTarget(int entity)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS || !g_bManagedAsset[entity])
        return false;
    ManagedAssetType type = view_as<ManagedAssetType>(g_iManagedAssetType[entity]);
    return type == Asset_APC || type == Asset_Sentry || type == Asset_Dispenser
        || type == Asset_Chopper || type == Asset_Gunship
        || type == Asset_Rocket || type == Asset_Grenade;
}

// Stock CS:S bots only select player characters as combat enemies. This helper
// gives our scripted weapons a team-aware target list of managed MW2 props.
bool FindManagedPropTarget(int team, const float start[3], float range, int ignoreEntity,
    int &bestTarget, float bestEnd[3])
{
    bestTarget = 0;
    float bestDistance = range;
    for (int candidate = MaxClients + 1; candidate < MW2_MAX_ASSET_ENTS; candidate++)
    {
        if (candidate == ignoreEntity || !IsManagedCombatTarget(candidate)
            || g_iManagedAssetTeam[candidate] == team || !IsValidEntity(candidate))
            continue;

        float end[3];
        GetEntPropVector(candidate, Prop_Data, "m_vecOrigin", end);
        switch (g_iManagedAssetType[candidate])
        {
            case Asset_APC: end[2] += 36.0;
            case Asset_Sentry: end[2] += 42.0;
            case Asset_Dispenser: end[2] += 28.0;
        }
        float distance = GetVectorDistance(start, end);
        if (distance >= bestDistance)
            continue;

        Handle trace = TR_TraceRayFilterEx(start, end, MASK_SHOT, RayType_EndPoint,
            TraceFilter_APCFire, ignoreEntity);
        bool visible = false;
        if (trace != INVALID_HANDLE)
        {
            visible = TR_DidHit(trace) && TR_GetEntityIndex(trace) == candidate;
            delete trace;
        }
        if (!visible)
            continue;

        bestTarget = candidate;
        bestDistance = distance;
        for (int axis = 0; axis < 3; axis++)
            bestEnd[axis] = end[axis];
    }
    return bestTarget > 0;
}

float NormalizeSentryAngle(float angle)
{
    while (angle > 180.0)
        angle -= 360.0;
    while (angle < -180.0)
        angle += 360.0;
    return angle;
}

bool FindManagedSentryTarget(int entity, const float start[3], float range, int &bestTarget, float bestEnd[3])
{
    bestTarget = 0;
    float bestDistance = range;
    int team = g_iManagedAssetTeam[entity];

    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;

        float eye[3], chest[3];
        GetClientEyePosition(enemy, eye);
        GetClientAbsOrigin(enemy, chest);
        chest[2] += 38.0;
        float distance = GetVectorDistance(start, eye);
        if (distance > bestDistance)
            continue;

        bool visible = false;
        float visiblePoint[3];
        // Check eyes and upper torso so railings and low cover do not make
        // a valid target disappear from a stationary sentry.
        for (int point = 0; point < 2 && !visible; point++)
        {
            float end[3];
            if (point == 0)
            {
                for (int axis = 0; axis < 3; axis++) end[axis] = eye[axis];
            }
            else
            {
                for (int axis = 0; axis < 3; axis++) end[axis] = chest[axis];
            }
            Handle trace = TR_TraceRayFilterEx(start, end, MASK_SHOT, RayType_EndPoint, TraceFilter_APCFire, entity);
            if (trace != INVALID_HANDLE)
            {
                visible = TR_DidHit(trace) && TR_GetEntityIndex(trace) == enemy;
                delete trace;
            }
            if (visible)
            {
                for (int axis = 0; axis < 3; axis++) visiblePoint[axis] = end[axis];
            }
        }

        if (visible)
        {
            bestTarget = enemy;
            bestDistance = distance;
            for (int axis = 0; axis < 3; axis++) bestEnd[axis] = visiblePoint[axis];
        }
    }

    int propTarget;
    float propEnd[3];
    if (FindManagedPropTarget(team, start, bestDistance, entity, propTarget, propEnd))
    {
        bestTarget = propTarget;
        for (int axis = 0; axis < 3; axis++)
            bestEnd[axis] = propEnd[axis];
    }
    return bestTarget > 0;
}

bool FindLevel3SentryTarget(int entity, const float start[3], int &bestTarget, float bestEnd[3])
{
    return FindManagedSentryTarget(entity, start, g_cvSentry3Range.FloatValue, bestTarget, bestEnd);
}

void LaunchLevel3SentryRocket(int entity, const float start[3], const float target[3], float now)
{
    if (g_iManagedAssetSentryRocketAmmo[entity] <= 0
        || now < g_fManagedAssetSentryNextRocket[entity])
        return;

    float direction[3], angles[3], zeroVelocity[3] = {0.0, 0.0, 0.0};
    MakeVectorFromPoints(start, target, direction);
    NormalizeVector(direction, direction);
    GetVectorAngles(direction, angles);

    int ownerUserId = g_iManagedAssetOwnerUserId[entity];
    int team = g_iManagedAssetTeam[entity];
    int projectile = -1;
    // Prefer the stock CS:S HE grenade world model for this scripted rocket.
    // Its movement and blast are still controlled by the MW2 payload system.
    if (g_iGrenadeModelIndex > 0)
        projectile = CreateManagedModelAsset(g_sGrenadeModel, Asset_Rocket, ownerUserId, team,
            start, angles, 18.0, 5.0);
    else if (g_iRocketModelIndex > 0)
        projectile = CreateManagedModelAsset(g_sRocketModel, Asset_Rocket, ownerUserId, team,
            start, angles, 18.0, 5.0);

    if (projectile > MaxClients && projectile < MW2_MAX_ASSET_ENTS && IsValidEntity(projectile))
    {
        SetPayloadData(projectile, target, zeroVelocity,
            g_cvSentry3RocketDamage.FloatValue, g_cvSentry3RocketRadius.FloatValue, false);
        g_bManagedAssetSentryRocketPayload[projectile] = true;
    }
    else
    {
        CreateTimer(0.45, Timer_DelayedPayloadImpact,
            CreateDataPackForPayload(ownerUserId, team, target,
                g_cvSentry3RocketDamage.FloatValue, g_cvSentry3RocketRadius.FloatValue, false, true),
            TIMER_FLAG_NO_MAPCHANGE);
    }

    g_iManagedAssetSentryRocketAmmo[entity]--;
    g_fManagedAssetSentryNextRocket[entity] = now + g_cvSentry3RocketInterval.FloatValue;
}

void TickLevel3Sentry(int entity, float now)
{
    float origin[3], start[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);
    start[0] = origin[0];
    start[1] = origin[1];
    start[2] = origin[2] + 50.0;

    int target = 0;
    float targetPosition[3];
    bool hasTarget = FindLevel3SentryTarget(entity, start, target, targetPosition);
    g_iManagedAssetSentryTarget[entity] = target;

    float desiredYaw = g_fManagedAssetSentryBaseYaw[entity];
    float desiredPitch = 0.0;
    if (hasTarget)
    {
        float direction[3], desiredAngles[3];
        MakeVectorFromPoints(start, targetPosition, direction);
        GetVectorAngles(direction, desiredAngles);
        desiredYaw = desiredAngles[1];
        desiredPitch = NormalizeSentryAngle(desiredAngles[0]);
        if (desiredPitch > 50.0)
            desiredPitch = 50.0;
        if (desiredPitch < -50.0)
            desiredPitch = -50.0;
    }
    else
    {
        desiredYaw += float(g_iManagedAssetSentrySweepDirection[entity]) * 50.0;
        float sweepDifference = NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity]);
        if (FloatAbs(sweepDifference) < 3.0)
        {
            g_iManagedAssetSentrySweepDirection[entity] *= -1;
            desiredYaw = g_fManagedAssetSentryBaseYaw[entity]
                + float(g_iManagedAssetSentrySweepDirection[entity]) * 50.0;
        }
    }

    // Servo movement mirrors TF2's search/attack state machine: slow scanning,
    // faster tracking, pitch clamping and a small alignment tolerance.
    float yawDifference = NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity]);
    float yawRate = hasTarget ? 200.0 : 90.0;
    float maxYawStep = yawRate * AIR_ASSET_INTERVAL;
    if (yawDifference > maxYawStep)
        yawDifference = maxYawStep;
    else if (yawDifference < -maxYawStep)
        yawDifference = -maxYawStep;
    g_fManagedAssetSentryYaw[entity] = NormalizeSentryAngle(g_fManagedAssetSentryYaw[entity] + yawDifference);

    float pitchDifference = desiredPitch - g_fManagedAssetSentryPitch[entity];
    float maxPitchStep = 150.0 * AIR_ASSET_INTERVAL;
    if (pitchDifference > maxPitchStep)
        pitchDifference = maxPitchStep;
    else if (pitchDifference < -maxPitchStep)
        pitchDifference = -maxPitchStep;
    g_fManagedAssetSentryPitch[entity] += pitchDifference;

    float sentryAngles[3];
    if (g_bManagedAssetTF2SentryVisual[entity]
        && HasEntProp(entity, Prop_Send, "m_flPoseParameter")
        && GetEntPropArraySize(entity, Prop_Send, "m_flPoseParameter") >= 2)
    {
        // Keep the model upright and drive the TF2 head through aim_pitch (0)
        // and aim_yaw (1), leaving the base at its deployment orientation.
        float relativeYaw = NormalizeSentryAngle(
            g_fManagedAssetSentryYaw[entity] - g_fManagedAssetSentryBaseYaw[entity]);
        float pitchValue = (g_fManagedAssetSentryPitch[entity] + 50.0) / 100.0;
        float yawValue = (relativeYaw + 180.0) / 360.0;
        SetEntPropFloat(entity, Prop_Send, "m_flPoseParameter", pitchValue, 0);
        SetEntPropFloat(entity, Prop_Send, "m_flPoseParameter", yawValue, 1);
        sentryAngles[0] = 0.0;
        sentryAngles[1] = g_fManagedAssetSentryBaseYaw[entity];
        sentryAngles[2] = 0.0;
    }
    else
    {
        // Fallback turrets rotate in yaw only; never pitch the whole prop.
        sentryAngles[0] = 0.0;
        sentryAngles[1] = g_fManagedAssetSentryYaw[entity];
        sentryAngles[2] = 0.0;
    }
    TeleportEntity(entity, NULL_VECTOR, sentryAngles, NULL_VECTOR);

    if (!hasTarget)
    {
        SetTF2SentryAnimation(entity, "idle_off");
        return;
    }

    bool aligned = FloatAbs(NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity])) <= 8.0
        && FloatAbs(desiredPitch - g_fManagedAssetSentryPitch[entity]) <= 8.0;
    if (!aligned)
    {
        SetTF2SentryAnimation(entity, "idle_off");
        return;
    }

    int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[entity]);
    if (owner <= 0 || !IsClientInGame(owner))
        owner = 0;

    if (g_iManagedAssetSentryShellAmmo[entity] > 0 && now >= g_fManagedAssetNextAttack[entity])
    {
        // CS:S hitscan bullet damage plus a visible tracer keeps the sentry
        // independent of TF2's custom projectile/entity classes.
        SDKHooks_TakeDamage(target, entity, owner, g_cvSentry3BulletDamage.FloatValue, DMG_BULLET);
        g_iManagedAssetSentryShellAmmo[entity]--;
        EmitSoundToAll("weapons/m249/m249-1.wav", entity, SNDCHAN_WEAPON,
            SNDLEVEL_GUNFIRE, SND_NOFLAGS, 0.75, SNDPITCH_NORMAL);

        if (g_iAPCTracerSprite > 0)
        {
            int color[4];
            if (g_iManagedAssetTeam[entity] == TEAM_T)
            {
                color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230;
            }
            else
            {
                color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230;
            }
            TE_SetupBeamPoints(start, targetPosition, g_iAPCTracerSprite, 0, 0, 0,
                0.06, 1.7, 0.5, 0, 0.0, color, 0);
            TE_SendToAll(0.0);
        }
        g_fManagedAssetNextAttack[entity] = now + g_cvSentry3FireInterval.FloatValue;
    }
    LaunchLevel3SentryRocket(entity, start, targetPosition, now);
}

void TickBasicSentry(int entity, float now)
{
    float origin[3], start[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);
    start[0] = origin[0]; start[1] = origin[1]; start[2] = origin[2] + 58.0;

    int target = 0;
    float targetPosition[3];
    bool hasTarget = FindManagedSentryTarget(entity, start,
        (g_fManagedAssetRadius[entity] > 0.0) ? g_fManagedAssetRadius[entity] : 1250.0,
        target, targetPosition);
    g_iManagedAssetSentryTarget[entity] = target;

    float desiredYaw = g_fManagedAssetSentryBaseYaw[entity];
    float desiredPitch = 0.0;
    if (hasTarget)
    {
        float direction[3], desiredAngles[3];
        MakeVectorFromPoints(start, targetPosition, direction);
        GetVectorAngles(direction, desiredAngles);
        desiredYaw = desiredAngles[1];
        desiredPitch = NormalizeSentryAngle(desiredAngles[0]);
        if (desiredPitch > 45.0) desiredPitch = 45.0;
        if (desiredPitch < -45.0) desiredPitch = -45.0;
    }
    else
    {
        desiredYaw = g_fManagedAssetSentryBaseYaw[entity]
            + float(g_iManagedAssetSentrySweepDirection[entity]) * SENTRY_BASIC_SWEEP;
        float sweepDifference = NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity]);
        if (FloatAbs(sweepDifference) < 4.0)
        {
            g_iManagedAssetSentrySweepDirection[entity] *= -1;
            desiredYaw = g_fManagedAssetSentryBaseYaw[entity]
                + float(g_iManagedAssetSentrySweepDirection[entity]) * SENTRY_BASIC_SWEEP;
        }
    }

    float yawDifference = NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity]);
    float maxYawStep = (hasTarget ? 240.0 : 110.0) * SENTRY_BASIC_INTERVAL;
    if (yawDifference > maxYawStep) yawDifference = maxYawStep;
    else if (yawDifference < -maxYawStep) yawDifference = -maxYawStep;
    g_fManagedAssetSentryYaw[entity] = NormalizeSentryAngle(g_fManagedAssetSentryYaw[entity] + yawDifference);

    float pitchDifference = desiredPitch - g_fManagedAssetSentryPitch[entity];
    float maxPitchStep = 170.0 * SENTRY_BASIC_INTERVAL;
    if (pitchDifference > maxPitchStep) pitchDifference = maxPitchStep;
    else if (pitchDifference < -maxPitchStep) pitchDifference = -maxPitchStep;
    g_fManagedAssetSentryPitch[entity] += pitchDifference;

    float turretAngles[3];
    if (g_bManagedAssetTF2SentryVisual[entity]
        && HasEntProp(entity, Prop_Send, "m_flPoseParameter")
        && GetEntPropArraySize(entity, Prop_Send, "m_flPoseParameter") >= 2)
    {
        float relativeYaw = NormalizeSentryAngle(g_fManagedAssetSentryYaw[entity] - g_fManagedAssetSentryBaseYaw[entity]);
        SetEntPropFloat(entity, Prop_Send, "m_flPoseParameter", (g_fManagedAssetSentryPitch[entity] + 50.0) / 100.0, 0);
        SetEntPropFloat(entity, Prop_Send, "m_flPoseParameter", (relativeYaw + 180.0) / 360.0, 1);
        turretAngles[0] = 0.0; turretAngles[1] = g_fManagedAssetSentryBaseYaw[entity]; turretAngles[2] = 0.0;
    }
    else
    {
        // Fallback props may track in yaw only; never tip the complete turret.
        turretAngles[0] = 0.0;
        turretAngles[1] = g_fManagedAssetSentryYaw[entity];
        turretAngles[2] = 0.0;
    }
    TeleportEntity(entity, NULL_VECTOR, turretAngles, NULL_VECTOR);

    if (!hasTarget)
    {
        SetTF2SentryAnimation(entity, "idle_off");
        return;
    }
    bool aligned = FloatAbs(NormalizeSentryAngle(desiredYaw - g_fManagedAssetSentryYaw[entity])) <= 9.0
        && FloatAbs(desiredPitch - g_fManagedAssetSentryPitch[entity]) <= 9.0;
    if (!aligned)
    {
        SetTF2SentryAnimation(entity, "idle_off");
        return;
    }
    if (now < g_fManagedAssetNextAttack[entity]) return;

    int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[entity]);
    if (owner <= 0 || !IsClientInGame(owner)) owner = 0;
    float damage = (g_fManagedAssetDamage[entity] > 0.0) ? g_fManagedAssetDamage[entity] : 12.0;
    SDKHooks_TakeDamage(target, entity, owner, damage, DMG_BULLET);
    EmitSoundToAll("weapons/m249/m249-1.wav", entity, SNDCHAN_WEAPON, SNDLEVEL_GUNFIRE, SND_NOFLAGS, 0.65, SNDPITCH_NORMAL);
    if (g_iAPCTracerSprite > 0)
    {
        int color[4];
        if (g_iManagedAssetTeam[entity] == TEAM_T) { color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230; }
        else { color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230; }
        TE_SetupBeamPoints(start, targetPosition, g_iAPCTracerSprite, 0, 0, 0, 0.06, 1.5, 0.5, 0, 0.0, color, 0);
        TE_SendToAll(0.0);
    }
    g_fManagedAssetNextAttack[entity] = now + ((g_fManagedAssetAttackInterval[entity] > 0.05) ? g_fManagedAssetAttackInterval[entity] : 0.34);
}
void FireAPCTurret(int entity, const float origin[3], float now)
{
    int team = g_iManagedAssetTeam[entity];
    float start[3];
    start[0] = origin[0]; start[1] = origin[1]; start[2] = origin[2] + 36.0;
    int bestTarget = 0;
    float bestDistance = (g_fManagedAssetRadius[entity] > 0.0) ? g_fManagedAssetRadius[entity] : g_cvAPCRange.FloatValue;
    float bestEnd[3];

    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;
        float end[3];
        GetClientEyePosition(enemy, end);
        float distance = GetVectorDistance(start, end);
        if (distance > bestDistance)
            continue;
        Handle trace = TR_TraceRayFilterEx(start, end, MASK_SHOT, RayType_EndPoint, TraceFilter_APCFire, entity);
        bool visible = false;
        if (trace != INVALID_HANDLE)
        {
            visible = TR_DidHit(trace) && TR_GetEntityIndex(trace) == enemy;
            delete trace;
        }
        if (visible)
        {
            bestTarget = enemy;
            bestDistance = distance;
            for (int axis = 0; axis < 3; axis++) bestEnd[axis] = end[axis];
        }
    }

    int propTarget;
    float propEnd[3];
    if (FindManagedPropTarget(team, start, bestDistance, entity, propTarget, propEnd))
    {
        bestTarget = propTarget;
        for (int axis = 0; axis < 3; axis++)
            bestEnd[axis] = propEnd[axis];
    }

    if (bestTarget > 0)
    {
        int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[entity]);
        if (owner <= 0 || !IsClientInGame(owner)) owner = 0;
        SDKHooks_TakeDamage(bestTarget, entity, owner, g_fManagedAssetDamage[entity] > 0.0 ? g_fManagedAssetDamage[entity] : g_cvAPCFireDamage.FloatValue, DMG_BULLET);

        if (g_iAPCTracerSprite > 0)
        {
            int color[4];
            if (team == TEAM_T)
            {
                color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230;
            }
            else
            {
                color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230;
            }
            TE_SetupBeamPoints(start, bestEnd, g_iAPCTracerSprite, 0, 0, 0,
                0.07, 2.0, 0.6, 0, 0.0, color, 0);
            TE_SendToAll(0.0);
        }

        float direction[3], angles[3];
        MakeVectorFromPoints(start, bestEnd, direction);
        GetVectorAngles(direction, angles);
        TeleportEntity(entity, NULL_VECTOR, angles, NULL_VECTOR);
    }
    g_fManagedAssetNextAttack[entity] = now + ((g_fManagedAssetAttackInterval[entity] > 0.05) ? g_fManagedAssetAttackInterval[entity] : 0.28);
}

// -----------------------------------------------------------------------------
// Aircraft fly-bys and shot-down HL2 payload props
// -----------------------------------------------------------------------------

bool SnapStrikePointToGround(const float requested[3], float snapped[3])
{
    float start[3], end[3];
    start[0] = requested[0]; start[1] = requested[1]; start[2] = requested[2] + 256.0;
    end[0] = requested[0]; end[1] = requested[1]; end[2] = requested[2] - 1024.0;
    Handle trace = TR_TraceRayFilterEx(start, end, MASK_SOLID, RayType_EndPoint, TraceFilter_APCPath, -1);
    bool found = trace != INVALID_HANDLE && TR_DidHit(trace);
    if (found)
    {
        TR_GetEndPosition(snapped, trace);
        snapped[2] += 8.0;
    }
    if (trace != INVALID_HANDLE)
        delete trace;
    if (!found)
        for (int axis = 0; axis < 3; axis++)
            snapped[axis] = requested[axis];
    return found;
}

void PlayCombineDropshipAmbience(const float point[3])
{
    static const char combineEngine[] = "npc/combine_gunship/gunship_engine_loop3.wav";
    if (FileExists("sound/npc/combine_gunship/gunship_engine_loop3.wav", true))
    {
        EmitSoundToAll(combineEngine, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_NONE,
            SND_NOFLAGS, 0.95, SNDPITCH_NORMAL, -1, point);
        return;
    }

    // Keep the flyby audible when the optional Half-Life 2 sound file has not
    // been installed into the CS:S game tree.
    PlayAirstrikeAmbience(false, point);
}

void PlayAirstrikeAmbience(bool helicopter, const float point[3])
{
    if (helicopter)
    {
        static const char helicopterSounds[][] =
        {
            "ambient/overhead/hel1.wav",
            "ambient/overhead/hel2.wav"
        };
        char sample[PLATFORM_MAX_PATH];
        strcopy(sample, sizeof(sample), helicopterSounds[GetRandomInt(0, sizeof(helicopterSounds) - 1)]);
        EmitSoundToAll(sample, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_NONE, SND_NOFLAGS,
            0.9, SNDPITCH_NORMAL, -1, point);
        LogMessage("[CSS-MW2] Broadcast helicopter flyby sound %s (global/no-attenuation).", sample);
    }
    else
    {
        static const char aircraftSounds[][] =
        {
            "ambient/overhead/plane1.wav",
            "ambient/overhead/plane2.wav",
            "ambient/overhead/plane3.wav"
        };
        char sample[PLATFORM_MAX_PATH];
        strcopy(sample, sizeof(sample), aircraftSounds[GetRandomInt(0, sizeof(aircraftSounds) - 1)]);
        EmitSoundToAll(sample, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_NONE, SND_NOFLAGS,
            0.9, SNDPITCH_NORMAL, -1, point);
        LogMessage("[CSS-MW2] Broadcast aircraft flyby sound %s (global/no-attenuation).", sample);
    }
}

bool StartDropshipFlyby(int owner, const float target[3])
{
    if (!IsValidClient(owner, true))
        return false;
    PlayCombineDropshipAmbience(target);
    if (g_iDropshipModelIndex <= 0)
    {
        PrintToChat(owner, "\x04[MW2]\x01 Combine Dropship model missing; the troop/barrel ability will still run, but the aircraft visual needs models/combine_dropship.mdl and its companions.");
        return false;
    }

    float direction[3], start[3], angles[3];
    float yaw = GetRandomFloat(0.0, 6.283185);
    direction[0] = Cosine(yaw);
    direction[1] = Sine(yaw);
    direction[2] = 0.0;
    start[0] = target[0] - direction[0] * 1050.0;
    start[1] = target[1] - direction[1] * 1050.0;
    start[2] = target[2] + g_cvAircraftAltitude.FloatValue + 180.0;
    GetVectorAngles(direction, angles);

    int dropship = CreateManagedModelAsset(g_sDropshipModel, Asset_Gunship, GetClientUserId(owner),
        GetClientTeam(owner), start, angles, g_cvAircraftHealth.FloatValue, 5.0);
    if (dropship <= MaxClients || dropship >= MW2_MAX_ASSET_ENTS || !IsValidEntity(dropship))
        return false;

    g_iManagedAssetAttackMode[dropship] = AirAttack_None;
    g_bManagedAssetAttackStarted[dropship] = true; // Fly across without launching a second scripted strike.
    g_fManagedAssetExpires[dropship] = GetGameTime() + 5.0;
    g_fManagedAssetNextTargetScan[dropship] = GetGameTime();
    for (int axis = 0; axis < 3; axis++)
    {
        g_vManagedAssetTarget[dropship][axis] = target[axis];
        g_vManagedAssetHomeTarget[dropship][axis] = target[axis];
        g_vManagedAssetVelocity[dropship][axis] = direction[axis] * 850.0;
    }
    return true;
}

bool StartAlienInvasion(int owner, const float target[3])
{
    if (!IsValidClient(owner, true) || GetClientTeam(owner) != TEAM_T
        || GetClientRole(owner) != Role_Heavy || g_iDoctrine[owner] != Doctrine_Support)
        return false;
    if (g_fSupportCooldown[owner] > GetGameTime())
        return false;

    float ground[3];
    SnapStrikePointToGround(target, ground);
    for (int axis = 0; axis < 3; axis++)
        g_vPendingReinforcementDropPoint[axis] = ground[axis];

    if (!StartManagedReinforcementCall(owner, Role_Heavy, -1, 4, Reinforce_Combine_SMG, true))
        return false;

    StartDropshipFlyby(owner, ground);
    g_fSupportCooldown[owner] = GetGameTime() + 180.0;
    PrintToChatAll("\x04[MW2]\x03 %N\x01 has called in an ALIEN INVASION! Four Combine troops are dropping into the area.", owner);
    return true;
}

bool StartExplosiveBarrelVolley(int owner, const float target[3])
{
    if (!IsValidClient(owner, true) || GetClientTeam(owner) != TEAM_T
        || GetClientRole(owner) != Role_Demoman || g_iDoctrine[owner] != Doctrine_Support)
        return false;
    if (g_fSupportCooldown[owner] > GetGameTime())
        return false;

    float ground[3];
    SnapStrikePointToGround(target, ground);
    StartDropshipFlyby(owner, ground);

    int created = 0;
    bool useBarrelModel = g_iBarrelModelIndex > 0;
    const int barrelCount = 7;
    for (int i = 0; i < barrelCount; i++)
    {
        float requested[3], impact[3], start[3], velocity[3], angles[3];
        requested[0] = ground[0] + GetRandomFloat(-210.0, 210.0);
        requested[1] = ground[1] + GetRandomFloat(-210.0, 210.0);
        requested[2] = ground[2];
        SnapStrikePointToGround(requested, impact);
        start[0] = impact[0];
        start[1] = impact[1];
        start[2] = impact[2] + 640.0 + float(i) * 18.0;
        velocity[0] = 0.0;
        velocity[1] = 0.0;
        velocity[2] = 0.0; // TickPayload applies gravity until impact.
        angles[0] = 0.0; angles[1] = GetRandomFloat(0.0, 360.0); angles[2] = 0.0;
        char modelPath[PLATFORM_MAX_PATH];
        strcopy(modelPath, sizeof(modelPath), useBarrelModel ? g_sBarrelModel : g_sGrenadeModel);
        int barrel = CreateManagedModelAsset(modelPath, Asset_Grenade, GetClientUserId(owner),
            GetClientTeam(owner), start, angles, 18.0, 8.0);
        if (barrel > MaxClients && barrel < MW2_MAX_ASSET_ENTS && IsValidEntity(barrel))
        {
            SetPayloadData(barrel, impact, velocity, 135.0, 280.0, false);
            created++;
        }
        else
        {
            CreateTimer(1.45 + float(i) * 0.08, Timer_DelayedPayloadImpact,
                CreateDataPackForPayload(GetClientUserId(owner), GetClientTeam(owner), impact, 135.0, 280.0, false), TIMER_FLAG_NO_MAPCHANGE);
            created++;
        }
    }
    if (created <= 0)
        return false;

    g_fSupportCooldown[owner] = GetGameTime() + 180.0;
    if (!useBarrelModel)
        PrintToChat(owner, "\x04[MW2]\x01 Explosive barrels are using the CS:S grenade visual fallback. Install the HL2 explosive barrel model for the intended look.");
    PrintToChatAll("\x04[MW2]\x03 %N\x01 called an EXPLOSIVE VOLLEY! Seven explosive payloads are falling into the target area.", owner);
    return true;
}

bool StartHelicopterSupport(int owner, const float target[3])
{
    if (!IsValidClient(owner, true) || GetClientTeam(owner) != TEAM_CT
        || GetClientRole(owner) != Role_Sniper || g_iDoctrine[owner] != Doctrine_Support)
        return false;
    if (g_fSupportCooldown[owner] > GetGameTime())
        return false;

    int helicopterModelIndex = (g_iChopperModelIndex > 0) ? g_iChopperModelIndex : g_iGunshipModelIndex;
    char helicopterModel[PLATFORM_MAX_PATH];
    bool usingGunshipFallback = g_iChopperModelIndex <= 0 && g_iGunshipModelIndex > 0;
    strcopy(helicopterModel, sizeof(helicopterModel), usingGunshipFallback ? g_sGunshipModel : g_sChopperModel);
    if (helicopterModelIndex <= 0)
    {
        PrintToChat(owner, "\x04[MW2]\x01 Helicopter/Gunship visual unavailable. Install a compatible Combine aircraft model first.");
        return false;
    }

    float ground[3];
    SnapStrikePointToGround(target, ground);
    PlayAirstrikeAmbience(true, ground);
    float start[3], angles[3], initialVelocity[3] = {0.0, 0.0, 0.0};
    float phase = GetRandomFloat(0.0, 6.283185);
    start[0] = ground[0] + Cosine(phase) * 560.0;
    start[1] = ground[1] + Sine(phase) * 560.0;
    start[2] = ground[2] + g_cvAircraftAltitude.FloatValue;
    float tangent[3];
    tangent[0] = -Sine(phase);
    tangent[1] = Cosine(phase);
    tangent[2] = 0.0;
    GetVectorAngles(tangent, angles);
    int helicopter = CreateManagedModelAsset(helicopterModel, usingGunshipFallback ? Asset_Gunship : Asset_Chopper,
        GetClientUserId(owner), GetClientTeam(owner), start, angles, g_cvAircraftHealth.FloatValue, 92.0);
    if (helicopter <= MaxClients || helicopter >= MW2_MAX_ASSET_ENTS || !IsValidEntity(helicopter))
        return false;

    g_iManagedAssetAttackMode[helicopter] = AirAttack_Loitering;
    g_bManagedAssetAttackStarted[helicopter] = true;
    g_fManagedAssetExpires[helicopter] = GetGameTime() + 90.0;
    g_fManagedAssetNextTargetScan[helicopter] = GetGameTime() - phase / 0.48;
    g_fManagedAssetNextAttack[helicopter] = GetGameTime() + 0.35;
    g_fManagedAssetNextGrenade[helicopter] = GetGameTime() + 2.5;
    for (int axis = 0; axis < 3; axis++)
    {
        g_vManagedAssetTarget[helicopter][axis] = ground[axis];
        g_vManagedAssetHomeTarget[helicopter][axis] = ground[axis];
        g_vManagedAssetVelocity[helicopter][axis] = initialVelocity[axis];
    }
    g_fSupportCooldown[owner] = GetGameTime() + 180.0;
    if (usingGunshipFallback)
        PrintToChat(owner, "\x04[MW2]\x01 Combine helicopter model missing; using the Gunship visual fallback.");
    PrintToChatAll("\x04[MW2]\x03 %N\x01 called HELICOPTER SUPPORT! It will cover the marked area for 90 seconds.", owner);
    return true;
}

void StartAirAttack(int client, const float target[3], int mode, bool useChopper, int payloadCount = -1, float damageOverride = 0.0, float radiusOverride = 0.0)
{
    if (!IsValidClient(client, true))
        return;
    float strikeTarget[3];
    SnapStrikePointToGround(target, strikeTarget);
    PlayAirstrikeAmbience(useChopper, strikeTarget);
    int team = GetClientTeam(client);
    int modelIndex = useChopper ? g_iChopperModelIndex : g_iGunshipModelIndex;
    char modelPath[PLATFORM_MAX_PATH];
    strcopy(modelPath, sizeof(modelPath), useChopper ? g_sChopperModel : g_sGunshipModel);
    if (modelIndex <= 0)
    {
        PrintToChat(client, "\x04[MW2]\x01 Aircraft model missing (%s). The strike continues scripted, but no helicopter/gunship can appear until its model and materials are installed.", modelPath);
    }

    float direction[3];
    float randomYaw = GetRandomFloat(0.0, 6.283185);
    direction[0] = Cosine(randomYaw);
    direction[1] = Sine(randomYaw);
    direction[2] = 0.0;
    float start[3], angles[3];
    start[0] = strikeTarget[0] - direction[0] * 1150.0;
    start[1] = strikeTarget[1] - direction[1] * 1150.0;
    start[2] = strikeTarget[2] + g_cvAircraftAltitude.FloatValue;
    GetVectorAngles(direction, angles);
    int aircraft = -1;
    if (modelIndex > 0)
        aircraft = CreateManagedModelAsset(modelPath, useChopper ? Asset_Chopper : Asset_Gunship,
            GetClientUserId(client), team, start, angles, g_cvAircraftHealth.FloatValue, 10.0);
    if (aircraft > MaxClients && aircraft < MW2_MAX_ASSET_ENTS)
    {
        g_iManagedAssetAttackMode[aircraft] = mode;
        g_iManagedAssetPayloadCount[aircraft] = (payloadCount >= 0) ? payloadCount : g_cvAirPayloadCount.IntValue;
        g_fManagedAssetDamage[aircraft] = (damageOverride > 0.0) ? damageOverride : g_cvAirPayloadDamage.FloatValue;
        g_fManagedAssetRadius[aircraft] = (radiusOverride > 0.0) ? radiusOverride : g_cvAirPayloadRadius.FloatValue;
        g_fManagedAssetNextThink[aircraft] = GetGameTime();
        g_bManagedAssetAttackStarted[aircraft] = false;
        for (int axis = 0; axis < 3; axis++)
        {
            g_vManagedAssetTarget[aircraft][axis] = strikeTarget[axis];
            g_vManagedAssetHomeTarget[aircraft][axis] = strikeTarget[axis];
            g_vManagedAssetVelocity[aircraft][axis] = direction[axis] * 700.0;
        }
        g_fManagedAssetNextTargetScan[aircraft] = GetGameTime() + 0.35;
    }

    // Store a script-only pass when model files are not installed, so the gameplay
    // effect still works on test servers; the missing visual is logged above.
    if (aircraft <= MaxClients || aircraft >= MW2_MAX_ASSET_ENTS)
    {
        if (modelIndex > 0)
        {
            PrintToChat(client, "\x04[MW2]\x01 The aircraft model was precached, but its prop entity failed to spawn. Check the server console for model/entity errors.");
            LogError("[CSS-MW2] Failed to create aircraft prop for model %s (precache index %d); continuing with scripted strike only.", modelPath, modelIndex);
        }
        if (mode == AirAttack_Suppressive)
            ApplySuppressiveBarrage(GetClientUserId(client), team, strikeTarget);
        else if (mode == AirAttack_StrafingRun)
        {
            ApplyAerialStrafe(client, strikeTarget, 3);
            LaunchAirPayloads(client, team, strikeTarget, AirAttack_BomberGrenades, start, 12, 82.0, 290.0);
        }
        else
            LaunchAirPayloads(client, team, strikeTarget, mode, start, (payloadCount >= 0) ? payloadCount : g_cvAirPayloadCount.IntValue, damageOverride, radiusOverride);
    }
    char label[48];
    if (mode == AirAttack_Suppressive) strcopy(label, sizeof(label), "Smoke and Flash Suppressive Barrage");
    else if (mode == AirAttack_StrafingRun) strcopy(label, sizeof(label), "Combine attack helicopter strafing and bombing run");
    else if (mode == AirAttack_HarrierRockets) strcopy(label, sizeof(label), "Combine Gunship Harrier missile strike");
    else if (mode == AirAttack_IncendiaryBombs) strcopy(label, sizeof(label), "Incendiary bomber run");
    else if (mode == AirAttack_MixedAssault) strcopy(label, sizeof(label), "Maximum air assault");
    else strcopy(label, sizeof(label), "Combine Gunship bomber run");
    PrintToChatAll("\x04[MW2]\x03 %N\x01 called in %s! Enemy players can shoot it down.", client, label);
}

void ApplySuppressiveBarrage(int ownerUserId, int team, const float target[3])
{
    // CS:S temp-entity smoke puffs plus native flash network properties.
    // Non-lethal disorientation effect: no HE/projectile damage.
    if (g_iSmokeSprite > 0)
    {
        for (int puff = 0; puff < 24; puff++)
        {
            float requested[3], smokePoint[3];
            requested[0] = target[0] + GetRandomFloat(-620.0, 620.0);
            requested[1] = target[1] + GetRandomFloat(-620.0, 620.0);
            requested[2] = target[2];
            SnapStrikePointToGround(requested, smokePoint);
            smokePoint[2] += 4.0;
            TE_SetupSmoke(smokePoint, g_iSmokeSprite, GetRandomFloat(8.0, 12.0), 10);
            TE_SendToAll(0.0);
        }
    }

    int blinded = 0;
    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;

        float position[3];
        GetClientAbsOrigin(enemy, position);
        float distance = GetVectorDistance(position, target);
        if (distance > 1050.0
            || !HasEntProp(enemy, Prop_Send, "m_flFlashDuration")
            || !HasEntProp(enemy, Prop_Send, "m_flFlashMaxAlpha"))
            continue;

        float falloff = 1.0 - (distance / 1050.0);
        float duration = 2.0 + (falloff * 2.0) + GetRandomFloat(0.01, 0.10);
        SetEntPropFloat(enemy, Prop_Send, "m_flFlashMaxAlpha", 255.0);
        if (HasEntProp(enemy, Prop_Send, "m_flFlashStartTime"))
            SetEntPropFloat(enemy, Prop_Send, "m_flFlashStartTime", GetGameTime());
        SetEntPropFloat(enemy, Prop_Send, "m_flFlashDuration", duration);
        blinded++;
    }

    PrintToChatAll("\x04[MW2]\x03 Suppressive Barrage saturated the enemy area with smoke and flash! (%d enemies flashed; no explosive payloads)", blinded);
    LogMessage("[CSS-MW2] Suppressive barrage (owner userid %d, team %d) deployed %d flash effect(s).", ownerUserId, team, blinded);
}

void LaunchAirPayloads(int client, int team, const float target[3], int mode, const float launch[3], int count,
    float damageOverride = 0.0, float radiusOverride = 0.0)
{
    float payloadDamage = (damageOverride > 0.0) ? damageOverride : g_cvAirPayloadDamage.FloatValue;
    float payloadRadius = (radiusOverride > 0.0) ? radiusOverride : g_cvAirPayloadRadius.FloatValue;
    int ownerUserId = GetClientUserId(client);
    bool rocketMode = (mode == AirAttack_HarrierRockets || mode == AirAttack_MixedAssault);
    bool incendiary = mode == AirAttack_IncendiaryBombs;
    float sweepDir[3], sweepSide[3];
    MakeVectorFromPoints(launch, target, sweepDir);
    sweepDir[2] = 0.0;
    if (GetVectorLength(sweepDir) < 0.001)
    {
        sweepDir[0] = 1.0; sweepDir[1] = 0.0;
    }
    NormalizeVector(sweepDir, sweepDir);
    sweepSide[0] = -sweepDir[1]; sweepSide[1] = sweepDir[0]; sweepSide[2] = 0.0;
    int rockets = rocketMode ? (mode == AirAttack_MixedAssault ? MaxInt(2, count / 2) : count) : 0;
    int grenades = (mode == AirAttack_BomberGrenades || incendiary || mode == AirAttack_MixedAssault) ? count - rockets : 0;
    if (grenades <= 0 && !rocketMode) grenades = count;

    for (int i = 0; i < rockets; i++)
    {
        float start[3], impact[3], angles[3];
        start[0] = launch[0] + GetRandomFloat(-90.0, 90.0);
        start[1] = launch[1] + GetRandomFloat(-90.0, 90.0);
        start[2] = launch[2] - 40.0;
        float spread = (mode == AirAttack_MixedAssault) ? 0.45 : 1.0;
        float along = GetRandomFloat(-650.0, 650.0) * spread;
        float across = GetRandomFloat(-420.0, 420.0) * spread;
        impact[0] = target[0] + sweepDir[0] * along + sweepSide[0] * across;
        impact[1] = target[1] + sweepDir[1] * along + sweepSide[1] * across;
        impact[2] = target[2] + 8.0;
        float dir[3];
        MakeVectorFromPoints(start, impact, dir);
        GetVectorAngles(dir, angles);
        int proj = -1;
        if (g_iRocketModelIndex > 0)
            proj = CreateManagedModelAsset(g_sRocketModel, Asset_Rocket, ownerUserId, team, start, angles, 18.0, 5.0);
        if (proj > MaxClients && proj < MW2_MAX_ASSET_ENTS)
        {
            SetPayloadData(proj, impact, dir, payloadDamage, payloadRadius, false);
        }
        else
        {
            float travelTime = GetVectorDistance(start, impact) / 1550.0;
            CreateTimer(travelTime + 0.12 + float(i) * 0.10, Timer_DelayedPayloadImpact,
                CreateDataPackForPayload(ownerUserId, team, impact, payloadDamage, payloadRadius, false), TIMER_FLAG_NO_MAPCHANGE);
        }
    }
    for (int i = 0; i < grenades; i++)
    {
        float start[3], impact[3], velocity[3], angles[3];
        start[0] = launch[0] + GetRandomFloat(-170.0, 170.0);
        start[1] = launch[1] + GetRandomFloat(-170.0, 170.0);
        start[2] = launch[2] - 35.0;
        float spread = (mode == AirAttack_MixedAssault) ? 0.45 : 1.0;
        float spacing = (grenades > 1) ? (1500.0 * spread / float(grenades - 1)) : 0.0;
        float along = -750.0 * spread + float(i) * spacing;
        float across = GetRandomFloat(-260.0, 260.0) * spread;
        impact[0] = target[0] + sweepDir[0] * along + sweepSide[0] * across;
        impact[1] = target[1] + sweepDir[1] * along + sweepSide[1] * across;
        impact[2] = target[2] + 8.0;
        float dropHeight = start[2] - impact[2];
        if (dropHeight < 80.0) dropHeight = 80.0;
        float flightTime = SquareRoot((2.0 * dropHeight) / 620.0);
        velocity[0] = (impact[0] - start[0]) / flightTime;
        velocity[1] = (impact[1] - start[1]) / flightTime;
        velocity[2] = 0.0;
        GetVectorAngles(velocity, angles);
        int proj = -1;
        if (g_iGrenadeModelIndex > 0)
            proj = CreateManagedModelAsset(g_sGrenadeModel, Asset_Grenade, ownerUserId, team, start, angles, 12.0, 6.0);
        if (proj > MaxClients && proj < MW2_MAX_ASSET_ENTS)
        {
            SetPayloadData(proj, impact, velocity, payloadDamage, payloadRadius, incendiary);
        }
        else
        {
            CreateTimer(flightTime + float(i) * 0.10, Timer_DelayedPayloadImpact, CreateDataPackForPayload(ownerUserId, team, impact, payloadDamage, payloadRadius, incendiary), TIMER_FLAG_NO_MAPCHANGE);
        }
    }
}

void LaunchHunterKillerAtPoint(int client, const float target[3], float damage, float radius)
{
    if (!IsValidClient(client, true))
        return;
    float start[3], angles[3], direction[3];
    GetClientEyePosition(client, start);
    MakeVectorFromPoints(start, target, direction);
    float distance = GetVectorLength(direction);
    if (distance < 1.0)
    {
        PrintToChat(client, "\x04[MW2]\x01 Hunter-Killer target is too close.");
        return;
    }
    GetVectorAngles(direction, angles);
    int projectile = -1;
    if (g_iRocketModelIndex > 0)
        projectile = CreateManagedModelAsset(g_sRocketModel, Asset_Rocket, GetClientUserId(client),
            GetClientTeam(client), start, angles, 18.0, 6.0);
    if (projectile > MaxClients && projectile < MW2_MAX_ASSET_ENTS)
        SetPayloadData(projectile, target, direction, damage, radius, false);
    else
        CreateTimer(distance / 1550.0, Timer_DelayedPayloadImpact,
            CreateDataPackForPayload(GetClientUserId(client), GetClientTeam(client), target, damage, radius, false), TIMER_FLAG_NO_MAPCHANGE);
    PrintToChatAll("\x04[MW2]\x03 %N\x01 launched a HUNTER-KILLER missile!", client);
}

void SetPayloadData(int entity, const float target[3], const float velocity[3], float damage, float radius, bool incendiary)
{
    for (int axis = 0; axis < 3; axis++)
    {
        g_vManagedAssetTarget[entity][axis] = target[axis];
        g_vManagedAssetVelocity[entity][axis] = velocity[axis];
    }
    g_fManagedAssetDamage[entity] = damage;
    g_fManagedAssetRadius[entity] = radius;
    g_bManagedAssetIncendiary[entity] = incendiary;
    g_fManagedAssetNextThink[entity] = GetGameTime();
}

DataPack CreateDataPackForPayload(int ownerUserId, int team, const float point[3], float damage,
    float radius, bool incendiary, bool sentryRocket = false)
{
    DataPack pack = new DataPack();
    pack.WriteCell(ownerUserId);
    pack.WriteCell(team);
    pack.WriteFloat(point[0]); pack.WriteFloat(point[1]); pack.WriteFloat(point[2]);
    pack.WriteFloat(damage); pack.WriteFloat(radius);
    pack.WriteCell(incendiary ? 1 : 0);
    pack.WriteCell(sentryRocket ? 1 : 0);
    return pack;
}

public Action Timer_DelayedPayloadImpact(Handle timer, DataPack pack)
{
    pack.Reset();
    int ownerUserId = pack.ReadCell();
    int team = pack.ReadCell();
    float point[3];
    point[0] = pack.ReadFloat(); point[1] = pack.ReadFloat(); point[2] = pack.ReadFloat();
    float damage = pack.ReadFloat();
    float radius = pack.ReadFloat();
    bool incendiary = pack.ReadCell() != 0;
    bool sentryRocket = pack.ReadCell() != 0;
    delete pack;
    ApplyManagedBlastAtPoint(ownerUserId, team, point, radius, damage, incendiary);
    if (sentryRocket)
        EmitSentryRocketExplosionSound(point);
    return Plugin_Stop;
}

void EmitSentryRocketExplosionSound(const float point[3])
{
    EmitSoundToAll("weapons/hegrenade/explode5.wav", SOUND_FROM_WORLD, SNDCHAN_AUTO,
        SNDLEVEL_GUNFIRE, SND_NOFLAGS, 0.9, SNDPITCH_NORMAL, -1, point);
}

void ApplyManagedBlastAtPoint(int ownerUserId, int team, const float point[3], float radius, float damage, bool incendiary)
{
    if (g_iExplosionSprite > 0)
    {
        TE_SetupExplosion(point, g_iExplosionSprite, 4.0, 1, 0, RoundToNearest(radius), RoundToNearest(damage));
        TE_SendToAll();
    }
    for (int victim = 1; victim <= MaxClients; victim++)
    {
        if (!IsValidClient(victim, true) || GetClientTeam(victim) == team)
            continue;
        float origin[3];
        GetClientAbsOrigin(victim, origin);
        float distance = GetVectorDistance(origin, point);
        if (distance > radius)
            continue;
        float scaled = damage * (1.0 - (distance / radius) * 0.55);
        if (scaled < 1.0)
            continue;
        int owner = GetClientOfUserId(ownerUserId);
        if (!IsValidClient(owner)) owner = 0;
        SDKHooks_TakeDamage(victim, 0, owner, scaled, DMG_BLAST);
        if (incendiary)
            IgniteEntity(victim, 7.0);
    }
}

void FireAerialStrafe(int entity, float now)
{
    float aircraftOrigin[3], start[3], target[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", aircraftOrigin);
    start[0] = aircraftOrigin[0];
    start[1] = aircraftOrigin[1];
    start[2] = aircraftOrigin[2] - 30.0;
    for (int axis = 0; axis < 3; axis++)
        target[axis] = g_vManagedAssetTarget[entity][axis];

    int team = g_iManagedAssetTeam[entity];
    int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[entity]);
    if (owner <= 0 || !IsClientInGame(owner))
        owner = 0;

    int fired = 0;
    for (int victim = 1; victim <= MaxClients && fired < 4; victim++)
    {
        if (!IsValidClient(victim, true) || GetClientTeam(victim) == team)
            continue;
        float victimOrigin[3], end[3];
        GetClientAbsOrigin(victim, victimOrigin);
        if (GetVectorDistance(victimOrigin, target) > 950.0)
            continue;
        GetClientEyePosition(victim, end);
        if (GetVectorDistance(start, end) > 1900.0)
            continue;

        Handle trace = TR_TraceRayFilterEx(start, end, MASK_SHOT, RayType_EndPoint,
            TraceFilter_APCFire, entity);
        bool visible = false;
        if (trace != INVALID_HANDLE)
        {
            visible = TR_DidHit(trace) && TR_GetEntityIndex(trace) == victim;
            delete trace;
        }
        if (!visible)
            continue;

        SDKHooks_TakeDamage(victim, entity, owner, 9.0, DMG_BULLET);
        if (g_iAPCTracerSprite > 0)
        {
            int color[4];
            if (team == TEAM_T)
            {
                color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230;
            }
            else
            {
                color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230;
            }
            TE_SetupBeamPoints(start, end, g_iAPCTracerSprite, 0, 0, 0,
                0.06, 1.8, 0.5, 0, 0.0, color, 0);
            TE_SendToAll(0.0);
        }
        fired++;
    }

    // If no enemy infantry is exposed, the helicopter suppresses a visible
    // enemy MW2 vehicle, turret, aircraft or incoming payload instead.
    if (fired == 0)
    {
        int propTarget;
        float propEnd[3];
        if (FindManagedPropTarget(team, start, 2200.0, entity, propTarget, propEnd))
        {
            SDKHooks_TakeDamage(propTarget, entity, owner, 28.0, DMG_BULLET);
            if (g_iAPCTracerSprite > 0)
            {
                int color[4];
                if (team == TEAM_T)
                {
                    color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230;
                }
                else
                {
                    color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230;
                }
                TE_SetupBeamPoints(start, propEnd, g_iAPCTracerSprite, 0, 0, 0,
                    0.06, 2.0, 0.6, 0, 0.0, color, 0);
                TE_SendToAll(0.0);
            }
        }
    }
    g_fManagedAssetNextAttack[entity] = now + 0.34;
}

bool DropSupportHelicopterGrenade(int entity)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS || !g_bManagedAsset[entity])
        return false;
    AirAttackType attackMode = view_as<AirAttackType>(g_iManagedAssetAttackMode[entity]);
    if (attackMode != AirAttack_Loitering)
        return false;

    int team = g_iManagedAssetTeam[entity];
    float aircraftOrigin[3], anchor[3], cluster[3], ground[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", aircraftOrigin);
    for (int axis = 0; axis < 3; axis++)
        anchor[axis] = aircraftOrigin[axis];
    anchor[2] = g_vManagedAssetTarget[entity][2];

    // Only drop when enemy infantry are actually below/near the aircraft's
    // current orbit position. This avoids wasting grenades at an empty marker.
    if (!FindVehicleEnemyCluster(team, anchor, 880.0, cluster)
        || !SnapStrikePointToGround(cluster, ground))
        return false;

    float height = aircraftOrigin[2] - ground[2];
    if (height < 180.0)
        return false;
    float flightTime = SquareRoot((2.0 * height) / 620.0);
    if (flightTime < 0.6)
        flightTime = 0.6;

    float horizontal[3], velocity[3] = {0.0, 0.0, 0.0};
    horizontal[0] = ground[0] - aircraftOrigin[0];
    horizontal[1] = ground[1] - aircraftOrigin[1];
    horizontal[2] = 0.0;
    float horizontalDistance = GetVectorLength(horizontal);
    if (horizontalDistance > 900.0)
        return false;
    velocity[0] = horizontal[0] / flightTime;
    velocity[1] = horizontal[1] / flightTime;

    int ownerUserId = g_iManagedAssetOwnerUserId[entity];
    float angles[3];
    GetVectorAngles(velocity, angles);
    int grenade = -1;
    if (g_iGrenadeModelIndex > 0)
        grenade = CreateManagedModelAsset(g_sGrenadeModel, Asset_Grenade, ownerUserId,
            team, aircraftOrigin, angles, 8.0, flightTime + 2.5);

    if (grenade > MaxClients && grenade < MW2_MAX_ASSET_ENTS && IsValidEntity(grenade))
        SetPayloadData(grenade, ground, velocity, 88.0, 310.0, false);
    else
        CreateTimer(flightTime, Timer_DelayedPayloadImpact,
            CreateDataPackForPayload(ownerUserId, team, ground, 88.0, 310.0, false),
            TIMER_FLAG_NO_MAPCHANGE);

    return true;
}

// Stock CS:S bots do not expose a SourceMod enemy-selection callback for
// arbitrary prop_dynamic entities. This controller gives every armed bot a
// visible, team-checked anti-asset firing pass when no enemy player is close.
bool BotHasNearbyVisibleEnemy(int bot, const float start[3], float range)
{
    int team = GetClientTeam(bot);
    for (int enemy = 1; enemy <= MaxClients; enemy++)
    {
        if (!IsValidClient(enemy, true) || GetClientTeam(enemy) == team)
            continue;
        float end[3];
        GetClientEyePosition(enemy, end);
        if (GetVectorDistance(start, end) > range)
            continue;
        Handle trace = TR_TraceRayFilterEx(start, end, MASK_SHOT, RayType_EndPoint,
            TraceFilter_APCFire, bot);
        bool visible = false;
        if (trace != INVALID_HANDLE)
        {
            visible = TR_DidHit(trace) && TR_GetEntityIndex(trace) == enemy;
            delete trace;
        }
        if (visible)
            return true;
    }
    return false;
}

float GetBotAntiAssetDamage(int bot)
{
    if (!HasEntProp(bot, Prop_Send, "m_hActiveWeapon"))
        return 0.0;
    int weapon = GetEntPropEnt(bot, Prop_Send, "m_hActiveWeapon");
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return 0.0;
    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));

    if (StrContains(classname, "knife", false) != -1
        || StrContains(classname, "grenade", false) != -1
        || StrContains(classname, "c4", false) != -1)
        return 0.0;
    if (StrEqual(classname, "weapon_awp", false)) return 58.0;
    if (StrEqual(classname, "weapon_scout", false)) return 44.0;
    if (StrEqual(classname, "weapon_g3sg1", false) || StrEqual(classname, "weapon_sg550", false)) return 34.0;
    if (StrEqual(classname, "weapon_deagle", false)) return 30.0;
    if (StrEqual(classname, "weapon_m249", false)) return 24.0;
    if (StrEqual(classname, "weapon_xm1014", false) || StrEqual(classname, "weapon_m3", false)) return 20.0;
    if (StrContains(classname, "ak47", false) != -1 || StrContains(classname, "m4a1", false) != -1
        || StrContains(classname, "aug", false) != -1 || StrContains(classname, "sg552", false) != -1
        || StrContains(classname, "famas", false) != -1 || StrContains(classname, "galil", false) != -1
        || StrContains(classname, "g3sg1", false) != -1 || StrContains(classname, "sg550", false) != -1)
        return 22.0;
    if (StrContains(classname, "mp5", false) != -1 || StrContains(classname, "p90", false) != -1
        || StrContains(classname, "mac10", false) != -1 || StrContains(classname, "ump45", false) != -1)
        return 16.0;
    if (StrContains(classname, "glock", false) != -1 || StrContains(classname, "usp", false) != -1
        || StrContains(classname, "p228", false) != -1 || StrContains(classname, "fiveseven", false) != -1)
        return 13.0;
    return (StrContains(classname, "weapon_", false) == 0) ? 14.0 : 0.0;
}

void TickBotAssetAwareness(float now)
{
    for (int bot = 1; bot <= MaxClients; bot++)
    {
        if (!IsValidClient(bot, true) || !IsFakeClient(bot)
            || (GetClientTeam(bot) != TEAM_CT && GetClientTeam(bot) != TEAM_T)
            || now < g_fBotAssetNextFire[bot])
            continue;

        float start[3];
        GetClientEyePosition(bot, start);
        // Let the normal CS:S bot AI handle nearby infantry fights. The scripted
        // anti-asset pass activates when no exposed enemy player is close.
        if (BotHasNearbyVisibleEnemy(bot, start, 720.0))
            continue;

        float damage = GetBotAntiAssetDamage(bot);
        if (damage <= 0.0)
            continue;

        int target;
        float end[3];
        if (!FindManagedPropTarget(GetClientTeam(bot), start, 2400.0, bot, target, end))
            continue;

        SDKHooks_TakeDamage(target, bot, bot, damage, DMG_BULLET);
        if (g_iAPCTracerSprite > 0)
        {
            int color[4];
            if (GetClientTeam(bot) == TEAM_T)
            {
                color[0] = 255; color[1] = 72; color[2] = 72; color[3] = 230;
            }
            else
            {
                color[0] = 72; color[1] = 132; color[2] = 255; color[3] = 230;
            }
            TE_SetupBeamPoints(start, end, g_iAPCTracerSprite, 0, 0, 0,
                0.07, 1.5, 0.5, 0, 0.0, color, 0);
            TE_SendToAll(0.0);
        }
        g_fBotAssetNextFire[bot] = now + GetRandomFloat(0.35, 0.60);
    }
}

void ApplyAerialStrafe(int client, const float point[3], int bursts)
{
    int team = GetClientTeam(client);
    for (int burst = 0; burst < bursts; burst++)
        ApplyManagedBlastAtPoint(GetClientUserId(client), team, point, 300.0, 12.0, false);
}

public Action Timer_ManagedAssets(Handle timer)
{
    float now = GetGameTime();
    if (now >= g_fNextBotAssetScan)
    {
        TickBotAssetAwareness(now);
        g_fNextBotAssetScan = now + 0.25;
    }
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (!g_bManagedAsset[entity])
            continue;
        if (!IsValidEntity(entity))
        {
            g_bManagedAsset[entity] = false;
            g_iManagedAssetType[entity] = Asset_None;
            continue;
        }
        if (now >= g_fManagedAssetExpires[entity])
        {
            RemoveManagedAsset(entity);
            continue;
        }
        int type = g_iManagedAssetType[entity];
        if (type == Asset_APC)
        {
            if (now >= g_fManagedAssetNextThink[entity])
            {
                TickAPC(entity, now);
                g_fManagedAssetNextThink[entity] = now + APC_MOVE_INTERVAL;
            }
        }
        else if (type == Asset_Sentry)
        {
            if (g_iManagedAssetSentryLevel[entity] >= 3)
                TickLevel3Sentry(entity, now);
            else if (now >= g_fManagedAssetNextThink[entity])
            {
                TickBasicSentry(entity, now);
                g_fManagedAssetNextThink[entity] = now + SENTRY_BASIC_INTERVAL;
            }
        }
        else if (type == Asset_Dispenser)
        {
            TickEngineerDispenser(entity, now);
        }
        else if (type == Asset_Chopper || type == Asset_Gunship)
        {
            TickAircraft(entity, now);
        }
        else if (type == Asset_Rocket || type == Asset_Grenade)
        {
            TickPayload(entity, now);
        }
    }
    return Plugin_Continue;
}

void TickAircraft(int entity, float now)
{
    float origin[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);

    if (g_iManagedAssetAttackMode[entity] == AirAttack_Loitering)
    {
        float target[3];
        for (int axis = 0; axis < 3; axis++) target[axis] = g_vManagedAssetTarget[entity][axis];
        float phase = (now - g_fManagedAssetNextTargetScan[entity]) * 0.48;
        float desired[3], velocity[3], angles[3];
        desired[0] = target[0] + Cosine(phase) * 560.0;
        desired[1] = target[1] + Sine(phase) * 560.0;
        desired[2] = target[2] + g_cvAircraftAltitude.FloatValue;
        for (int axis = 0; axis < 3; axis++)
            velocity[axis] = (desired[axis] - origin[axis]) / AIR_ASSET_INTERVAL;
        GetVectorAngles(velocity, angles);
        TeleportEntity(entity, desired, angles, NULL_VECTOR);
        if (now >= g_fManagedAssetNextAttack[entity])
        {
            FireAerialStrafe(entity, now);
            g_fManagedAssetNextAttack[entity] = now + 0.45;
        }
        if (now >= g_fManagedAssetNextGrenade[entity])
        {
            if (DropSupportHelicopterGrenade(entity))
                g_fManagedAssetNextGrenade[entity] = now + GetRandomFloat(5.0, 7.0);
            else
                g_fManagedAssetNextGrenade[entity] = now + 2.0;
        }
        return;
    }

    UpdateBomberSkeletonPursuit(entity, origin, now);
    float target[3];
    for (int axis = 0; axis < 3; axis++) target[axis] = g_vManagedAssetTarget[entity][axis];
    float horizontalDelta[3];
    horizontalDelta[0] = origin[0] - target[0];
    horizontalDelta[1] = origin[1] - target[1];
    horizontalDelta[2] = 0.0;
    if (!g_bManagedAssetAttackStarted[entity] && GetVectorLength(horizontalDelta) <= 650.0)
    {
        g_bManagedAssetAttackStarted[entity] = true;
        int mode = g_iManagedAssetAttackMode[entity];
        int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[entity]);
        if (owner > 0 && IsClientInGame(owner))
        {
            if (mode == AirAttack_Suppressive)
                ApplySuppressiveBarrage(g_iManagedAssetOwnerUserId[entity], g_iManagedAssetTeam[entity], target);
            else if (mode == AirAttack_StrafingRun)
            {
                FireAerialStrafe(entity, now);
                LaunchAirPayloads(owner, g_iManagedAssetTeam[entity], target, AirAttack_BomberGrenades, origin, 12, 82.0, 290.0);
                g_iManagedAssetPayloadCount[entity] = 4;
            }
            else
                LaunchAirPayloads(owner, g_iManagedAssetTeam[entity], target, mode, origin, g_iManagedAssetPayloadCount[entity], g_fManagedAssetDamage[entity], g_fManagedAssetRadius[entity]);
        }
        else
        {
            // If the caller disconnected mid-flight, retain the stored team and
            // still launch the scheduled payloads.
            if (mode == AirAttack_Suppressive)
                ApplySuppressiveBarrage(g_iManagedAssetOwnerUserId[entity], g_iManagedAssetTeam[entity], target);
            else
                LaunchAirPayloadsFromUserId(g_iManagedAssetOwnerUserId[entity], g_iManagedAssetTeam[entity], target,
                    (mode == AirAttack_StrafingRun) ? AirAttack_BomberGrenades : mode, origin,
                    (mode == AirAttack_StrafingRun) ? 12 : g_iManagedAssetPayloadCount[entity],
                    (mode == AirAttack_StrafingRun) ? 82.0 : g_fManagedAssetDamage[entity],
                    (mode == AirAttack_StrafingRun) ? 290.0 : g_fManagedAssetRadius[entity]);
        }
    }
    if (g_iManagedAssetAttackMode[entity] == AirAttack_StrafingRun && g_bManagedAssetAttackStarted[entity]
        && now >= g_fManagedAssetNextAttack[entity] && g_iManagedAssetPayloadCount[entity] > 0)
    {
        FireAerialStrafe(entity, now);
        g_iManagedAssetPayloadCount[entity]--;
    }
    float dt = AIR_ASSET_INTERVAL;
    float next[3], velocity[3], angles[3];
    for (int axis = 0; axis < 3; axis++)
    {
        velocity[axis] = g_vManagedAssetVelocity[entity][axis];
        next[axis] = origin[axis] + velocity[axis] * dt;
    }
    GetVectorAngles(velocity, angles);
    TeleportEntity(entity, next, angles, NULL_VECTOR);
}

void LaunchAirPayloadsFromUserId(int ownerUserId, int team, const float target[3], int mode, const float launch[3], int count, float damageOverride = 0.0, float radiusOverride = 0.0)
{
    int owner = GetClientOfUserId(ownerUserId);
    if (owner > 0 && IsClientInGame(owner))
        LaunchAirPayloads(owner, team, target, mode, launch, count, damageOverride, radiusOverride);
    else
        ApplyManagedBlastAtPoint(ownerUserId, team, target, (radiusOverride > 0.0) ? radiusOverride : g_cvAirPayloadRadius.FloatValue, (damageOverride > 0.0) ? damageOverride : g_cvAirPayloadDamage.FloatValue, mode == AirAttack_IncendiaryBombs);
}

public bool TraceFilter_Projectile(int entity, int contentsMask, any data)
{
    if (entity == data)
        return false;
    // Ignore all managed props and the missile's owner. Keep world and enemy-player collision.
    if (entity > MaxClients && entity < MW2_MAX_ASSET_ENTS && g_bManagedAsset[entity])
        return false;
    if (data > MaxClients && data < MW2_MAX_ASSET_ENTS && g_bManagedAsset[data])
    {
        int owner = GetClientOfUserId(g_iManagedAssetOwnerUserId[data]);
        if (owner > 0 && entity == owner)
            return false;
    }
    return true;
}

void TickPayload(int entity, float now)
{
    float origin[3], next[3], velocity[3], target[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);
    for (int axis = 0; axis < 3; axis++)
    {
        velocity[axis] = g_vManagedAssetVelocity[entity][axis];
        target[axis] = g_vManagedAssetTarget[entity][axis];
    }
    float dt = AIR_ASSET_INTERVAL;
    if (g_iManagedAssetType[entity] == Asset_Rocket)
    {
        float direction[3];
        MakeVectorFromPoints(origin, target, direction);
        NormalizeVector(direction, direction);
        for (int axis = 0; axis < 3; axis++)
        {
            velocity[axis] = direction[axis] * 1550.0;
            next[axis] = origin[axis] + velocity[axis] * dt;
            g_vManagedAssetVelocity[entity][axis] = velocity[axis];
        }
    }
    else
    {
        velocity[2] -= 620.0 * dt;
        for (int axis = 0; axis < 3; axis++)
        {
            next[axis] = origin[axis] + velocity[axis] * dt;
            g_vManagedAssetVelocity[entity][axis] = velocity[axis];
        }
    }

    int traceMask = (g_iManagedAssetType[entity] == Asset_Rocket) ? MASK_SHOT : MASK_SOLID;
    Handle trace = TR_TraceRayFilterEx(origin, next, traceMask, RayType_EndPoint, TraceFilter_Projectile, entity);
    bool impact = false;
    float impactPoint[3];
    if (trace != INVALID_HANDLE)
    {
        if (TR_DidHit(trace))
        {
            TR_GetEndPosition(impactPoint, trace);
            impact = true;
        }
        delete trace;
    }
    if (!impact && GetVectorDistance(next, target) <= 55.0)
    {
        for (int axis = 0; axis < 3; axis++) impactPoint[axis] = target[axis];
        impact = true;
    }
    if (impact)
    {
        int ownerUserId = g_iManagedAssetOwnerUserId[entity];
        int team = g_iManagedAssetTeam[entity];
        float damage = g_fManagedAssetDamage[entity];
        float radius = g_fManagedAssetRadius[entity];
        bool incendiary = g_bManagedAssetIncendiary[entity];
        bool sentryRocket = g_bManagedAssetSentryRocketPayload[entity];
        RemoveManagedAsset(entity);
        if (sentryRocket)
            EmitSentryRocketExplosionSound(impactPoint);
        ApplyManagedBlastAtPoint(ownerUserId, team, impactPoint, radius, damage, incendiary);
        return;
    }
    float angles[3];
    GetVectorAngles(velocity, angles);
    TeleportEntity(entity, next, angles, NULL_VECTOR);
}

int GetSupportTargetAction(int client)
{
    switch (GetClientRole(client))
    {
        case Role_Engineer: return 1; // APC forward post
        case Role_Heavy: return 2;    // Arctic Alien Invasion
        case Role_Demoman: return 3;  // Guerilla explosive barrel volley
        case Role_Sniper: return 4;   // SAS 90-second helicopter support
    }
    return 0;
}

void ExecuteSupportTargetAction(int client, int action, const float point[3])
{
    bool started = false;
    switch (action)
    {
        case 1:
            started = StartAPCConvoy(client, point, true);
        case 2:
            started = StartAlienInvasion(client, point);
        case 3:
            started = StartExplosiveBarrelVolley(client, point);
        case 4:
            started = StartHelicopterSupport(client, point);
    }
    if (started)
        g_bPendingSupportAPCTarget[client] = false;
}

void OpenSupportAPCTargetMenu(int client)
{
    if (!IsValidClient(client, true))
        return;
    if (g_fSupportCooldown[client] > GetGameTime())
    {
        PrintToChat(client, "\x04[MW2]\x01 Support ability cooling down: %.0f seconds.", g_fSupportCooldown[client] - GetGameTime());
        return;
    }

    int action = GetSupportTargetAction(client);
    if (action == 0)
        return;
    g_iPendingSupportAction[client] = action;
    g_bPendingSupportAPCTarget[client] = true;

    char title[128], actionLabel[64];
    switch (action)
    {
        case 1:
        {
            strcopy(title, sizeof(title), "APC FORWARD POST - SELECT GUARD SITE");
            strcopy(actionLabel, sizeof(actionLabel), "Send APC here");
        }
        case 2:
        {
            strcopy(title, sizeof(title), "ALIEN INVASION - SELECT DROP ZONE");
            strcopy(actionLabel, sizeof(actionLabel), "Drop Combine reinforcements here");
        }
        case 3:
        {
            strcopy(title, sizeof(title), "EXPLOSIVE VOLLEY - SELECT DROP ZONE");
            strcopy(actionLabel, sizeof(actionLabel), "Drop seven explosive barrels here");
        }
        case 4:
        {
            strcopy(title, sizeof(title), "HELICOPTER SUPPORT - SELECT PATROL AREA");
            strcopy(actionLabel, sizeof(actionLabel), "Patrol this area for 90 seconds");
        }
    }

    if (g_iBombSiteCount > 0)
    {
        Menu menu = new Menu(MenuHandler_SupportAPCTarget);
        menu.SetTitle(title);
        for (int i = 0; i < BOMBSITE_COUNT; i++)
        {
            if (!g_bBombSiteValid[i]) continue;
            char info[8], label[96];
            IntToString(i, info, sizeof(info));
            Format(label, sizeof(label), "%s - %s", g_sBombSiteName[i], actionLabel);
            menu.AddItem(info, label);
        }
        menu.AddItem("aim", "Use crosshair ground point");
        menu.ExitButton = true;
        menu.Display(client, MENU_TIME_FOREVER);
    }
    else
    {
        float point[3];
        if (GetCrosshairGroundPoint(client, point))
            ExecuteSupportTargetAction(client, action, point);
        else
            PrintToChat(client, "\x04[MW2]\x01 Aim at a visible ground point and activate the Support tier again.");
    }
}

public int MenuHandler_SupportAPCTarget(Menu menu, MenuAction action, int client, int item)
{
    if (action == MenuAction_Select && IsValidClient(client, true) && g_bPendingSupportAPCTarget[client])
    {
        char info[16];
        menu.GetItem(item, info, sizeof(info));
        float point[3];
        bool valid = false;
        if (StrEqual(info, "aim", false))
            valid = GetCrosshairGroundPoint(client, point);
        else
        {
            int site = StringToInt(info);
            if (site >= 0 && site < BOMBSITE_COUNT && g_bBombSiteValid[site])
            {
                for (int axis = 0; axis < 3; axis++) point[axis] = g_vBombSite[site][axis];
                valid = true;
            }
        }
        if (valid)
            ExecuteSupportTargetAction(client, g_iPendingSupportAction[client], point);
        else
            PrintToChat(client, "\x04[MW2]\x01 Could not resolve that target. Your Support cooldown was not consumed.");
    }
    else if (action == MenuAction_Cancel && client > 0 && client <= MaxClients)
        g_bPendingSupportAPCTarget[client] = false;
    else if (action == MenuAction_End)
        delete menu;
    return 0;
}

bool StartStationaryAPCSentry(int owner, const float target[3], bool level3)
{
    if (!IsValidClient(owner, true))
        return false;

    float origin[3], angles[3];
    for (int axis = 0; axis < 3; axis++)
        origin[axis] = target[axis];
    origin[2] += 8.0;
    GetClientAbsAngles(owner, angles);

    // TF2's stock Level 3 sentry has 216 HP, a 1100-unit targeting range,
    // rapid 16-damage minigun fire and a 100-damage rocket every 3 seconds.
    float health = level3 ? 216.0 : 150.0;
    float lifetime = level3 ? 105.0 : 65.0;
    char modelPath[PLATFORM_MAX_PATH];
    if (level3)
        strcopy(modelPath, sizeof(modelPath), g_sSentryModel);
    else
        strcopy(modelPath, sizeof(modelPath), g_sTurretModel);
    int modelIndex = level3 ? g_iSentryModelIndex : g_iTurretModelIndex;
    if (modelIndex <= 0)
    {
        PrintToChat(owner, "\x04[MW2]\x01 %s model unavailable; run !mw2_assetdiag.", level3 ? "Level 3 sentry" : "field turret");
        return false;
    }
    int sentry = CreateManagedModelAsset(modelPath, Asset_Sentry, GetClientUserId(owner),
        GetClientTeam(owner), origin, angles, health, lifetime);
    if (sentry <= MaxClients || sentry >= MW2_MAX_ASSET_ENTS || !IsValidEntity(sentry))
        return false;

    for (int axis = 0; axis < 3; axis++)
        g_vManagedAssetTarget[sentry][axis] = origin[axis];

    if (level3)
    {
        g_iManagedAssetSentryLevel[sentry] = 3;
        SetTF2SentryAnimation(sentry, "idle_off");
        g_iManagedAssetSentryShellAmmo[sentry] = g_cvSentry3ShellAmmo.IntValue;
        g_iManagedAssetSentryRocketAmmo[sentry] = g_cvSentry3RocketAmmo.IntValue;
        g_fManagedAssetSentryNextRocket[sentry] = GetGameTime() + 1.5;
        g_fManagedAssetSentryBaseYaw[sentry] = angles[1];
        g_fManagedAssetSentryYaw[sentry] = angles[1];
        g_fManagedAssetSentryPitch[sentry] = 0.0;
        g_iManagedAssetSentrySweepDirection[sentry] = 1;
        g_fManagedAssetDamage[sentry] = g_cvSentry3BulletDamage.FloatValue;
        g_fManagedAssetRadius[sentry] = g_cvSentry3Range.FloatValue;
        g_fManagedAssetAttackInterval[sentry] = g_cvSentry3FireInterval.FloatValue;
        g_fManagedAssetNextAttack[sentry] = GetGameTime() + 0.5;

        // TF2 buildable models expose team skins. The fallback Combine turret
        // simply ignores m_nSkin, so this remains safe without TF2 content.
        if (HasEntProp(sentry, Prop_Send, "m_nSkin"))
            SetEntProp(sentry, Prop_Send, "m_nSkin", (GetClientTeam(owner) == TEAM_CT) ? 1 : 0);

        PrintToChatAll("\x04[MW2]\x03 %N\x01 deployed a LEVEL 3 SENTRY! 216 HP | 16-damage minigun | %d rockets | 1100-unit scan range.",
            owner, g_iManagedAssetSentryRocketAmmo[sentry]);
    }
    else
    {
        g_iManagedAssetSentryLevel[sentry] = 1;
        SetTF2SentryAnimation(sentry, "idle_off");
        g_fManagedAssetSentryBaseYaw[sentry] = angles[1];
        g_fManagedAssetSentryYaw[sentry] = angles[1];
        g_fManagedAssetSentryPitch[sentry] = 0.0;
        g_iManagedAssetSentrySweepDirection[sentry] = 1;
        g_fManagedAssetDamage[sentry] = 12.0;
        g_fManagedAssetRadius[sentry] = 1250.0;
        g_fManagedAssetAttackInterval[sentry] = 0.34;
        g_fManagedAssetNextAttack[sentry] = GetGameTime() + 0.5;
        PrintToChatAll("\x04[MW2]\x03 %N\x01 deployed a FIELD TURRET! It will defend the marked position until destroyed or expired.", owner);
    }

    g_fManagedAssetNextThink[sentry] = GetGameTime();
    return true;
}

bool DeployEngineerDispenser(int client)
{
    if (!IsValidClient(client, true) || GetClientRole(client) != Role_Engineer)
    {
        if (IsValidClient(client))
            PrintToChat(client, "\x04[MW2 Dispenser]\x01 Only the Engineer can deploy a dispenser.");
        return false;
    }
    if (g_iDispenserModelIndex <= 0)
    {
        PrintToChat(client, "\x04[MW2 Dispenser]\x01 TF2 dispenser model is missing. Install models/buildables/dispenser_lvl3.mdl and its companions.");
        return false;
    }

    float now = GetGameTime();
    if (now < g_fNextDispenserDeploy[client])
    {
        PrintToChat(client, "\x04[MW2 Dispenser]\x01 Deployment cooldown: %.1f seconds.",
            g_fNextDispenserDeploy[client] - now);
        return false;
    }

    int ownerUserId = GetClientUserId(client);
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedAsset[entity] && g_iManagedAssetType[entity] == Asset_Dispenser
            && g_iManagedAssetOwnerUserId[entity] == ownerUserId && IsValidEntity(entity))
        {
            PrintToChat(client, "\x04[MW2 Dispenser]\x01 You already have a deployed dispenser. It must expire or be destroyed before placing another.");
            return false;
        }
    }

    float origin[3], angles[3];
    if (!GetCrosshairGroundPoint(client, origin))
    {
        PrintToChat(client, "\x04[MW2 Dispenser]\x01 Aim at a visible floor surface within range to place the dispenser.");
        return false;
    }
    origin[2] += 5.0;
    GetClientAbsAngles(client, angles);

    int dispenser = CreateManagedModelAsset(g_sDispenserModel, Asset_Dispenser, ownerUserId,
        GetClientTeam(client), origin, angles, g_cvDispenserHealth.FloatValue,
        g_cvDispenserLifetime.FloatValue);
    if (dispenser <= MaxClients || dispenser >= MW2_MAX_ASSET_ENTS || !IsValidEntity(dispenser))
    {
        PrintToChat(client, "\x04[MW2 Dispenser]\x01 Dispenser creation failed. Check the model and material files.");
        return false;
    }

    if (HasEntProp(dispenser, Prop_Send, "m_nSkin"))
        SetEntProp(dispenser, Prop_Send, "m_nSkin", (GetClientTeam(client) == TEAM_CT) ? 1 : 0);
    g_fManagedAssetNextAttack[dispenser] = now + g_cvDispenserAmmoInterval.FloatValue;
    g_fNextDispenserDeploy[client] = now + g_cvDispenserCooldown.FloatValue;

    PrintToChatAll("\x04[MW2]\\x03 %N\x01 deployed an Engineer DISPENSER! Nearby teammates receive health, armor and reserve-ammo supplies.", client);
    return true;
}

void TickEngineerDispenser(int entity, float now)
{
    if (now < g_fManagedAssetNextAttack[entity])
        return;
    g_fManagedAssetNextAttack[entity] = now + g_cvDispenserAmmoInterval.FloatValue;

    float origin[3];
    GetEntPropVector(entity, Prop_Data, "m_vecOrigin", origin);
    int team = g_iManagedAssetTeam[entity];
    int heal = g_cvDispenserHealPerTick.IntValue;
    int armor = g_cvDispenserArmorPerTick.IntValue;
    float radius = g_cvDispenserRadius.FloatValue;

    for (int ally = 1; ally <= MaxClients; ally++)
    {
        if (!IsValidClient(ally, true) || GetClientTeam(ally) != team)
            continue;

        float allyOrigin[3];
        GetClientAbsOrigin(ally, allyOrigin);
        if (GetVectorDistance(origin, allyOrigin) > radius)
            continue;

        if (heal > 0)
            SetEntityHealth(ally, MinInt(GetClientHealth(ally) + heal, 150));
        if (armor > 0 && HasEntProp(ally, Prop_Send, "m_ArmorValue"))
        {
            int currentArmor = GetEntProp(ally, Prop_Send, "m_ArmorValue");
            if (currentArmor < 100)
                SetArmorValue(ally, MinInt(currentArmor + armor, 100));
        }
        GiveDispenserAmmo(ally);
    }
}

bool FindRecallLandingSpot(int client, const float base[3], int ordinal, float result[3])
{
    static const float ringRadius[4] = {110.0, 175.0, 245.0, 320.0};
    float angle = float(ordinal) * 2.39996323;
    for (int ring = 0; ring < sizeof(ringRadius); ring++)
    {
        float candidate[3];
        candidate[0] = base[0] + Cosine(angle + float(ring) * 0.55) * ringRadius[ring];
        candidate[1] = base[1] + Sine(angle + float(ring) * 0.55) * ringRadius[ring];
        float start[3], finish[3], normal[3];
        start[0] = candidate[0]; start[1] = candidate[1]; start[2] = base[2] + 180.0;
        finish[0] = candidate[0]; finish[1] = candidate[1]; finish[2] = base[2] - 280.0;
        Handle ground = TR_TraceRayFilterEx(start, finish, MASK_SOLID, RayType_EndPoint, TraceFilter_NoPlayers, client);
        if (ground == INVALID_HANDLE)
            continue;
        bool hit = TR_DidHit(ground);
        if (hit) TR_GetPlaneNormal(ground, normal);
        if (hit) TR_GetEndPosition(candidate, ground);
        delete ground;
        if (!hit || normal[2] < 0.65)
            continue;
        candidate[2] += 8.0;

        float mins[3] = {-16.0, -16.0, 2.0};
        float maxs[3] = {16.0, 16.0, 72.0};
        Handle hull = TR_TraceHullFilterEx(candidate, candidate, mins, maxs, MASK_PLAYERSOLID,
            TraceFilter_NoPlayers, client);
        bool blocked = (hull == INVALID_HANDLE);
        if (hull != INVALID_HANDLE)
        {
            blocked = TR_StartSolid(hull) || TR_AllSolid(hull);
            delete hull;
        }
        if (blocked)
            continue;

        bool occupied = false;
        for (int other = 1; other <= MaxClients; other++)
        {
            if (other == client || !IsValidClient(other, true) || GetClientTeam(other) != GetClientTeam(client))
                continue;
            float otherOrigin[3];
            GetClientAbsOrigin(other, otherOrigin);
            if (GetVectorDistance(candidate, otherOrigin) < 56.0)
            {
                occupied = true;
                break;
            }
        }
        if (occupied)
            continue;
        for (int axis = 0; axis < 3; axis++) result[axis] = candidate[axis];
        return true;
    }
    return false;
}

void ActivateEmergencyRecall(int client)
{
    if (!IsValidClient(client, true))
        return;
    float anchor[3];
    GetClientAbsOrigin(client, anchor);
    int recalled = 0;
    int ordinal = 0;
    for (int teammate = 1; teammate <= MaxClients; teammate++)
    {
        if (teammate == client || !IsValidClient(teammate, true)
            || GetClientTeam(teammate) != GetClientTeam(client))
            continue;
        float landing[3];
        if (FindRecallLandingSpot(client, anchor, ordinal++, landing))
        {
            TeleportEntity(teammate, landing, NULL_VECTOR, NULL_VECTOR);
            SetEntityHealth(teammate, MinInt(GetClientHealth(teammate) + 25, 150));
            SetArmorValue(teammate, 100);
            recalled++;
        }
    }
    SetEntityHealth(client, MinInt(GetClientHealth(client) + 25, 150));
    SetArmorValue(client, 100);
    PrintToChatAll("\x04[MW2]\x03 %N\x01 activated EMERGENCY RECALL! %d teammate(s) were pulled to the rally point.", client, recalled);
}

// -----------------------------------------------------------------------------
// Map target detection and deployment-point selection
// -----------------------------------------------------------------------------

public Action Timer_ScanMapTargets(Handle timer)
{
    ScanMapTargets();
    return Plugin_Stop;
}

void ScanMapTargets()
{
    g_iBombSiteCount = 0;
    g_bHostageMap = false;
    for (int i = 0; i < BOMBSITE_COUNT; i++)
    {
        g_bBombSiteValid[i] = false;
        g_sBombSiteName[i][0] = '\0';
        g_vBombSite[i][0] = 0.0;
        g_vBombSite[i][1] = 0.0;
        g_vBombSite[i][2] = 0.0;
    }

    int ent = -1;
    while ((ent = FindEntityByClassname(ent, "func_bomb_target")) != -1)
    {
        float origin[3];
        if (!GetEntityWorldCenter(ent, origin))
            continue;

        char targetName[64];
        targetName[0] = '\0';
        if (HasEntProp(ent, Prop_Data, "m_iName"))
            GetEntPropString(ent, Prop_Data, "m_iName", targetName, sizeof(targetName));

        int slot = -1;
        if (StrContains(targetName, "sitea", false) != -1 || StrContains(targetName, "bombsitea", false) != -1)
            slot = 0;
        else if (StrContains(targetName, "siteb", false) != -1 || StrContains(targetName, "bombsiteb", false) != -1)
            slot = 1;
        if (slot < 0 || slot >= BOMBSITE_COUNT || g_bBombSiteValid[slot])
        {
            slot = -1;
            for (int i = 0; i < BOMBSITE_COUNT; i++)
            {
                if (g_sBombSiteName[i][0] == '\0')
                {
                    slot = i;
                    break;
                }
            }
        }
        if (slot < 0 || slot >= BOMBSITE_COUNT)
            continue;

        g_bBombSiteValid[slot] = true;
        g_vBombSite[slot][0] = origin[0];
        g_vBombSite[slot][1] = origin[1];
        g_vBombSite[slot][2] = origin[2];
        if (targetName[0] != '\0')
            strcopy(g_sBombSiteName[slot], sizeof(g_sBombSiteName[]), targetName);
        else
            Format(g_sBombSiteName[slot], sizeof(g_sBombSiteName[]), "Bombsite %c", slot == 0 ? 'A' : 'B');
        g_iBombSiteCount++;
    }

    if (FindEntityByClassname(-1, "hostage_entity") != -1
        || FindEntityByClassname(-1, "func_hostage_rescue") != -1
        || FindEntityByClassname(-1, "info_hostage_rescue_zone") != -1)
        g_bHostageMap = true;

    char map[PLATFORM_MAX_PATH];
    GetCurrentMap(map, sizeof(map));
    LogMessage("[CSS-MW2] Map target scan: %s | bombsites=%d | hostage-map=%d | targeting=%s",
        map, g_iBombSiteCount, g_bHostageMap, g_iBombSiteCount > 0 ? "bombsites" : "crosshair fallback");
}

bool GetEntityWorldCenter(int entity, float center[3])
{
    if (!IsValidEntity(entity))
        return false;
    if (!HasEntProp(entity, Prop_Send, "m_vecOrigin") && !HasEntProp(entity, Prop_Data, "m_vecOrigin"))
        return false;

    if (HasEntProp(entity, Prop_Send, "m_vecOrigin"))
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", center);
    else
        GetEntPropVector(entity, Prop_Data, "m_vecOrigin", center);

    float mins[3], maxs[3];
    bool haveMins = false;
    bool haveMaxs = false;
    if (HasEntProp(entity, Prop_Send, "m_vecMins"))
    {
        GetEntPropVector(entity, Prop_Send, "m_vecMins", mins);
        haveMins = true;
    }
    else if (HasEntProp(entity, Prop_Data, "m_vecMins"))
    {
        GetEntPropVector(entity, Prop_Data, "m_vecMins", mins);
        haveMins = true;
    }
    if (HasEntProp(entity, Prop_Send, "m_vecMaxs"))
    {
        GetEntPropVector(entity, Prop_Send, "m_vecMaxs", maxs);
        haveMaxs = true;
    }
    else if (HasEntProp(entity, Prop_Data, "m_vecMaxs"))
    {
        GetEntPropVector(entity, Prop_Data, "m_vecMaxs", maxs);
        haveMaxs = true;
    }

    if (haveMins && haveMaxs)
    {
        center[0] += (mins[0] + maxs[0]) * 0.5;
        center[1] += (mins[1] + maxs[1]) * 0.5;
        center[2] += (mins[2] + maxs[2]) * 0.5;
    }
    return true;
}

public bool TraceFilter_NoPlayers(int entity, int contentsMask, any data)
{
    if (entity == 0)
        return true; // World geometry must remain traceable.
    return entity > MaxClients;
}

bool GetCrosshairGroundPoint(int client, float point[3])
{
    if (!IsValidClient(client, true))
        return false;

    float eye[3], angles[3], normal[3];
    GetClientEyePosition(client, eye);
    GetClientEyeAngles(client, angles);
    Handle trace = TR_TraceRayFilterEx(eye, angles, MASK_SOLID, RayType_Infinite, TraceFilter_NoPlayers, client);
    if (trace == INVALID_HANDLE)
        return false;
    bool hit = TR_DidHit(trace);
    if (hit)
    {
        TR_GetEndPosition(point, trace);
        TR_GetPlaneNormal(trace, normal);
    }
    delete trace;
    if (!hit || normal[2] < 0.35)
        return false;
    if (GetVectorDistance(eye, point) > g_cvTargetRange.FloatValue)
        return false;
    return true;
}

// -----------------------------------------------------------------------------
// Persistent medical / incendiary field system
// -----------------------------------------------------------------------------

void DrawMW2ZoneRing(const float point[3], float radius, int team, float lifetime)
{
    if (g_iAPCTracerSprite <= 0)
        return;
    int color[4];
    color[0] = (team == TEAM_T) ? 255 : 72;
    color[1] = (team == TEAM_T) ? 72 : 132;
    color[2] = (team == TEAM_T) ? 72 : 255;
    color[3] = 220;
    TE_SetupBeamRingPoint(point, 36.0, radius, g_iAPCTracerSprite, 0, 0, 8,
        lifetime, 7.0, 0.0, color, 0, 0);
    TE_SendToAll(0.0);
}

bool CreateManagedZone(int type, int ownerUserId, int team, const float point[3], float radius, float lifetime)
{
    int slot = -1;
    for (int i = 0; i < MAX_ACTIVE_ZONES; i++)
    {
        if (!g_bManagedZoneActive[i])
        {
            slot = i;
            break;
        }
    }
    if (slot < 0)
        return false;
    g_bManagedZoneActive[slot] = true;
    g_iManagedZoneType[slot] = type;
    g_iManagedZoneOwnerUserId[slot] = ownerUserId;
    g_iManagedZoneTeam[slot] = team;
    for (int axis = 0; axis < 3; axis++) g_vManagedZoneOrigin[slot][axis] = point[axis];
    g_fManagedZoneRadius[slot] = radius;
    g_fManagedZoneExpires[slot] = GetGameTime() + lifetime;
    g_fManagedZoneNextTick[slot] = GetGameTime() + 0.25;
    DrawMW2ZoneRing(point, radius, team, 1.0);
    return true;
}

public Action Timer_ManagedZones(Handle timer)
{
    float now = GetGameTime();
    for (int zone = 0; zone < MAX_ACTIVE_ZONES; zone++)
    {
        if (!g_bManagedZoneActive[zone])
            continue;
        if (now >= g_fManagedZoneExpires[zone])
        {
            g_bManagedZoneActive[zone] = false;
            continue;
        }
        if (now < g_fManagedZoneNextTick[zone])
            continue;
        g_fManagedZoneNextTick[zone] = now + 1.0;
        DrawMW2ZoneRing(g_vManagedZoneOrigin[zone], g_fManagedZoneRadius[zone], g_iManagedZoneTeam[zone], 0.9);
        int owner = GetClientOfUserId(g_iManagedZoneOwnerUserId[zone]);
        if (!IsValidClient(owner)) owner = 0;
        for (int client = 1; client <= MaxClients; client++)
        {
            if (!IsValidClient(client, true))
                continue;
            float origin[3];
            GetClientAbsOrigin(client, origin);
            if (GetVectorDistance(origin, g_vManagedZoneOrigin[zone]) > g_fManagedZoneRadius[zone])
                continue;
            if (g_iManagedZoneType[zone] == ZONE_HEALING && GetClientTeam(client) == g_iManagedZoneTeam[zone])
            {
                SetEntityHealth(client, MinInt(GetClientHealth(client) + 9, 150));
                int armor = HasEntProp(client, Prop_Send, "m_ArmorValue") ? GetEntProp(client, Prop_Send, "m_ArmorValue") : 0;
                SetArmorValue(client, MinInt(armor + 6, 100));
            }
            else if (g_iManagedZoneType[zone] == ZONE_INCENDIARY && GetClientTeam(client) != g_iManagedZoneTeam[zone])
            {
                IgniteEntity(client, 6.0);
                SDKHooks_TakeDamage(client, owner, owner, 9.0, DMG_BURN);
            }
        }
    }
    return Plugin_Continue;
}

void GrantTeamStim(int source)
{
    if (!IsValidClient(source, true))
        return;
    float origin[3];
    GetClientAbsOrigin(source, origin);
    int team = GetClientTeam(source);
    int count = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true) || GetClientTeam(client) != team)
            continue;
        float position[3];
        GetClientAbsOrigin(client, position);
        if (GetVectorDistance(position, origin) > 850.0)
            continue;
        SetEntityHealth(client, MinInt(GetClientHealth(client) + 25, 150));
        SetArmorValue(client, 100);
        g_fSpeedBuffUntil[client] = GetGameTime() + 9.0;
        g_fDamageBoostUntil[client] = GetGameTime() + 9.0;
        count++;
    }
    PrintToChatAll("\x04[MW2]\x03 %N\x01 activated COMBAT STIM! %d teammate(s) are boosted for 9 seconds.", source, count);
}

void GrantTeamOverheal(int source, int bonusHealth, float radius)
{
    if (!IsValidClient(source, true))
        return;
    float origin[3];
    GetClientAbsOrigin(source, origin);
    int team = GetClientTeam(source);
    int count = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true) || GetClientTeam(client) != team)
            continue;
        float position[3];
        GetClientAbsOrigin(client, position);
        if (GetVectorDistance(position, origin) > radius)
            continue;
        int oldHealth = GetClientHealth(client);
        SetEntityHealth(client, MinInt(oldHealth + bonusHealth, 150));
        SetArmorValue(client, 100);
        count++;
    }
    PrintToChat(source, "\x04[MW2]\x01 Team Overheal reached %d teammate(s): +%d health (up to 150) and full armor.", count, bonusHealth);
}

// -----------------------------------------------------------------------------
// Area effects and team support
// -----------------------------------------------------------------------------

void ApplyBlastAtPoint(int attacker, const float point[3], float radius, float damage, bool announce)
{
    if (!IsValidClient(attacker))
        return;
    if (g_iExplosionSprite > 0)
    {
        TE_SetupExplosion(point, g_iExplosionSprite, 4.0, 1, 0, RoundToNearest(radius), RoundToNearest(damage));
        TE_SendToAll();
    }
    int team = GetClientTeam(attacker);
    for (int victim = 1; victim <= MaxClients; victim++)
    {
        if (!IsValidClient(victim, true) || GetClientTeam(victim) == team)
            continue;
        float origin[3];
        GetClientAbsOrigin(victim, origin);
        float distance = GetVectorDistance(origin, point);
        if (distance > radius)
            continue;
        float scaled = damage * (1.0 - (distance / radius) * 0.55);
        if (scaled < 1.0)
            continue;
        SDKHooks_TakeDamage(victim, attacker, attacker, scaled, DMG_BLAST);
    }
    if (announce)
        PrintToChatAll("\x04[MW2]\x01 Incoming strike! Take cover!");
}

void HealNearbyTeammates(int source, int amount, float radius, bool announce = true)
{
    if (!IsValidClient(source))
        return;
    int team = GetClientTeam(source);
    float sourceOrigin[3];
    GetClientAbsOrigin(source, sourceOrigin);
    int healed = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true) || GetClientTeam(client) != team)
            continue;
        float origin[3];
        GetClientAbsOrigin(client, origin);
        if (GetVectorDistance(sourceOrigin, origin) > radius)
            continue;
        int oldHealth = GetClientHealth(client);
        int newHealth = MinInt(oldHealth + amount, 125);
        if (newHealth > oldHealth)
        {
            SetEntityHealth(client, newHealth);
            healed++;
        }
    }
    if (healed > 0 && announce)
        PrintToChat(source, "\x04[MW2]\x01 Support effect reached %d teammate(s).", healed);
}

void IgniteEnemiesInRadius(int attacker, const float point[3], float radius, float duration)
{
    if (!IsValidClient(attacker))
        return;
    int team = GetClientTeam(attacker);
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true) || GetClientTeam(client) == team)
            continue;
        float origin[3];
        GetClientAbsOrigin(client, origin);
        if (GetVectorDistance(point, origin) <= radius)
            IgniteEntity(client, duration);
    }
}

void ActivateTeamVSAT(int caller, float duration)
{
    if (!IsValidClient(caller, true))
        return;
    int team = GetClientTeam(caller);
    if (team != TEAM_T && team != TEAM_CT)
        return;
    // Every team-wide VSAT activation is a brief first-person contact overlay.
    duration = 4.0;
    float expires = GetGameTime() + duration;
    if (expires > g_fVSATActiveUntil[team])
        g_fVSATActiveUntil[team] = expires;
    PrintToChatTeam(caller, "\x04[MW2 VSAT]\x01 Enemy contacts highlighted for 4 seconds.");
}

void MarkVSATContact(int spotter, int target, float duration)
{
    if (!IsValidClient(spotter) || !IsValidClient(target, true)
        || GetClientTeam(spotter) == GetClientTeam(target))
        return;
    // Recon tagging, spotter marks and team VSAT all share the four-second contact lifetime.
    duration = 4.0;
    int team = GetClientTeam(spotter);
    float expires = GetGameTime() + duration;
    if (expires > g_fVSATSpottedUntil[team][target])
        g_fVSATSpottedUntil[team][target] = expires;
}

public Action Timer_VSATVisuals(Handle timer)
{
    if (g_iVSATGlowSprite <= 0)
        return Plugin_Continue;

    float now = GetGameTime();
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsValidClient(target, true))
            continue;
        int targetTeam = GetClientTeam(target);
        if (targetTeam != TEAM_T && targetTeam != TEAM_CT)
            continue;

        float origin[3];
        GetClientAbsOrigin(target, origin);
        origin[2] += 48.0;

        for (int viewer = 1; viewer <= MaxClients; viewer++)
        {
            if (!IsValidClient(viewer, true) || GetClientTeam(viewer) == targetTeam)
                continue;
            int viewerTeam = GetClientTeam(viewer);
            if (g_fVSATActiveUntil[viewerTeam] <= now && g_fVSATSpottedUntil[viewerTeam][target] <= now)
                continue;

            // Team-only world-space contact marker; it is not a radar/map spot
            // or a true TF2 player-outline shader.
            TE_SetupGlowSprite(origin, g_iVSATGlowSprite, 0.24, 24.0, 230);
            TE_SendToClient(viewer, 0.0);
        }
    }
    return Plugin_Continue;
}

public Action Timer_HookRadarManager(Handle timer)
{
    if (g_bRadarManagerHooked)
        return Plugin_Stop;
    int manager = FindEntityByClassname(-1, "cs_player_manager");
    if (manager > MaxClients && IsValidEntity(manager))
    {
        SDKHook(manager, SDKHook_ThinkPost, OnPlayerManagerThinkPost);
        g_bRadarManagerHooked = true;
        LogMessage("[CSS-MW2] VSAT hooked CS:S cs_player_manager radar spot table.");
        return Plugin_Stop;
    }
    return Plugin_Continue;
}

public void OnPlayerManagerThinkPost(int entity)
{
    if (!IsValidEntity(entity) || g_iRadarSpotOffset < 0)
        return;
    float now = GetGameTime();
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsValidClient(target, true))
            continue;
        int targetTeam = GetClientTeam(target);
        int revealingTeam = (targetTeam == TEAM_T) ? TEAM_CT : ((targetTeam == TEAM_CT) ? TEAM_T : 0);
        if (revealingTeam == 0)
            continue;
        if (g_fVSATActiveUntil[revealingTeam] > now
            || g_fVSATSpottedUntil[revealingTeam][target] > now)
            SetEntData(entity, g_iRadarSpotOffset + target, 1, 4, true);
    }
}

int GiveAmmoForSlots(int client, int primaryAmount, int secondaryAmount)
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

void GiveDispenserAmmo(int client)
{
    GiveAmmoForSlots(client, 12, 6);
}

bool RefillEngineerTeamAmmo(int client)
{
    if (!IsValidClient(client, true))
        return false;
    if (GetClientRole(client) != Role_Engineer)
    {
        PrintToChat(client, "\x04[MW2]\x01 Team ammo resupply is an Engineer-only ability.");
        return false;
    }
    float now = GetGameTime();
    if (now < g_fNextEngineerTeamAmmo[client])
    {
        PrintToChat(client, "\x04[MW2]\x01 Team ammo resupply cooldown: %.0f seconds.",
            g_fNextEngineerTeamAmmo[client] - now);
        return false;
    }
    int team = GetClientTeam(client);
    int recipients = 0;
    int totalGiven = 0;
    for (int ally = 1; ally <= MaxClients; ally++)
    {
        if (!IsValidClient(ally, true) || GetClientTeam(ally) != team)
            continue;
        int given = GiveAmmoForSlots(ally, 90, 45);
        if (given > 0)
        {
            totalGiven += given;
            recipients++;
        }
    }
    if (totalGiven <= 0)
    {
        PrintToChat(client, "\x04[MW2]\x01 No living teammate has primary or sidearm reserve ammo to replenish.");
        return false;
    }
    g_fNextEngineerTeamAmmo[client] = now + g_cvEngineerTeamAmmoCooldown.FloatValue;
    PrintToChatTeam(client, "\x04[MW2]\x01 Engineer team ammo supplied to %d living teammate(s) (%d reserve rounds). Cooldown: %.0f seconds.",
        recipients, totalGiven, g_cvEngineerTeamAmmoCooldown.FloatValue);
    return true;
}

public Action CmdEngineerTeamAmmo(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    RefillEngineerTeamAmmo(client);
    return Plugin_Handled;
}

void RefillTeamSupply(int source)
{
    if (!IsValidClient(source, true))
        return;
    int team = GetClientTeam(source);
    int supplied = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client, true) || GetClientTeam(client) != team)
            continue;
        int suppliedAmmoTypes[2];
        int suppliedAmmoCount = 0;
        for (int slot = 0; slot <= 1; slot++)
        {
            int weapon = GetPlayerWeaponSlot(client, slot);
            if (weapon <= MaxClients || !IsValidEntity(weapon)
                || !HasEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType"))
                continue;
            int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
            if (ammoType < 0)
                continue;
            bool alreadySupplied = false;
            for (int i = 0; i < suppliedAmmoCount; i++)
            {
                if (suppliedAmmoTypes[i] == ammoType)
                    alreadySupplied = true;
            }
            if (!alreadySupplied)
            {
                GivePlayerAmmo(client, 120, ammoType, true);
                suppliedAmmoTypes[suppliedAmmoCount++] = ammoType;
            }
        }
        int armor = HasEntProp(client, Prop_Send, "m_ArmorValue") ? GetEntProp(client, Prop_Send, "m_ArmorValue") : 0;
        SetArmorValue(client, MinInt(armor + 35, 100));
        GivePlayerItem(client, "weapon_hegrenade");
        GivePlayerItem(client, "weapon_flashbang");
        supplied++;
    }
    PrintToChatTeam(source, "\x04[MW2]\x01 Engineer team supply: %d living teammate(s) across the team received primary/secondary reserve ammo, armor and HE/flash grenades.", supplied);
}


// -----------------------------------------------------------------------------
// CS:S native bot reinforcement manager
// -----------------------------------------------------------------------------

public Action Timer_CleanupOrphanedBots(Handle timer)
{
    int removed = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !IsFakeClient(client) || g_bManagedBot[client])
            continue;
        char botName[64];
        GetClientName(client, botName, sizeof(botName));
        if (StrContains(botName, "MW2R_", false) != 0)
            continue;
        if (g_bReinforcementPending && g_bWaitingForPendingBot
            && StrEqual(botName, g_sPendingBotName, false))
            continue;

        // MW2R_ is a reserved runtime-name namespace owned by this plugin.
        KickReinforcementBot(client, "Removing orphaned MW2 reinforcement");
        removed++;
    }
    if (removed > 0)
        LogMessage("[CSS-MW2] Requested cleanup of %d orphaned reinforcement bot(s) from a previous plugin instance.", removed);
    return Plugin_Stop;
}

void CleanupUntrackedReinforcementBots()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !IsFakeClient(client) || g_bManagedBot[client])
            continue;
        char botName[64];
        GetClientName(client, botName, sizeof(botName));
        if (StrContains(botName, "MW2R_", false) != 0)
            continue;

        // A managed or pending bot is tracked elsewhere. Any other MW2R_ bot
        // belongs to a stale plugin instance and is removed by client userid.
        if (g_bReinforcementPending && g_bWaitingForPendingBot
            && StrEqual(botName, g_sPendingBotName, false))
            continue;
        KickReinforcementBot(client, "Removing orphaned MW2 reinforcement");
    }
}

void ClearPendingBotSnapshot()
{
    for (int i = 1; i <= MaxClients; i++)
        g_iPendingPreExistingBotUserId[i] = 0;
}

int FindNewPendingBot()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !IsFakeClient(client) || g_bManagedBot[client])
            continue;

        int userId = GetClientUserId(client);
        bool existedBefore = false;
        for (int i = 1; i <= MaxClients; i++)
        {
            if (g_iPendingPreExistingBotUserId[i] == userId)
            {
                existedBefore = true;
                break;
            }
        }
        if (!existedBefore)
            return client;
    }
    return 0;
}

void KickReinforcementBot(int client, const char[] reason)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsFakeClient(client))
        return;

    float now = GetGameTime();
    if (now < g_fReinforcementNextKickAttempt[client])
        return;
    g_fReinforcementNextKickAttempt[client] = now + 3.0;

    // bot_add_* increments bot_quota. KickClient does not perform bot_kick's
    // quota bookkeeping, so decrement exactly once per managed client here.
    if (!g_bReinforcementKickIssued[client])
    {
        if (g_cvBotQuota != null && g_cvBotQuota.IntValue > 0)
            g_cvBotQuota.SetInt(g_cvBotQuota.IntValue - 1);
        g_bReinforcementKickIssued[client] = true;
    }

    KickClient(client, "%s", reason);
}

void ResetManagedBotState(int client)
{
    g_bManagedBot[client] = false;
    g_bManagedBotLoadoutQueued[client] = false;
    g_bManagedBotAirDropping[client] = false;
    g_bReinforcementKickIssued[client] = false;
    g_fReinforcementNextKickAttempt[client] = 0.0;
    g_iManagedBotOwnerUserId[client] = 0;
    g_iManagedBotGroup[client] = 0;
    g_iManagedBotRole[client] = Role_None;
    g_iManagedBotKind[client] = Reinforce_None;
    g_fManagedBotExpires[client] = 0.0;
    g_fManagedBotNextSupport[client] = 0.0;
    g_fManagedBotNextKillstreak[client] = 0.0;
    g_sManagedBotName[client][0] = '\0';
}

int CountManagedBots()
{
    int count = 0;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_bManagedBot[client] && IsClientInGame(client))
            count++;
    }
    return count;
}

bool StartManagedReinforcementCall(int client, int role, int rewardSlot, int count,
    int customKind = Reinforce_None, bool airDrop = false)
{
    if (!g_cvReinforcementsEnabled.BoolValue)
    {
        PrintToChat(client, "\x04[MW2]\x01 Reinforcement call-ins are disabled on this server.");
        return false;
    }
    if (g_bReinforcementPending || g_bHL2NPCWavePending)
    {
        PrintToChat(client, "\x04[MW2]\x01 Another reinforcement deployment is currently being assembled. Try again shortly.");
        return false;
    }
    if (g_cvBotQuotaMode == null || g_cvBotQuota == null)
    {
        PrintToChat(client, "\x04[MW2]\x01 CS:S bot quota controls were not found; this server cannot safely manage reinforcement bots.");
        return false;
    }

    char quotaMode[16];
    g_cvBotQuotaMode.GetString(quotaMode, sizeof(quotaMode));
    if (!StrEqual(quotaMode, "normal", false))
    {
        PrintToChat(client, "\x04[MW2]\x01 Reinforcements require bot_quota_mode normal. Current mode: %s. Your reward was not consumed.", quotaMode);
        return false;
    }

    if (CountManagedBots() + count > g_cvReinforcementMaxActive.IntValue)
    {
        PrintToChat(client, "\x04[MW2]\x01 Reinforcement capacity is full (%d/%d managed bots). Your reward was not consumed.",
            CountManagedBots(), g_cvReinforcementMaxActive.IntValue);
        return false;
    }

    ConVar cssdmBotBalance = FindConVar("cssdm_bots_balance");
    if (cssdmBotBalance != null && cssdmBotBalance.IntValue > 0)
    {
        PrintToChat(client, "\x04[MW2]\x01 CSS:DM bot balancing is enabled (cssdm_bots_balance %d). Set it to 0 so it does not overwrite MW2 reinforcement bot_quota changes.", cssdmBotBalance.IntValue);
        return false;
    }

    int connected = GetClientCount(false);
    int requiredFree = count + g_cvReinforcementReserveSlots.IntValue;
    if (connected + requiredFree > MaxClients)
    {
        PrintToChat(client, "\x04[MW2]\x01 Not enough free player slots for %d reinforcements while preserving %d human slot(s). Your reward was not consumed.",
            count, g_cvReinforcementReserveSlots.IntValue);
        return false;
    }

    int team = airDrop ? TEAM_T : GetClientTeam(client);
    if (team != TEAM_CT && team != TEAM_T)
        return false;

    g_bReinforcementPending = true;
    g_bWaitingForPendingBot = false;
    g_iNextReinforcementGroup++;
    if (g_iNextReinforcementGroup <= 0)
        g_iNextReinforcementGroup = 1;
    g_iPendingReinforcementGroup = g_iNextReinforcementGroup;
    g_iPendingReinforcementOwnerUserId = GetClientUserId(client);
    g_iPendingReinforcementRole = role;
    g_iPendingReinforcementKind = (customKind != Reinforce_None) ? customKind : GetReinforcementKindForRole(role);
    g_bPendingReinforcementAirDrop = airDrop;
    g_iPendingReinforcementTeam = team;
    g_iPendingReinforcementExpected = count;
    g_iPendingReinforcementSpawned = 0;
    g_iPendingReinforcementRemaining = count;
    g_iPendingReinforcementRewardSlot = rewardSlot;
    g_iPendingBotPollCount = 0;
    g_fNextReinforcementBotAt = GetGameTime();

    // Reserve conventional reward stock only for actual killstreak call-ins.
    // Support waves use rewardSlot -1 and never consume Conventional stock.
    char reward[80];
    if (rewardSlot >= 0)
    {
        g_iRewardStock[client][role][rewardSlot]--;
        GetConventionalRewardName(role, rewardSlot, reward, sizeof(reward));
    }
    else
        strcopy(reward, sizeof(reward), airDrop ? "Alien Invasion" : "Support Reinforcements");
    PrintToChatAll("\x04[MW2]\x03 %N\x01 called in %s (%d CS:S reinforcement bot(s))!", client, reward, count);
    SpawnNextManagedReinforcementBot();
    return true;
}

void SpawnNextManagedReinforcementBot()
{
    if (!g_bReinforcementPending || g_iPendingReinforcementRemaining <= 0)
        return;

    Format(g_sPendingBotName, sizeof(g_sPendingBotName), "MW2R_%d_%d",
        g_iPendingReinforcementGroup % 10000, g_iPendingReinforcementExpected - g_iPendingReinforcementRemaining + 1);

    // The final bot_add_* argument is a BotProfile selector, not a free-form
    // runtime name. Snapshot existing fake-client userids, spawn a normal bot,
    // then rename and tag the newly connected bot in Timer_ReinforcementManager.
    for (int i = 1; i <= MaxClients; i++)
        g_iPendingPreExistingBotUserId[i] = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && IsFakeClient(i))
            g_iPendingPreExistingBotUserId[i] = GetClientUserId(i);
    }

    g_bWaitingForPendingBot = true;
    g_iPendingBotPollCount = 0;
    // Only use native team-spawn commands. Weapon preference/profile arguments
    // differ across CS:S bot builds and were causing intermittent second-bot failures.
    ServerCommand("bot_difficulty %d", g_cvReinforcementDifficulty.IntValue);
    if (g_iPendingReinforcementTeam == TEAM_CT)
        ServerCommand("bot_add_ct");
    else
        ServerCommand("bot_add_t");
    ServerExecute();
}

public Action Timer_ReinforcementManager(Handle timer)
{
    if (g_bReinforcementPending && g_bWaitingForPendingBot)
    {
        int bot = FindNewPendingBot();
        if (bot > 0)
        {
            // Give it our reserved runtime name only after CS:S has connected it.
            SetClientName(bot, g_sPendingBotName);
            if (GetClientTeam(bot) != g_iPendingReinforcementTeam)
            {
                KickReinforcementBot(bot, "MW2 reinforcement spawned on the wrong team");
                FailPendingReinforcementCall("CS:S placed the bot on the wrong team");
                return Plugin_Continue;
            }

            g_bManagedBot[bot] = true;
            SetHL2NPCPlayerTargetName(bot);
            g_iManagedBotOwnerUserId[bot] = g_iPendingReinforcementOwnerUserId;
            g_iManagedBotGroup[bot] = g_iPendingReinforcementGroup;
            g_iManagedBotRole[bot] = g_iPendingReinforcementRole;
            int waveIndex = g_iPendingReinforcementSpawned;
            if (g_bPendingReinforcementAirDrop)
                g_iManagedBotKind[bot] = (waveIndex < 2) ? Reinforce_Combine_SMG : Reinforce_Combine_Shotgun;
            else
                g_iManagedBotKind[bot] = g_iPendingReinforcementKind;
            g_bManagedBotAirDropping[bot] = g_bPendingReinforcementAirDrop;
            for (int axis = 0; axis < 3; axis++)
                g_vManagedBotDropPoint[bot][axis] = g_vPendingReinforcementDropPoint[axis];
            g_fManagedBotExpires[bot] = GetGameTime() + g_cvReinforcementLifetime.FloatValue;
            g_fManagedBotNextSupport[bot] = GetGameTime() + 1.0;
            g_fManagedBotNextKillstreak[bot] = GetGameTime() + 4.0;
            strcopy(g_sManagedBotName[bot], sizeof(g_sManagedBotName[]), g_sPendingBotName);
            // bot_add_* can connect a bot without giving it an active-round
            // spawn. Respawn explicitly so a clutch call-in can fight now,
            // rather than waiting for the next round transition.
            bool forcedLiveSpawn = false;
            if (!IsPlayerAlive(bot) && g_cvReinforcementLiveSpawn.BoolValue && !g_bRoundEnding)
            {
                CS_RespawnPlayer(bot);
                forcedLiveSpawn = IsPlayerAlive(bot);
            }

            if (IsPlayerAlive(bot))
            {
                if (g_bManagedBotAirDropping[bot])
                {
                    float dropOrigin[3], dropVelocity[3] = {0.0, 0.0, -260.0};
                    dropOrigin[0] = g_vManagedBotDropPoint[bot][0] + GetRandomFloat(-95.0, 95.0);
                    dropOrigin[1] = g_vManagedBotDropPoint[bot][1] + GetRandomFloat(-95.0, 95.0);
                    dropOrigin[2] = g_vManagedBotDropPoint[bot][2] + 440.0 + float(waveIndex % 2) * 48.0;
                    TeleportEntity(bot, dropOrigin, NULL_VECTOR, dropVelocity);
                }
                QueueManagedBotLoadout(bot);
            }

            if (forcedLiveSpawn)
                PrintToChatAll("\x04[MW2]\x01 %N's reinforcements have entered the live round!", bot);

            g_iPendingReinforcementSpawned++;
            g_iPendingReinforcementRemaining--;
            g_bWaitingForPendingBot = false;
            g_fNextReinforcementBotAt = GetGameTime() + 1.50;
            if (g_iPendingReinforcementRemaining <= 0)
                CompletePendingReinforcementCall();
        }
        else
        {
            g_iPendingBotPollCount++;
            if (g_iPendingBotPollCount >= 120)
                FailPendingReinforcementCall("CS:S did not connect the requested bot within the 30-second spawn window");
        }
    }
    else if (g_bReinforcementPending && !g_bWaitingForPendingBot
        && g_iPendingReinforcementRemaining > 0 && GetGameTime() >= g_fNextReinforcementBotAt)
    {
        SpawnNextManagedReinforcementBot();
    }

    // Kill any late-spawning/untracked bot from a timed-out call-in or stale
    // plugin instance. The active pending name is exempt until tagged above.
    CleanupUntrackedReinforcementBots();

    // Optional HL2 NPC waves are spawned one entity at a time to avoid a burst
    // of fifteen expensive AI initializations in a single server frame.
    ProcessPendingHL2NPCWave();
    UpdateManagedHL2NPCs();

    // Managed Medic-role reinforcements provide a modest nearby healing aura.
    // Other squad roles use their native CS:S bot combat AI and role loadout.
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!g_bManagedBot[client] || !IsClientInGame(client))
            continue;
        if (now >= g_fManagedBotExpires[client])
        {
            // Keep the client tracked until OnClientDisconnect. Retry the
            // userid kick on a rate-limited schedule if the engine delays it.
            g_fManagedBotExpires[client] = now + 5.0;
            KickReinforcementBot(client, "MW2 reinforcement deployment expired");
            continue;
        }
        if (g_iManagedBotRole[client] == Role_Medic && IsPlayerAlive(client)
            && now >= g_fManagedBotNextSupport[client])
        {
            HealNearbyTeammates(client, 2, 280.0, false);
            g_fManagedBotNextSupport[client] = now + 1.0;
        }

        if (!IsPlayerAlive(client))
            continue;
        if (g_bManagedBotAirDropping[client])
        {
            float botOrigin[3];
            GetClientAbsOrigin(client, botOrigin);
            if ((GetEntityFlags(client) & FL_ONGROUND) != 0
                || botOrigin[2] <= g_vManagedBotDropPoint[client][2] + 24.0)
            {
                g_bManagedBotAirDropping[client] = false;
            }
            else
            {
                float fallingVelocity[3];
                GetEntPropVector(client, Prop_Data, "m_vecVelocity", fallingVelocity);
                fallingVelocity[2] = -260.0;
                TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, fallingVelocity);
            }
        }
        int botRole = g_iManagedBotRole[client];
        if (botRole == Role_None)
            continue;
        if (g_iDoctrine[client] == Doctrine_Support)
        {
            int supportTier = GetSupportTierForCredits(g_iWarCredits[client][botRole]);
            if (supportTier >= 2 && now >= g_fSupportCooldown[client])
            {
                if (ActivateManagedBotSupport(client, botRole))
                    g_fSupportCooldown[client] = now + SUPPORT_COOLDOWN;
            }
        }
        else if (g_iDoctrine[client] == Doctrine_Conventional && now >= g_fManagedBotNextKillstreak[client])
        {
            if (ActivateManagedBotKillstreak(client))
                g_fManagedBotNextKillstreak[client] = now + 18.0;
            else
                g_fManagedBotNextKillstreak[client] = now + 2.0;
        }
    }

    // Normal bot_quota clients are not managed reinforcements, but they still
    // earn killstreak stock/War Credits and must spend those rewards. Run the
    // same combat-aware reward logic without applying reinforcement expiry.
    for (int bot = 1; bot <= MaxClients; bot++)
    {
        if (!IsClientInGame(bot) || !IsFakeClient(bot) || g_bManagedBot[bot]
            || !IsPlayerAlive(bot))
            continue;

        int role = view_as<int>(GetClientRole(bot));
        if (role == view_as<int>(Role_None))
            continue;

        if (g_iDoctrine[bot] == view_as<int>(Doctrine_Conventional)
            && now >= g_fManagedBotNextKillstreak[bot])
        {
            if (ActivateManagedBotKillstreak(bot))
                g_fManagedBotNextKillstreak[bot] = now + 18.0;
            else
                g_fManagedBotNextKillstreak[bot] = now + 2.0;
        }
        else if (g_iDoctrine[bot] == view_as<int>(Doctrine_Support)
            && GetSupportTierForCredits(g_iWarCredits[bot][role]) >= 2
            && now >= g_fSupportCooldown[bot])
        {
            if (ActivateManagedBotSupport(bot, role))
                g_fSupportCooldown[bot] = now + SUPPORT_COOLDOWN;
            else
                g_fSupportCooldown[bot] = now + 3.0;
        }
    }

    return Plugin_Continue;
}

bool GetManagedBotCombatPoint(int bot, int role, float point[3])
{
    if (!IsValidClient(bot, true))
        return false;

    // Medic support fields should stay with the allied group. Offensive
    // rewards and Pyro pulses are aimed at the nearest visible battlefield.
    if (role == Role_Medic)
    {
        GetClientAbsOrigin(bot, point);
        return true;
    }

    int team = GetClientTeam(bot);
    int best = 0;
    float bestDistance = 999999.0;
    float botOrigin[3];
    GetClientAbsOrigin(bot, botOrigin);
    for (int target = 1; target <= MaxClients; target++)
    {
        if (target == bot || !IsValidClient(target, true) || GetClientTeam(target) == team)
            continue;
        float targetOrigin[3];
        GetClientAbsOrigin(target, targetOrigin);
        float distance = GetVectorDistance(botOrigin, targetOrigin);
        if (distance < bestDistance)
        {
            bestDistance = distance;
            best = target;
        }
    }

    if (best > 0)
    {
        GetClientAbsOrigin(best, point);
        point[2] += 8.0;
        return true;
    }

    GetClientAbsOrigin(bot, point);
    return true;
}

bool ActivateManagedBotKillstreak(int bot)
{
    if (!IsValidClient(bot, true) || !IsFakeClient(bot)
        || g_iDoctrine[bot] != Doctrine_Conventional)
        return false;

    int role = GetClientRole(bot);
    if (role == Role_None)
        return false;

    // Leave slot four (index 3) to human players: it creates another squad
    // and could otherwise cause recursive reinforcement spam.
    for (int slot = 2; slot >= 0; slot--)
    {
        if (g_iRewardStock[bot][role][slot] <= 0)
            continue;

        if (IsTargetReward(role, slot))
        {
            float point[3];
            if (!GetManagedBotCombatPoint(bot, role, point))
                return false;
            ExecuteKillstreakAtPoint(bot, slot, point);
        }
        else
        {
            g_iRewardStock[bot][role][slot]--;
            ExecuteNonTargetReward(bot, role, slot);
        }

        LogMessage("[CSS-MW2] Bot %N activated Conventional reward slot %d.", bot, slot + 1);
        return true;
    }
    return false;
}

bool ActivateManagedBotSupport(int bot, int role)
{
    if (!IsValidClient(bot, true) || !IsFakeClient(bot)
        || g_iDoctrine[bot] != Doctrine_Support || GetClientRole(bot) != role)
        return false;

    float now = GetGameTime();
    float point[3];
    GetManagedBotCombatPoint(bot, role, point);

    switch (role)
    {
        case Role_Soldier:
        {
            GiveGrenade(bot, "weapon_hegrenade", 1);
        }
        case Role_Pyro:
        {
            if (!CreateManagedZone(ZONE_INCENDIARY, GetClientUserId(bot), GetClientTeam(bot), point, 220.0, 7.0))
                return false;
            IgniteEnemiesInRadius(bot, point, 220.0, 5.0);
        }
        case Role_Sniper:
        {
            ActivateTeamVSAT(bot, 10.0);
        }
        case Role_Medic:
        {
            GrantTeamOverheal(bot, 25, 750.0);
            HealNearbyTeammates(bot, 3, 450.0, false);
        }
        case Role_Heavy:
        {
            g_fSpeedBuffUntil[bot] = now + 8.0;
            g_fDamageBoostUntil[bot] = now + 8.0;
        }
        case Role_Demoman:
        {
            GiveGrenade(bot, "weapon_hegrenade", 1);
            g_fSpeedBuffUntil[bot] = now + 7.0;
        }
        case Role_Engineer:
        {
            RefillTeamSupply(bot);
        }
        case Role_Scout:
        {
            g_fSpeedBuffUntil[bot] = now + 8.0;
            g_fScoutRageUntil[bot] = now + 8.0;
        }
        default:
        {
            return false;
        }
    }

    LogMessage("[CSS-MW2] Bot %N activated Support ability for role %d.", bot, role);
    return true;
}

void QueueManagedBotLoadout(int bot)
{
    if (!IsValidClient(bot, true) || !g_bManagedBot[bot] || g_bManagedBotLoadoutQueued[bot])
        return;

    g_bManagedBotLoadoutQueued[bot] = true;
    CreateTimer(g_cvLoadoutDelay.FloatValue + 0.25, Timer_ApplyManagedBotLoadout, GetClientUserId(bot), TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_ApplyManagedBotLoadout(Handle timer, any userId)
{
    int bot = GetClientOfUserId(userId);
    if (bot > 0 && bot <= MaxClients)
        g_bManagedBotLoadoutQueued[bot] = false;
    if (!IsValidClient(bot, true) || !g_bManagedBot[bot])
        return Plugin_Stop;

    int role = g_iManagedBotRole[bot];
    g_iRole[bot] = role;
    if (g_iDoctrine[bot] == Doctrine_None)
    {
        int supportChance = (g_cvBotSupportChance != null) ? g_cvBotSupportChance.IntValue : 50;
        g_iDoctrine[bot] = (GetRandomInt(1, 100) <= supportChance) ? Doctrine_Support : Doctrine_Conventional;
    }

    char roleModel[PLATFORM_MAX_PATH];
    GetRolePlayerModel(role, roleModel, sizeof(roleModel));
    if (roleModel[0] != '\0' && FileExists(roleModel, true))
        SetEntityModel(bot, roleModel);
    if (g_iManagedBotKind[bot] == Reinforce_Combine_SMG && g_iCombineSMGModelIndex > 0)
        SetEntityModel(bot, g_sCombineSMGModel);
    else if (g_iManagedBotKind[bot] == Reinforce_Combine_Shotgun && g_iCombineShotgunModelIndex > 0)
        SetEntityModel(bot, g_sCombineShotgunModel);

    SetManagedBotHealth(bot, 300);
    EquipManagedReinforcementLoadout(bot);
    ApplySpawnPassives(bot);
    return Plugin_Stop;
}

void GiveManagedBotWeapon(int bot, const char[] classname)
{
    if (classname[0] == '\0')
        return;
    int weapon = GivePlayerItem(bot, classname);
    if (weapon > MaxClients && IsValidEntity(weapon))
        EquipPlayerWeapon(bot, weapon);
    else
        LogError("[CSS-MW2] Could not give reinforcement %N item %s; check that the weapon/plugin is installed.", bot, classname);
}

void EquipManagedReinforcementLoadout(int bot)
{
    if (!IsValidClient(bot, true) || !g_bManagedBot[bot])
        return;

    // Remove the default CS:S pistol and any loadout leftovers before issuing the
    // role-specific kit. Keep the knife and the bot's native AI behaviour.
    for (int slot = 0; slot <= 1; slot++)
    {
        int oldWeapon = GetPlayerWeaponSlot(bot, slot);
        if (oldWeapon > MaxClients && IsValidEntity(oldWeapon))
        {
            RemovePlayerItem(bot, oldWeapon);
            RemoveEntity(oldWeapon);
        }
    }
    int oldGrenade = GetPlayerWeaponSlot(bot, 3);
    if (oldGrenade > MaxClients && IsValidEntity(oldGrenade))
    {
        RemovePlayerItem(bot, oldGrenade);
        RemoveEntity(oldGrenade);
    }

    if (HasEntProp(bot, Prop_Send, "m_iAccount"))
        SetEntProp(bot, Prop_Send, "m_iAccount", 16000);

    char shieldWeapon[64];
    switch (g_iManagedBotKind[bot])
    {
        case Reinforce_SEALS_M4A1:
        {
            GiveManagedBotWeapon(bot, "weapon_m4a1");
            GiveManagedBotWeapon(bot, "weapon_usp");
            GiveManagedBotWeapon(bot, "weapon_hegrenade");
        }
        case Reinforce_GIGN_Shield:
        {
            g_cvGIGNShieldWeapon.GetString(shieldWeapon, sizeof(shieldWeapon));
            GiveManagedBotWeapon(bot, shieldWeapon);
            GiveManagedBotWeapon(bot, "weapon_usp");
            GiveManagedBotWeapon(bot, "weapon_flashbang");
        }
        case Reinforce_GSG9_MP5:
        {
            GiveManagedBotWeapon(bot, "weapon_mp5navy");
            GiveManagedBotWeapon(bot, "weapon_usp");
            GiveManagedBotWeapon(bot, "weapon_flashbang");
        }
        case Reinforce_SAS_Shotgun:
        {
            GiveManagedBotWeapon(bot, "weapon_m3");
            GiveManagedBotWeapon(bot, "weapon_usp");
            GiveManagedBotWeapon(bot, "weapon_smokegrenade");
        }
        case Reinforce_EliteCrew_M249:
        {
            GiveManagedBotWeapon(bot, "weapon_m249");
            GiveManagedBotWeapon(bot, "weapon_deagle");
            GiveManagedBotWeapon(bot, "weapon_hegrenade");
        }
        case Reinforce_Arctic_AWP:
        {
            GiveManagedBotWeapon(bot, "weapon_awp");
            GiveManagedBotWeapon(bot, "weapon_deagle");
            GiveManagedBotWeapon(bot, "weapon_flashbang");
        }
        case Reinforce_Combine_SMG:
        {
            GiveManagedBotWeapon(bot, "weapon_mp5navy");
            GiveManagedBotWeapon(bot, "weapon_usp");
        }
        case Reinforce_Combine_Shotgun:
        {
            GiveManagedBotWeapon(bot, "weapon_m3");
            GiveManagedBotWeapon(bot, "weapon_usp");
        }
        default:
        {
            LogError("[CSS-MW2] Reinforcement %N has no mapped weapon kit (kind %d).", bot, g_iManagedBotKind[bot]);
            GiveManagedBotWeapon(bot, "weapon_m4a1");
            GiveManagedBotWeapon(bot, "weapon_usp");
        }
    }

    // Explicitly select the primary after all weapons are present. EquipPlayerWeapon
    // can leave a bot holding its original sidearm even when its rifle was granted.
    int primary = GetPlayerWeaponSlot(bot, 0);
    if (primary > MaxClients && IsValidEntity(primary))
    {
        char primaryClass[64];
        GetEntityClassname(primary, primaryClass, sizeof(primaryClass));
        if (HasEntProp(bot, Prop_Send, "m_hActiveWeapon"))
            SetEntPropEnt(bot, Prop_Send, "m_hActiveWeapon", primary);
        FakeClientCommand(bot, "use %s", primaryClass);
        LogMessage("[CSS-MW2] Reinforcement %N selected primary weapon %s.", bot, primaryClass);
    }
}

void SetManagedBotHealth(int bot, int health)
{
    if (!IsValidClient(bot, true))
        return;
    SetEntityHealth(bot, health);
    if (HasEntProp(bot, Prop_Data, "m_iMaxHealth"))
        SetEntProp(bot, Prop_Data, "m_iMaxHealth", health);
    if (HasEntProp(bot, Prop_Send, "m_iMaxHealth"))
        SetEntProp(bot, Prop_Send, "m_iMaxHealth", health);
}





// -----------------------------------------------------------------------------
// Optional real Half-Life 2 NPC reinforcements (NPCs-in-CS:S extension)
// -----------------------------------------------------------------------------

bool HL2NPCClassAvailable(const char[] classname)
{
    int probe = CreateEntityByName(classname);
    if (probe == -1 || !IsValidEntity(probe))
        return false;
    RemoveEntity(probe);
    return true;
}

bool SetHL2NPCPlayerTargetName(int client)
{
    if (!IsValidClient(client))
        return false;
    int team = GetClientTeam(client);
    if (team != TEAM_CT && team != TEAM_T)
        return true;

    char targetName[32], verify[32];
    strcopy(targetName, sizeof(targetName), team == TEAM_CT ? "mw2_ct_players" : "mw2_t_players");
    if (HasEntProp(client, Prop_Data, "m_iName"))
    {
        SetEntPropString(client, Prop_Data, "m_iName", targetName);
        GetEntPropString(client, Prop_Data, "m_iName", verify, sizeof(verify));
        return StrEqual(verify, targetName, false);
    }

    // Some CS:S builds expose targetname only through AddOutput.
    char output[64];
    Format(output, sizeof(output), "targetname %s", targetName);
    SetVariantString(output);
    return AcceptEntityInput(client, "AddOutput", client, client);
}

public Action Timer_SetHL2PlayerTargetName(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);
    if (IsValidClient(client) && SetHL2NPCPlayerTargetName(client))
        RefreshManagedHL2NPCRelationships();
    return Plugin_Stop;
}

bool RefreshAllHL2NPCPlayerTargetNames()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client))
            continue;
        if (!SetHL2NPCPlayerTargetName(client))
            return false;
    }
    return true;
}

void RefreshManagedHL2NPCRelationships()
{
    // Re-apply entity-specific relationships after late joins/team switches.
    // Source BaseNPC exposes SetRelationship (not AddRelationship) as its I/O
    // input. It accepts the same entity/class, disposition and priority triplets
    // as the relationships keyvalue used at spawn. A failed input leaves the
    // initial spawn-time relationship keyvalue in place.
    char relationships[192];
    strcopy(relationships, sizeof(relationships), "mw2_ct_players D_HT 99 mw2_t_players D_LI 99");
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (!g_bManagedHL2NPC[entity] || EntRefToEntIndex(g_iManagedHL2NPCEntRef[entity]) != entity)
            continue;
        SetVariantString(relationships);
        AcceptEntityInput(entity, "SetRelationship");
    }
}

int CountManagedHL2NPCs()
{
    int count = 0;
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedHL2NPC[entity] && EntRefToEntIndex(g_iManagedHL2NPCEntRef[entity]) == entity)
            count++;
    }
    return count;
}

bool StartHL2NPCReinforcementCall(int client, int role, int rewardSlot)
{
    if (!g_cvHL2NPCEnabled.BoolValue)
    {
        PrintToChat(client, "\x04[MW2]\x01 HL2 NPC reinforcements are disabled.");
        return false;
    }
    if (g_bReinforcementPending || g_bHL2NPCWavePending)
    {
        PrintToChat(client, "\x04[MW2]\x01 Another reinforcement deployment is being assembled. Try again shortly.");
        return false;
    }

    int npcType = (role == Role_Scout) ? HL2NPC_AntlionGuard : HL2NPC_ClassicZombie;
    char classname[64];
    strcopy(classname, sizeof(classname), npcType == HL2NPC_AntlionGuard ? "npc_antlionguard" : "npc_zombie");
    if (!HL2NPCClassAvailable(classname))
    {
        PrintToChat(client, "\x04[MW2]\x01 %s is unavailable. Install a runtime-ready Monster NPC extension, matching game-specific gamedata and monster_core.smx. The current Windows x64 build is compile-only, so NPC call-ins are unavailable until runtime validation succeeds. Your reward was not consumed.", classname);
        return false;
    }
    if (!RefreshAllHL2NPCPlayerTargetNames())
    {
        PrintToChat(client, "\x04[MW2]\x01 Could not assign CS:S team target names required for safe NPC hostility. Your reward was not consumed.");
        LogError("[CSS-MW2] HL2 NPC call-in blocked: player targetname property is unavailable or failed verification.");
        return false;
    }

    int count = (npcType == HL2NPC_AntlionGuard) ? 1 : 15;
    if (CountManagedHL2NPCs() + count > g_cvHL2NPCMaxActive.IntValue)
    {
        PrintToChat(client, "\x04[MW2]\x01 HL2 NPC capacity is full (%d/%d). Your reward was not consumed.", CountManagedHL2NPCs(), g_cvHL2NPCMaxActive.IntValue);
        return false;
    }
    float spawn[3], angles[3];
    if (!FindTeamSpawnRoomAnchor(TEAM_T, spawn, angles))
    {
        PrintToChat(client, "\x04[MW2]\x01 No Terrorist spawn points were found for the HL2 NPC deployment.");
        return false;
    }

    g_iNextHL2NPCGroup++;
    if (g_iNextHL2NPCGroup <= 0)
        g_iNextHL2NPCGroup = 1;
    g_iPendingHL2NPCGroup = g_iNextHL2NPCGroup;
    g_iPendingHL2NPCOwnerUserId = GetClientUserId(client);
    g_iPendingHL2NPCRole = role;
    g_iPendingHL2NPCRewardSlot = rewardSlot;
    g_iPendingHL2NPCType = npcType;
    g_iPendingHL2NPCExpected = count;
    g_iPendingHL2NPCSpawned = 0;
    g_iPendingHL2NPCRemaining = count;
    g_fNextHL2NPCSpawnAt = GetGameTime();
    g_bHL2NPCWavePending = true;

    g_iRewardStock[client][role][rewardSlot]--;
    char reward[80];
    GetConventionalRewardName(role, rewardSlot, reward, sizeof(reward));
    if (npcType == HL2NPC_AntlionGuard)
        PrintToChatAll("\x04[MW2]\x03 %N\x01 unleashed an allied Antlion Guard!", client);
    else
        PrintToChatAll("\x04[MW2]\x03 %N\x01 unleashed a 15-zombie Guerilla swarm from T spawn!", client);
    LogMessage("[CSS-MW2] HL2 NPC deployment group %d: %s x%d, owner userid %d.", g_iPendingHL2NPCGroup, classname, count, g_iPendingHL2NPCOwnerUserId);
    return true;
}

bool SpawnOneManagedHL2NPC()
{
    if (!g_bHL2NPCWavePending || g_iPendingHL2NPCRemaining <= 0)
        return false;

    char classname[64], name[64], healthText[16], relationshipText[256];
    int health;
    if (g_iPendingHL2NPCType == HL2NPC_AntlionGuard)
    {
        strcopy(classname, sizeof(classname), "npc_antlionguard");
        health = g_cvHL2NPCAntlionHealth.IntValue;
    }
    else
    {
        strcopy(classname, sizeof(classname), "npc_zombie");
        health = g_cvHL2NPCZombieHealth.IntValue;
    }
    int entity = CreateEntityByName(classname);
    if (entity == -1 || !IsValidEntity(entity))
        return false;
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS)
    {
        RemoveEntity(entity);
        return false;
    }

    Format(name, sizeof(name), "mw2hl2_%d_%d", g_iPendingHL2NPCGroup, g_iPendingHL2NPCSpawned + 1);
    IntToString(health, healthText, sizeof(healthText));
    // Entity-specific relationships keep the NPCs allied to T and hostile to CT.
    // The generic player class is neutral so a global default cannot make the
    // NPCs attack the caller's team.
    strcopy(relationshipText, sizeof(relationshipText), "player D_NU 99 mw2_ct_players D_HT 99 mw2_t_players D_LI 99");
    DispatchKeyValue(entity, "targetname", name);
    DispatchKeyValue(entity, "relationships", relationshipText);
    DispatchKeyValue(entity, "health", healthText);
    DispatchKeyValue(entity, "spawnflags", "0");

    float spawn[3], angles[3];
    if (!FindTeamSpawnRoomAnchor(TEAM_T, spawn, angles))
    {
        RemoveEntity(entity);
        return false;
    }
    if (g_iPendingHL2NPCType == HL2NPC_ClassicZombie)
    {
        int index = g_iPendingHL2NPCSpawned;
        float phase = float(index) * 2.39996323; // golden-angle spread avoids a single spawn pile
        float radius = 28.0 + float(index % 5) * 13.0;
        spawn[0] += Cosine(phase) * radius;
        spawn[1] += Sine(phase) * radius;
        spawn[2] += 4.0;
    }
    else
        spawn[2] += 18.0;

    char originText[96], angleText[64];
    Format(originText, sizeof(originText), "%.1f %.1f %.1f", spawn[0], spawn[1], spawn[2]);
    Format(angleText, sizeof(angleText), "0 %.1f 0", angles[1]);
    DispatchKeyValue(entity, "origin", originText);
    DispatchKeyValue(entity, "angles", angleText);
    DispatchSpawn(entity);
    ActivateEntity(entity);
    TeleportEntity(entity, spawn, angles, NULL_VECTOR);
    // Apply the team relation after spawn as well as through the keyvalue. The
    // inherited BaseNPC SetRelationship input updates each NPC's live relation
    // table, including the already-connected named CT/T player entities.
    SetVariantString(relationshipText);
    if (!AcceptEntityInput(entity, "SetRelationship", entity, entity))
        LogError("[CSS-MW2] HL2 NPC #%d rejected SetRelationship. Verify the NPC extension's BaseNPC input support and live player targetnames.", entity);
    if (HasEntProp(entity, Prop_Data, "m_iHealth"))
        SetEntProp(entity, Prop_Data, "m_iHealth", health);
    if (HasEntProp(entity, Prop_Data, "m_iMaxHealth"))
        SetEntProp(entity, Prop_Data, "m_iMaxHealth", health);
    if (HasEntProp(entity, Prop_Send, "m_iTeamNum"))
        SetEntProp(entity, Prop_Send, "m_iTeamNum", TEAM_T);

    g_bManagedHL2NPC[entity] = true;
    g_iManagedHL2NPCEntRef[entity] = EntIndexToEntRef(entity);
    g_iManagedHL2NPCType[entity] = g_iPendingHL2NPCType;
    g_iManagedHL2NPCGroup[entity] = g_iPendingHL2NPCGroup;
    g_iManagedHL2NPCOwnerUserId[entity] = g_iPendingHL2NPCOwnerUserId;
    g_iManagedHL2NPCTeam[entity] = TEAM_T;
    g_fManagedHL2NPCExpires[entity] = (g_cvHL2NPCLifetime.FloatValue > 0.0) ? GetGameTime() + g_cvHL2NPCLifetime.FloatValue : 0.0;
    return true;
}

void ProcessPendingHL2NPCWave()
{
    if (!g_bHL2NPCWavePending || g_iPendingHL2NPCRemaining <= 0 || GetGameTime() < g_fNextHL2NPCSpawnAt)
        return;
    if (!SpawnOneManagedHL2NPC())
    {
        FailPendingHL2NPCWave("NPC class could not be created or spawned");
        return;
    }
    g_iPendingHL2NPCSpawned++;
    g_iPendingHL2NPCRemaining--;
    g_fNextHL2NPCSpawnAt = GetGameTime() + 0.20;
    if (g_iPendingHL2NPCRemaining <= 0)
        CompletePendingHL2NPCWave();
}

void CompletePendingHL2NPCWave()
{
    int owner = GetClientOfUserId(g_iPendingHL2NPCOwnerUserId);
    if (owner > 0 && IsClientInGame(owner))
    {
        char reward[80];
        GetConventionalRewardName(g_iPendingHL2NPCRole, g_iPendingHL2NPCRewardSlot, reward, sizeof(reward));
        PrintToChat(owner, "\x04[MW2]\x01 %s deployed successfully: %d/%d HL2 NPCs.", reward, g_iPendingHL2NPCSpawned, g_iPendingHL2NPCExpected);
    }
    g_bHL2NPCWavePending = false;
}

void FailPendingHL2NPCWave(const char[] reason)
{
    int group = g_iPendingHL2NPCGroup;
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedHL2NPC[entity] && g_iManagedHL2NPCGroup[entity] == group)
            RemoveManagedHL2NPC(entity);
    }
    int owner = GetClientOfUserId(g_iPendingHL2NPCOwnerUserId);
    if (owner > 0 && IsClientInGame(owner))
    {
        int role = g_iPendingHL2NPCRole;
        int slot = g_iPendingHL2NPCRewardSlot;
        g_iRewardStock[owner][role][slot]++;
        PrintToChat(owner, "\x04[MW2]\x01 HL2 NPC deployment failed: %s. Your reward was returned.", reason);
    }
    LogError("[CSS-MW2] HL2 NPC deployment group %d failed after %d/%d entities: %s.", group, g_iPendingHL2NPCSpawned, g_iPendingHL2NPCExpected, reason);
    g_bHL2NPCWavePending = false;
}

void RemoveManagedHL2NPC(int entity)
{
    if (entity <= MaxClients || entity >= MW2_MAX_ASSET_ENTS || !g_bManagedHL2NPC[entity])
        return;
    if (EntRefToEntIndex(g_iManagedHL2NPCEntRef[entity]) == entity && IsValidEntity(entity))
        RemoveEntity(entity);
    g_bManagedHL2NPC[entity] = false;
    g_iManagedHL2NPCEntRef[entity] = INVALID_ENT_REFERENCE;
    g_iManagedHL2NPCType[entity] = HL2NPC_None;
    g_iManagedHL2NPCGroup[entity] = 0;
    g_iManagedHL2NPCOwnerUserId[entity] = 0;
    g_iManagedHL2NPCTeam[entity] = 0;
    g_fManagedHL2NPCExpires[entity] = 0.0;
}

void CleanupAllManagedHL2NPCs()
{
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedHL2NPC[entity])
            RemoveManagedHL2NPC(entity);
    }
    g_bHL2NPCWavePending = false;
}

void UpdateManagedHL2NPCs()
{
    float now = GetGameTime();
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (!g_bManagedHL2NPC[entity])
            continue;
        if (!IsValidEntity(entity) || EntRefToEntIndex(g_iManagedHL2NPCEntRef[entity]) != entity)
        {
            RemoveManagedHL2NPC(entity);
            continue;
        }
        if (g_fManagedHL2NPCExpires[entity] > 0.0 && now >= g_fManagedHL2NPCExpires[entity])
            RemoveManagedHL2NPC(entity);
    }
}

public void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
    g_bRoundEnding = true;
    CreateTimer(8.0, Timer_ClearRoundEndingFlag, _, TIMER_FLAG_NO_MAPCHANGE);
    // Active managed CS:S bots and HL2 NPCs deliberately survive round_end.
    // Their original deployment expiry timestamps remain authoritative, so a
    // three-minute wave can cross round boundaries without being respawned.
    // Pending squads/waves are also allowed to finish assembling across rounds.
    LogMessage("[CSS-MW2] Round ended; active reinforcements retained until their individual lifetime expires.");
}

public Action Cmd_SentryDiagnostics(int client, int args)
{
    if (!IsValidClient(client)) return Plugin_Handled;
    int active = 0, level3 = 0, field = 0, printed = 0;
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (!g_bManagedAsset[entity] || g_iManagedAssetType[entity] != Asset_Sentry || !IsValidEntity(entity)) continue;
        active++;
        if (g_iManagedAssetSentryLevel[entity] >= 3) level3++; else field++;
        if (printed < 4)
        {
            int sequence = -1;
            float cycle = -1.0;
            if (HasEntProp(entity, Prop_Send, "m_nSequence")) sequence = GetEntProp(entity, Prop_Send, "m_nSequence");
            if (HasEntProp(entity, Prop_Send, "m_flCycle")) cycle = GetEntPropFloat(entity, Prop_Send, "m_flCycle");
            PrintToChat(client, "\x04[MW2 Sentry]\x01 #%d team=%d tier=%d HP=%.0f target=%d yaw=%.0f pitch=%.0f seq=%d cycle=%.2f TF2visual=%d anim=%d.",
                entity, g_iManagedAssetTeam[entity], g_iManagedAssetSentryLevel[entity],
                g_fManagedAssetHealth[entity], g_iManagedAssetSentryTarget[entity],
                g_fManagedAssetSentryYaw[entity], g_fManagedAssetSentryPitch[entity],
                sequence, cycle, g_bManagedAssetTF2SentryVisual[entity], g_iManagedAssetSentryAnimation[entity]);
            printed++;
        }
    }
    PrintToChat(client, "\x04[MW2 Sentry]\x01 Active=%d (Level3=%d field=%d) | model=%s/%d turret=%s/%d | tracer=%d.",
        active, level3, field, g_sSentryModel, g_iSentryModelIndex, g_sTurretModel, g_iTurretModelIndex, g_iAPCTracerSprite);
    LogMessage("[CSS-MW2] Sentry diagnostics: active=%d level3=%d field=%d model=%s/%d turret=%s/%d.",
        active, level3, field, g_sSentryModel, g_iSentryModelIndex, g_sTurretModel, g_iTurretModelIndex);
    return Plugin_Handled;
}
public Action Cmd_AssetDiagnostics(int client, int args)
{
    if (!IsValidClient(client)) return Plugin_Handled;
    PrintToChat(client, "\x04[MW2 Assets]\x01 APC: %s/%d | TF2 sentry: %s/%d | field turret: %s/%d.",
        FileExists(g_sAPCModel, true) ? "file" : "missing", g_iAPCModelIndex,
        FileExists(g_sSentryModel, true) ? "file" : "missing", g_iSentryModelIndex,
        FileExists(g_sTurretModel, true) ? "file" : "missing", g_iTurretModelIndex);
    PrintToChat(client, "\x04[MW2 Assets]\x01 Rocket: %s/%d | grenade: %s/%d | dispenser: %s/%d.",
        FileExists(g_sRocketModel, true) ? "file" : "missing", g_iRocketModelIndex,
        FileExists(g_sGrenadeModel, true) ? "file" : "missing", g_iGrenadeModelIndex,
        FileExists(g_sDispenserModel, true) ? "file" : "missing", g_iDispenserModelIndex);
    PrintToChat(client, "\x04[MW2 Air]\x01 Chopper: %s/%d | Gunship: %s/%d.",
        FileExists(g_sChopperModel, true) ? "file" : "missing", g_iChopperModelIndex,
        FileExists(g_sGunshipModel, true) ? "file" : "missing", g_iGunshipModelIndex);
    PrintToChat(client, "\x04[MW2 Air]\x01 Dropship: %s/%d | Barrel: %s/%d | Combine SMG: %s/%d | Shotgun: %s/%d.",
        FileExists(g_sDropshipModel, true) ? "file" : "missing", g_iDropshipModelIndex,
        FileExists(g_sBarrelModel, true) ? "file" : "missing", g_iBarrelModelIndex,
        FileExists(g_sCombineSMGModel, true) ? "file" : "missing", g_iCombineSMGModelIndex,
        FileExists(g_sCombineShotgunModel, true) ? "file" : "missing", g_iCombineShotgunModelIndex);
    PrintToChat(client, "\x04[MW2 Air]\x01 Sounds: hel1=%d hel2=%d | plane1=%d plane2=%d plane3=%d.",
        FileExists("sound/ambient/overhead/hel1.wav", true),
        FileExists("sound/ambient/overhead/hel2.wav", true),
        FileExists("sound/ambient/overhead/plane1.wav", true),
        FileExists("sound/ambient/overhead/plane2.wav", true),
        FileExists("sound/ambient/overhead/plane3.wav", true));
    PrintToChat(client, "\x04[MW2 Air]\x01 Combine Gunship engine sound: %d (sound/npc/combine_gunship/gunship_engine_loop3.wav).",
        FileExists("sound/npc/combine_gunship/gunship_engine_loop3.wav", true));
    PrintToChat(client, "\x04[MW2 Sentry]\x01 Parts mdl=%d vvd=%d dx90=%d phy=%d | VMT=%d VTF=%d normal=%d blue=%d lightwarp=%d.",
        FileExists("models/buildables/sentry3.mdl", true),
        FileExists("models/buildables/sentry3.vvd", true),
        FileExists("models/buildables/sentry3.dx90.vtx", true),
        FileExists("models/buildables/sentry3.phy", true),
        FileExists("materials/models/buildables/sentry3/sentry3.vmt", true),
        FileExists("materials/models/buildables/sentry3/Sentry3.vtf", true),
        FileExists("materials/models/buildables/sentry3/Sentry3_normal.vtf", true),
        FileExists("materials/models/buildables/sentry3/Sentry3_blue.vtf", true),
        FileExists("materials/models/buildables/sentry1/Sentry1_lightwarp.vtf", true));
    PrintToChat(client, "\x04[MW2 Sentry]\x01 Sounds M249=%d HE-explosion=%d | projectile=%s/%d.",
        FileExists("sound/weapons/m249/m249-1.wav", true),
        FileExists("sound/weapons/hegrenade/explode5.wav", true),
        g_sGrenadeModel, g_iGrenadeModelIndex);
    return Plugin_Handled;
}

public Action Cmd_HL2NPCDiagnostics(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    int guardCount = 0, zombieCount = 0;
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (!g_bManagedHL2NPC[entity] || EntRefToEntIndex(g_iManagedHL2NPCEntRef[entity]) != entity)
            continue;
        if (g_iManagedHL2NPCType[entity] == HL2NPC_AntlionGuard) guardCount++;
        else if (g_iManagedHL2NPCType[entity] == HL2NPC_ClassicZombie) zombieCount++;
    }
    int guardProbe = CreateEntityByName("npc_antlionguard");
    if (guardProbe != -1 && IsValidEntity(guardProbe)) RemoveEntity(guardProbe);
    int zombieProbe = CreateEntityByName("npc_zombie");
    if (zombieProbe != -1 && IsValidEntity(zombieProbe)) RemoveEntity(zombieProbe);
    PrintToChat(client, "\x04[MW2]\x01 HL2 NPC class test: AntlionGuard=%s Zombie=%s | managed active: guards=%d zombies=%d pending=%d.",
        (guardProbe != -1) ? "available" : "missing", (zombieProbe != -1) ? "available" : "missing", guardCount, zombieCount, g_bHL2NPCWavePending ? g_iPendingHL2NPCRemaining : 0);
    return Plugin_Handled;
}

void CompletePendingReinforcementCall()
{
    int owner = GetClientOfUserId(g_iPendingReinforcementOwnerUserId);
    if (owner > 0 && IsClientInGame(owner))
    {
        char reward[80];
        if (g_iPendingReinforcementRewardSlot >= 0)
            GetConventionalRewardName(g_iPendingReinforcementRole, g_iPendingReinforcementRewardSlot, reward, sizeof(reward));
        else
            strcopy(reward, sizeof(reward), g_bPendingReinforcementAirDrop ? "Alien Invasion" : "Support reinforcements");
        PrintToChat(owner, "\x04[MW2]\x01 %s deployed: %d/%d reinforcement bots joined your team. They remain for %.0f seconds.",
            reward, g_iPendingReinforcementSpawned, g_iPendingReinforcementExpected, g_cvReinforcementLifetime.FloatValue);
    }
    g_bPendingReinforcementAirDrop = false;
    g_bReinforcementPending = false;
    g_bWaitingForPendingBot = false;
    g_sPendingBotName[0] = '\0';
    ClearPendingBotSnapshot();
}

void FailPendingReinforcementCall(const char[] reason)
{
    int group = g_iPendingReinforcementGroup;
    for (int bot = 1; bot <= MaxClients; bot++)
    {
        if (g_bManagedBot[bot] && g_iManagedBotGroup[bot] == group)
        {
            g_fManagedBotExpires[bot] = GetGameTime() + 5.0;
            KickReinforcementBot(bot, "MW2 reinforcement squad cleanup");
        }
    }

    int owner = GetClientOfUserId(g_iPendingReinforcementOwnerUserId);
    if (owner > 0 && IsClientInGame(owner))
    {
        int role = g_iPendingReinforcementRole;
        int slot = g_iPendingReinforcementRewardSlot;
        if (slot >= 0)
        {
            g_iRewardStock[owner][role][slot]++;
            PrintToChat(owner, "\x04[MW2]\x01 Reinforcement call-in failed: %s. Your reward has been returned.", reason);
        }
        else
            PrintToChat(owner, "\x04[MW2]\x01 Support reinforcement deployment failed: %s.", reason);
    }
    g_bPendingReinforcementAirDrop = false;
    LogError("[CSS-MW2] Reinforcement group %d failed after %d/%d bots: %s.",
        group, g_iPendingReinforcementSpawned, g_iPendingReinforcementExpected, reason);
    g_bReinforcementPending = false;
    g_bWaitingForPendingBot = false;
    g_sPendingBotName[0] = '\0';
    ClearPendingBotSnapshot();
}

public Action Cmd_ReinforcementDiagnostics(int client, int args)
{
    if (!IsValidClient(client))
        return Plugin_Handled;
    char quotaMode[16];
    if (g_cvBotQuotaMode != null)
        g_cvBotQuotaMode.GetString(quotaMode, sizeof(quotaMode));
    else
        strcopy(quotaMode, sizeof(quotaMode), "missing");
    int quota = (g_cvBotQuota != null) ? g_cvBotQuota.IntValue : -1;
    int humans = 0;
    int ordinaryBots = 0;
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsClientInGame(target))
            continue;
        if (IsFakeClient(target)) ordinaryBots++;
        else humans++;
    }
    PrintToChat(client, "\x04[MW2]\x01 Bots: quota=%d mode=%s | humans=%d ordinary/managed bots=%d/%d | managed active=%d pending=%d | slots=%d/%d.",
        quota, quotaMode, humans, ordinaryBots - CountManagedBots(), CountManagedBots(), CountManagedBots(),
        g_bReinforcementPending ? g_iPendingReinforcementRemaining : 0, GetClientCount(false), MaxClients);

    int alive = 0, missingPrimary = 0, unmapped = 0, noProgressDoctrines = 0;
    for (int bot = 1; bot <= MaxClients; bot++)
    {
        if (!IsClientInGame(bot) || !IsFakeClient(bot))
            continue;
        int role = GetClientRole(bot);
        if (role == Role_None)
            unmapped++;
        if (g_iDoctrine[bot] == Doctrine_None)
            noProgressDoctrines++;
        if (!IsPlayerAlive(bot))
            continue;
        alive++;
        if (GetPlayerWeaponSlot(bot, 0) <= MaxClients)
            missingPrimary++;
        char roleName[48], doctrineName[32];
        GetRoleName(role, roleName, sizeof(roleName));
        GetDoctrineName(g_iDoctrine[bot], doctrineName, sizeof(doctrineName));
        LogMessage("[CSS-MW2] Bot %N | role=%s doctrine=%s alive=%d primary=%d secondary=%d kills=%.1f | conventional stock=%d/%d/%d",
            bot, roleName, doctrineName, IsPlayerAlive(bot),
            GetPlayerWeaponSlot(bot, 0), GetPlayerWeaponSlot(bot, 1), g_fKillProgress[bot],
            g_iRewardStock[bot][role][0], g_iRewardStock[bot][role][1], g_iRewardStock[bot][role][2]);
    }
    PrintToChat(client, "\x04[MW2]\x01 Bot audit: alive=%d | missing primary=%d | unmapped role=%d | no doctrine=%d. Per-bot details are in the server console/log.",
        alive, missingPrimary, unmapped, noProgressDoctrines);
    return Plugin_Handled;
}

public void OnPluginEnd()
{
    if (g_bNativeBalanceCaptured)
    {
        if (g_cvNativeAutoBalance != null && g_cvNativeAutoBalance.IntValue == 0)
            g_cvNativeAutoBalance.SetInt(g_iOriginalAutoBalance);
        if (g_cvNativeLimitTeams != null && g_cvNativeLimitTeams.IntValue == 0)
            g_cvNativeLimitTeams.SetInt(g_iOriginalLimitTeams);
        g_bNativeBalanceCaptured = false;
    }
    for (int zone = 0; zone < MAX_ACTIVE_ZONES; zone++) g_bManagedZoneActive[zone] = false;
    if (g_hReinforcementManagerTimer != null)
    {
        KillTimer(g_hReinforcementManagerTimer);
        g_hReinforcementManagerTimer = null;
    }
    if (g_hManagedAssetTimer != null)
    {
        KillTimer(g_hManagedAssetTimer);
        g_hManagedAssetTimer = null;
    }
    if (g_hManagedZoneTimer != null)
    {
        KillTimer(g_hManagedZoneTimer);
        g_hManagedZoneTimer = null;
    }
    if (g_bHL2NPCWavePending)
        FailPendingHL2NPCWave("plugin unloaded during deployment");
    if (g_bReinforcementPending)
        FailPendingReinforcementCall("plugin unloaded during deployment");
    CleanupAllManagedHL2NPCs();
    for (int entity = MaxClients + 1; entity < MW2_MAX_ASSET_ENTS; entity++)
    {
        if (g_bManagedAsset[entity])
            RemoveManagedAsset(entity);
    }
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !IsFakeClient(client))
            continue;
        char botName[64];
        GetClientName(client, botName, sizeof(botName));
        if (g_bManagedBot[client] || StrContains(botName, "MW2R_", false) == 0)
            KickReinforcementBot(client, "MW2 doctrine plugin unloading");
    }
    ServerExecute();
}

// -----------------------------------------------------------------------------
// Miscellaneous chat helpers
// -----------------------------------------------------------------------------

void GetDoctrineStatusText(int client, char[] buffer, int maxlen)
{
    int role = GetClientRole(client);
    char roleName[48], doctrine[32];
    GetRoleName(role, roleName, sizeof(roleName));
    GetDoctrineName(g_iDoctrine[client], doctrine, sizeof(doctrine));
    Format(buffer, maxlen, "%s / %s", roleName, doctrine);
}