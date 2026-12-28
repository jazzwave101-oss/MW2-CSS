# Monster Windows x64 loader probe

This is Stage 1 only: a minimal SourceMod extension intended to test the Windows x64 extension loader. It contains no NPC creation, gamedata, signatures, engine hooks, detours or memory patching.

## Build

The workflow at `.github/workflows/build-monster-windows.yml` runs on GitHub's hosted Windows runner. It checks out SourceMod at commit `b41188c7c`, initializes its submodules, configures CMake for x64 and builds `monster.ext.dll`.

The expected output path is `build/package/addons/sourcemod/extensions/x64/monster.ext.dll` relative to this directory. The workflow uploads it as a five-day artifact.

## Runtime test

Copy the DLL to `cstrike/addons/sourcemod/extensions/x64/`, restart CS:S, create the listen server, then run:

```text
sm exts load monster
sm exts list
```

A successful load should log a MONSTER probe message and report a 64-bit pointer width. This proves only the base SourceMod extension ABI and loader path. It does not validate the original NPC extension or any engine hook.

If the extension fails or crashes, remove the DLL while CS:S is closed and report the complete SourceMod log.
