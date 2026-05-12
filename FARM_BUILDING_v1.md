# Pocket Paradise v1 – Modular Custom Farm Building System

Implemented: grid-based, player-owned farm with server-authoritative placement and persistence.

## Features shipped

## 1) Land Expansion
- Buyable grid tiles with coins
- Progressive scaling cost: `cost = floor(base * exponent^tilesBought)`
- Saved per player in DataStore (`Build.OwnedTiles`, `Build.TilesBought`)
- Requires adjacency to existing owned tile

Config:
- `ReplicatedStorage/Shared/BuildConfig.lua`

## 2) Build Mode
- Toggle build mode UI
- Placement preview with grid snapping
- Object selector (SoilPlot/Fence/SmallShed/MachineSlot)
- Confirm / Cancel flow
- Buy selected tile action

Client:
- `StarterPlayer/StarterPlayerScripts/FarmBuildClient.client.lua`

## 3) Server-Authoritative Placement
Validation done only on server (`BuildService`):
- ownership of required footprint tiles
- bounds check (`MaxRadius`)
- overlap check against existing layout
- object/tile cost check + coin spend
- no client-trusted values for costs/ownership/placement

Server:
- `ServerScriptService/Services/BuildService.lua`
- `ServerScriptService/Main.server.lua`

## 4) Placeable Objects v1
- `SoilPlot` (1x1)
- `Fence` (1x1)
- `SmallShed` (2x2)
- `MachineSlot` (2x1, future boost hook)

All configured in `BuildConfig.Objects`.

## 5) Persistence
- Full layout + owned land saved in player data model
- On join: farm is rebuilt from saved layout under `Workspace/PlayerFarms/<UserId>`
- On leave: server farm folder is cleaned

## 6) Performance
- No RenderStepped/per-frame logic in build system
- Preview updates on input movement events only
- Rebuild only when needed (join/purchase/place)
- Per-player farm folders support future region-based streaming

## Data model additions
In `PlayerDataModel.DEFAULT.Build`:
- `OwnedTiles` dictionary (`"x:z" -> true`)
- `Layout` dictionary (`id -> {Type, X, Z, PlacedAt}`)
- `NextObjectId`
- `TilesBought`

## New remotes
- `BuildPlaceRequest`
- `BuildBuyTileRequest`
- `BuildStateUpdate`
- `BuildFeedback`

Created by:
- `ServerScriptService/BootstrapRemotes.server.lua`
