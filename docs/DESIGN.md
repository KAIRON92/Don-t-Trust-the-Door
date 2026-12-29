# Design — Don't Trust The Door

## Core Loop
`START -> observe -> move/jump -> unexpected trap -> learn -> instant free retry -> reach genuine EXIT -> clear -> next level / coins / best time`

## Visual Direction
- Landscape virtual canvas `1280x720` (`canvas_items` / `expand` for responsive framing on wide/tall Android phones).
- Primary reference: `APPROVED_VISUAL_REFERENCE.png` (Chapter 01 `Clean Lab`):
  - Warm off-white background (`#F4F2EE` → `#E7E4DE`)
  - Matte warm-grey floor & bevel slabs (`#9A9894` top / `#85837F` face)
  - Minimalist charcoal geometric silhouette player with flowing teal scarf (`#2FA69B`)
  - Suspended platforms hanging by thin vertical cables with square mounting brackets
  - Flush amber floor pressure switches (`#D86F45`)
  - Glowing lime-green EXIT door (`#B9F23C` fill / `#4E8E1E` frame) with soft floor glow pool and always-legible tracked `EXIT` label + chevron directly above
  - Translucent frosted circular touch buttons (`<`, `>`, `^`)
- 10 distinct chapters reuse crisp geometric primitives with unique material palettes, subtle parallax silhouettes, lighting overlays (`Blackout`), and high-contrast EXIT legibility.

## Fairness Rules
- Every genuine EXIT displays a legible tracked `EXIT` sign + shape chevron immediately above it (color-blind friendly).
- Decoy doors (`EX!T`, `EXlT`, `???`, `FAKE`) carry learnable visual flaws (amber/crimson hue pulse, diagonal cracks, missing glow pool) and never permanently brick progress.
- Every trap telegraphs before active danger (`DORMANT -> TRIGGERED -> TELEGRAPH -> ACTIVE -> RESET`).
- Optional ghost/text hint unlocks automatically after 3 consecutive failures on a level — free, no purchase required.
- All 100 launch levels are verified solvable with the free default **Runner** character and zero paid boosts.

## Physics Constants (`scripts/core/constants.gd`)
- Fixed tick rate: `60 Hz` (`dt = 1/60 s`)
- Horizontal speed: `290 px/s` (ice friction multiplier `0.28` in Frost Passage)
- Gravity: `1500 px/s²`, max fall `860 px/s`
- Jump velocity: `-570 px/s` (apex `≈ 108 px`, flat horizontal range `≈ 220 px`)
- Variable jump cut: `0.48×` when released rising below `-180 px/s`
- Coyote time: `80 ms`
- Jump buffer: `100 ms`
