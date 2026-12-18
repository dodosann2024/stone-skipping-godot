# 海岛打水漂 · v56

Branch `cursor/v56-visual-craft-d779`, cut from main `75b842c` (merged v55 / PR #57). `docs/index.html` stays on v35. Trial build is `docs/game_v56/game_v56.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v56 is not that game. This pass is the hint, the skip-lane water, the sky and the rocks, and a small lift of the balance arm. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with a max near 150 ms. That is the measurement, not the bar.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. The sea winding was not flipped.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`. The shorter hint uses characters that were already in the font.

`MEADOW grass=306 flowers=39 tris=8124`. Same clump counts as v53. The highest `PROFILE` `vis_prim` in the v56 sessions was **90,676**, on the landscape walk toward the trees. A live seek into the grass peaked at **86,128**. The on-screen counter on `14d_stick_land.png` read about 90,876. All of those are under 93,000. Draw calls on those frames stayed in the same band as v55 (the sky and the foam are the existing shader passes, not new meshes).

Route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3729 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`.

Presented frame, short sessions and the walks: p50 about 133 ms, p95 about 145 ms, max about 150 ms. `TIME_PROCESS` still jumps (hundreds of ms) while the presented frame stays in that band. Shadow draws stay 0 on SwiftShader.

## The hint

The idle hint is three short lines in a dark pill, centered above the joystick, not in the gap beside 帧时间:

若无声，请关闭侧面静音开关
摇杆走路，推到底就跑
去码头尽头打水漂

`HINT_FIT` on 390×844: font 13, pill 184×71 at (103, 605), need 156, inner 156, `clip=0`. On the 844×390 page Godot reported `HUD_VP 1826 844` and the pill at (821, 605), also `clip=0`. A 430×932 window still reported `HUD_VP 390 845` and `clip=0`. The lines do not wrap inside a character, and they do not meet the frame-time button. Moving the stick hides the pill, which is why `14d_stick.png` and `14d_stick_land.png` have a clear deck. A tap on the water does the same after the start guard (0.45 s). The HUD buttons do not, so the throw stills still show the pill. That is the idle text, not a second hint.

## Walking the pier

A real touch drag, finger down on the stick. Portrait page 390×844, `HUD_VP 390 844`. The first portrait pass reached every tee corner inside 0.5 m and then stopped the walkway at (0.18, −16.73), 0.73 m short, when the drag budget ran out. The retry, same build, landed:

| stop | landed | distance |
| --- | --- | --- |
| sea left (−2.62, −29.55) | (−2.29, −29.23) | 0.46 m |
| sea right (2.62, −29.55) | (2.42, −29.37) | 0.27 m |
| inland right (2.62, −27.05) | (2.46, −27.40) | 0.38 m |
| inland left (−2.62, −27.05) | (−2.27, −27.08) | 0.35 m |
| walkway (0.2, −16) | (0.19, −16.41) | 0.41 m |

The same drag on an 844×390 page (`HUD_VP 1826 844`):

| stop | landed | distance |
| --- | --- | --- |
| sea left | (−2.27, −29.23) | 0.47 m |
| sea right | (2.29, −29.26) | 0.44 m |
| inland right | (2.44, −27.43) | 0.42 m |
| inland left | (−2.27, −27.09) | 0.35 m |
| walkway | (0.20, −16.31) | 0.31 m |

All four corners and the walkway are inside 0.5 m on the passing runs. He stayed on the deck (`y=0.78`). `14d_stick_land.png` is the walk back in landscape: he is in the middle of the frame, the camera is behind him, and the right rail is at x=1690.

Throw pitch on the live throws was **8.6°**, then the camera settled at 8.0°, inside 5–12°. The walk shots stay inside 30–40°.

## Throw stance

Release is still phase 0.58, still along `basis.z` (seaward, −Z). Deck height is 0.8 m.

| throw | pitch | wrist origin | above the deck | result |
| --- | --- | --- | --- | --- |
| crouch | 8.6° | (0.28, 1.31, −27.77) | 0.51 m | 7 skips, 31.42 m |
| stand | 8.6° | (0.31, 1.43, −27.84) | 0.63 m | 8 skips, 36.20 m |

Both releases are inside the bands (0.46–0.56 m crouch, 0.62–0.72 m stand). The spine coil was not edited. The bench sit was not moved.

The left balance arm is still out to his left, not folded into the chin. From behind (`pose_crouch_ready.png`) the forearm now sits about at chest height, elbow bent, hand clear of the neck. The side 3/4 (`pose_crouch_ready_side.png`) still reads that far arm lower, nearer the waist than the chest, because the arm points across the view and the torso hides the elbow. It is a small lift, not a new throw.

On release the camera takes a short step along the throw (about 10 cm, gone in a third of a second) and the pitch is clamped again, which is why the log stays at 8.0°. The pebble in flight uses its own material, a little sharper, and spins on yaw as well as pitch. The in-hand pebble is the shared material and was not retinted. Skip tones are generated once: a short click, then 720 Hz and +130 Hz for each later bounce, sink lower and longer. I did not listen to them on a phone. They are not a measured mix.

## Water, sky, rocks

Specular on the sea is off. The replacement shimmer is 0.034 on a broad lobe and 0.040 on a tighter spark that only grows once the point is more than about 2.4 m off the lane. Both stay under the old caps of 0.07 and 0.045. A sample of the open water on `16_rapid.png`, above the boy, is about `(10, 43, 70)`. The white column down the skip lane is gone.

`16_rapid.png` was taken as the fourth skip landed, pitch 8.6°. The still shows the latest bounce as thin rings and a small cluster of droplets just to the right of the hat, on that blue. It does not show five to eight separate dots you can count out to 30 m. The 8° eye puts those bounces in a short band beside the hat; the open sea above them is water the stone has not reached. Making the droplets larger turned them into one white mass, so they were pulled back. The log is the skip count. The still is the near splash, not a counted trail.

The daytime sky is still one shader, no extra mesh. `layout_390x844.png` and `16_rapid.png` show soft cumulus in the low sky, lighter tops and a bluer shade. They are painterly and low contrast. They are not a cloudscape.

Beach rocks use the same meshes. The material is a warm limestone albedo with a little emission so the face away from the sun is tan, not black. `14d_stick_land.png` shows those rocks in the sand and the grass as light tan. The shading is still flat. The high walk camera also shows a bright foam band on the near shore. That is the existing shore foam, not the throw-lane sun bar.

## Right rail

`x = viewport.x - 136` on the live viewport. Portrait: `HUD_BTN 观景 254 16 124 44`, `帧时间 254 792 124 36`. Landscape Godot viewport 1826×844: both at x=1690. `AIM_RECT 12 78 156 108`. The aim panel stays under the record line. It is not on the joystick.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v55. The four corners and the walk back to z=−16 were done with a finger that lifts between gestures, on this machine, in portrait and in the 844×390 page. One portrait walkway attempt stopped 0.73 m short; the retry was inside 0.5 m. A phone has not confirmed it. The side 3/4 arm is off the hip and is not yet a chest-height hold from that angle. The skip log is real. The rapid still is the near rings and a small splash, not a trail you can count down the lane. The bench sit was not moved. That is the step, not the bar.
