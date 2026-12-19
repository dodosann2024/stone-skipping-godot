# 海岛打水漂 · v65

Branch `cursor/v65-night-sky-feel-0ab7`, cut from main after merged v64 / PR #66. `docs/index.html` stays on v35. Trial build is `docs/game_v65/game_v65.html`. No new gameplay. Not merged.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v65 is not that game. This pass puts a moon and stars over the night pier, makes the held stone read as a flat disc from the right-rear camera, and gives each skip a higher plip plus a brighter crest. SwiftShader at 390×844 still presents a web frame at about 133 ms p50. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated. The four throw clips and `_throw_frame` were not edited. `side_arm.gd` still does not call `_solve`.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

The highest `PROFILE` `vis_prim` on the native meadow frame was **83,868**. The web route peaked at **87,442**. Both are under 93,000. The web peak is a little above v64's 84,466. Most samples on the route sat between 62,000 and 82,000.

Route, the full 110 m pass, from the web build, portrait 390×844:

`ROUTE_DONE m=110.0 stance=3681 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on that pass stayed at 35°, inside 30–40°.

Throw camera, the posed frames: `az=32.0 pitch=10.1 dist=3.03` and the chest unprojects at `xfrac=0.40`. Pitch is inside 5–12°. The azimuth is 32° to his right of dead behind.

Presented frame on the web route: p50 about 133.1 ms, p95 about 145.0 ms, max 148.40 ms. That sits on v64's 132.9 / 145.8 / 149.90. Shadow draws stay 0 on SwiftShader. The native meadow frame on llvmpipe was p50 47.93 ms, which is this machine's software rasterizer, not a phone.

Native crouch, same speeds: 7 skips / 31.42 m. Native stand, the run that wrote these stills: 8 skips / 35.98 m. An earlier run of the same speeds printed 36.20 m. The speeds were not edited. The frame that crosses phase 0.58 samples a slightly different hand. The web determinism line is unchanged, so the web crouch is still the 7 / 30.83 m stone.

## Night sky

`screenshots/v65/night_pier.png` looks seaward from the walkway. The lantern glass is lit, the planks under it are still the warm pool, and the water ahead still has the cool path. Above that path, on the −Z azimuth, there is a soft moon about 15° up, with a halo, and a field of small stars. The moon is not clipped. The button reads 白天.

The moon and the stars are in `sky_day.gdshader` only. No new mesh, no new draw. The sky shader does not read `TIME`, so the radiance cubemap still bakes once. `radiance_size` is 1024 so a pin survives that filter. The stars are a static magnitude mix with a few diffraction spikes. They do not twinkle from frame to frame. A per-frame sky rebuild is what v64's frame time cannot afford.

## The held stone

The pebble is still one mesh, parented to the right-hand bone every frame, at the same finger offset. It hides at phase 0.58, same as v64. The face is tilted toward the throwing side (`UP * 0.58 + cam_side * 0.78`) and scaled `1.16 × 1.10`, so the 10° camera sees a disc instead of a sliver. Vertex color is slate in the middle and a pale rim at the edge. Material rim and emission stay off. On `pose_crouch_windup.png` and `zoom_crouch_windup_rear.png` the disc sits in the right fingers.

`throw_cam_crouch.jpg` and `throw_cam_stand.jpg` are the five frames from the throw camera. `zoom_crouch.jpg` and `zoom_stand.jpg` are the closer rear three-quarter on the top row and the throwing-side view on the bottom.

## Skips

Each plip is one step of a major scale from F5. Skip 1 is F5, skip 8 is the octave. The sink is a short click, a soft body, and a noise wash, not another plip. This machine's capture used the dummy audio driver, so the pitches were not heard here.

The splash pool is the same nodes. For a short slice at the start of a skip, the plume and the ring shift toward a warm glint. No extra mesh. The sea shader draws a screen-sized knot at each bounce and adds it as emission, because daylight was multiplying a white albedo down to pale blue. The knot is a few pixels, smaller than the gap between bounces.

`16_chain.png` shows one bright crest on the right of the sapphire. v64's same still showed none. The later centers do not enter this portrait. The throw look sits 0.62 m to the boy's left, and the stone leaves near `x=0.3`, so by the second bounce the lane is outside the horizontal field of the locked 32° camera. The rings were not grown into a sheet, and the camera was not moved. `16_result.png` is the three-line pill, `弹跳 7 次 / 31.4 米 / 新纪录!`, in the gap between the aim sliders and the right rail. Logged rect `172 68 78 95`, three lines.

`docs/index.html` was not edited.
