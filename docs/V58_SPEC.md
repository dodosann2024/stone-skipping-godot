# 海岛打水漂 · v58

Branch `cursor/v58-skip-chain-hud-rocks-5855`, cut from main `8f8d337` (merged v57 / PR #59). `docs/index.html` stays on v35. Trial build is `docs/game_v58/game_v58.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v58 is not that game. This pass is the skip chain from the 8° eye, the throw readout, the coastal stones, and the pier lantern. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with a max near 149 ms. That is the measurement, not the bar.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. The sea shader was not edited. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. Glint stays where v57 left it, 0.034 broad and 0.040 spark, under the 0.07 / 0.045 caps.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in the final-build sessions was **87,836**, on the landscape walk toward the trees. The meadow camera peaked at **83,784**. Both are under 93,000. `boy_flateyes` was not decimated.

Route, the full 110 m pass, on the build before the last 1.8 cm stone seat (the stones have no collider):

`ROUTE_DONE m=110.0 stance=3696 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`. Skate on those walks stayed 0.00.

Presented frame, short sessions and the walks: p50 about 133 ms, p95 about 145 ms, max about 149 ms. `16_rapid.png` read 128.8 ms, max 148. `layout_844x390.png` read about 138 ms. Shadow draws stay 0 on SwiftShader. A live splash frame logged 21 to 29 draws. The pool is still 36 drops and 6 crowns, built once and flashed at boot. The marks reuse those nodes. No extra pass.

## Skip chain

The old drops were short additive arcs. From 8° they died beside the hat, so `16_rapid.png` in v57 showed the latest rings and a short cluster. The same pool now holds three kinds of mark, still unshaded and additive, sea-foam white with an ice-blue tint:

- a camera-facing pair of open rims, so the ring is a circle in the picture instead of a slit on the water
- a short tapered spray sitting on that crown
- three upright foam ticks trailing behind the bounce

World radius stays under about 0.5 m, so a 2.4 m gap is still two marks. Bounce 1 is the larger crown. Later bounces are smaller, and a far crown is only grown until it is about 13 px. `16_chain.png` (around skip 5) and `16_rapid.png` (around skip 6) show a receding chain of separate crowns down the lane. About four of them read as distinct marks. Bounces toward the horizon still tighten into a short band. That is the 8° view, not eight evenly spaced rings. The sea under them stays deep blue. There is no white sheet and no gray disc. Throw pitch in the capture was 8.6°, then held at 8.0°.

## Throw readout

`蓄力`, `出手`, and `水漂中` sit in a small outlined pill in the upper sky. On 390×844 with `?debug=1` the measured rects were `(169, 64, 52×31)`, `(169, 64, 52×31)`, and `(161, 64, 68×31)`. The debug panel starts at y=198, so the old `出手` line is no longer behind it.

The result is three lines, `弹跳 N 次` / `X.X 米` / `新纪录!` when the throw beats the saved best. On the same page the pill was `(174, 64, 73×60)`, in the sky between the aim panel (right edge 168) and the rail (left edge 254). It does not sit on the hat. Crouch finished `弹跳 7 次 / 31.4 米`. Stand finished `弹跳 8 次 / 36.2 米`. Both were new records on a fresh profile.

## Stones and the lantern

The coastal rocks were two spheres half under the sand, so the cut rim read as a hollow crescent. Each rock is now one closed ovoid, widest through the middle, bottom on the sand sample. The small shells are two separate pebbles, not two intersecting spheres. `14d_stick_land.png` shows them as solid sunlit stones on the sand and the grass. The rock material does not cull back faces, so a wrong winding cannot open a hole. They are not scanned limestone.

The foreground pier lantern is no longer one yellow box. Four dark timber posts, a collar, a beveled cap, and four glass quads with a warm vertical gradient. The collider is still a capsule of radius 0.045 m. `layout_844x390.png` shows the posts, the cap, and the glass. At that size it is still a simple prop.

## Throw, arm, HUD

Crouch release: wrist origin y=1.31, 0.51 m above the 0.8 m deck, 7 skips / 31.42 m, seaward. Stand: y=1.43, 0.63 m, 8 skips / 36.20 m, seaward. Left balance arm `dy=-0.03` in both. Phase 0.58 was not moved. The spine and the bench sit were not touched.

`HINT_FIT` on 390×844: font 13, pill 184×71 at (103, 605), `clip=0`. On the 844×390 page Godot reported `HUD_VP 1826 844`, rail x=1690, pill at (821, 605), `clip=0`. A 430×932 window still reported `HUD_VP 390 845`, rail x=254, `clip=0`. Portrait rail x=254, which is `390 - 136`.

## Walk

Landscape joystick, all four tee corners inside 0.5 m, walkway stop `(0.19, -16.44)`, 0.44 m from z=−16, deck `y=0.78`, skate 0.00, camera at 35°. Portrait, the same corners inside 0.5 m. One portrait walkway drag stopped at `(0.19, -16.52)`, 0.52 m short, when the gesture budget ran out. The retry stopped at `(0.19, -16.36)`, 0.36 m, skate 0.00. Walk speeds were not retuned.
