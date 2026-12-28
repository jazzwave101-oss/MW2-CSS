#ifndef MONSTER_PROBE_EXTENSION_H
#define MONSTER_PROBE_EXTENSION_H

#include "smsdk_ext.h"

class MonsterProbeExtension final : public SDKExtension
{
public:
    bool SDK_OnLoad(char *error, size_t maxlength, bool late) override;
    void SDK_OnUnload() override;
};

#endif
