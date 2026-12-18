# 海岛打水漂 · v57

Branch `cursor/v57-spray-elbow-sand-sea-3069`, cut from main `08bce78` (merged v56 / PR #58). `docs/index.html` stays on v35. Trial build is `docs/game_v57/game_v57.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v57 is not that game. This pass is the skip spray, the hint on a button tap, the left elbow, the dry-sand exposure, and the far-sea ripple. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with a max near 150 ms. That is the measurement, not the bar.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. The sea winding was not flipped. Glint stays 0.034 broad and 0.040 spark.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. Same clump counts as v53. The highest `PROFILE` `vis_prim` in the v57 sessions was **88,040**, on the landscape walk toward the trees. The meadow camera peaked at **84,552**. The on-screen counter on `meadow_prim.png` read 62,434. All of those are under 93,000. No mesh was added. The sea grid is the same 32×32 sheet.

Route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3672 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`.

Presented frame, short sessions and the walks: p50 about 133 ms, p95 about 145 ms, max about 150 ms. `16_rapid.png` read 144.5 ms, max 148. `layout_844x390.png` read 138.1 ms. `TIME_PROCESS` still jumps (hundreds of ms) while the presented frame stays in that band. Shadow draws stay 0 on SwiftShader. A live splash frame logged 34 draw calls. v56's rapid frame was about 26. The pool is still 36 drops and 6 crowns, built once and flashed at boot. The extra draws are streaks that stayed visible, not a new pass.

## The hint

The idle hint is the same three lines. `HINT_FIT` on 390×844: font 13, pill 184×71 at (103, 605), need 156, inner 156, `clip=0`. On the 844×390 page Godot reported `HUD_VP 1826 844` and the pill at (821, 605), also `clip=0`. A 430×932 window still reported `HUD_VP 390 845` and `clip=0`.

A stick move and a screen tap already hid the pill. A HUD button did not, so `15_throw_1.png` and `16_rapid.png` in v56 still showed the idle text. `_on_btn` now calls `dismiss_hints()` before the action signal. Tapping 打水漂, 半蹲, 坐下, or any other rail button hides the pill. `16_rapid.png` and `14b_crouch.png` have no pill. Layout stills still show it, because that capture does not tap a button or the stick. That is the idle text, with `clip=0`, not a second hint.

## Skip spray

The droplet mesh is no longer a sphere. Each drop is one shared radial arc, about 0.44 m along its flight, soft at the tips and the edges, unshaded, additive. Overlapping alpha discs were the gray mass. Add keeps the overlap sea-foam white with an ice-blue tint `(0.90, 0.98, 1)`. Distance scale is `clampf(dist * 0.065, 0.95, 1.7)`. The old cap of 3.4 turned the same pool into discs.

`16_rapid.png` was taken as the later skips landed, pitch 8.6°, camera at 8.0°. The still shows thin rings and a short bright cluster of streaks just beside the hat, on deep blue water. It does not show five to eight separate drops you can count out to 30 m. The 8° eye puts those bounces in a short band beside the hat. The log is the skip count. The still is the near splash, not a counted trail.

## Left elbow

`posture.gd` does not pose the arms during a stance, and it was not edited. The balance arm is the IK in `side_arm.gd`. The hand target stays out to his left, a little below the shoulder. The pole that used to point up (`Vector3.UP * 1.15`) now points down and out (`-right * 0.90 - Vector3.UP * 0.85`).

Ready-pose log, once per throw:

`BALANCE stand sh=-0.06 1.50 -28.47 elb=-0.21 1.47 -28.51 hand=-0.34 1.46 -28.55 dy=-0.03`

`BALANCE crouch sh=0.10 1.40 -27.49 elb=-0.06 1.37 -27.51 hand=-0.19 1.36 -27.53 dy=-0.03`

The elbow sits about 3 cm under the shoulder, and the hand is further left. It is a slight hang, not a 90° wing and not a fold into the neck. `pose_crouch_ready.png` (behind) and `pose_crouch_ready_side.png` (side 3/4) both read that way, and so does `14b_crouch.png`. The spine coil, the throwing arm, release phase 0.58, and the bench sit were not moved.

## Sand and the far sea

Dry sand albedo is lower: base `(0.52, 0.38, 0.20)`, with the grain and the broad patch pulled down with it. The ground `light()` adds `NdotL * LIGHT_COLOR` without multiplying albedo, so a pale sand clipped to white under the filmic tonemap. `lit_gain` is 0.44 on dry sand and 0.34 on the wet lip, and 1.0 on grass and wood. The wet band is a little wider and darker, `(0.15, 0.12, 0.08)` at the waterline up to `(0.28, 0.22, 0.14)`.

On `14d_stick_land.png` the sunlit beach reads warm gold, about `(255, 200, 125)` in the bright grain, with a darker lip at the water. A stride-4 count of near-white pixels `(r>230, g>230, b>220)` fell from 2,236 in the v56 still to 141. The remaining brights are foam and cloud, not a blown-out sand sheet. Grass and the pier planks were left on full gain. This is a pulled-back albedo, not a photographed beach.

The far water was aliasing WK1 and WK2 normals into a diamond grid, worst on the 844×390 page because that shot is a downsample of the 1826-wide viewport. High-frequency normals now fade by about 40 m, mid frequencies by about 78 m, and both also fade when `dFdx`/`dFdy` say the ripple is smaller than a pixel. The broad swell stays, at 40% of its near amplitude by 120 m, and the lighting contrast compresses over 18–85 m. Vertex chop on WK1/WK2 fades over 18–75 m. The long WK0 swell is still there.

On `layout_844x390.png`, a sea row just under the horizon (y=156) went from neighbor contrast 1.13 / 4-pixel contrast 3.79 in v56 to 0.18 / 0.71. The row still has a slow 8-pixel variation (1.31), which is the swell. Open water on that still is `(10, 42, 69)`. The same sample on `16_rapid.png`, in the open water above the boy, is `(10, 42, 69)` and `(10, 40, 66)`. v56's rapid still was `(10, 43, 70)`. The lane stays deep blue. The sun column is still gone. Glint was not raised. No sea vertex was added.

## Walking the pier

A real touch drag, finger down on the stick. Portrait page 390×844, `HUD_VP 390 844`. The first portrait pass reached every tee corner inside 0.5 m and then stopped the walkway at (0.18, −16.70), 0.70 m short, when the drag budget ran out. The retry, same build, landed:

| stop | landed | distance |
| --- | --- | --- |
| sea left (−2.62, −29.55) | (−2.37, −29.30) | 0.35 m |
| sea right (2.62, −29.55) | (2.36, −29.33) | 0.34 m |
| inland right (2.62, −27.05) | (2.49, −27.37) | 0.35 m |
| inland left (−2.62, −27.05) | (−2.39, −27.07) | 0.23 m |
| walkway (0.2, −16) | (0.19, −16.44) | 0.44 m |

The same drag on an 844×390 page (`HUD_VP 1826 844`):

| stop | landed | distance |
| --- | --- | --- |
| sea left | (−2.38, −29.34) | 0.32 m |
| sea right | (2.36, −29.33) | 0.34 m |
| inland right | (2.43, −27.46) | 0.45 m |
| inland left | (−2.27, −27.08) | 0.35 m |
| walkway | (0.19, −16.42) | 0.42 m |

All four corners and the walkway are inside 0.5 m on the passing runs. He stayed on the deck (`y=0.78`). Walk camera pitch on those shots stays inside 30–40°. `14d_stick_land.png` is the walk back in landscape: he is in the middle of the frame, the camera is behind him, and the right rail is at x=1690.

## Throw stance

Release is still phase 0.58, still along `basis.z` (seaward, −Z). Deck height is 0.8 m. Throw pitch on the live throws was **8.6°**, then the camera settled at 8.0°, inside 5–12°.

| throw | pitch | wrist origin | above the deck | result |
| --- | --- | --- | --- | --- |
| crouch | 8.6° | (0.28, 1.31, −27.79) | 0.51 m | 7 skips, 31.42 m |
| stand | 8.6° | (0.31, 1.43, −27.87) | 0.63 m | 8 skips, 36.20 m |

Both releases are inside the bands (0.46–0.56 m crouch, 0.62–0.72 m stand). Crouch contacts: z = −33.6, −39.6, −44.0, −47.6, −50.7, −53.4, −55.8. Stand contacts run out to z = −60.8. Same counts and distances as v56.

## Right rail

`x = viewport.x - 136` on the live viewport. Portrait: `HUD_BTN 观景 254 16 124 44`, `帧时间 254 792 124 36`. Landscape Godot viewport 1826×844: both at x=1690. `AIM_RECT 12 78 156 108`. The aim panel stays under the record line. It is not on the joystick and it is not in the center of the screen.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v56. The four corners and the walk back to z=−16 were done with a finger that lifts between gestures, on this machine, in portrait and in the 844×390 page. One portrait walkway attempt stopped 0.70 m short; the retry was inside 0.5 m. A phone has not confirmed it. The left arm is a small hang, elbow 3 cm under the shoulder, not a motion-captured pose. The skip log is real. The rapid still is the near rings and a short bright spray, not a trail you can count down the lane. The sand is warmer and it no longer clips to a white sheet; it is not a scanned beach. The far sea is smoother; it is still one low-resolution sheet with the high frequencies filtered, not a swell simulation. The bench sit was not moved. That is the step, not the bar.
