# Test & Verification Report

## Environment
- Engine: **Godot 4.7.2-stable** (`ed1daf0bf`) headless console on Windows
- Command: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd`
- Note: Godot user data directed to an isolated local scratch `APPDATA` directory during sandboxed testing.

## Automated Test Results (Real Executed Output)
- **Unit & Integration Assertions**: **148 PASSED / 0 FAILED**
  1. Movement, jump apex (~108px), variable jump cut, coyote time (80ms), timer start on first input: **PASS**
  2. Timer pause/resume freeze & timeout expiry emitting exactly one death event: **PASS**
  3. Trap state machine, shield absorbing single trap hit (not pit/timeout), unshielded trap hit emitting single death callback, clean restart reset: **PASS**
  4. Atomic save/load round-trip, backup rotation, corrupt primary JSON recovery from backup: **PASS**
  5. Progression first-clear reward idempotency, replay bonus isolation, Level 100 milestone & `"Levels 101–200 — Coming Soon"` pack gating: **PASS**
  6. Character roster (6 original silhouettes), Runner free by default, non-negative coin/item clamping: **PASS**
  7. MockAds: dismiss early / no-fill / error grant 0, double earned callback grants EXACTLY ONCE, cooldown enforced, max 3 rewarded revives per session enforced: **PASS**
  8. MockBilling: PENDING / CANCELED / ERROR grant 0, verified purchase grants + acknowledges durable / consumes consumable, duplicate token grants EXACTLY ONCE, revocation reconciles & re-locks durable entitlement: **PASS**
  9. Startup Campaign Validator: 0 errors, exactly 100 levels loaded, **100 unique geometry signatures (0 duplicates)**: **PASS**
- **100-Level Unassisted Physics Verifier**: **100 / 100 SOLVED** using default free `Runner` with zero abilities/items/paid assists. Full per-level strategies & completion times saved in [`replay_paths/verified_solutions.json`](../replay_paths/verified_solutions.json).
- **Main Scene Smoke Test**: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 5` exited with code `0` and zero warnings/errors.
- **Android Debug APK Export**: Succeeded (`[ DONE ] export`, aligned + signed + verified via `build-tools/36.0.0/apksigner.bat`).
  - Artifact: `build/dont_trust_the_door-debug.apk` (**28,506,086 bytes / ~27.2 MB**)
  - ABI: `arm64-v8a` only | Package: `com.kairon.donttrustthedoor` | Permissions: `android.permission.VIBRATE` only (`INTERNET` disabled)

## Untested Items (Honest Boundary)
- Physical Android device install, touch ergonomics across notch/safe-area cutouts, haptic feel, and 15–20 minute sustained FPS / memory / input-latency profiling on a 4 GB-class device have **not** yet been executed (no physical device attached).
- Live Google AdMob rewarded ads and Google Play Billing (server-side receipt verification) are **intentionally unconfigured and disabled** pending owner approval, accounts, privacy policy, and backend validation.
- Visual screenshot inspection inside a live desktop/Android GPU window should be performed manually by the owner alongside this automated report.
