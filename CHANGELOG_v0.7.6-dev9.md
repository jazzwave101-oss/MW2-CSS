# v0.7.6-dev9 — Conventional death penalty restored

## Killstreak progression
- Restored the 50% death penalty for unspent Conventional killstreak progress.
- On each death, a player using Conventional doctrine loses half of their current progress (for example, 6.0 becomes 3.0; 1.0 becomes 0.5).
- Already-earned Conventional reward stock is not removed.
- Support War Credits and unused War Machine shells remain persistent and are not reduced by this penalty.
- Support doctrine deaths do not apply the Conventional progress penalty.
- The killstreak menu and progress messages now explain the death penalty.

## Validation
- Compiles against the user's SourceMod 1.13.0.7527 runtime.
- Verify human and bot Conventional deaths halve progress exactly once per death.
- Verify reward stock, Support War Credits and unused War Machine shells remain untouched.
