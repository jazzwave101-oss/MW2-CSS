# Feature specifications (agreed direction)

This document captures design intent. It does not claim that these features are implemented.

## Demand-based weapon economy
Players purchase all weapons. Default class equipment must be suppressed only after the shop and fallback behavior are ready. Weapon prices rise with demand. Before coding, decide whether demand is global or team-specific, how quickly prices decay, whether there are caps/floors, and whether purchases are refunded on disconnect or round reset.

## Bot killstreaks and doctrines
Bots should participate in the same reward and doctrine systems as human players, with bot-specific decision logic. They need eligibility, reward-stock, cooldown, affordability, target validation and team-safety checks.

## Reinforcement lifetime
Each call-in has a three-minute lifetime. Active squads should survive ordinary round transitions and expire according to their own spawn/call-in timestamp. Map end, plugin unload and server shutdown still require safe cleanup. Avoid tying squad lifetime to a round-end event.

## Death progression
On death, halve the player's accumulated kill progress for the current round. Preserve fractional values if the progression system supports them. This is distinct from deleting already-earned reward stock.

## TF2 Skeleton behavior for vehicles
Study the TF2 Skeleton entity as a behavioral reference, then recreate only the required mechanics for the APC and bombers. Do not assume its TF2 entity binary or game-specific implementation can be copied into CS:S. Separate movement, target acquisition, attack timing, damage, collision and cleanup into testable subsystems.
