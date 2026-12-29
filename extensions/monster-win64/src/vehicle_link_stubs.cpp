// This target intentionally excludes the optional vehicle subsystem.
 // The prebuilt HL2SDK tier library includes physics.obj, which has references
 // to vehicle sound descriptors/parser implementations normally supplied by
 // the game DLL's vehicle_baseserver.cpp. The NPC-only extension does not use
 // those vehicle paths, so provide inert link-only definitions here.
 //
 // Do not enable vehicle entities or call CPhysicsHook vehicle-script parsing
 // while these stubs are in use.
#include "baseentity.h"
#include "cbase.h"
#include "vehicle_sounds.h"

datamap_t *vehicle_gear_t::GetDataDescMap(void)
{
    return nullptr;
}

datamap_t *vehicle_crashsound_t::GetDataDescMap(void)
{
    return nullptr;
}

datamap_t *vehiclesounds_t::GetDataDescMap(void)
{
    return nullptr;
}

CVehicleSoundsParser::CVehicleSoundsParser(void)
    : m_iCurrentGear(-1),
      m_iCurrentState(-1),
      m_iCurrentCrashSound(-1)
{
}

void CVehicleSoundsParser::ParseKeyValue(void *pData, const char *pKey, const char *pValue)
{
    (void)pData;
    (void)pKey;
    (void)pValue;
}

void CVehicleSoundsParser::SetDefaults(void *pData)
{
    (void)pData;
}
