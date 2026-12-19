# 海岛打水漂 · v68

Branch `cursor/v68-mocap-throw-retarget-b335`, cut from main after merged v67 / PR #69. `docs/index.html` stays on v35. Trial build is `docs/game_v68/game_v68.html`. No new gameplay. Not merged.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v68 is not that game. This pass retires the hand-guessed throw Eulers. The four throw clips are a rest-pose quaternion retarget of CMU `124_13.bvh` onto `mixamorig_*`, baked at 60 fps into `rebuild/character/throw_mocap.res`. These stills are from this machine, not from an iPhone.

## What was measured

Same machine. Native capture at 390×844. Web route in headless Chrome with SwiftShader. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated. Web export keeps VRAM compression off and threads off. `side_arm.gd` still returns before `_solve`.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

The highest native meadow `vis_prim` on the capture that wrote these stills was **83,882**, under 93,000. The web route log did not print a `PROFILE` line on this pass, so there is no new web primitive count.

Route, the full 110 m pass, from the web build:

`ROUTE_DONE m=110.0 stance=3681 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

A headless native route on this same machine printed `skate_max_cm=0.56`, `walk_skate_cm=0.00`, `in_1cm=100.0`. The web route is the pass that stayed at 0.00.

Walk camera on the pier passes stayed at 35°, inside 30–40°.

Pier harness, portrait 390×844, two fresh loads: all four tee corners came inside 0.5 m (worst 0.35 m, then 0.34 m). A centerline walk then stopped at `z=-16.18`, feet `y=0.78`. Landscape 844×390, two fresh loads: all four tee corners came inside 0.5 m (worst 0.34 m, then 0.37 m). The landscape centerline walk stopped at `z=-16.03`, feet `y=0.78`. A walk that left the tee from the right inland corner stalled at the walkway seam, about `x=1.3`, `z=-26.4`, feet `y=0.74`–`0.75`. The centerline walk is the pass that reached `z=-16`.

Throw camera, the posed frames: `az=32.0 pitch=10.1 dist=3.03` and the chest unprojects at `xfrac=0.40`. Pitch is inside 5–12°.

Native crouch, same speeds: 7 skips / 30.53 m. Native stand: 8 skips / 34.93 m. The release hand is lower than the v67 clip, so the same launch lands a little shorter. The speeds were not edited. `16_result.png` reads `弹跳 7 次 / 30.5 米`.

## Throw

`throw_clips.gd` no longer writes guessed throw Eulers. It parses `124_13.bvh`, builds a Mixamo bind from the boy rest pose, and applies each source bone's world delta in that bind. The throw heading is skeleton `+Z`, which is seaward after the model yaw. Frame 256 is the low coil: the right hand is back beside the hip. Frame 275 is the peak right-wrist speed and the release at phase 0.58. Frame 232 still had the hand up by the head, so it is not the ready frame.

The pitch coil is only about 40° off the throw line, so the bake yaws the body until the shoulder line runs seaward, then puts the mocap arm rotations back. The elbow stays on the recorded bend: ready interior angle 148°, release 141°. There is no bake-time two-bone reach. At the ready frame the shoulders share `x=0.13`, with `lsh z=-28.71` and `rsh z=-28.47`. The front audit looks from the sea and sees the left profile, the right arm back, and the stone in the hand. The side audit looks from the throwing-arm side. The back audit looks from behind the facing direction.

The crouch clips use the same retarget, then drop the hips 5.5 cm and add a knee and spine bend so the hand stays nearer the boards. That bend is a local offset on the mocap, not a second capture. Knees stay apart.

Fingers curl around the stone and open across the release. The pebble stays on `mixamorig_RightHand` until phase 0.58. Release direction printed `fwd=-0.000 0.000 -1.000`.

`screenshots/v68/audit_front.jpg`, `audit_side.jpg` and `audit_back.jpg` are the five phases from those three sides. `throw_cam_crouch.jpg` and `throw_cam_stand.jpg` are the same phases from the right-rear throw camera.

## What the stills still miss

The ready coil is side-on, the right arm is back, and the stride opens. Source frame 275 is the peak wrist speed, and at that frame the hand is at the bottom of the arc, under the shoulder. The stand audit release hand is `y=1.22`, close to the front leg. The hand continues forward after the stone leaves: the follow frame puts the hand at `z=-29.03`, seaward of the chest. The head turns toward the sea through the whip, so the front audit sees the face while the shoulders finish the throw. The crouch is deeper than the stand and the knees do not pinch, but it is not a separate crouched mocap.

The chain frame still holds the boy at the left edge, `boy=0.11`, with the skip-4 stone at `x=0.88`. The night pier still shows the lantern, the moon and the button `白天`.
