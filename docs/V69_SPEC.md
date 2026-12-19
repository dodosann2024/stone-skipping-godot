# 海岛打水漂 · v69

Cut from v68. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

v68 is not that game. The bar above is unchanged.

## What v68 measured, and what it did not

Native meadow `vis_prim` 83,882. Web route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Native headless route still printed `skate_max_cm=0.56`. Walk camera 35°. Throw camera `az=32.0 pitch=10.1 dist=3.03`. Glyphs `missing=0`. `STONE_DET` still 7 / 30.83 m, match=1.

The throw is CMU `124_13` retargeted onto `mixamorig_*` and baked to `throw_mocap.res`. Ready is the low coil at source frame 256. Release stays phase 0.58 at source frame 275. The left shoulder is seaward at the ready frame. `side_arm.gd` still does not solve the arm.

Native crouch printed 7 skips / 30.53 m. Native stand printed 8 skips / 34.93 m. v67, with the higher guessed hand, printed 7 / 31.42 m and 8 / 35.98 m. The speeds were not edited. The shorter flight is the lower real release. Do not raise the hand or the launch speed just to reprint the old metres.

Portrait and landscape tee corners came inside 0.5 m. The centerline walkway stops were `z=-16.18` and `z=-16.03`, feet `y=0.78`. A walk that left the tee from the right inland corner stalled at the walkway seam near `x=1.3`, `z=-26.4`, feet `y=0.74`. That seam is still a gap. Do not retune walk speed to hide it.

The web route log on this pass did not print `PROFILE`, so the web frame time and web `vis_prim` were not remeasured. v67's web frame was about 133 ms p50. That remains the gap until a new web profile is actually printed.

## Next gaps

At phase 0.58 the source hand is at the bottom of the arc, under the shoulder, and the stand audit shows that low hand beside the front leg. The forward reach is in the frames after release. A later pass can keep the same mocap and check whether the visible release can sit on that later forward frame without moving the stone off phase 0.58, without a runtime arm solver, and without guessed throw Eulers.

The crouch is the stand retarget plus a hip drop and a knee bend. It is not a crouched capture. The knees stay apart, and the hand is nearer the boards than the stand, but the torso drop is still small.

The head turns to the sea through the whip. The front audit therefore sees the face at release. The shoulders still finish the throw. Do not square the chest back to the sea to hide the head turn.

The bake yaws the body side-on and restores the mocap arm rotations. It does not solve the elbow. The runtime solver stays off. If a shoulder tears or an elbow flips, fix the retarget, do not turn `side_arm.gd` back on.

`docs/index.html` stays on v35. The trial build stays `docs/game_v68/game_v68.html` until a later version replaces it. Do not add a mode, a menu, or a new throw.
