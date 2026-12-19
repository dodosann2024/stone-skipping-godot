# 海岛打水漂 · v60

Branch `cursor/v60-sidearm-whip-d9c0`, cut from main `d6d0427` (merged v59 / PR #61). `docs/index.html` stays on v35. Trial build is `docs/game_v60/game_v60.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v60 is not that game. This pass replaces the old pendulum throw with a four-phase sidearm: ready, a backward load, a hip-led horizontal whip, and a follow-through past square. SwiftShader at 390×844 still presents a frame in about 133–135 ms p50 and 145 ms p95, with a max of 149.12 ms on the portrait walk. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. The sea shader was not edited. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in these sessions was **89,724**, on the landscape walk. The meadow camera peaked at **83,600**. Both are under 93,000. `boy_flateyes` was not decimated.

Route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3760 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`. Skate on those walks stayed 0.00.

Presented frame: p50 about 133–135 ms, p95 about 145 ms, max 149.12 ms. Shadow draws stay 0 on SwiftShader.

## The throw

The arm length is measured on the skeleton each frame. This boy is `0.162 + 0.138 = 0.300` m. Every throwing target sits between 76% and 90% of that length, under the 93% lock. The hand is placed by a sweep angle around the right shoulder, not by a straight line from the thigh to the shorts. Negative angle is out to his right. At windup the angle is −128° and the hand is 0.158 m behind the shoulder. At release the angle is +18° and the hand is 0.256 m ahead. At follow-through the angle is +69° and the hand stays 0.153 m in front of the shoulder, so the arm clears the chest.

The kinetic parameter `s` is the throw clock in seconds, clamped at 1. The throw ends at 1.22 s. Release stays at phase 0.58. Hips coil from 0.42 rad at ready to 0.62 rad at the load, then open through 0 to −0.28 rad. The spine and the chest follow, later and by less. The pelvis moves back 0.082 m over the right foot at the load and forward 0.103 m onto the left foot at release. Both soles stayed at 0.00. The left foot does not skate. The right foot only steps forward after release.

Ready drop is 0.08 m standing and 0.15 m crouched. The load adds 0.03 m standing and 0.025 m crouched, so the standing load is 0.11 m and the crouched load is 0.175 m. A deeper crouched drop put the back knee a few centimetres off the deck, so the drop stays under that. Measured crouched knees after the plant: windup 0.166 m, release 0.134 m, follow 0.130 m above the deck. Standing release knee 0.176 m. The torso pitches 15–17° standing and 16–21° crouched, and leans toward the water 11–16° standing and 12–21° crouched, so the right shoulder sits lower than the left by about 6–9 cm.

The elbow leads out in the horizontal plane. On the planted stills the throwing elbow was within 2 cm of the shoulder height. The left elbow stayed 7–14 cm below the left shoulder. A 90° bend on this short arm is only about 71% of reach and reads as a tuck against the hip, so the windup uses 86% reach and a 62° bend, and the release uses 90% reach and a 52° bend. The forearm is still bent. It is not locked straight.

Gallery stills hold the stone through phase 0.58. A live throw hides it at 0.58, when the physics stone leaves. Follow-through at 0.82 is empty-handed. The bottom hint is dismissed on every pose still, so the feet are in the frame. The side stills use a front-right three-quarter camera. The throw camera itself was not retargeted.

Live release, crouch: grip origin y=1.32, 0.52 m above the 0.8 m deck, 7 skips / 31.42 m, seaward. Stand: y=1.39, 0.59 m, 8 skips / 35.98 m, seaward. Throw pitch 8.6°. `16_result.png` shows `弹跳 7 次 / 31.4 米 / 新纪录!` inside the pill at `(172, 68, 84×92)`.

Pose stills, both stances, behind and side: `pose_crouch_ready`, `pose_crouch_windup`, `pose_crouch_whip`, `pose_crouch_release`, `pose_crouch_follow`, and the same five for stand, each with a `_side` pair.

## HUD and walk

`HINT_FIT` on 390×844: font 13, pill 184×71 at (103, 605), `clip=0`. On the 844×390 page Godot reported `HUD_VP 1826 844`, rail x=1690. A 430×932 window still reported `HUD_VP 390 845`, rail x=254. Portrait rail x=254, which is `390 - 136`.

Portrait joystick, all four tee corners inside 0.5 m, walkway stop `(0.19, -16.38)`, 0.38 m from z=−16, deck `y=0.78`, skate 0.00. Landscape, the same corners inside 0.5 m, walkway stop `(0.19, -16.35)`, 0.35 m, skate 0.00, walk camera at 35°. Walk speeds were not retuned.

The phase pills stayed at y=68: `蓄力` and `出手` at `(95, 68, 60×52)`, `水漂中` at `(89, 68, 72×52)`. The flat ripples and the upward fan from v59 were not edited.
