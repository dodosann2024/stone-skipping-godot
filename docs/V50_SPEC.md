# 海岛打水漂 · v50

Branch `cursor/v50-meadow-throw-6ef3`, cut from main `9b9b572` (merged v49 / PR #51). `docs/index.html` stays on v35. Trial build is `docs/game_v50/game_v50.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v50 is not that game. The meadow clumps, the daisies, the ground variation and the skip frame moved. The references did not.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`.

v49 on that machine, one touch session: about 134 ms p50, 145 ms p95, 150 ms max. Idle on the tee was 48 draws and 66,748 prims. The heaviest view was 92,218 prims. `TIME_PROCESS` spiked once each at boot (759 ms), on the orbit (732 ms), going into the sit (673 ms), walking back (534 ms) and on the throw (525 ms). The rapid throw recorded 弹跳 4 次 · 最远 31.4 米.

v50, one touch session (walk, run, orbit, shore stop, bench sit / lie / stand, pier crouch, throw, rapid throw):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 131.82 ms | 131.95 | 137.95 | 144.35 | 48 | 66,748 |
| walk | 134.33 ms | 132.21 | 143.24 | 149.14 | 52 | 67,772 |
| orbit, finger down | 141.67 ms | 132.77 | 143.24 | 149.39 | 101 | 78,364 |
| after the orbit | 138.17 ms | 133.33 | 144.35 | 149.39 | 92 | 80,286 |
| inland, heaviest | 142.26 ms | 133.19 | 144.83 | 149.39 | 56 | 88,850 |
| sit approach | 128.78 ms | 133.14 | 144.54 | 149.39 | 81 | 79,178 |
| lie | 133.31 ms | 133.19 | 145.29 | 149.39 | 64 | 79,926 |
| walking back | 133.97 ms | 133.14 | 144.83 | 149.39 | 97 | 84,372 |
| pier, before the throw | 133.50 ms | 133.26 | 144.72 | 148.56 | 15 | 53,348 |
| throw | 45.12 ms | 133.19 | 144.83 | 148.65 | 13 | 53,338 |

The session settled at about **133 ms p50, 145 ms p95, 149 ms max**. Idle on the tee is still **48 draws and 66,748 prims**. The heaviest sampled view was inland of the palms, **88,850 prims**, under 93k. Shadow draws stay **0** on SwiftShader. The 45 ms throw sample is one short frame; the running max on that line is 148.65 ms.

Sampled physics on those frames is **0.22–4.21 ms**, and the first profile's peak was **5.17 ms**. No physics sample on this run crossed 8 ms. `TIME_PROCESS` on ordinary samples is still about **240–380 ms** and is not the presented frame: the frame delta never left the band above. One-shot `TIME_PROCESS` spikes still printed: **528 ms** on the first gameplay profile (v49's **759 ms** boot spike did not repeat), **597 ms** while idle, **518 ms** on the orbit, **490 ms** walking inland, **510 ms** going into the sit, **535 ms** walking back, **442 ms** on the throw. Those later spikes are not gone. Warming the shader variants, the sit clips and the step/splash streams moved the boot compile off the first tap. It did not stop the monitor from jumping later, and the presented frame did not stall with those jumps.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3978 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`. Crouch on the tee printed `CROUCH gap_cm=0.00/0.00` and stayed on `0.00`. Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found`. The throw camera printed `THROW_PITCH deg=38.6`. The rapid throw recorded 弹跳 4 次 · 最远 29.5 米, four skips. Release speeds were not edited; the stone still steps on the frame delta, and 29.5 m is what this session settled, not the v49 31.4 m. Screenshots are in `screenshots/v50/`.

## What changed

The meadow is still two `MultiMeshInstance3D` draws. The grid is thinner away from the bench: **306** grass clumps and **39** flowers, **6,288** triangles, down from v49's 1,157 tufts and 78 flowers. Each clump is three blades with three segments, wide at the root and curled at the tip, colored from a dark meadow green to a pale yellow-green. The flowers are five-petal daisies with a yellow center, tilted up. Wind sway stays in `shaders/grass.gdshader`. They do not collide. Up close a single clump is still a faceted ribbon. In `13_lie.png` the field reads as clumps and small daisies, and the ground shader adds clover patches plus cooler moss near the bench and the palm bases. It is not a lawn and it is not Monster Hunter grass.

The throw camera, only while `framing == "throw"`, sits high and just off the open side of the tee and looks at the near water. The view pitch on this run was **38.6°**, inside 30–40°. Field of view opens to 56 for that frame and eases back to 48. `15_throw_0.png` is the coil from behind, with the sea in the upper frame. `15_throw_1.png`, taken just after the first skip, shows the boy low in the portrait and concentric rings, white droplets and a short skim streak on the water. The boy is small in that frame. The lantern is not in front of him. Release phase stays 0.58. Crouch speed stays 10.4 with lift 0.35, stand stays 11.2 with lift 0.45. The skip test was not retuned.

The sit still plants the hips at bench-local `(0, 0.50, 0.24)`. The calf swing is 0.48 and the thigh pitch is −0.26, only while seated. In `11_sit.png` the calves hang in front of the front rail and the sandals meet the grass. A zoom of that rail is wood across the shins. A raw pass of those rows still finds a few saturated highlight pixels where each calf crosses, so this is not claimed as a guaranteed one-pixel-clean frame. Lie and stand still play. Walk and run constants were not retuned.

Boot warmup now runs under the start gate, before the first tap. It draws the grass shader, a colored MultiMesh, opaque and alpha standard materials, both pebble materials, and one of each splash mesh, and it plays the three sit clips then clears the hold. Step and splash streams are started once at −80 dB after the ocean starts. The sea keeps `cheap=0` and gains a skim wake from the stone's horizontal velocity. Splash rings are annuli, and skip droplets are a flat crown.

A 1.2 m sphere on the camera pulls the eye toward the boy when a prop still overlaps it. That cleared a `NEAR_FAIL` on the walk off the dock. Nothing is hollowed.

`boy_flateyes` was not decimated. VRAM compression for the web export is still off.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v49. The grass is curved clumps on a sheet, the flowers are 39 daisies, and the skip frame shows rings on a small boy. `TIME_PROCESS` still jumps by half a second on later frames even though the presented frame does not. The rapid throw was 4 skips and 29.5 m, not 31.4 m. That is the step, not the bar.
