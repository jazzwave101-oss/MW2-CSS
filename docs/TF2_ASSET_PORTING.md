# TF2 asset and entity-behavior porting plan

This repository targets Counter-Strike: Source (Source 1). TF2 assets and behavior are useful references, but a TF2 game entity is not a portable plugin object.

## Assets

The gameplay plugin already exposes model-path convars for its APC, sentry, helicopter, gunship, rocket and grenade assets. Its model/material download manifest is the intended place to add companion materials and client download paths once a specific asset has been selected.

The repository intentionally does not contain Valve-owned TF2 models, materials, sounds, particles or maps. Keep locally extracted game content out of Git history and do not publish Valve game files as part of a plugin release. For local experiments, use content from a TF2 installation the server operator is licensed to access, then validate the complete dependency set:

- model: `.mdl`, `.vvd`, and matching `.vtx` variants;
- materials: `.vmt` and their referenced `.vtf` textures;
- required animations, physics data, sound scripts, particles and sounds;
- client download manifest entries and matching server precache calls.

A model path alone is not a complete asset import. Materials may use TF2-specific shaders or proxy settings that need a CS:S-compatible adaptation. Keep the existing HL2/CS:S assets as fallback paths.

## The TF2 Skeleton entity

The native Skeleton NPC is registered and implemented by the TF2 game DLL. CS:S loads its own game DLL and does not automatically contain TF2's server-side entity class, schedules, navigation rules, attack code or networked server class. Copying the model or calling `CreateEntityByName` with a TF2-only classname does not import that entity into CS:S.

There are two viable approaches:

1. **Behavioral recreation in SourcePawn:** use a scripted controller around CS:S-supported entities. Recreate target acquisition, target priority, path/steering decisions, attack cadence, damage, collision response, state changes and cleanup as separate testable systems.
2. **Native C++ entity/engine integration:** extend the Monster workstream only after its Windows x64 ABI, gamedata, signatures and detours are validated. This is needed for deeper engine integration, but it still does not make TF2's compiled entity class appear inside CS:S; behavior and entity registration must be recreated against the CS:S SDK.

### Current v0.7.0 behavior adapter

The v0.7.0 development branch contains a first SourcePawn implementation:

- The APC periodically finds a nearby enemy, pursues it for a short window, then returns to its saved route destination when it loses the target. Its turret may fire during movement.
- Aircraft periodically inspect the enemy cluster near the operator's selected strike point and smoothly bias their approach toward that cluster before beginning the attack.

This is inspired by the general target pursuit/selection behavior, not copied TF2 Skeleton code. It is compile-verified but requires live gameplay tuning. Do not label the current APC or bomber as the native TF2 Skeleton entity.

## Integration order

1. Select one TF2 model/animation set from local content and verify that it renders in CS:S.
2. Add only tested asset paths to the model convars and download manifest.
3. Add an optional model fallback so missing TF2 content never breaks the default gameplay build.
4. Live-test target acquisition, collision avoidance and target reacquisition at low and high player counts.
5. Adapt APC pursuit and bomber approach behavior independently.
6. Only then consider whether any specific behavior truly requires native C++ integration.

Keep binary game assets out of this Git repository. Commit SourcePawn/C++ logic, text configuration, manifests, documentation and build scripts only.
