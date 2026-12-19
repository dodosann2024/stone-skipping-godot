# 海岛打水漂 · v64

Branch `cursor/v64-right-rear-throw-8d01`, cut from main after merged v63 / PR #65. `docs/index.html` stays on v35. Trial build is `docs/game_v64/game_v64.html`. No new gameplay. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v64 is not that game. v63's throw camera was on the boy's left. This pass moves it to his right, opens the release so that camera can see the arm, and checks the night pier and the disabled throw button. SwiftShader at 390×844 still presents a web frame at about 133 ms p50. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

The highest `PROFILE` `vis_prim` on the native meadow frame was **83,868**. The web route peaked at **84,466**. Both are under 93,000.

Route, the full 110 m pass, from the web build, portrait 390×844:

`ROUTE_DONE m=110.0 stance=3696 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on that pass stayed at 35°, inside 30–40°.

Throw camera, the posed frames: `az=32.0 pitch=10.1 dist=3.03` and the chest unprojects at `xfrac=0.40`. Pitch is inside 5–12° and inside 8.5–10.5°. Distance is inside 2.9–3.2 m. The azimuth is 32° to his right of dead behind. The live crouch throw printed `THROW_PITCH deg=10.0 dist=3.19 xfrac=0.41`.

Presented frame on the web route: p50 about 132.9 ms, p95 about 145.8 ms, max 149.90 ms. Shadow draws stay 0 on SwiftShader. The native meadow frame on llvmpipe was p50 47.67 ms, which is this machine's software rasterizer, not a phone.

Native crouch, same speeds: 7 skips / 31.42 m. Native stand: 8 skips / 36.20 m. Release stays at phase 0.58. The counts match v63. The metres sit a little past v63's 31.26 m and 35.98 m, because the release hand is further out (elbow 30° instead of 49°). The web determinism line is unchanged, so the web crouch is still the 7 / 30.83 m stone.

## The camera

v63 built its "right" as `Vector3(fwd.z, 0, -fwd.x)`. Facing the sea (yaw 0, forward −Z) that vector is −X, the boy's left. The model is yawed 180°, so the mixamo right arm is world +X. That eye looked past the left shoulder, and at release the extended right arm sat behind the red vest.

The throw eye is now on the true right, `Vector3(-fwd.z, 0, fwd.x)`, 32° off dead behind, 3.03 m from the chest, 10.1° down. The chest sits at 40% of the 390-wide frame, so the arm plays out to his right and the sapphire lane is the water ahead of him. `screenshots/v64/throw_cam_crouch.jpg` and `throw_cam_stand.jpg` are the five frames from that camera: ready, windup, whip, release, follow. `zoom_crouch.jpg` and `zoom_stand.jpg` are the closer rear three-quarter on the top row and the throwing-side view on the bottom.

## The throw

The throw is still the four `AnimationPlayer` clips from v63: `throw_crouch_ready`, `throw_crouch`, `throw_stand_ready`, `throw_stand`. 60 keys a second, 1.40 s, `LOOP_NONE`. Frame 0 matches the ready pose and the clip returns to it. `side_arm.gd` still returns after `_drive_clip`. It does not call `_solve`. The runtime 2-bone solver stays off.

Windup, phase 0.36. The hip yaw is about −0.08 rad, so the right shoulder stays out instead of folding behind the vest. Elbow about 98°. The hand is 0.11 m behind the chest and 0.27 m to the throwing side. `pose_crouch_windup.png` shows that hand beside the right hip from the right-rear camera.

Whip, phase 0.48. Elbow about 75°. The forearm is out to his right.

Release, phase 0.58. Elbow about 30°, inside 25–35°. The hand is 0.25 m in front of the chest, 0.26 m to the throwing side, and 0.36 m clear of the chest center. Crouch hand about 0.54 m above the deck estimate, shoulder about 0.59 m. The stone leaves from that hand. `pose_crouch_release.png` and `pose_stand_release.png` show the arm extended low and forward, clear of the vest, on the open side of the frame.

Follow-through, phase 0.82. Elbow about 79°. The hand is still in front. The back toe drops to `toe_dy` about −0.13 m against −0.10 m at ready, which is the heel lift on the planted toe. The side row of `zoom_crouch.jpg` shows that foot.

## Night and the disabled button

`screenshots/v64/night_pier.png` looks seaward from the walkway. The lantern glass is lit, the planks under it are a warm amber pool (sampled deck mean about 156, 88, 40, none of those texels clipped), and the water ahead has a cool path (center about 67, 101, 166 against an edge about 32, 49, 93). The night path is emission, because the dim night sun was multiplying an albedo shimmer down to black. The button reads 白天.

The disabled right-rail style is slate `Color(0.10, 0.20, 0.30)` on opaque frost `Color(0.78, 0.84, 0.88)`. On `16_rapid.png`, while 打水漂 is disabled mid-throw, the glyph pixels against that frost measure about 8.7:1.

`docs/index.html` was not edited.
