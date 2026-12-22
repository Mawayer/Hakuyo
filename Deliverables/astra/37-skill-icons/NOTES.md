# Hakuyō · Pack 37 · Dusk Coast skill icons

A standalone proposal for the early-game HUD. The existing text readout, bindings, scenes, textures and gameplay are unchanged. All art is original vector work for Hakuyō. No outside art, paid generation or additional license terms were introduced.

## Files and use

- [gallery.html](gallery.html) opens locally. Each icon appears at 96 and 48 CSS pixels and links to the full PNG. The Shieldquake example uses grayscale and a radial overlay. Drag its slider to 0% for the ready state. The demo does not encode a cooldown duration.
- [atlas.png](atlas.png) is a 1792 × 512 RGBA sheet. The two rows contain seven 256 × 256 cells each. There is no padding or gutter. Read coordinates from the top left. For column x and row y the pixel region is `Rect2(x * 256, y * 256, 256, 256)`. For filtered atlas use, clip sampling to the region or use the individual PNGs.
- [icons.svg](icons.svg) is the editable master with one named group per icon. Each group's ID matches its PNG filename stem. Rasterized at 3× and downsampled with Sharp 0.35.5 before slicing.
- The 14 RGBA PNGs below have an opaque framed field with transparent corners. Labels and key bindings stay outside the art.
- `NOTES.md` contains the file map and verification record.

## Icon map

The action and state columns follow the referenced version of `hero.gd`. Action names differ from some skill names. Guardian uses `Role.LANCER` and Duelist uses `Role.SWORDSMAN`.

| x,y | Class | Skill | PNG | Input action | Hero state | Visual cue |
|---|---|---|---|---|---|---|
| 0,0 | Guardian | Thrust | [thrust.png](thrust.png) | `attack` | ATTACK | A winged pike point and trailing red tie carry the diagonal jab. |
| 1,0 | Guardian | Guard | [guard.png](guard.png) | `block` | BLOCK | A planted front view keeps the whole shield silhouette visible. |
| 2,0 | Guardian | Step Back | [step_back.png](step_back.png) | `dash` | DASH | The boot faces forward while the hop and two chevrons lead back. |
| 3,0 | Guardian | Shield Bash | [shield_bash.png](shield_bash.png) | `class_skill` | BASH | A tilted rim strikes an upright impact arc. A pike behind it suggests the follow-up after a block. |
| 4,0 | Guardian | Shieldquake | [shieldquake.png](shieldquake.png) | `crescent` | COUNTER | The shield strikes a ground ring with cracks and thrown stone. |
| 5,0 | Guardian | Breakthrough | [breakthrough.png](breakthrough.png) | `counter` | RUSH | The hero drives forward behind the pike, scarf and wake streaming back. |
| 6,0 | Guardian | Guardian’s Roar | [guardians_roar.png](guardians_roar.png) | `skill_r` | ROAR | The Fallen Knight echo's winged helm sits above an expanding wave. |
| 0,1 | Duelist | Blade Combo | [blade_combo.png](blade_combo.png) | `attack` | ATTACK | The right and left cuts meet in a paired finish. |
| 1,1 | Duelist | Dash | [dash.png](dash.png) | `dash` | DASH | A tucked, inverted hero and a round arrow show the roll. |
| 2,1 | Duelist | Leaping Slash | [leaping_slash.png](leaping_slash.png) | `class_skill` | LEAP | Two downward blades hang above a separate landing ring. |
| 3,1 | Duelist | Crystal Flurry | [crystal_flurry.png](crystal_flurry.png) | `crescent` | CROSS | Thin cuts condense the rapid sequence. A heavy blade crosses them in the wide finisher. |
| 4,1 | Duelist | Passing Cut | [passing_cut.png](passing_cut.png) | `counter` | RUSH | A flat wake leads into an upward scoop and descending cut. In this snapshot travel can stop at the first body. |
| 5,1 | Duelist | Blade Spiral | [blade_spiral.png](blade_spiral.png) | `skill_r` | CRESCENT | Opposite blades and two curling wakes describe the double turn. |
| 6,1 | Shared | Quickening | [quickening.png](quickening.png) | — | — | A raised striking fist and two rising chevrons denote increased attack speed. |

## Reference and art decisions

Reviewed [Mawayer/Hakuyo main at 1b85a8f](https://github.com/Mawayer/Hakuyo/tree/1b85a8fabf4978a1d120ae4b5fe7a25ff7beb0e3) before drawing. Inputs included `scripts/actors/hero.gd`, `special_arcs.gd`, `character_visual.gd`, `scripts/core/equipment.gd`, `scripts/ui/hud.gd`, `config/assets.cfg`, the Guardian, Duelist and shared move configs in `config/hero_moves/`, and `tools/prop_cleanup/build_pike.py`. Visual references included the main hero, buckler and pike texture maps and the side-by-side sword reference in `Deliverables/astra/31-duelist-frostleaf/comparison.png`.

- Guardian uses bronze corner rivets over oxblood. Duelist uses paired steel corner cuts over coastal blue. Shared uses olive with small diamond corners. The shapes also separate the classes when desaturated.
- The hero retains pale hair, a red scarf, navy cloth and leather. The shield uses the requested pointed Kite Shield outline and the round buckler asset's dark metal, red band and rivets. The central brass diamond is an icon motif.
- Plain steel and red grips use the base sword reference. The drawn pair in the reviewed config points to Frostleaf. Motion uses opaque cuts, pressure rings and debris to preserve the action while reserving bright upgrade colors and elemental effects for later.
- Quickening is specified by the brief. The reviewed hero exposes `attack_speed_mult` and the `attack_speed` tuning key. No dedicated Quickening action was identified there. Its filename is an art label. No binding was assumed.

## Checks

All 14 PNGs decoded at 256 × 256 in RGBA with transparency. All regions compared exactly to the individual files pixel by pixel. SVG group order and local gallery links passed. Reviewed the set at 48 and 96 px. Chrome loaded the local gallery without failed requests or page errors and preserved both sizes at ten tested viewport widths from 320 through 1440 px. Checked the 65% mask visually and the slider endpoints at 0% and 100%.

No Godot import, HUD placement or gameplay test was run. These files await integration review. No open art questions.

<details>
<summary>SHA-256 checksums</summary>

```text
f435aa5e7b984657ea2e39710380c3cad52ccae84ac032b534361c2bb8109a35 thrust.png
491888c5485e0189bb619b5d0fd0a6a4389556710b76bd8c3202a7b72dc6087b guard.png
edf899c92fa9df15a9f3baf1681d90c865af5d7b89faeee39dedda10d33ddd78 step_back.png
80b679d82654bbddd469c8d0b3ea1464574a977b56ca3e93f403d68ea7836cfa shield_bash.png
d7d9fb997a0b4aa78fc28503b9c3def9e848b6445fba1b2ee8c3c6b077288887 shieldquake.png
d896ba214597d5a43e86bd55cf8689f146f1cd45959359e3acd784e58f9f5104 breakthrough.png
d66997c12ac7c655d23525d5e4c8cfacec58b7a150c2893ca9f5fa9d48f9fe4a guardians_roar.png
31b70a541c9b1ed0123c40a14ad8da666ae91831953df2094c3f6660f3d5d9b5 blade_combo.png
8fb4a1462f15f06da39751fc71a03a66b77950bd4f5a5c75a5e8c9454f5334a8 dash.png
a9248577f10cc80ae22595e094daaaf973d57fe72eed3e512ec8cff315e8437a leaping_slash.png
f8b5c5d52908bcc7421344630f0386a9a9d9e001c322b40cbd33c52e8f383a2d crystal_flurry.png
12e96f6737652b6c57ea1bef62c4c31490e2e8dfb6f81c600378ed0df744e62d passing_cut.png
47c846e6a3734ab2ed14d67b35d42292ba4ace79392b12d38f7a23f31432b9c6 blade_spiral.png
32035f333cb54f1ae2486ea28636c6bc86c37e232dd5407af9b0421a2ac90e00 quickening.png
33ba797802eff2b9ab9659c296020f97bce8f46bd304290138af1d900c7b1c81 atlas.png
acd26a572b8998dbf6e15cab403ae10735d3ce3593c40b7ad0ac91054044981e icons.svg
7df605e4fb09af78ecd25729df2e7b85e8a6ebe8ef34b9e7148c6b4b272bb833 gallery.html
```
</details>
