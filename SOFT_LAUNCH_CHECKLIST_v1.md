# Pocket Paradise — Soft Launch Checklist v1 (Go/No-Go)

## A) Lifecycle Wiring (DataStore + Analytics)

### A1. PlayerAdded
- [x] Player data loaded through `DataStoreService:GetData`
- [x] Analytics session starts (`AnalyticsService:StartSession`)
- [x] Retention check runs (`AnalyticsService:TrackRetention`)
- [x] Farm rebuild and initial state push

### A2. PlayerRemoving
- [x] Analytics session ends (`AnalyticsService:EndSession`)
- [x] Data save + session cache cleanup handled in `DataStoreService` PlayerRemoving hook
- [x] Farm instance cleanup in Workspace

### A3. BindToClose
- [x] DataStore save for all players in `DataStoreService:BindToClose`
- [x] `AnalyticsService:EndSession` called for all active players on shutdown in `Main.server.lua`

**Status:** PASS

---

## B) Stability
- [x] No unused remotes in active flow (`SeasonPassStateRequest` removed)
- [x] Retry logic for Get/Set DataStore calls
- [x] Anti-dup protections (harvest lock, pass claim checks, receipt dedupe)
- [x] Admin analytics endpoints server-authorized

**Status:** PASS

---

## C) Economy sanity (pre-launch gates)
- [x] Simulated pacing spot-check completed
- [ ] In-Studio 30-minute full-system simulation (quests/events/raids/pass) completed
- [ ] Inflation ratio stable over 30-minute run
- [ ] Coin sinks >= target % of generated coins in test cohort

**Status:** CONDITIONAL (needs in-Studio run)

---

## D) Onboarding (first 5 min)
- [x] First-goal visibility present
- [x] Advanced systems level-gated to reduce clutter
- [x] No blocking tutorial windows

**Status:** PASS

---

## E) Performance
- [x] No per-frame server loops
- [x] Build system event-driven
- [x] Autosave cadence bounded (60s)
- [ ] 20+ concurrent player server soak test completed

**Status:** CONDITIONAL

---

## F) Exploit Surface
- [x] Server-authoritative core actions
- [x] Monetization payload validation tightened
- [x] Unsupported entitlements blocked
- [x] Roblox `MarketplaceService.ProcessReceipt` callback path added (server-authoritative grants)
- [ ] Set real DevProduct/GamePass IDs in `MonetizationConfig.lua`

**Status:** CONDITIONAL (requires real product IDs)

---

## G) Telemetry / Dashboards
- [x] Structured analytics logging
- [x] KPI/Economy/Progression/Funnel dashboard available
- [x] JSON/CSV export endpoints
- [x] UserId hashing enabled

**Status:** PASS

---

## GO / NO-GO DECISION

### Current Recommendation: **SOFT GO (LIMITED)**
Allowed for a limited soft launch if:
1. You keep premium billing as staged/test-only or controlled while receipt callback hardening is pending.
2. You run a final 30-minute in-Studio economy test.
3. You run at least one small concurrent server soak (10–20 users simulated).

### Full GO requires:
- Roblox receipt callback authority integrated
- economy + soak tests checked off

