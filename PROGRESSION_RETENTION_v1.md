# Progression + Retention Systems (v1)

Implemented core long-term retention stack:

## 1) Infinite LevelService
- XP is earned from farming actions (harvest + sell)
- Infinite level scaling curve: `xpNeeded = floor(base * growth^(level-1))`
- Configurable via `ReplicatedStorage/Shared/ProgressionConfig.lua`

## 2) MilestoneService
- Milestones evaluate on state push/server actions
- Rewards can grant coins and optional title unlock
- Milestone state persisted per player (`Progression.Milestones`)

## 3) Titles
- Auto-unlocked by level thresholds
- Explicit milestone title unlock support
- Current title stored in `Progression.CurrentTitle`

## 4) Leaderboard Integration
`leaderstats` now includes:
- Coins
- Level
- Title
- Harvests
- Land

## 5) AnimalSystem (Started)
- Added `AnimalService` + `AnimalConfig`
- Animal purchase remote: `AnimalBuyRequest`
- Bonuses wired into farming economy:
  - Chickens: growth speed bonus
  - Cows: sell multiplier bonus
  - Pigs: milestone boost hook (reserved)

## Files added
- `ReplicatedStorage/Shared/ProgressionConfig.lua`
- `ReplicatedStorage/Shared/AnimalConfig.lua`
- `ServerScriptService/Services/LevelService.lua`
- `ServerScriptService/Services/MilestoneService.lua`
- `ServerScriptService/Services/TitleService.lua`
- `ServerScriptService/Services/AnimalService.lua`

## Files updated
- `ServerScriptService/Main.server.lua`
- `ServerScriptService/Services/FarmingService.lua`
- `ServerScriptService/Modules/PlayerDataModel.lua`
- `ServerScriptService/Services/DataStoreService.lua`
- `ServerScriptService/BootstrapRemotes.server.lua`
- `StarterPlayer/StarterPlayerScripts/PocketParadiseClient.client.lua`

## Next recommended step
- Add Animal Shop UI (buy buttons + unlock previews)
- Add per-animal world entities linked to farm layout
- Implement pig milestone boost multiplier directly in MilestoneService
