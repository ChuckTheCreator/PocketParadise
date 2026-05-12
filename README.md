# Pocket Paradise v1 Blueprint (Polished 5-Minute Build)

Core loop: **Plant → Grow → Harvest → Sell → Upgrade**

## Folder Structure

```text
ReplicatedStorage
├─ Remotes
│  ├─ PlantRequest (RemoteEvent)
│  ├─ HarvestRequest (RemoteEvent)
│  ├─ SellRequest (RemoteEvent)
│  ├─ StateUpdate (RemoteEvent)
│  └─ ActionFeedback (RemoteEvent)
└─ Shared
   ├─ CropConfig (ModuleScript)
   ├─ BalanceConfig (ModuleScript)
   └─ GameConfig (ModuleScript)

ServerScriptService
├─ Main.server.lua
├─ BootstrapRemotes.server.lua
├─ Services
│  ├─ CurrencyService.lua
│  ├─ FarmingService.lua
│  └─ DataStoreService.lua
└─ Modules
   └─ PlayerDataModel.lua

StarterPlayer
└─ StarterPlayerScripts
   └─ PocketParadiseClient.client.lua
```

## Data Model

`PlayerDataModel.lua`
- `Coins`
- `Inventory`
- `FarmPlots`
- `Upgrades`
- `Stats`
- `Progress.FirstHarvestBonusGranted`
- `Session` timestamps (non-persistent)

## What this build now includes

### 1) Client Playability Layer
- Cozy mobile-first UI:
  - coin display
  - inventory display
  - Plant button
  - Harvest button (only when ready)
  - Sell All button
- Live sync via `StateUpdate` remote.
- Plot auto-selection based on nearest plot.

### 2) Feedback & Feel
- Growth animation (plot scales from 20% to full over growth duration)
- Harvest pop effect
- Coin popup floating text
- Plant/harvest/click sounds
- UI click animation on all buttons

### 3) Early Game Retention
- First harvest bonus coins (`GameConfig.FirstHarvestBonus`)
- Upgrade progress bar (`FirstUpgradeTargetCoins`)
- “Unlock second plot at X coins” shown in UI
- Plot lock indicator (BillboardGui over `Plot2`)

### 4) Data Integrity & Anti-Exploit
- Coins are server-authoritative only.
- Remote payloads validated for type/range.
- Action cooldown/rate-limit checks on server.
- No client-trusted coin or reward values.
- Plot lock and crop unlock enforced server-side.

### 5) Optimization pass
- No RenderStepped/per-frame loops.
- Single low-frequency UI refresh loop (0.25s) for simplicity.
- No per-player server loops; single shared autosave loop.
- Player session cache cleaned on leave.
- Remote connections are long-lived single handlers (no nested leaks).

## Required world setup in Studio

No static farm plots are required anymore.

Farms are generated per player under:
- `Workspace/PlayerFarms/<UserId>/Land`
- `Workspace/PlayerFarms/<UserId>/Placed`

Plant/harvest now works only on player-owned placed `SoilPlot` objects.

## Balance Formula (smooth exponential)

In `BalanceConfig`:

```lua
sell = floor(baseSell * (1.06 ^ floor(totalHarvests / 12)) * (1 + 0.08 * yieldLevel))
```

This gives smooth early acceleration without runaway inflation.
