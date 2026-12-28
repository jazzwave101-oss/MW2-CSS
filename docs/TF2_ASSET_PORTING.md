# TF2 asset and entity-behavior porting plan

This repository targets Counter-Strike: Source (Source 1). TF2 assets and behavior are useful references, but a TF2 game entity is not a portable plugin object.

## Assets

The gameplay plugin already exposes model-path convars for its APC, sentry, helicopter, gunship, rocket and grenade assets. Its model/material download manifest is the intended place to add the companion materials and client download paths once an asset is selected.

The repository intentionally does not contain Valve-owned TF2 models, materials, sounds, particles or maps. Keep locally extracted game content out of Git history and do not publish Valve game files as part of a plugin release. For local experiments, use content from a TF2 installation the server operator is licensed to access, then validate the complete dependency set:

- model: `.mdl`, `.vvd`, and the matching `.vtx` variants;
- materials: `.vmt` and their referenced `.vtf` textures;
- any required animations, physics data, sound scripts, particles and sounds;
- client download manifest entries and matching server precache calls.

A model path alone is not a complete asset import. Materials may use TF2-specific shaders or proxy settings that need a CS:S-compatible material adaptation. Keep the existing HL2/CS:S assets as fallback paths.

## The TF2 Skeleton entity

The native Skeleton NPC is registered and implemented by the TF2 game DLL. CS:S loads its own game DLL and does not automatically contain TF2's server-side entity class, schedules, navigation rules, attack code or networked server class. Copying the model or calling `CreateEntityByName` with a TF2-only classname does not import that entity into CS:S.

There are two viable approaches:

1. **Behavioral recreation in SourcePawn (preferred first step):** use a scripted controller around CS:S-supported entities. Recreate the useful behavior as separate, testable systems: target acquisition, target priority, path/steering decisions, attack cadence, damage, collision response, state changes and cleanup. APC and bomber controllers can share the acquisition/steering layer while retaining their own movement and weapons.
2. **Native C++ entity/engine integration (later step):** extend the Monster workstream only after its Windows x64 ABI, gamedata, signatures and detours are validated. This is needed for deeper engine integration, but it still does not make TF2's compiled entity class appear inside CS:S; the behavior and entity registration must be recreated against the CS:S SDK.

The planned Skeleton-inspired adapter is not yet implemented in v0.7.0. Do not label the current APC or bomber as a port of the TF2 Skeleton entity.

## Integration order

1. Select one target TF2 model/animation set from local content and verify that it renders in CS:S.
2. Add only the tested asset paths to the model convars and download manifest.
3. Add an optional model fallback so missing TF2 content never breaks the default gameplay build.
4. Implement a shared target-acquisition/steering controller with debug logging and an off switch.
5. Adapt APC pursuit and bomber approach behavior independently.
6. Only then consider whether a native extension is actually needed for a specific behavior.

Keep binary game assets out of this Git repository. Commit SourcePawn/C++ logic, text configuration, manifests, documentation and build scripts only.
