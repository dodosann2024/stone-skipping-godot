# 海岛打水漂 · v59

Branch `cursor/v59-ripples-result-lantern-838e`, cut from main `b6165e5` (merged v58 / PR #60). `docs/index.html` stays on v35. Trial build is `docs/game_v59/game_v59.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v59 is not that game. This pass replaces the upright splash crowns with water-plane ripples and a short fan of spray, keeps the three-line result inside its pill, and reseats the beach stones and the pier lantern. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with a max near 149 ms. That is the measurement, not the bar.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. The sea shader was not edited. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. Glint stays where v57 left it, 0.034 broad and 0.040 spark, under the 0.07 / 0.045 caps.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in these sessions was **89,724**, on the landscape walk back toward the trees. The meadow camera peaked at **83,600**. Both are under 93,000. The stone seats added a few thousand triangles over v58's 87,836. `boy_flateyes` was not decimated.

Route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3689 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`. Skate on those walks stayed 0.00.

Presented frame, short sessions and the walks: p50 about 133 ms, p95 about 145 ms, max about 149 ms. `layout_844x390.png` read 135.5 ms, max 147. Shadow draws stay 0 on SwiftShader. A live splash frame logged 18 to 22 draws. The pool is still 36 drops and 6 crowns, built once and flashed at boot. The marks reuse those nodes. No extra pass.

## Skip chain

v58's crowns were camera-facing open rings. From the 8° eye they read as glowing bullseyes standing in the air. The same pool now keeps three kinds of mark, still unshaded and additive, sea-foam white with an ice-blue tint:

- a ripple lying flat on the water (`y = 0.06`), so the 8° eye turns it into an ellipse
- a short fan of spray arcs and fine droplets rising up and a little forward, with no ring border
- four foam ticks lying on the water behind the bounce

The crest is a narrow band, not a filled disc. Radius stays under about 1.15 m, under half the late-bounce spacing, so neighbors do not join into a sheet. Ripples live about 5.4 s, long enough that the earlier bounces are still on the water when the chain shot is taken. The fans are shorter than v58's plumes, so a spray does not climb into the next ellipse. `16_chain.png` (around skip 5) and `16_rapid.png` (around skip 7) show a receding run of flat ellipses and one bright fan on the latest impact. About four marks read as separate. Bounces toward the horizon still tighten into a short band a few dozen pixels tall. That is the 8° view, not eight evenly spaced rings. The sea under them stays deep blue. There is no upright target circle, no gray disc, and no white sheet. Throw pitch in the capture was 8.6°, then held at 8.0°.

## Throw readout

`蓄力`, `出手`, and `水漂中` sit in a small outlined pill in the upper sky. On 390×844 with `?debug=1` the measured rects were `(95, 68, 60×52)`, `(95, 68, 60×52)`, and `(89, 68, 72×52)`, pad 12×12. The debug panel starts at y=198.

The result is three lines, `弹跳 N 次` / `X.X 米` / `新纪录!` when the throw beats the saved best. The record line is drawn gold. The pill is sized from the font and the CJK fallback, with 12 px padding on every side. On the same page the result rect was `(172, 68, 84×92)`, in the sky between the aim panel (right edge 168) and the rail (left edge 254). The dark fill ends on the pixel before the rail button. All three lines sit inside the border. It does not sit on the hat. Crouch finished `弹跳 7 次 / 31.4 米`. Stand finished `弹跳 8 次 / 36.2 米`. Both were new records on a fresh profile.

## Stones and the lantern

The closed ovoids in v58 read as pale eggs. The beach now has 22 flatter cobbles and 6 low limestone stacks, with a warm stone-to-sand tint and a darker base where they meet the ground. They are still MultiMesh instances, with no collider. `14d_stick_land.png` shows them seated on the sand and the grass, varied in width and height, not one repeated egg. They are not scanned rock.

The foreground pier lantern is no longer four posts. One tapered bollard, a rope scar, a collar, a warm glass head, and a beveled cap. The four short sticks stay around the glass. They do not run down to the deck. The collider is still a capsule of radius 0.045 m. `layout_844x390.png` shows that single post in the right foreground.

## Throw, arm, HUD

Crouch release: wrist origin y=1.31, 0.51 m above the 0.8 m deck, 7 skips / 31.42 m, seaward. Stand: y=1.43, 0.63 m, 8 skips / 36.20 m, seaward. Left balance arm `dy=-0.03` in both. Phase 0.58 was not moved. The spine and the bench sit were not touched.

`HINT_FIT` on 390×844: font 13, pill 184×71 at (103, 605), `clip=0`. On the 844×390 page Godot reported `HUD_VP 1826 844`, rail x=1690, pill at (821, 605), `clip=0`. A 430×932 window still reported `HUD_VP 390 845`, rail x=254, `clip=0`. Portrait rail x=254, which is `390 - 136`.

## Walk

Portrait joystick, all four tee corners inside 0.5 m, walkway stop `(0.19, -16.38)`, 0.38 m from z=−16, deck `y=0.78`, skate 0.00. Landscape, the same corners inside 0.5 m, walkway stop `(0.19, -16.38)`, 0.38 m, skate 0.00, walk camera at 35°. Walk speeds were not retuned.
