# 海岛打水漂 · v55

Branch `cursor/v55-pier-camera-pose-5b53`, cut from main `2b6c471` (merged v54 / PR #56). `docs/index.html` stays on v35. Trial build is `docs/game_v55/game_v55.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera does not. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v55 is not that game. This pass is the pier walk, the release height, and the water still. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 144 ms p95, with a max near 150 ms. That is the measurement, not the bar.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`. `boy_flateyes` was not decimated. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults (方向 0°, 仰角 0°, 力度 100%) still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. Same clump counts as v53. The highest `PROFILE` `vis_prim` in the v55 sessions was **88,604**, on the landscape walk toward the trees. A live seek into the grass peaked at **84,552**. The on-screen counter on `14d_stick_land.png` read about 90,875. All of those are under 93,000. v53's 92,576 camera was not re-framed, so this is not a claim that every meadow angle was sampled.

Route, the full 110 m pass, with the split stance and the camera-basis latch in this build:

`ROUTE_DONE m=110.0 stance=3681 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

One `PIER_FEET` sample during a turn on the tee logged `skate=0.13` cm. The route maximum stayed 0.00. Deck height on the pier walks stayed `y=0.78`.

Presented frame, short sessions and the walks: p50 about 133 ms, p95 about 144 ms, max about 149 ms. `TIME_PROCESS` still jumps (hundreds of ms) while the presented frame stays in that band. Shadow draws stay 0 on SwiftShader.

## Walking the pier

The sea throw eye no longer takes the camera every time the finger comes up. After the first real step, that eye comes back only when he has been still for 0.4 s, near the throw mark, and already facing the sea, or when 半蹲 is pressed (that button still turns him to face the water). Before any step, the idle boy on the tee is still the ready pose, so the layout shot keeps the low sea eye. Pushing the stick clears `aim` or `throw` framing and the follow yaw tracks his facing while he moves, inside the 30–40° walk clamp. A heading error past about 69° sheds his speed and he turns in place, so a reversal on the lip does not carry him off the boards. Walk speeds are the same numbers.

A real touch drag (finger down on the stick, not `window.__gx`), portrait page 390×844, Godot viewport `HUD_VP 390 844`:

| stop | landed | distance |
| --- | --- | --- |
| sea left (−2.62, −29.55) | (−2.39, −29.33) | 0.32 m |
| sea right (2.62, −29.55) | (2.39, −29.34) | 0.31 m |
| inland right (2.62, −27.05) | (2.51, −27.34) | 0.31 m |
| inland left (−2.62, −27.05) | (−2.20, −27.09) | 0.42 m |
| walkway (0.2, −16) | (0.20, −16.39) | 0.39 m |

All four corners are inside 0.5 m. He did not leave the deck (`y=0.78`). The path between the two sea-edge corners goes inboard across the tee. A straight reversal along the sea lip is what walked him off in the earlier tries. `14d_stick.png` is the walk back: he is in the middle of the frame, the camera is behind him looking up the pier, pitch about 35°, and the hint lines are gone because the stick has moved.

The same drag on an 844×390 page: Godot reported `HUD_VP 1826 844`, not 844×390. Stretch mode `expand` keeps the project height of 844 and widens to the page aspect, so the viewport is 1826 wide. The rail is at `x = 1690`, which is `1826 − 136`. Touches were scaled from that viewport back into the page, and the same four corners plus the walkway landed inside 0.5 m (`14d_stick_land.png`, boy centered, walk camera). A 430×932 window still reported `HUD_VP 390 845`. That window does not exercise a Godot viewport wider than 390.

Throw pitch on the live throws was **8.6°**, inside 5–12°. The walk shots stay inside 30–40°.

## Throw stance

Release is still phase 0.58, still along `basis.z` (seaward, −Z). Deck height is 0.8 m. Sole gap on the tee stayed 0.00 cm.

| throw | pitch | wrist origin | above the deck | result |
| --- | --- | --- | --- | --- |
| crouch | 8.6° | (0.28, 1.31, −27.80) | 0.51 m | 7 skips, 31.42 m |
| stand | 8.6° | (0.31, 1.43, −27.88) | 0.63 m | 8 skips, 36.20 m |

The asked bands were 0.46–0.56 m crouching and 0.62–0.72 m standing. Both releases are inside them. Crouch contacts, all seaward: z=−33.6, −39.6, −44.0, −47.6, −50.7, −53.4, −55.8. Stand: z=−34.5, −41.2, −45.9, −49.8, −53.1, −56.0, −58.6, −60.8.

The left balance arm is no longer folded into the chin. From behind (`pose_crouch_ready.png`, `pose_stand_ready.png`) the upper arm sits out to his left, elbow bent, hand off the neck. The side 3/4 (`pose_crouch_ready_side.png`) still reads that far arm lower, nearer the hip, than a chest-height hold. Hips, spine and chest are the v54 coil, still under 60° stacked. The bench sit was not moved. This is not a motion-captured throw.

## Water and the hint lines

The two hint lines sit in the bottom gap between the joystick and 帧时间, and the full sentences are on the idle layout (`layout_390x844.png`). Once the stick moves they hide, which is why `14d_stick.png` has a clear deck.

Glint multipliers are 0.020 and 0.012, and both are damped again in the near skip lane. That is under the old caps of 0.07 and 0.045. The sea winding was not flipped. A center sample of the throw-frame water on `16_rapid.png` is about `(58, 83, 107)`.

`16_rapid.png` was taken after four `SKIP` lines, pitch 8.6°. The still shows the nearest splash and one ring on that blue. It does not show five separate rings you can count out to the horizon. The 8° eye compresses the later bounces into a thin band, and widening the foam into one sheet made them less countable, not more. The log is the skip count. The still is not.

## Right rail

`x = viewport.x - 136` on the live viewport. Portrait: `HUD_BTN 观景 254 16 124 44`, `帧时间 254 792 124 36`. Landscape Godot viewport 1826×844: both at x=1690. `AIM_RECT 12 78 156 108`. The aim panel stays under the record line. It is not on the joystick.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v53 and v54. The four corners and the walk back to z=−16 were done with a finger that lifts between gestures, on this machine, in portrait and in the 844×390 page. A phone has not confirmed it. The side 3/4 arm is clearer than the chin tuck and is not yet a relaxed chest-height hold. The skip log is real. The rapid still is one splash and a ring, not a trail you can count. The bench sit was not moved. That is the step, not the bar.
