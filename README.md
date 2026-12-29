# Don't Trust The Door

A minimalist 2.5D rage puzzle platformer built with **Godot 4.7.2-stable** (GDScript, GL Compatibility renderer) for landscape Android (`arm64-v8a`).

## Highlights
- **100 distinct authored levels** across **10 themed chapters** (`Clean Lab`, `Concrete Tunnel`, `Old Dungeon`, `Machine Hall`, `Frost Passage`, `Neon Corridor`, `Ruined Heights`, `Silent Vault`, `Blackout`, `The Void`), each with a unique geometry signature and verified unassisted `Runner` solution path.
- **Minimalist 2.5D art direction** matching `APPROVED_VISUAL_REFERENCE.png`: warm off-white/grey geometry, crisp soft bevels and drop shadows, hanging suspended slabs, amber switches, glowing lime-green **EXIT** doors with always-legible tracked `EXIT` signs, and a flowing physics scarf on the charcoal geometric player.
- **18 data-driven trap archetypes & 9 trigger types**, all with explicit `DORMANT -> TRIGGERED -> TELEGRAPH -> ACTIVE -> RESET` state machines.
- **Zero pay-to-win**: all 100 levels are offline-playable and verified solvable using the free default character **Runner**. Rewarded ads and Play Billing sit behind strict abstract ports (`AdPort` / `BillingPort`) with tested mock adapters (`MockAds` / `MockBilling`). Live ad unit IDs and real-money billing remain disabled until owner approval.
- **Pack-extensible progression**: `ChapterManifest` supports future verified packs (`Levels 101–200 — Coming Soon` until `pack_002` is installed).
- **Complete game-native UI**: skippable animated intro, live animated dashboard, 6-character showroom, 10-chapter level map, inventory/shop tabs, frosted multi-touch controls, pause overlay, fast free restart failure overlay, and Level Clear / Level 100 milestone overlay.
- **Original procedural audio**: 100% synthesized PCM WAV sound effects (`SfxSynth`) — zero third-party or copyrighted audio.

## Requirements
- Godot **4.7.2-stable** (standard, GDScript) + matching Android export templates
- JDK 17 (recommended by Godot; JDK 21 verified locally for non-Gradle debug export)
- Android SDK (API 35+ platform & build-tools)

## Quick Commands
```powershell
# Run automated unit tests + 100-level Runner physics verifier
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd

# Smoke test main scene startup
Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 5

# Export Android Debug APK (arm64-v8a, landscape)
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-debug "Android" build/dont_trust_the_door-debug.apk
```

## Controls
- **Desktop**: `A`/`D` or `Left`/`Right` to move, `Space`/`W`/`Up` to jump (hold for higher jump), `Shift`/`E`/`K` for equipped character ability, `R` to quick-restart after death.
- **Android Touch**: Frosted translucent circular buttons — `<` `>` bottom-left, `^` jump bottom-right, optional ability button beside jump. Simultaneous multi-touch supported.

## Documentation
- [Design Brief & Visual System](docs/DESIGN.md)
- [Architecture & Data Schemas](docs/ARCHITECTURE.md)
- [Real Test & Verification Report](docs/TEST_REPORT.md)
- [Asset Licenses](docs/ASSET_LICENSES.md)
- [Android Build Guide](docs/ANDROID_BUILD.md)
- [Monetization, Ads & Privacy Boundary](docs/MONETIZATION.md)
