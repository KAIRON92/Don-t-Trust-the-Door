# Monetization, Ads & Privacy Boundary

## Current MVP State
- **Live Google AdMob**: **DISABLED** (uses `MockAds` behind `AdPort`).
- **Live Google Play Billing**: **DISABLED** (uses `MockBilling` behind `BillingPort`).
- **Network Permission (`INTERNET`)**: **OFF** in `export_presets.cfg` until approved production SDKs are integrated.
- **Core Game**: All 100 launch levels are 100% playable offline and verified solvable using the free default character **Runner** with zero purchases or ads.

## Implemented Safeguards
- Rewarded ads are strictly opt-in and never shown automatically after every death.
- Dismissed early, no-fill, and error outcomes grant **zero** reward and never penalize or block free retry.
- `MockAds` enforces a session cap (`MAX_REWARDED_REVIVES_PER_SESSION = 3`) and cooldown (`30 s`).
- `EntitlementLedger` deduplicates every transaction ID / purchase token so double callbacks never double-grant.
- Play Billing grants only verified `PURCHASED` entitlements, never `PENDING`/`CANCELED`/`ERROR`, and supports acknowledgment/consumption, restore, and revocation reconciliation.
- No subscriptions, loot boxes, wagering, fake discounts, or real-cash payouts exist anywhere in the game.
- Localized prices are read exclusively through `BillingPort.get_localized_price()` — never hardcoded in UI.

## Required Before Production Launch
1. Owner-approved AdMob account, privacy consent flow (Google UMP where applicable), and official test/production ad unit IDs.
2. Secure server-side Play Billing purchase verification backend (do not trust client-side receipts or put secrets in APK).
3. Official Godot Android plugin/native bridge pinned to current Play Billing & AdMob SDK versions.
4. Store privacy policy, Data safety form, age/content rating, and Families compliance review if child-directed.
5. Official policy references:
   - https://support.google.com/admob/answer/7313578
   - https://developers.google.com/admob/android/rewarded
   - https://support.google.com/googleplay/android-developer/answer/9858738
   - https://developer.android.com/google/play/billing/integrate
