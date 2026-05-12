# Analytics / Telemetry v1 (Launch Ready)

## What is tracked

### 1) Core Retention
- D1 / D3 / D7 retention hits (based on first seen day vs active day)
- Average session length (seconds)
- Sessions/day per user

### 2) Progression & Engagement
- Quest claims
- Season pass tier-up speed (tiers gained)
- Streak progression (from quest streak data)
- Animal purchase frequency
- Build placement frequency

### 3) Monetization Funnel
- Store opens
- Purchase attempts
- Successful purchases
- Abandoned purchase flows
- Pass upgrade success (via entitlement grant)

### 4) Economy Health
- Coin generation
- Coin sinks
- Balance samples (for avg balance by day-play cohort calculations)

## Privacy / Compliance
- Logs use hashed user ids (`u_xxxxxxxx`) only
- No username / personal identifiers in analytics logs
- Structured, minimal payloads

## Logging Format
- JSON lines printed with prefix:
  - `[ANALYTICS] { ... }`
  - `[ANALYTICS_SUMMARY] ...`
- Export-ready for log pipelines (ELK, BigQuery loaders, etc.)

## Server-side summary endpoints
- Remote: `AnalyticsSummaryRequest`
- Response: `ActionFeedback` type `AnalyticsSummary`

## Rotation / anti-spam
- Per-player daily buckets are capped (`MaxDailyBuckets`)
- Event logging is event-based (no frame spam)
- Summary emits every 10 minutes (configurable)

## Files
- `ReplicatedStorage/Shared/AnalyticsConfig.lua`
- `ServerScriptService/Services/AnalyticsService.lua`
- `ServerScriptService/Main.server.lua` (hooks)
- `ServerScriptService/BootstrapRemotes.server.lua` (analytics remotes)
