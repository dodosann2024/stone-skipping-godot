# 海岛打水漂 · v66

Cut from v65. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

v65 is not that game. The bar above is unchanged.

## What v65 measured, and what it did not

SwiftShader, 390×844, this machine: web route p50 about 133.1 ms, p95 about 145.0 ms, max 148.40 ms. Highest web `vis_prim` 87,442. Meadow frame 83,868. Route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Walk camera 35°. Throw camera 32° on the true right, 3.03 m, 10.1° down, chest at 40% of the portrait. Native crouch 7 skips / 31.42 m. Native stand on the shipped stills 8 skips / 35.98 m. An earlier run of the same speeds printed 36.20 m. The web determinism line is still 7 / 30.83 m. Glyphs `missing=0`.

The throw is still `throw_crouch`, `throw_crouch_ready`, `throw_stand` and `throw_stand_ready` on the `AnimationPlayer`, 60 keys a second, 1.40 s. `side_arm.gd` only times the clip. The right-rear eye is `Vector3(-fwd.z, 0, fwd.x)`. Do not put it back on `Vector3(fwd.z, 0, -fwd.x)`.

The night pier has the lantern pool, the cool water path, a soft moon on the −Z azimuth about 15° up, and static stars. The sky shader does not read `TIME`. The radiance cubemap bakes once, at size 1024. The stars do not twinkle from frame to frame. If a phone wants motion in them, it has to be done without rebuilding that cubemap every frame. Do not crush the wood back to grey, and do not retune the water path.

The held stone is a flat disc with a pale rim, tilted toward the throwing side, locked to the right-hand bone, hidden at phase 0.58. Material rim and emission stay off. If a phone says it is still a white card, darken the vertex color. Do not turn material rim back on.

Skip plips climb a major scale from F5. The sink is a click, a soft body, and a noise wash. The splash glint reuses the pooled plume and ring. The sea knot is a few screen pixels plus emission. `16_chain.png` shows the first crest. Later bounce centers leave the portrait: the look is 0.62 m to the boy's left and the stone leaves near `x=0.3`, so the lane walks out of the horizontal field. Do not fix that by moving the camera, and do not grow the rings into a white sheet. `16_result.png` is the three-line pill.

The web frame is still about 133 ms. That is the gap. The debug overlay still prints `v63`. Leave it unless a phone is confused by it. If the phone accepts the night sky and the stone, spend the pass on frame time and on whatever the phone still shows as cheap: the hat through the whip, the far water, the feet. Do not add a mode, a menu, or a new throw.
