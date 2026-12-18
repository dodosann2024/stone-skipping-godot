# 海岛打水漂 · v47

Branch `cursor/v47-feel-frame-670f`, cut from main `59eb486` (merged v46 / PR #48). `docs/index.html` stays on v35. Trial build is `docs/game_v47/game_v47.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone.

v46 on that machine, with the sea shader failing to compile (`#` is not a Godot comment), idle dock frame:

| | frame | p50 | draws | prims | physics |
| --- | --- | --- | --- | --- | --- |
| v46 idle | 135.89 ms | — | 49 | 66,808 | 0.71 ms |

v47, sea compiling, same view, one touch session (walk, run, orbit, bench sit / lie / stand, pier crouch, throw, rapid throw):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 142.02 ms | 129.65 | 140.00 | 142.02 | 49 | 66,808 |
| walk | 127.18 ms | 132.29 | 142.02 | 144.38 | 53 | 67,832 |
| orbit, finger down | 138.30 ms | 132.81 | 142.82 | 146.51 | 99 | 71,538 |
| after the orbit | 131.45 ms | 132.99 | 142.82 | 148.01 | 87 | 72,566 |
| sit | 131.73 ms | 133.02 | 144.38 | 149.70 | 76 | 71,976 |
| walking back | 130.19 ms | 132.92 | 144.97 | 149.70 | 88 | 76,094 |
| pier, before the throw | 139.50 ms | 133.14 | 144.99 | 149.70 | 15 | 53,398 |
| throw | 123.29 ms | 133.07 | 144.99 | 149.70 | 14 | 53,386 |

The session settled at about **133 ms p50, 145 ms p95, 150 ms max**. Physics on those samples is **0.24–1.77 ms**. `TIME_PROCESS` still prints **220–350 ms** and does not match the presented frame, so it is not the phone time. Idle draws and prims are the same as v46. The floor did not move.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3997 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`. Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0` (no shader error, no hollow fade, no camera-inside-prop). The rapid throw recorded 弹跳 4 次 · 最远 31.4 米.

## What changed

The sea shader compiles again. The `#` comment on the shoreline alpha is a `//` comment. The finest open-water octave and the far lace only run inside 26 m and 22 m of the camera. Next to the boy the water is the full shader. That did not buy a frame on SwiftShader, and the ground shader was not touched.

Walking uses a shorter first step, a shorter brake, and a slightly faster turn that only speeds up from a near stop. A running turn stays on the line he is already on, so a straight run up the pier does not carve off the edge. The stick eases out faster on release, and a deflection inside the well is a little softer than the rim. A full push is still a run.

After the feet have been still for half a second, and no finger is orbiting, the camera eases back behind him. Pitch still returns only after the finger lifts, and it stays inside 30–40°. A prop still pushes the camera out in the same frame. Blending that push was tried and taken back out: the blend carried the lens through the post.

A posture pass on the upper body adds breath, a little sway, and a head and chest that lag a turn. It steps aside for a throw and for sitting. Crouch drops the hips and leans the spine; from the rear play camera this still reads as a small settle, and the button does flip to 站立. The throw opens the fingers before the stone leaves, at phase 0.58, and the splash adds a second ring on shared meshes.

Bench sit, lie and stand were exercised on the exported page. He sits on the slats, lies along them, and stands clear on the grass. Occlusion fade is smooth alpha with the old floor, not a dithered cutout. The contact shadow distance is 18 m. The debug panel says v47 and sits under the title. The font subset includes the characters that panel uses.

## Not claimed

This is not 60 fps, not a Monster Hunter picture, and not Breath of the Wild. The SwiftShader floor is the software raster of the skinned boy and the scene. Script and physics are already cheap. Shortening the sea's far octave did not move it. No VRAM-compressed textures were added.

During stand-up the console printed `Animation not found: ""` seven times. He still stood clear of the bench. That empty play is not fixed.

Screenshots are in `screenshots/v47/`.
