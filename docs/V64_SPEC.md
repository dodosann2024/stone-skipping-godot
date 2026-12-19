# 海岛打水漂 · v64

Cut from v63. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v63 is not that game. The bar above is unchanged.

## What v63 measured, and what it did not

SwiftShader, 390×844, this machine: p50 about 133 ms, p95 about 145 ms, max 149.23 ms on the web route. Highest `vis_prim` 83,868. Route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Native crouch 7 skips / 31.26 m, native stand 8 skips / 35.98 m. The web determinism line is still 7 / 30.83 m. Glyphs `missing=0`.

The procedural 2-bone arm is retired. The throw is `throw_crouch`, `throw_crouch_ready`, `throw_stand` and `throw_stand_ready` on the `AnimationPlayer`, 60 keys a second, 1.40 s, back on the ready pose at the end. The throw camera is 34° off the throwing side, about 3.1 m, 9.1° down, chest at 41% of the portrait width.

The windup reads from that camera: the right hand is behind the hip, the left hand is forward. The release and the follow-through are clearer from the side row of `screenshots/v63/zoom_crouch.jpg` than from dead behind, because the extended arm sits in front of the vest. v60 was rejected on a phone after the stills had looked acceptable. v64 starts by playing this clip on a phone.

If the phone still says the release is hidden, move the release and the follow-through a little further to the throwing side in `rebuild/character/throw_clips.gd` so the rear-right camera shows the whole arm. Do not turn the runtime 2-bone solver back on. Do not put the hand back on a circle at shoulder height. Do not add a mode, a menu, or a new throw.

If the phone accepts the clip, leave the curves alone and spend the pass on whatever the phone still shows as cheap: the hat through the whip, the held stone from behind, the night pier, or the frame time.
