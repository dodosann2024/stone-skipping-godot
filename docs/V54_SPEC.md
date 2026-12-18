# 海岛打水漂 · v54

Branch `cursor/v54-skip-trail-aim-8a1d`, cut from main `2996bdc` (merged v53 / PR #55). `docs/index.html` stays on v35. Trial build is `docs/game_v54/game_v54.html`. No new gameplay. Walk and explore stay inside 30–40° down. The throw camera does not. The grounding numbers below are the v53 route; this pass did not re-run it. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v54 is not that game. Three things a real iPhone said about v53 are what this pass moved: the right-hand buttons no longer sit on a fixed x of 250, the aim panel no longer covers the joystick, and the ready stance is a side-on throw instead of a square squat with the spine twisted past a right angle. The references did not.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`. `boy_flateyes` was not decimated.

These runs are short: a layout pass, a pose gallery, a joystick drag, one crouch throw, one stand throw. They are not the v53 walk / orbit / meadow / bench suite. Do not read the prim counts below as a new heaviest-view number for the whole island.

v53 on that machine, full session: about 133 ms p50, 144 ms p95, 149 ms max. Idle 46 draws and 66,854 prims. Heaviest view 92,576 prims. Crouch 7 skips / 31.17 m from a wrist near y=1.26. Stand 8 skips / 35.53 m from a wrist near y=1.28. Throw pitch 8.7°. Route `in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00`.

v54, the short sessions that actually ran:

| moment | p50 | p95 | max | prims |
| --- | --- | --- | --- | --- |
| pose gallery, on the tee | ~133 ms | ~143 ms | 149.65 ms | 53,062–53,392 |
| stand throw, one open sample | 130.53 ms | 139.45 ms | 140.20 ms | 74,648 |
| stand throw, on the tee | 133.50 ms | 143.50 ms | 146.29 ms | 53,484 |

The presented frame is the same band as v53. The highest prim count in these short runs was **74,648**, under 93,000. The meadow walk that produced 92,576 in v53 was not repeated. Shadow draws stay 0 on SwiftShader. Physics on the pose run peaked at 8.92 ms. `TIME_PROCESS` still jumps (719 ms, 572 ms) while the presented frame stays near 150 ms.

Glyph check: `chars=488 missing=0`. `STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. Launch speeds, release phase 0.58, and the bounce coefficients were not edited. Defaults (方向 0°, 仰角 0°, 力度 100%) still feed `(10.4, 0.35)` and `(11.2, 0.45)` into that self-check. The live wrist is higher than v53, so a finished live throw will not land on 31.17 m or 35.53 m. This pass did not wait for a stone to sink, so those new distances are not in the log.

Live throws, tee marker `z=-27.48`, release forward `(0, 0, -1)`, sliders at their defaults. Deck height is 0.8 m. Sole gap on the tee stayed `0.00`.

| throw | pitch | wrist origin | contacts that printed |
| --- | --- | --- | --- |
| crouch | 8.6° | (0.27, 1.41, -27.90) | z=-33.9, -40.0, -44.3, -47.9. The probe stopped at skip 4. |
| stand | 8.6° | (0.30, 1.54, -27.90) | the probe returned before a SKIP line |

Windup pebble, same throws: crouch `(0.47, 1.36, -27.46)`, stand `(0.50, 1.52, -27.44)`. Above the deck that is 0.56 m crouch and 0.72 m stand at the windup, and 0.61 m / 0.74 m at the wrist when the stone leaves. The asked bands were 0.46–0.56 m crouching and 0.62–0.72 m standing. The windup sits on the top of each band. The release sits about 5 cm and 2 cm above them. The shoulder on this child is low; pushing the IK target higher folded the hand toward the chin instead of raising it. Speeds were not retuned to chase the old distance.

`AIM_PANEL` printed 0 and `AIM_GUIDE on=0` for the whole of both throws. On the tee, before the throw, `AIM_RECT 12 78 156 108` and `AIM_GUIDE on=1 n=6`.

The route audit was not re-run. v53's `ROUTE_DONE in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00` is still the last full pass. This version adds a foot nudge for the split stance and a camera basis latch while the stick is held. Neither was put through that 110 m route.

## What changed

### Right-hand buttons

`project.godot` still stretches with `canvas_items` and `expand` from a 390×844 base. On a viewport wider than 390, a control parked at `Vector2(250, y)` sits toward the middle. Every right-hand button (观景, 固定视角, 声音：开, 夜晚, 打水漂, 半蹲, 坐下, 躺下, 起来, 帧时间) now lives in a rail whose position is taken from the live viewport every resize: `x = viewport.x - 136`, top at 16, and 帧时间 at `y = viewport.y - 52`. Title and the record line stay top-left. The hint sits above the joystick, inset from the right rail.

On the 390×844 page the log is `HUD_BTN 观景 254 16 124 44` and `帧时间 254 792 124 36`. The buttons occupy x 254–378, twelve pixels in from the right edge. The centre of that page is x=195. `layout_390x844.png` is that page.

A 430×932 browser window still reported `HUD_VP 390` because the canvas was CSS-stretched rather than given a wider Godot viewport. The screenshot `layout_430x932.png` is 430 wide and the same rail, scaled, sits on the right of that image. A landscape window of 844×390 reported `HUD_VP 1826 844` with the rail at `x = 1826 - 136`. Scaled into the 844-wide screenshot, that is the right edge of `layout_844x390.png`, not the middle. A real iPhone whose Godot viewport is wider than 390 is the case this formula is for. This machine did not boot an iPhone.

### Walking on the pier

The aim panel used to sit on `PRESET_BOTTOM_LEFT` with `mouse_filter = STOP`, on top of the joystick's upper capture (origin `(54, viewport.y - 90)`, radius `STICK_RADIUS + 36`). It now sits at the top left, `(12, 78)` to `(168, 186)`, under the record line. The panel itself ignores touches. Only the three sliders stop a touch. It hides while the stick is pushed, while the arm is throwing, and while a stone is in the air, and it comes back when he is still and the stone is gone.

A real touch drag (finger down on the stick, not `window.__gx`) walked him across the tee: x from about −3.3 to +3.2, z from about −30 to −24, skate 0.00, no lock, and the panel printed `AIM_PANEL 0` while the finger was down. The harness then released the finger between four corners and a walk back to z=−16. Two corners landed inside 0.9 m (`-2.2,-28.7` and `2.2,-26.4`). The sea-right target was overshot (he reached about `x=2.27, z=-30.05`, and once stepped off the right lip to `y=0.26`). The walk back missed because letting go lets the aim camera snap seaward, so the next press latches a new facing. A finger that stays down walks straight. That long hold, and a phone, were not the run that passed. `14d_stick.png` is one frame of that drag.

Pull-back is unchanged: only after `y < DECK_Y - 0.55`, and not on the shore ramp. Walk speeds were not retuned. The bench sit was not moved.

### Throw stance

The ready pose is no longer a square squat. Hips yaw about 26° (`0.46` rad), the upper spine about 23° (`0.40`), the chest about 7° (`0.12`). That is about 56° altogether at the ready, and it unwinds through the whip. It is not stacked past 60°, and it is not the old `0.72 + 0.95 + 0.28`. The head yaws back against that coil, then tracks the water, clamped to ±34°.

The left foot steps toward the sea. The right foot stays back. Crouch hip drop is 0.16 m (0.22 put the back knee on the deck). Stand drop is 0.06 m. The torso leans a little sideways (`0.08` rad crouch, `0.05` stand), not folded forward over parallel knees. The wrist snap is a pronation about the up axis (`Basis(UP, snap * 0.55)`), not a downward kink on `Vector3.RIGHT`. The right elbow stays down in the windup, leads forward on the whip, and crosses the chest on the follow-through. The left arm is forward and a little up for balance. FootIK still plants both soles. The logged gap stayed at 0.00 cm.

Screenshots, both the behind-the-back eye and a side 3/4, are `screenshots/v54/pose_stand_ready.png`, `pose_crouch_ready.png`, and the windup / whip / release / follow pairs, each with a `_side` twin. The behind crouch ready reads as a side crouch with the right hand down by the hip. The side 3/4 is the view to judge the stride and the knee. This is not a motion-captured throw.

Release is still phase 0.58, still along `basis.z` (seaward, `-Z`), still `(10.4, 0.35)` crouch and `(11.2, 0.45)` stand, scaled by `Vector2(speed, lift).rotated(elev) * lerpf(0.62, 1.0, power)`. Yaw turns the body before the release and is not added again inside the velocity. Throw pitch on both live throws was **8.6°**, inside 5–12°. The side gallery camera is a separate framing: 3.5 m off the shoulder, about 18° down, clamped 12–24°, and it does not inherit the throw look 11 m out to sea.

### Water, aim readouts, sky

The sea shader draws a wake per bounce: a tail about 3.6 m back along the travel, joins between the last eight contacts, fading from 0.3 s to 2.5 s. The compatibility renderer does not update a `uniform vec4 trail[8]`, so each slot is its own uniform (`trail0`–`trail7`, `td0`–`td7`), set one at a time. Ripples stay thin crests. Droplets are small spheres, pooled at boot. The guide is six beads on the preview, also individual uniforms, and it hides with the panel.

`15_throw_1.png` is the crouch throw from the 8.6° eye. A centre sample of the water around screen y=340 reads `(58, 81, 102)`. The still shows a splash and a faint ring. A chain of foam you can count across the skips was not confirmed in that frame. `16_rapid.png` was not captured. Glint multipliers stay 0.07 and 0.045. The sea winding was not flipped.

方向, 仰角 and 力度 print `方向 0°`, `仰角 0°`, `力度 100%` on the sliders. The degree sign is in the font. The panel is the top-left rect above, not the old bottom-left one.

The day sky is `shaders/sky_day.gdshader`, no extra mesh. `SUN_DIR 0.656 0.469 0.591`. Samples of the throw-frame sky vary from about `(219, 231, 239)` to `(242, 247, 255)`. The still still reads as a pale blue sky. Horizon colour on the sea stays `(0.62, 0.80, 0.92)` in the day, including after the night toggle is applied and then cleared.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v53. The right rail was checked in a browser at 390×844, at a 430×932 window that did not widen the Godot viewport, and at an 844×390 window that did. A phone has not confirmed it. The joystick drag moved him across the tee with the panel ignoring the stick. It did not, in one run, stop inside all four corners and then walk back to z=−16, because the harness lets go between gestures. The crouch wrist leaves at y=1.41 and the stand wrist at y=1.54, both a little above the asked bands, and neither throw was followed to a sink, so the new skip distance is unknown. The foam shader has the wake. The still does not show a trail you can follow. The route was not re-run. The bench sit was not moved. That is the step, not the bar.
