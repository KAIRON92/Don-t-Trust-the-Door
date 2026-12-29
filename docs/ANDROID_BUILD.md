# Android Build Guide

## Pinned Toolchain
- **Engine**: Godot **4.7.2-stable** (standard, GDScript)
- **Export Templates**: `4.7.2.stable` matching Android templates
- **Architecture**: `arm64-v8a` only (landscape orientation, immersive mode)
- **Package ID**: `com.kairon.donttrustthedoor`
- **Permissions**: `VIBRATE` only (`INTERNET` disabled while ads/billing remain mocked)
- **JDK**: JDK 17 recommended (JDK 21 also verified locally for non-Gradle debug export)
- **Android SDK**: `platform-tools`, `build-tools 34.0.0+`, `platforms android-35+`

## Debug APK Export Command
```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-debug "Android" build/dont_trust_the_door-debug.apk
```

## Notes on Signing & Release AAB
- Debug builds use a local **debug** keystore stored outside the repository (never committed).
- **Do NOT** generate or commit production release keys inside this repository.
- Signed release **AAB** export requires owner-approved upload keystore, Play App Signing setup, final package verification, privacy policy, Data safety declaration, and live monetization review.
