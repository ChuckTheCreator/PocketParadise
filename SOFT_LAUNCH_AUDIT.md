# Soft Launch Preparation Audit (Current Pass)

## 1) Stability Pass

### ✅ Remote hygiene
- Removed unused `SeasonPassStateRequest` remote registration.
- Admin analytics endpoints are server-auth protected.

### ✅ Memory leak check (code-level)
- No nested `OnServerEvent` registrations.
- No unbounded object accumulation in rebuild paths (farm folder is replaced each rebuild).
- Client loops are interval-based (`task.wait`), not frame-bound.

### ✅ DataStore retry
- `GetAsync` / `SetAsync` wrapped in retry with backoff.
- Save on `PlayerRemoving` and `BindToClose` still active.

### ✅ Anti-dup protections
- Harvest lock per plot prevents double-harvest race.
- Season pass claim checks `Claimed` by track+tier.
- Receipt dedupe via stored receipt ids in monetization bridge.

### ⚠️ Note
- DataStore write method uses `SetAsync` (not `UpdateAsync`). This is acceptable for single-session player ownership, but multi-server race-hardening can be improved later.

---

## 2) Economy Sanity Pass

### Simulated trend (rough model, 30 min)
- 1m: ~82 coins
- 3m: ~215 coins
- 5m: ~383 coins
- 10m: ~879 coins
- 30m: ~4139 coins

Result: early pace is on-target (fast but recoverable), no immediate runaway in first 30 minutes under simple policy.

### ⚠️ Required final validation
- In-Studio 30-minute bot/manual simulation still required for full realism (quests/events/raids/season pass interactions).

---

## 3) Onboarding Audit

### ✅ Reduced clutter in first minutes
- Social panel hidden until level >= 3.
- Animal shop hidden until level >= 4.
- Season pass panel hidden until level >= 5.
- Admin panel local-gated to known admin ids.

Outcome: first 5-minute UX is cleaner and less overloaded.

---

## 4) Performance Audit

### ✅ Loop review
- Main server loop: 60s autosave + summary tick.
- No frame-step loops on server.
- Client preview/refresh loops are fixed interval.

### ✅ Build scaling posture
- Rebuild is event-triggered (join/place/buy/update), not per-frame.
- Per-user farm folders isolate content.

### ⚠️ Scale note
- Full farm rebuild on each placement is okay for soft launch, but diff-based patching is recommended for larger concurrent loads.

---

## 5) Exploit Surface Review

### ✅ Hardened
- Season pass upgrade now requires non-empty receipt id payload.
- Monetization entitlement grants now restricted to supported entitlement (`SeasonPassPremium`).
- Analytics spam reduced (analytics client events no longer trigger full pushState).
- Admin analytics requests require server-side authorization.

### ⚠️ Remaining hardening suggestions
- Replace placeholder receipt validation with Roblox receipt callback authority for production billing.
- Add payload size clamps for analytics meta payload to avoid oversized client sends.

---

## Launch Readiness Snapshot

- Stability: **Good**
- Economy sanity: **Promising (needs in-engine 30m validation)**
- Onboarding clarity: **Improved / acceptable**
- Performance posture: **Good for soft launch scale**
- Exploit resistance: **Good baseline, billing verification still required**

## Recommendation
Proceed to soft launch candidate build after a final in-Studio 30-minute run + smoke test on receipt flow stubs.
