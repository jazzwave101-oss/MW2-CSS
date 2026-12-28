#include "extension.h"

#if !defined(_WIN64)
#error This probe must be compiled for Windows x64.
#endif

static_assert(sizeof(void *) == 8, "Monster probe requires 64-bit pointers.");
MonsterProbeExtension g_MonsterProbe;
SMEXT_LINK(&g_MonsterProbe);

bool MonsterProbeExtension::SDK_OnLoad(char *error, size_t maxlength, bool late)
{
    (void)error;
    (void)maxlength;
    g_pSM->LogMessage(myself,
        "[MONSTER] Windows x64 probe loaded successfully. pointer_bits=%u; late_load=%s; version=%s",
        static_cast<unsigned>(sizeof(void *) * 8),
        late ? "yes" : "no",
        SMEXT_CONF_VERSION);
    return true;
}

void MonsterProbeExtension::SDK_OnUnload()
{
    if (g_pSM != nullptr && myself != nullptr)
        g_pSM->LogMessage(myself, "[MONSTER] Windows x64 probe unloaded.");
}
