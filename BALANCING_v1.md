# Pocket Paradise v1 – 3–5 Minute First Upgrade Balancing Pass

## Target outcomes
- First major upgrade in **3–5 minutes** (average player)
- No hard grind in first 10 minutes
- Early pace feels fast, but earned
- No runaway inflation by 30+ minutes

## Tuned values

### Crops
- **Carrot**: Growth 10s, Seed 4, Sell 11, Unlock 0
- **Berry**: Growth 22s, Seed 15, Sell 28, Unlock 90
- **Pumpkin**: Growth 48s, Seed 55, Sell 88, Unlock 420

### Global progression
- First harvest bonus: **40**
- First-plant fast growth: **5s**
- Plot2 unlock: **100 coins**
- First major upgrade target: **220 coins**

### Economy curve (B + C hybrid)
- Harvest exponent: **1.04**
- Harvest step: **18 harvests/chunk**
- Yield per level: **+7%**
- Upgrade cost exponent: **1.5**

### Upgrade base costs
- Growth upgrade base: **120**
- Yield upgrade base: **160**

---

## Example progression timeline (expected)

Assumptions:
- Player plants continuously and sells in small bursts.
- Plot2 unlocks as soon as 100 coins is reached.
- Player is average (not speedrunning, not idle).

### 0:00–1:00
- First plant uses accelerated 5s growth
- First harvest bonus triggers (+40)
- Player learns loop + gets immediate reward
- **Expected coins at 1 min: 70–95**

### 1:00–3:00
- Plot2 unlock around ~1.5–2.5 min
- 2-plot cadence starts, earnings stabilize
- **Expected coins at 3 min: 180–260**
- First major upgrade (220) usually reached in this window

### 3:00–5:00
- First upgrade purchased + visible tempo increase
- Berry becomes viable pickup path
- **Expected coins at 5 min: 320–480**

### 5:00–10:00
- Smooth compounding, no forced grind wall
- Pumpkin approaches unlock for engaged players
- **Expected coins at 10 min: 750–1050**

---

## Rebalance flags to monitor later

1. **First-harvest bonus (40)**
   - If players reach 220 too fast (<2.5 min median), reduce to 30–35.

2. **Carrot net rate**
   - Current net per harvest is healthy for onboarding.
   - If early game still slow, increase sell to 12 OR lower seed to 3 (not both).

3. **Berry unlock (90)**
   - If players ignore Berry entirely, reduce unlock to 75 or improve berry net by +2 sell.

4. **Exponent + step (1.04 / 18)**
   - If 30-min economy accelerates too hard, drop exponent to 1.035 or raise step to 22.
   - If too flat, keep 1.04 but raise yield upgrade attractiveness instead.

5. **Upgrade costs (120/160, exp 1.5)**
   - If upgrades are spammed too quickly after 10 min, raise exponent to 1.55.
   - If upgrades feel inaccessible, keep exponent and reduce base costs by ~10%.

---

## Design note
This B + C hybrid intentionally separates:
- **B (base loop feel):** controlled by crop stats and unlock timing
- **C (long-term scaling):** controlled by mild exponent + upgrade multipliers

That gives a cozy early pace without late-game economic explosions.
