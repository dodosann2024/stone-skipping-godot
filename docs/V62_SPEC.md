# 海岛打水漂 · v62

Branch `cursor/v62-sidearm-throw-d760`, cut from main after merged v61 / PR #63. `docs/index.html` stays on v35. Trial build is `docs/game_v62/game_v62.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v62 is not that game. This pass rebuilds the sidearm from the real throwing chain, because the v61 sweep looked wrong on a phone: the right arm went through the vest, and the arm stayed almost straight at shoulder height. SwiftShader at 390×844 still presents a frame at about 133 ms p50 and 145 ms p95, with a max of 149.21 ms. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in these sessions was **87,414**, on the pier walk. The meadow frame on `meadow_prim.png` read 80,258. Both are under 93,000.

Route, the full 110 m pass, from the web build:

`ROUTE_DONE m=110.0 stance=3681 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`.

Presented frame on the long route session: p50 about 133.4 ms, p95 about 144.6 ms, max 149.21 ms. The pose gallery sat in the same band (p50 133 ms, p95 145 ms, max 147.68 ms). Shadow draws stay 0 on SwiftShader.

Live release, web crouch (`THROW_FACE crouch=1`): 7 skips / 30.83 m. Native stand, same speeds: 8 skips / 35.53 m. Native crouch: 7 skips / 31.17 m. A second web stand, taken before the crouch click had landed, was 8 skips / 35.53 m. Release stays at phase 0.58.

## The throw

The five poses are new. Arm length is still `0.162 + 0.138 = 0.300` m. The old clamp that forced the hand out to 72–92% of that length is gone, so a bent elbow can actually bend. Reach is allowed from 0.54 to 0.93.

Ready, phase 0.00. Side-on, knees bent. Right hand in front of the right hip, elbow about 101°, reach 0.64. Left arm hangs in front of the left thigh. While he is only aiming, the chest breathes about a degree and the hips sway about a centimetre. The held stills do not breathe, because the gallery freezes the phase.

Windup, 0.00 to 0.36. Hips and shoulders coil. At 0.36 the stacked yaw is about 76°. The throwing shoulder drops. The right elbow is about 107°, reach 0.60, hand low beside the hip and a little behind the shoulder (`ahead` about −0.05 m). The left arm reaches forward toward the water. It is not tucked into the ribs.

Whip, 0.36 to 0.54. Hips open first (hip yaw is near 0 by 0.48 while the spine is still turning). The right elbow leads at hip height and the forearm lags: at 0.48 the elbow is still about 99–101° and the reach is about 0.65. The left arm comes down beside the left ribs. It does not flap out behind him.

Release, phase 0.58. Reach about 0.91, elbow about 49°, so the arm is extended, and the hand stays under the dropped shoulder. Crouch: hand 0.43 m above the deck, shoulder 0.50 m, knee 0.12 m. Stand: hand 0.47 m, shoulder 0.63 m, knee 0.22 m. That is a low sidearm, parallel to the water, at the crouched hip and at the standing waist. It is not a T at shoulder height. The stone leaves on a forearm roll around the elbow-to-hand axis, not a yaw kink on the hand. The flat mesh also spins about world up through the release.

Follow-through, 0.60 to 1.05, then the curves return to the ready pose by 1.40 s and the modifier turns off. There is no cut at 1.22 s. At 0.82 the elbow is about 67° crouched and 66° standing. The hand is 0.25 m in front of the chest and 0.26 m from the chest center. The forearm midpoint is 0.24 m out. The arm crosses in front of the vest. From dead behind, that arm sits on the chest silhouette, so the side 3/4 on `zoom_crouch.jpg` and `zoom_stand.jpg` is the frame that shows the bend. The back heel is up and the toe stays on the deck. Walking and the route leave the heel lift at 0, which is why the route soles stayed at 0.00 cm.

The grip is no longer four identical curls. The index hooks the rim, the middle supports underneath, the ring and the little finger close lighter, and the thumb sits on top. The held stone stays on the hand pose until phase 0.58. `pose_crouch_whip_side.png` and the release stills show it in the fingers.

The unused `_throw_release()` path, which spawned a second stone on a timer, is gone. The real stone still comes from `_on_release`.

A native build has `JavaScriptBridge` but no page. `str` of a failed eval is `"<null>"`, and that string used to reset the throw whenever the debug HUD was on. Empty and `"<null>"` are now the same, so a desktop debug session no longer snaps the arm back to phase 0.

## HUD and walk

On 390×844 Godot reported `HUD_VP 390 844` and the rail at x=254 (`390 - 136`). On 844×390 it reported `HUD_VP 1826 844` and the rail at x=1690. A 430×932 window still reported `HUD_VP 390 845`, rail x=254.

`14d_stick.png` is the daytime pier walk. `night_pier.png` is the same walkway with 夜晚 on: the button reads 白天, and the lantern at the rope is lit. The camera still looks along the planks, so the moonlit sea is not the subject of that frame. `16_result.png` is the crouch result pill, `弹跳 7 次 / 30.8 米`. `16_rapid.png` is the first crown, with the back heel up.

`docs/index.html` was not edited.

Zoom contact sheets, rear three-quarter on the top row and the throwing-side 3/4 on the bottom, are `screenshots/v62/zoom_crouch.jpg` and `screenshots/v62/zoom_stand.jpg`.
