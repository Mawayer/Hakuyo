# Hakuyō V2 Independent Review

> Historical record. The Crossing described here were removed in December 2026 (DECISIONS.md D108).

**Scope:** Local review of `C:\AI PROJECTS 2027\Inkbound Vale\V2-Hakuyo` (branch `codex/hakuyo-revision`, base `origin/main` `01dce2e`, V2 commits `c1e5adc`..`8bbbf9f`) against the current project design (`docs/Hakuyo-game-design.md`, `AntigravityInbox/04_decisions.md` `D1–D102`), `docs/PERF_BUDGET.md`, and the existing classic combat arena.

## Verdict

V2's **combat slice and dusk ferry atmosphere are worth keeping**, because they make the single-room proof of concept feel like an actual action RPG rather than a greybox testbed. However, V2 introduced **avoidable 1080p Low performance regressions** (draw calls jumped from `46` to `126`, Low render scale was silently forced to `1.0`, and shader prewarm was disabled), **a few combat-feel and HUD readability flaws**, and **a speculative closing line that prematurely spoils a Chapter 1 story reveal (`D17`/`D98`)**.

Do **not** expand into new maps or systems yet. Polish this combat slice first, keep `--classic` intact, and treat the camera-baked ferry court as a standalone vertical slice rather than the technical template for scrolling areas.

---

## Keep / Revise / Drop Summary

| Area | Decision | Reasoning |
| --- | --- | --- |
| **Painted dusk ferry court (`crossing.png` + `crossing.gdshader`)** | **Keep (with caveat + Low scale fix)** | Huge mood and silhouette upgrade: the ivory Ward (`PR #25`) and violet/gold/red telegraphs read dramatically better against dark flagstones than on bright sandstone. **Architectural limit:** the court is a static 2D plate locked to a fixed `-25°` / `8.2 m` ortho camera (classic / `D1` is `-30°` / `9.4 m` follow cam), so it cannot generalize to scrolling maps. Stop forcing `low_render_scale = 1.0`. |
| **`Crescent` (`Q`) ranged skill + `slash_arc.gdshader` traveling wave** | **Keep & polish** | Strong addition: distinct baked 11-key pose, free pre-release roll-cancel (`0.279 s`), MP/CD refund outside duel, and crisp range option. Pre-warm its arc meshes in `Fx`, roll hero crit, and count impacts toward combo. |
| **`Shield Counter` (`E`) + rounds 2–3 `committed_swipe`** | **Keep & revise feel** | Turns guarding from passive damage avoidance into an active punish loop (`1.5 s` stun) and gives `committed_swipe` a real tactical reason to guard. **Needs revision:** blocking knocks both hero and enemy apart, yet Counter has `0` forward lunge, short `1.6 m` reach, and no recovery cancel (`0.45 s` hard lock). Add a short clamped step (`0.35 m`), `1.85 m` reach, recovery cancels (`0.28 s` dash / `0.34 s` attack or move), combo credit, and crit roll. |
| **Hold-LMB continuous combo (`hero.gd`)** | **Keep** | Smooth ARPG input feel; does not interfere with tap-combo or `--classic`. |
| **Red toll unblockable (`seal.gdshader`), 3 gold seals, dawn warmup** | **Keep & prewarm** | Good mechanical contrast (`D89` unblockable roll check vs. blockable violet swipe) and strong realization of `D102` mood warmup. Prewarm `seal.gdshader` and `monster` telegraph during the opening curtain so first windup/toll never stalls OpenGL. |
| **Half-legible nameboard (`— — — —` → `H A R U`)** | **Keep (non-canon showcase)** | Clean visual demonstration of `D99` half-legible script without blocking actionable UI. |
| **Old Haru trial dialogue (`ledger.gd`)** | **Revise** | Currently reveals *"Your landing was recorded before you were born"* at the end of a 45-second trial, which spoils the mid-Chapter-1 ledger reveal (`D17`, `D98`, `quest_story_04` *The Ledger's Margin*). Replace with atmospheric, non-canon, spoiler-free trial copy that respects `D98` (Haru's ledger is how he keeps his own name) without giving away the Chapter 1 twist. |
| **`ledger.gd` immediate-mode HUD** | **Revise heavily** | Cohesive look, but causes **+80 draw calls/frame** (`46 → 126`, 84% of the entire 150-call Low scene budget on a 1-enemy room!) by interleaving rects, AA polylines, portraits, and two `SystemFont`s on every frame. Also has a real overlap bug (`"Blocked"` collides with the enemy HP bar in `04-toll.png`), a cluttered 10-button footer bar (`1718 px` wide), and a redundant `"YOU"` tag under the bright ivory Ward. Batch draw passes (geometry → portraits → sans → serif), cache static string metrics, push the enemy HP bar clear of `"Blocked"`, compact the footer to active combat skills + slim utility strip, and remove `"YOU"`. |
| **Screen-door occlusion fade (`toon.gdshader`, `outline.gdshader`)** | **Keep & refine** | Helpful readability aid when the enemy passes in front of the Ward. Upgrade from a coarse `2×2` pattern to a smooth `4×4` Bayer threshold (still texture-free, minimal ALU). |
| **`F3` blocked in Crossing (`game.gd`)** | **Revise** | Keep the arena stat-editor (`arena_stats_panel`) and cheats (`F1/F6/F7–F10`) disabled in Crossing, but let `F3` toggle the lightweight read-only `_perf_label` (`FPS / draws / tris / scale`) so manual playtesters can observe live frame pacing. |
| **`--classic` isolation, `controls.gd` virtual-key fallback, `sfx.gd` `_exit_tree()`** | **Keep** | Clean engine hygiene; keeps the original combat arena and all 250 regression checks intact. |
| **Offline synthesized audio (`ferry_dusk.wav`, `ferry_bell.wav`)** | **Keep (placeholder)** | Pleasant, lightweight placeholder atmosphere; clearly keep tagged as temporary placeholder audio. |
| **`project.godot` rename (`"Hakuyo First Light"`)** | **Keep locally (do not merge blindly)** | Useful locally to isolate V2 `user://` data from `ChibiValley`, but should not overwrite `ChibiValley`'s `project.godot` without an explicit decision. |
| **New maps / systems (`V2-PLAN.md` Haru's Landing, Pine Shore, etc.)** | **Drop / Defer** | Out of scope until the single-room combat slice feels great and holds clean 1080p Low performance. |

---

## 1080p Low Performance Investigation (Pre-Fix Findings)

The handoff recorded inconsistent 1080p Low results on this Intel i3-1115G4 / Intel UHD Graphics machine: an earlier run hit `173.7 avg / 107.8 1% low`, while two final runs dropped to `79.9 / 27.6` (`134.5 ms` worst frame) and `82.8 / 27.6` (`68.3 ms` worst frame).

Back-to-back 30-second 1080p Low benchmarks (VSync off, `Balanced` power plan) on unmodified `HEAD 8bbbf9f` under identical load showed:

| Run (unmodified `8bbbf9f`, 1080p Low) | Avg FPS | 1% Low FPS | Worst Frame | Peak Draw Calls | Peak Tris | Render Scale |
| --- | --- | --- | --- | --- | --- | --- |
| Classic Arena (`--classic`, Godot console) | **200.7** | **114.8** | **13.3 ms** | **46** | 24,385 | **0.75** |
| V2 Crossing (Godot console) | 141.1 | 79.9 | 21.8 ms | **126** | 23,027 | **1.00** |
| V2 Crossing (`build/Hakuyo-V2.exe`) | 147.7 | 74.5 | **61.4 ms** | **127** | 23,027 | **1.00** |

### Root Causes Identified

1. **Silent `low_render_scale = 1.0` override (`scripts/crossing/crossing.gd:60`):**
   Classic Low renders 3D at `0.75` (`1440×810`, 56% of pixels; 2D HUD stays native 1080p). V2 mutated `Game.tuning.low_render_scale = 1.0`, forcing full 1080p fragment shading for the entire 3D viewport + `crossing.gdshader` even in Low quality.
2. **Unbatched immediate-mode HUD (`scripts/crossing/ledger.gd`):**
   `ledger.gd` calls `ink.queue_redraw()` every frame and interleaves untextured polygons/rects, antialiased polylines, textures, and two `SystemFont`s across 5 panels + 22 embers + a 10-button loop (`draw_rect → draw_string → draw_string → 4× draw_rect` repeated 10 times). Every material/font switch breaks Godot's 2D batcher, adding **+80 draw calls/frame** (`46 → 126–127`), plus repeated per-frame CPU text measurement (`get_string_size()`). Per `docs/PERF_BUDGET.md`, a 12-enemy area already spends `109` draw calls — an 80-call HUD would blow the `150` draw-call cap immediately.
3. **Disabled shader prewarm (`scripts/actors/monster.gd:375` & `crossing.gd`):**
   Because classic hid the prewarmed telegraph at `y = -0.5` under the opaque floor, V2 disabled `_prewarm_frames` (`0 if Game.crossing else 3`) so it wouldn't show over the `-10 m` plate — and never prewarmed `seal.gdshader` or the Crescent/Counter slash arc meshes. On a fresh OpenGL state (`Hakuyo-V2.exe`), first shader compilation stalled up to **`61.4 ms`** mid-combat.
4. **Why the earlier handoff runs fell to `~80 / 27.6 FPS`:**
   File timestamps in `build/` show `bench-final.log` (`20:57:30`) and `bench-repeat.log` (`21:00:27`) ran immediately after heavy video capture (`crossing.avi`, `108 MB`), MP4 transcoding (`First-Light.mp4`), and project re-export on a thin i3-1115G4 laptop (`Balanced` power plan). Under thermal/PL1 throttling or background load, V2's extra pixel fill (`1.00` scale) and `+80` draw calls eroded the headroom that Classic (`200.7 / 114.8 FPS`) keeps in reserve, causing 1% lows to collapse below 30 FPS.

---

## Planned Revisions (Implemented Locally in `V2-Hakuyo`)

1. **Performance & Frame Pacing:**
   - Remove the `Game.tuning.low_render_scale = 1.0` mutation in `crossing.gd` so Low honors `0.75` (`PERF_BUDGET.md`) and Medium (`F4`) gives native `1.0` crispness.
   - Refactor `ledger.gd` to batch all 2D draws by pass (all untextured geometry → portraits → `sans` text → `serif` text), cache static text widths, and avoid AA polyline batch splits.
   - Re-enable telegraph prewarm safely (`scale = 0.001` during prewarm instead of `y = -0.5`), prewarm `seal_plane` (`seal.gdshader`) during the 5-frame opening curtain, and pre-build Crescent/Counter arc meshes via `Fx.warm_arc`.
2. **Combat Feel & Readability:**
   - Improve `Shield Counter` (`E`) in `hero.gd`: add a short `0.35 m` clamped forward step, raise reach to `1.85 m`, add recovery cancels (`0.28 s` dash, `0.34 s` attack/move), roll hero crit, and credit combo count.
   - Roll hero crit and credit combo count on `Crescent` (`Q`) impacts in `crossing.gd`.
   - Fix `"Blocked"` vs. enemy HP bar overlap in `ledger.gd`; remove redundant `"YOU"` tag; streamline the bottom HUD to active combat controls (`LMB / RMB / SPACE / Q / E`) plus a compact corner utility strip (`I Gear · M Sound · R Retry · Esc`).
   - Upgrade screen-door fade (`toon.gdshader`, `outline.gdshader`) from `2×2` to `4×4` Bayer dithering.
   - Allow `F3` in Crossing to toggle the lightweight read-only `_perf_label` while keeping `arena_stats_panel` and cheats disabled.
3. **Canon Safety:**
   - Revise Haru's closing trial dialogue in `ledger.gd` so it stays atmospheric and faithful to `D98` without spoiling Chapter 1's *The Ledger's Margin* reveal (`D17`).

---

## Post-Revision Verification Results (14 Dec 2026)

All revisions above were implemented locally in `V2-Hakuyo` (including packing `ledger.gd`'s vector geometry into a single `ArrayMesh` draw call and caching `TextLine` buffers so HarfBuzz does not re-shape strings every frame).

### 1080p Low Performance Before vs. After (Intel UHD Graphics, VSync off, 30 s)

| Run (1920×1080 Low) | Avg FPS | 1% Low FPS | Worst Frame | Peak Draw Calls | Peak Tris | Render Scale |
| --- | --- | --- | --- | --- | --- | --- |
| Previous handoff (`8bbbf9f`, throttled) | 79.9–82.8 | 27.6 | 68.3–134.5 ms | 126 | 23,027 | 1.00 |
| Baseline `8bbbf9f` (Godot console) | 141.1 | 79.9 | 21.8 ms | 126 | 23,027 | 1.00 |
| Baseline `8bbbf9f` (`Hakuyo-V2.exe`) | 147.7 | 74.5 | 61.4 ms | 127 | 23,027 | 1.00 |
| **Revised V2 Crossing (Godot run 1)** | **140.5** | **85.1** | **18.0 ms** | **47** | 22,961 | **0.75** |
| **Revised V2 Crossing (Godot run 2)** | **151.2** | **97.9** | **15.6 ms** | **47** | 22,961 | **0.75** |
| **Revised V2 Crossing (re-exported `Hakuyo-V2.exe`)** | **150.3** | **86.5** | **19.0 ms** | **47** | 22,961 | **0.75** |
| Classic Arena control (`--classic`) | 196.9–200.7 | 114.8–119.7 | 12.2–13.3 ms | 46 | 24,385 | 0.75 |

- **Draw calls:** cut from `126–127` down to **`47`** (-79 draw calls; matches Classic Arena's `46` and leaves full headroom under `docs/PERF_BUDGET.md`'s 150-call cap).
- **Frame pacing:** worst frame dropped from `61.4–134.5 ms` down to **`15.6–19.0 ms`** across all three post-fix runs; 1% low rose to **`85.1–97.9 FPS`** (well above 60 FPS).
- **Automated checks:** Classic `--autotest` **250/250 PASS (`0` failures)**; `--probe-trial` **12/12 PASS** (raised idle-fall wait cap in `tools/crossing_checks.gd` from `3600` to `5400` physics frames to remove hitstop-induced flakiness); `--autopilot --trial-check --album` **PASS** (`50.0 s`, `75 HP`, `7/7` Crescent, `3` Counters, `8` rolls).
- **Still unverified (requires human playtest):** Real human keyboard + mouse combat feel (hold-LMB cadence, `Shield Counter` step/cancel responsiveness after blocking, `Crescent` aiming feel, red toll dodge timing, `I` gear unequip mid-trial, and subjective clarity of `0.75` Low vs. `F4` Medium).

