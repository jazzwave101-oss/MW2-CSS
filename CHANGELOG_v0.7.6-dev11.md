# v0.7.6-dev11 — Current-life-only death penalty

## Conventional kill progression
- Added a separate counter for Conventional kills earned since the player's latest spawn.
- On death, remove half of that current-life kill count from persistent killstreak progress.
- Progress earned in earlier lives is preserved. Example: 6 kills carried from previous lives plus 4 kills this life becomes 8 progress after death (only 2 of the 4 current-life kills are removed).
- A death with zero kills in the current life does not reduce carried progress.
- Earned reward stock, Support War Credits and unused War Machine shells remain unchanged.
- Current-life tracking resets on spawn, disconnect/client reset, team change, role change and doctrine selection.

## Validation
- Compiles against SourceMod 1.13.0-git7527.
- Live-test human and bot Conventional deaths, including deaths with 0, 1, 2 and 4 kills in the current life.
- Confirm previous-life progress and previously earned reward stock are retained.
