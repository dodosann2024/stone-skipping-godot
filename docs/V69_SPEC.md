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

Native meadow `vis_prim` on the capture that wrote these stills was **83,886**. The web route's highest `vis_prim` was **84,514**. Both are under 93,000.

Web route, the full 110 m pass:

`ROUTE_DONE m=110.0 stance=3688 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Native headless route on the same bake:

`ROUTE_DONE m=110.0 stance=3544 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

Walk camera on the pier passes stayed at 35°, inside 30–40°. Throw camera on the posed frames: `az=32.0 pitch=10.1 dist=3.03`. Pitch is inside 5–12°.

Native crouch, same speeds: 7 skips / 31.42 m. Native stand: 8 skips / 35.71 m. `16_result.png` reads `弹跳 7 次 / 31.4 米`. The chain frame holds the boy at `boy=0.10`, with the skip-4 stone at `x=0.89`.

Portrait 390×844, one load, all four tee corners, then the walkway:

- sea_left corner `-2.83,-29.82`, walk `0.03,-16.53`
- sea_right corner `2.74,-29.89`, walk `0.18,-16.14`
- in_right corner `2.70,-26.71`, walk `0.24,-16.47`
- in_left corner `-2.74,-26.86`, walk `0.09,-16.23`

`SEAM_DONE corners failed=0`.

Landscape 844×390, one load:

- sea_left corner `-2.83,-29.82`, walk `0.03,-16.53`
- sea_right corner `2.73,-29.85`, walk `0.17,-16.14`
- in_right corner `2.70,-26.71`, walk `0.24,-16.47`
- in_left corner `-2.68,-26.65`, walk `0.12,-16.13`

`SEAM_DONE land failed=0`.

The tee now necks onto the walkway with a taper, and the walk inset follows that taper. A walk that leaves the right inland corner reaches `z=-16` instead of stopping on the old square seam.

## Throw

`throw_clips.gd` reads `124_02.bvh`. The leg kick before frame 345 is not in the clip. Ready is source frame 388, after the left foot is down and the right hand is still back. Frame 407 is the peak right-hand step, 0.1257 in skeleton space. Frame 409 is the farthest forward hand in that snap, `z=0.036`. Frame 410 is phase 0.58: hand `z=0.031`, just after the snap, with the arm out in front. Follow is frame 446.

The bake yaws the body until the shoulder line runs seaward (`MOCAP_SIDEWAYS deg=-52.2`), puts the mocap arm rotations back, then leans the trunk toward the throwing side: 28° standing, 26° crouched. The right shoulder drops 8°. The right hand is pitched in the vertical plane of its current reach down to hip height, so a hand that is back stays back and a hand that is seaward stays seaward. The left arm stays aimed at the ready frame and drops as the counterweight through the whip. There is no runtime two-bone solve.

Stand audit, world metres, sea is more negative `z`:

- ready: right shoulder `z=-28.26`, right hand `z=-28.11`, hand back and `y=1.43`
- whip: right hand `x=0.63`, shoulder `x=0.34`, hand `y=1.42`
- release: right shoulder `z=-28.34`, right hand `z=-28.62`, hand `y=1.42`, shoulder `y=1.43`

The release hand is seaward of the shoulder and level with it. The side audit shows that arm out in front of the body, the stone leaving flat, the arm parallel to the water. The throw-camera whip shows the same horizontal reach. The crouch uses the same retarget, then drops the hips 11 cm and bends the knees. The knees stay apart. It is not a separate crouched capture.

`screenshots/v69/audit_front.jpg`, `audit_side.jpg` and `audit_back.jpg` are the five phases from those three sides. `throw_cam_crouch.jpg` and `throw_cam_stand.jpg` are the same phases from the right-rear throw camera.

## What the stills still miss

The front audit looks from the sea. At release the throwing arm points toward that camera, so the reach foreshortens and the arm reads as a line behind the torso. The side audit is the view that shows the seaward extension. The back audit and both throw cameras are covered by the straw hat: at release the brim hides the head, and the rear zoom is mostly hat. The head still turns toward the sea through the whip.

The follow-through folds the chest forward. The side follow shows the arm across the body. The result still, taken later, shows the boy bent over the front leg. That fold is the lean plus the mocap finish, not a second clip.

The crouch is the stand retarget plus a hip drop and a knee bend. The ready stance span on the stand bake is about 0.25 m. The feet are apart. They are not a wide champion stride.

The game is not yet Monster Hunter in the picture, and the walk is not yet Breath of the Wild.
