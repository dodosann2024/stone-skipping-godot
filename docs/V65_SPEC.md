# 海岛打水漂 · v65

Cut from v64. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v64 is not that game. The bar above is unchanged.

## What v64 measured, and what it did not

SwiftShader, 390×844, this machine: web route p50 about 133 ms, p95 about 146 ms, max 149.90 ms. Highest web `vis_prim` 84,466. Meadow frame 83,868. Route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Walk camera 35°. Throw camera 32° on the true right, 3.03 m, 10.1° down, chest at 40% of the portrait. Native crouch 7 skips / 31.42 m, native stand 8 skips / 36.20 m. The web determinism line is still 7 / 30.83 m. Glyphs `missing=0`.

The throw is still `throw_crouch`, `throw_crouch_ready`, `throw_stand` and `throw_stand_ready` on the `AnimationPlayer`, 60 keys a second, 1.40 s. `side_arm.gd` only times the clip. The right-rear eye is `Vector3(-fwd.z, 0, fwd.x)`. Do not put it back on `Vector3(fwd.z, 0, -fwd.x)`. That vector is his left, and the release disappears behind the vest.

The release elbow is about 30°, the hand 0.25 m in front of the chest. That extension is why the live metres moved from v63's 31.26 / 35.98 to 31.42 / 36.20. The speeds were not edited. If a phone wants the old band, bring the release origin back a few centimetres without folding the arm behind the vest and without editing the velocities.

The windup elbow is about 98°, the hand 0.11 m behind the chest and 0.27 m to the throwing side. `pose_crouch_windup.png` shows it from the 32° camera. A deeper 105° coil on these bone lengths tucks the hand into the vest from that eye. Do not buy a deeper coil by moving the camera back to the left shoulder.

`screenshots/v64/night_pier.png` shows the lantern, a warm pool on the planks, and a cool path on the water. If a phone says the pool is flat or the path is a hard band, tighten those two emissions. Do not crush the wood back to grey.

The disabled 打水漂 on `16_rapid.png` measures about 8.7:1. Leave the slate-on-frost style unless a phone says it washes out.

If the phone accepts the right-rear clip, leave the curves and the camera alone and spend the pass on whatever the phone still shows as cheap: the hat through the whip, the held stone, the night water, or the frame time. Do not add a mode, a menu, or a new throw.
