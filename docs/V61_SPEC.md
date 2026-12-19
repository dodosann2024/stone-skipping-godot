# 海岛打水漂 · v61

Branch `cursor/v61-horizon-haze-c396`, cut from main `0adacb9` (merged v60 / PR #62). `docs/index.html` stays on v35. Trial build is `docs/game_v61/game_v61.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera stays behind the boy, about 5–12° down. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v61 is not that game. This pass levels the straw hat during the whip, locks the held stone to the hand pose, melts the far sea into the horizon, cools the beach cobbles, shortens the phase pills, and lights the pier lantern at night. SwiftShader at 390×844 still presents a frame in about 129–134 ms p50 and 144 ms p95, with a max of 149.74 ms. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. Defaults still feed `(10.4, 0.35)` and `(11.2, 0.45)`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in these sessions was **88,384**, on the landscape walk. The meadow camera peaked at **83,674**. Both are under 89,500 and under 93,000.

Route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3704 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Deck height on the pier walks stayed `y=0.78`. Skate on those settled walks stayed 0.00.

Presented frame: p50 about 129–134 ms, p95 about 142–144 ms, max 149.74 ms. Night on the same pier was p50 132.98 ms, p95 141.10 ms, max 142.90 ms. Shadow draws stay 0 on SwiftShader.

## The throw

The four-phase sidearm is unchanged. Arm length is still `0.162 + 0.138 = 0.300` m. Windup is −128° and the hand is 0.158 m behind the shoulder. Release is +18° and 0.256 m ahead. Follow-through is +69° and stays 0.153 m in front of the chest. The pelvis still moves back 0.082 m at the load and forward 0.103 m at release. Planted crouched release knee is 0.134 m above the deck. Standing release knee is 0.175 m. Both soles stayed at 0.00.

Live release, crouch: grip origin y=1.32, 7 skips / 31.42 m, seaward, throw pitch 8.6°. Stand: y=1.39, 8 skips / 35.98 m, seaward. Release stays at phase 0.58.

The Mixamo head does not use a Z-forward axis. Rest pose puts the face on bone +X and the left-right axis on bone +Z. v60's hat roll was that lateral axis leaving the horizon, about −35° crouched and −23° standing at release. From the whip onward the neck and the head take about 82% of that measured roll back toward level. Measured after the correction: crouch release −34.7° to −10.1° (about 71% of the measured axis), stand release −23.4° to −5.0° (about 79%). The straw brim in `pose_crouch_release.png`, `pose_crouch_follow.png` and `pose_stand_whip.png` now sits near the horizon instead of the v60 sideways roll. A few degrees of lean remain. The eyes still track the stone through the existing head aim.

The held stone is placed after `force_update_all_bone_transforms()`, and `PebbleGrip` is updated on the same hand pose. At the wind the stone sat 0.053 m from the hand bone, which is the palm offset, not a frame of lag. `pose_stand_whip_side.png` shows the flat stone in the right fingers. The rear throw still still shows a small gap past the fist silhouette, because the palm offset sits just outside that small mesh from behind.

## Horizon, stones, pills, night

A throw-eye distance sample put the horizon lip at about 150–175 m and the deep skip lane under about 70 m. The sea shader now starts the aerial mist at 86 m, keeps it off through the 70–88 m gate, and reaches the coastal horizon colour by 138 m. Same pass, no extra mesh. On `pose_crouch_release.png` the lip at the horizon is paler than v60 (`(140, 199, 224)` against v60 `(35, 72, 98)` two pixels under the sky), and the water a few pixels lower is still deep sapphire (`(16, 49, 75)`, lane around `(20, 51, 77)`). The 8° frame compresses that 100–175 m band into a few pixels, so the melt is short, not a long haze field.

Beach cobbles and limestone slabs were retuned to cool gray-beige faces and darker slate bases. No extra stones. The landscape walk still shows them against the sand. Heaviest `vis_prim` stayed 88,384.

Phase pills are single-line capsules at y=66, height 36: `蓄力` and `出手` `(95, 66, 60×36)`, `水漂中` `(89, 66, 72×36)`. The result pill stayed `(172, 68, 84×92)` with `弹跳 7 次 / 31.4 米 / 新纪录!` inside the border, and the stand result was `(172, 68, 84×92)` for `弹跳 8 次 / 36.0 米 / 新纪录!`.

`夜晚` switches the button to `白天`. The pier lantern is an OmniLight at the glass, energy 1.25 at night, range 4.8 m, shadows off. `night_pier.png` shows the lamp lit on the walkway. The debug panel covers part of the post, and that still looks inland, so the moonlit sea sheen in the shader is not the subject of the frame. Night frame time did not move past the day band above.

## HUD and walk

On 390×844 Godot reported `HUD_VP 390 844` and the rail at x=254 (`390 - 136`). On 844×390 it reported `HUD_VP 1826 844` and the rail at x=1690. A 430×932 window still reported `HUD_VP 390 845`, rail x=254.

Portrait joystick, all four tee corners inside 0.5 m, walkway stop `(0.19, −16.35)`, 0.35 m from z=−16, deck `y=0.78`, skate 0.00, walk camera at 35°. Landscape, the same corners inside 0.5 m, walkway stop `(0.19, −16.35)`, 0.35 m, skate 0.00, walk camera at 35°.

`docs/index.html` was not edited.
