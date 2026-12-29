# Architecture — Don't Trust The Door

## Layer Separation
```
InputRouter -> GameSession (Player physics + TrapRuntime + Timer + State Machine)
LevelManager -> ChapterManifest / LevelDefinition (JSON validated at startup)
GameSession -> ProgressionService -> SaveService (atomic temp + backup) -> UI Views
Dashboard / Showroom / Shop -> Inventory / CharacterService -> EconomyService
EconomyService -> AdPort / BillingPort -> idempotent EntitlementLedger
```

## Key Design Decisions
- **Pure `RefCounted` Simulation (`GameSession`)**: The exact same 60 Hz fixed-tick physics, collision sweeps, trap state machines, timer rules, and atomic win/death checks drive both live rendering (`GameplayView`) and the headless automated verifier (`tests/test_runner.gd`).
- **Extensible Pack Architecture**: Total level count is never hardcoded to 100. `ChapterManifest` (`data/chapters/pack_001.json`) declares `start_level_id`, `end_level_id`, `next_pack_id`, and `next_pack_label`. Once Level 100 is cleared, `"Levels 101–200 — Coming Soon"` displays honestly until `pack_002` is installed.
- **Explicit State Machines**:
  - Session: `IDLE`, `RUN`, `JUMP`, `FALL`, `DEAD`, `REVIVE`, `CLEAR`, `PAUSED`
  - Trap: `DORMANT`, `TRIGGERED`, `TELEGRAPH`, `ACTIVE`, `RESET`
- **Idempotent Ledger (`EntitlementLedger`)**: Every coin clear reward, replay bonus, rewarded ad completion, and Play Billing token is keyed by a unique transaction ID so duplicate callbacks, retries, or replays can never double-grant.
- **Atomic Saves (`SaveService`)**: Writes to `.tmp`, verifies JSON parse, rotates prior valid save to `.bak`, then renames atomically. Corrupt primary saves recover cleanly from `.bak` with clamped non-negative values.
- **Android Lifecycle Safety**: `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_APPLICATION_FOCUS_OUT` immediately pause active gameplay simulation/timer and persist save data.

## Folder Map
- `scripts/core/` — constants, autoload `GameApp`, `GameSession`, `LevelManager`, `ProgressionService`, `SaveService`, `SfxSynth`
- `scripts/player/` — `InputRouter`, `AbilityController`
- `scripts/trap/` — `TrapDefinition`, `TrapRuntime` (18 trap types, 9 triggers)
- `scripts/data/` — `ChapterManifest`, `LevelDefinition`, `CharacterDefinition`, `ItemCatalog`
- `scripts/economy/` — `Inventory`, `CharacterService`, `EconomyService`, `EntitlementLedger`
- `scripts/platform/` — `AdPort`, `MockAds`, `BillingPort`, `MockBilling`
- `scripts/ui/` — `DrawHelpers`, `UiTheme`, `IntroView`, `DashboardView`, `CharacterShowroom`, `LevelMapView`, `InventoryShopView`, `GameplayView`, `main_controller.gd`
- `data/` — `chapters/pack_001.json`, `characters/characters.json`, `items/catalog.json`, `levels/level_001.json`..`level_100.json`
- `replay_paths/verified_solutions.json` — recorded unassisted Runner verification output
- `tests/test_runner.gd` — headless automated test suite + 100-level solver
