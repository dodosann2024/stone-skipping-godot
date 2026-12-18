# 海岛打水漂 · v49

Branch `cursor/v49-island-detail-d503`, cut from main `0bd7dce` (merged v48 / PR #50). `docs/index.html` stays on v35. Trial build is `docs/game_v49/game_v49.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v49 is not that game. The meadow, the bark and the bench sit moved. The references did not.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`.

v48 on that machine, one touch session: about 133 ms p50, 145 ms p95, 149 ms max. Idle on the tee was 134.19 ms, 48 draws, 66,748 prims. Physics on those samples was 0.27–2.93 ms, except one inland sample at 16.37 ms (`TIME_PROCESS` 535 ms on that same sample).

v49, one touch session (walk, run, orbit, shore stop, bench sit / lie / stand, pier crouch, throw, rapid throw):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 142.72 ms | 133.98 | 142.72 | 144.21 | 48 | 66,748 |
| walk | 143.48 ms | 133.72 | 142.33 | 144.21 | 56 | 67,968 |
| orbit, finger down | 119.61 ms | 133.85 | 144.21 | 148.01 | 59 | 76,740 |
| after the orbit | 134.07 ms | 133.85 | 144.59 | 148.01 | 65 | 84,648 |
| sit | 129.35 ms | 133.60 | 144.59 | 149.52 | 79 | 81,298 |
| lie | 133.74 ms | 133.74 | 144.61 | 149.52 | 53 | 81,146 |
| walking back | 126.50 ms | 133.60 | 144.61 | 149.52 | 87 | 92,218 |
| pier, before the throw | 142.33 ms | 133.56 | 144.29 | 149.52 | 14 | 53,338 |
| throw | 131.12 ms | 133.55 | 144.00 | 149.52 | 13 | 53,326 |

The session settled at about **134 ms p50, 145 ms p95, 150 ms max**. Idle on the tee is still **48 draws and 66,748 prims**. The heaviest sampled view was the walk back from the bench, **92,218 prims**, under 93k and not by much. Shadow draws stay **0** on SwiftShader.

Sampled physics on those frames is **0.23–2.58 ms**. Between samples, the boot window peaked at **8.21 ms** and one inland frame reached **12.77 ms**. The v48 **16.37 ms** sample did not show up again. `TIME_PROCESS` on ordinary samples is still about **240–380 ms** and is not the presented frame. Separate one-shot `TIME_PROCESS` spikes still printed: **759 ms** at boot, **732 ms** on the orbit, **673 ms** going into the sit, **534 ms** walking back, **525 ms** on the throw. Those are not gone.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3978 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`. Crouch on the tee printed `CROUCH gap_cm=0.00/0.00` (both soles, three samples). Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found` and no shader compile error. The rapid throw recorded 弹跳 4 次 · 最远 31.4 米. Screenshots are in `screenshots/v49/`.

## What changed

The inland meadow and the grass around the bench are two `MultiMeshInstance3D` draws: **1,157** tufts and **78** flowers and clovers. The tuft is three crossed blades. Wind sway is in `shaders/grass.gdshader` and the roots stay put. They do not collide. The green sheet is still there between the tufts. It is no longer the only thing you see.

Palm trunks, fronds and coconuts share one bark shader per tree, so a fade can dim one palm without dimming the grove. The trunk is still the same tapered tube. The rings, the leaf scar and the roughness change are in the shader. They read up close in `11_sit.png`. They are not a scanned bark.

The pier planks pick up a gap, a fine grain and a per-plank tone in the ground shader's wood branch. The full sea path adds a shallow caustic, and the foam band has a thin lip at the shore. `cheap` stays 0 on both.

The sit plants the hips at bench-local `(0, 0.50, 0.24)` and, only after the idle clip is playing, pitches the thighs forward and drops the shins. In `11_sit.png` the calves hang in front of the front rail and the sandals meet the grass. A pixel row through that rail is skin where the legs are, wood everywhere else. The lie clip does not use that tweak. Walk and run constants were not retuned.

The throw still releases at phase 0.58 with the same speeds. The torso coils, the shoulder leads the whip, and the arm follows through. While a stone is in the air the head turns toward it, and the throw camera yaws at 3.4 instead of 8.0. Idle adds a breath, a slow weight shift and an occasional glance. The moving-follow yaw rates are the ones the route was frozen with. Re-center eases in after half a second. The position spring is a little slower (`tau` 0.18 / 0.30).

Ground, camera and occluder rays reuse one query each. The debug near-audit reuses one sphere. At boot, a tiny quad compiles the alpha fade, the grass shader and the bark shader, and one of each splash mesh is drawn once so the first skip does not build the pool. That moved some of the hitch to the load. It did not remove the later `TIME_PROCESS` spikes.

`boy_flateyes` was not decimated. VRAM compression for the web export is still off.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v48. The grass is tufts on a sheet, the bark is a shader on a tube, and the throw is a better pose on the same release. The 16.37 ms physics sample did not repeat, and a 12.77 ms physics frame still did, along with `TIME_PROCESS` spikes of half a second and more. That is the step, not the bar.
