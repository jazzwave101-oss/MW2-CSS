#ifndef _INCLUDE_SOURCEMOD_CONFIG_H_
#define _INCLUDE_SOURCEMOD_CONFIG_H_

// Metadata exposed through the SourceMod extension interface.
#define SMEXT_CONF_NAME "Monster Windows x64 Probe"
#define SMEXT_CONF_DESCRIPTION "Stage 1 SourceMod x64 extension loader probe"
#define SMEXT_CONF_VERSION "0.1.0.2"
#define SMEXT_CONF_AUTHOR "MW2 Killstreaks Project"
#define SMEXT_CONF_URL "https://github.com/mipek/npcs-in-css"
#define SMEXT_CONF_LOGTAG "MONSTER"
#define SMEXT_CONF_LICENSE "GPL"
#define SMEXT_CONF_DATESTRING __DATE__

// Export the extension's main SourceMod interface.
#define SMEXT_LINK(name) SDKExtension *g_pExtensionIface = name;

// This is a SourceMod-only extension; do not define SMEXT_CONF_METAMOD.

#endif
