# 海岛打水漂 · v69

Branch `cursor/v69-mocap-seam-profile-691e`, cut from main after merged v68 / PR #70. `docs/index.html` stays on v35. Trial build is `docs/game_v69/game_v69.html`. No new gameplay. Not merged.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v69 is not that game. An iPhone pass rejected the v68 throw. `124_13.bvh` is an underhand softball pitch: the arm swings down beside the thigh. Adding outward degrees on that clip still read as bowling. This pass switches the source to CMU `124_02.bvh`, the baseball pitch, and keeps only the window after the leg kick.

## What was measured

Same machine. Native capture at 390×844. Web route and the four tee corners in headless Chrome with SwiftShader, portrait 390×844 and landscape 844×390. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated. Web export keeps VRAM compression off and threads off. `side_arm.gd` still returns before `_solve`.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

Native meadow `vis_prim` on the capture that wrote these stills was **83,900**. The web route's highest `vis_prim` was **84,514**. Both are under 93,000.

Web route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3704 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Native headless route on the same bake:

`ROUTE_DONE m=110.0 stance=3544 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on the pier passes stayed at 35°, inside 30–40°. Throw camera on the posed frames: `az=32.0 pitch=10.1 dist=3.03`. Pitch is inside 5–12°.

Native crouch, same speeds: 7 skips / 30.53 m. Native stand: 8 skips / 35.53 m. `16_result.png` reads `弹跳 7 次 / 30.5 米`. The stand banner reads `弹跳 8 次 / 35.5 米`.

Portrait 390×844, one load, all four tee corners, then the walkway:

- sea_left corner `-2.83,-29.82`, walk `0.03,-16.53`
- sea_right corner `2.74,-29.90`, walk `0.18,-16.15`
- in_right corner `2.70,-26.71`, walk `0.24,-16.47`
- in_left corner `-2.74,-26.86`, walk `0.03,-16.49`

`SEAM_DONE corners failed=0`.

Landscape 844×390, one load:

- sea_left corner `-2.83,-29.83`, walk `0.13,-16.08`
- sea_right corner `2.73,-29.85`, walk `0.17,-16.13`
- in_right corner `2.70,-26.71`, walk `0.24,-16.47`
- in_left corner `-2.74,-26.86`, walk `0.09,-16.23`

`SEAM_DONE land failed=0`.

The tee now necks onto the walkway with a taper, and the walk inset follows that taper. A walk that leaves the right inland corner reaches `z=-16` instead of stopping on the old square seam.

## Throw

`throw_clips.gd` reads `124_02.bvh`. The leg kick before frame 345 is not in the clip. Ready is source frame 388. That frame is mid wind-up and the mocap trunk pitches back, so the bake yaws the stance side-on (`MOCAP_SIDEWAYS deg=-52.2`) and then pitches the spine forward until the chest sits over the hips. The ready still is upright, feet apart, weight on the back leg. It does not lean backward.

Phase 0.48 is the wide sidearm at frame 406. Phase 0.58 stays 0.58 and is now frame 408: the right elbow is open about 153°, and the hand is 0.278 m ahead of the shoulder, still holding the flat stone out over the water. Follow is frame 462, phase 0.82, the arm sweeping across the chest after the release. Heading yaw stays locked to frames 410 and 409 (`MOCAP_YAW deg=-81.12`).

The bake leans the trunk toward the throwing side: 28° standing, 26° crouched. The right shoulder drops 8°. The right hand is pitched in the vertical plane of its current reach down to hip height. The left arm is a bake-time reach. On this side-on stance the shoulder line runs along skeleton Z, so a +Z target stuck the left hand straight out beside the body. The ready and windup hand now aims across that shoulder line, signed to the head, about 0.18 m seaward and a little below the shoulder. From just before the whip the hand tucks beside the left ribs. Measured left-elbow angles on the stand bake: ready 137°, windup 123°, whip 91°, release 89°, follow 81°. There is no runtime two-bone solve.

The crouch uses the same retarget, drops the hips 15 cm, and closes both knees to about 136°. Ready span is 0.42 m crouched and 0.33 m standing. Both sandals stay on the deck. The crouched throw-camera still is shorter than the stand, and the side zoom shows the half-squat.

Stand audit, world metres:

- ready: left shoulder `z=-28.62`, right shoulder `z=-28.38`, right hand `x=0.13 y=1.44`
- whip: right hand `x=0.63`, shoulder `x=0.34`, hand `y=1.42`
- release: right hand `x=0.44 y=1.42`, ahead of the shoulder

`screenshots/v69/audit_front.jpg`, `audit_side.jpg` and `audit_back.jpg` are the five phases from those three sides. `throw_cam_crouch.jpg` and `throw_cam_stand.jpg` are the same phases from the right-rear throw camera.

## What the stills still miss

The front audit looks from the sea. At the whip the throwing arm points toward that camera, so the reach foreshortens. The side audit looks down the same arm, so the whip stone sits in front of the chest even though the hand is out. The throw-camera release is the view that shows the arm still extended with the stone. The back audit and both throw cameras are covered by the straw hat: at release the brim hides the head.

The follow-through folds the chest forward. The side follow is cropped by that camera. The result still, taken later, shows the boy bent over the front leg.

The game is not yet Monster Hunter in the picture, and the walk is not yet Breath of the Wild.
