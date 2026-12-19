# 海岛打水漂 · v66

Branch `cursor/v66-stone-follow-9762`, cut from main after merged v65 / PR #67. `docs/index.html` stays on v35. Trial build is `docs/game_v66/game_v66.html`. No new gameplay. Not merged.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v66 is not that game. This pass pans the throw camera onto the skipping stone so the bounce chain stays in the portrait, shrinks and sharpens the night moon, and keeps three or four skip rings on the water as a dotted path. SwiftShader at 390×844 still presents a web frame at about 133 ms p50. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated. The four throw clips and `_throw_frame` were not edited. `side_arm.gd` still does not call `_solve`.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

The highest `PROFILE` `vis_prim` on the native meadow frame was **83,858**. The web route peaked at **85,714**. Both are under 93,000.

Route, the full 110 m pass, from the web build, portrait 390×844:

`ROUTE_DONE m=110.0 stance=3681 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on that pass stayed at 35°, inside 30–40°.

Pier joystick, portrait 390×844: all four tee corners came inside 0.5 m (worst 0.04 m). The walkway stop was `z=-16.32`, 0.32 m from `z=-16`, feet `y=0.74`. Landscape 844×390: all four tee corners came inside 0.5 m (worst 0.26 m). One landscape walk reached `z=-16.40`, 0.40 m from `z=-16`, but the foot sample there read `y=0.32`. A later landscape repeat stalled on the tee and did not reach the walkway. Walk camera on those pier passes printed 30.0–35.0, with a few frames at 9.8–12.0 while the tee aim camera was still blending out.

Throw camera, the posed frames: `az=32.0 pitch=10.1 dist=3.03` and the chest unprojects at `xfrac=0.40`. Pitch is inside 5–12°. The azimuth is 32° to his right of dead behind. `throw_cam_crouch.jpg` keeps that right-rear frame from ready through follow-through.

Presented frame on the web route: p50 median 133.0 ms, p95 max 145.17 ms, max 148.30 ms. Shadow draws stay 0 on SwiftShader. The native meadow frame on llvmpipe was p50 83.97 ms on the capture that wrote these stills, which is this machine's software rasterizer, not a phone.

Native crouch, same speeds: 7 skips / 31.42 m. Native stand, the run that wrote these stills: 8 skips / 35.98 m. Earlier runs of the same speeds printed 36.20 m. The speeds were not edited. The web determinism line is unchanged, so the web crouch is still the 7 / 30.83 m stone.

## Stone-follow camera

v65 `16_chain.png` kept the look 0.62 m to the boy's left, so the skipping stone and its rings walked off the right edge of the 390×844 portrait.

After the stone has left the hand and the first bounce has landed (`phase >= 0.58` and `skips >= 1`), and only while `固定视角` has left follow on and no finger is dragging the look, the camera look target pans toward the stone. The eye stays at the throw frame, about `(1.58, 1.94, -26.05)`. The pan is a critically damped spring. Pitch stays inside 5–12°. Ready, windup, whip, release and follow-through stay on the v65 frame, because the pan does not start until the first bounce. When the stone sinks and the result pill shows, or the player aims again, the look glides back to that same right-rear frame.

`固定视角` toggles follow. Follow on is the free camera, and that is the only mode that pans. Follow off holds the ready frame. A finger on the glass owns the look until it lifts.

`screenshots/v66/16_chain.png` is skip 5. The stone unprojects at `x=0.60 y=0.46`. The nearer bounce is a concentric ring in the open water, and two smaller rings sit farther up the lane, inside the portrait. The farthest crown is small and close to the horizon. `16_rapid.png` is still the follow-through on the right-rear frame. `16_result.png` is the boy back on that frame with the three-line pill `弹跳 7 次 / 31.4 米 / 新纪录!`.

The skip pan prints `SKIP_PAN` once. The posed throw frames still print `az=32.0 pitch=10.1 dist=3.03`.

## Night moon

`screenshots/v66/night_pier.png` looks seaward from the walkway. The lantern glass is lit, the planks under it are the warm pool, and the water ahead has the cool path. The moon is smaller and sharper than v65, with warm-silver mare inside the disc and a thin halo. Stars are still there. The button reads 白天.

On the 390×844 still, the v65 disc measured 61 px across at brightness 160. The v66 disc measured 38 px, about 62% of that width. The moon is shader-only in `sky_day.gdshader`. No `TIME`, no extra mesh, no extra draw. The radiance cubemap still bakes once.

## Skip trail

Splash rings live about 1.85 s and fade gently, so three or four rings can sit on the water at once. The ring cap stays under half the late-bounce gap. The sea shader still draws the bounce knot, but the knot's pixel size is clamped so a horizon pixel cannot inflate it into a white sheet. `16_chain.png` shows the dotted path. The far rings are foreshortened. They are separate marks, not a sheet.

`docs/index.html` was not edited.
