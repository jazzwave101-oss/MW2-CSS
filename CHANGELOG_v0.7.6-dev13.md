# v0.7.6-dev13 — Repeatable Conventional killstreak cycles

## Progression cycle
- Conventional killstreak progress now resets to zero automatically after all four configured reward thresholds have been reached.
- The reset starts a fresh cycle, allowing the player to earn the four rewards again instead of leaving progress permanently above the final threshold.
- Earned reward stock is preserved across the reset.
- Existing reward stock cap remains 3 per reward. Further threshold crossings report that a full stock cannot be increased.
- The killstreak menu and chat messages explain the cycle reset.

## Death penalty interaction
- The existing half-current-life-kills penalty applies only to the active cycle.
- When a full cycle completes, the current-life counter is also reset. Kills in the completed cycle have already delivered the reward cycle and are not subsequently penalized; only kills earned in the next cycle are subject to its death penalty.

## Configuration
- The cycle uses the four configured `sm_cssmw2_kill_tier1` through `sm_cssmw2_kill_tier4` thresholds. No hardcoded 40-kill total is assumed; the cycle completes when the accumulated progress meets every configured threshold.

## Validation
- Compile against SourceMod 1.13.0-git7527.
- Live-test crossing each threshold, cycle reset on the fourth threshold, a second cycle, full-stock messages, and dying before/after a cycle reset.
