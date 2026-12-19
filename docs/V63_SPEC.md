# 海岛打水漂 · v63

Branch `cursor/v63-skeletal-throw-c03a`, cut from main after merged v62 / PR #64. `docs/index.html` stays on v35. Trial build is `docs/game_v63/game_v63.html`. No new gameplay. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v63 is not that game. The phone rejected the v62 procedural arm. This pass retires that solver and plays a full-body clip. SwiftShader at 390×844 still presents a frame at about 133 ms p50 and 145 ms p95, with a max of 149.23 ms on the route. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. Web export keeps VRAM compression off and threads off. The sea and the ground stay on `cheap=0`. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

`MEADOW grass=306 flowers=39 tris=8124`. The highest `PROFILE` `vis_prim` in these sessions was **83,868**, on the meadow frame. The web route peaked at 83,600. Both are under 93,000.

Route, the full 110 m pass, from the web build:

`ROUTE_DONE m=110.0 stance=3713 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on that pass stayed at 35°. Throw camera, live crouch: `THROW_PITCH deg=9.1 dist=3.16 xfrac=0.41`. The chest sits at 41% of the 390-wide frame, inside 38–42%, and the pitch is inside 8–11° and inside the 5–12° clamp.

Presented frame on the route: p50 about 132.8 ms, p95 about 145.0 ms, max 149.23 ms. Shadow draws stay 0 on SwiftShader.

Native crouch, same speeds: 7 skips / 31.26 m. Native stand: 8 skips / 35.98 m. Release stays at phase 0.58. The web determinism line is unchanged, so the web crouch is still the 7 / 30.83 m stone.

## The throw

The public CMU BVH files were not usable here. The subject pages that answer do not serve `124_07.bvh`, and this machine has no Blender. The baseball clip already in `boy.glb` is an overhand pitch, hand up around y=0.70, and it is still not the throw.

The throw is four `AnimationPlayer` clips, written at load from the mixamo rest pose, 60 keys a second: `throw_crouch_ready`, `throw_crouch`, `throw_stand_ready`, `throw_stand`. The action is 1.40 s and `LOOP_NONE`. The ready loops are 2.40 s and breathe. Frame 0 of the action matches the ready pose, and frame 84 returns to it, so the crossfade back does not pop. `side_arm.gd` no longer solves the arm. It reads the clip clock, places the stone on the hand until phase 0.58, and fires the same release velocities.

Ready, phase 0.00. Elbow about 101°. The right hand is in front of the right hip. The left hand is forward of the left shoulder.

Windup, phase 0.36. Hips yaw back first (about −0.70 rad) and the spine is still behind them (about −0.38). Elbow about 107°. The hand is 0.20 m behind the chest and 0.20 m clear of the chest center, low beside the hip. `pose_crouch_windup.png` and the side row of `zoom_crouch.jpg` show that hand behind the hip, not a straight arm at shoulder height.

Whip, phase 0.48. Hips have opened (yaw near 0.05) while the spine is still coiled (about −0.22). Elbow about 95°.

Release, phase 0.58. Elbow about 49°, so the arm is extended. The hand is 0.24 m in front of the chest and 0.34 m clear of it. Crouch hand about 0.53 m above the deck estimate, shoulder about 0.60 m. The stone leaves from the hand at that frame.

Follow-through, phase 0.82. Elbow about 75°. The hand is 0.23 m in front of the chest. The back ankle is up and the toe stays near the deck (`toe_dy` about −0.13 m against −0.10 m at ready). By 1.40 s the pose is the ready pose again.

Foot IK does not rewrite the legs during the throw. It only shifts the hips vertically so the lowest sole sits on the deck. Walking and the route leave that path off, which is why the route soles stayed at 0.00 cm.

The 打水漂 button is disabled for the throw, and its disabled text is `Color(0.14, 0.27, 0.38)`, dark enough to read on the pale rail.

## The camera

The old throw eye sat about 4.55 m dead behind him, and the arm disappeared behind the hat. The throw eye is now behind him and 34° toward the throwing side, about 3.1 m from the chest, looking across that shoulder at the skip lane. Pitch on the live throw was 9.1° down. The chest unprojects at 41% of the portrait width, so the windup has open water in front of it and the right rail does not cover the arm.

`screenshots/v63/throw_cam_crouch.jpg` is the five crouch frames from that camera at 390×844. `zoom_crouch.jpg` and `zoom_stand.jpg` are the closer rear three-quarter on the top row and the throwing-side view on the bottom.

`docs/index.html` was not edited.
