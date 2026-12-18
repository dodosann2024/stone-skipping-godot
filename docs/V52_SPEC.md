# 海岛打水漂 · v52

Branch `cursor/v52-seaward-throw-470d`, cut from main `ce5fc23` (merged v51 / PR #53). `docs/index.html` stays on v35. Trial build is `docs/game_v52/game_v52.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v52 is not that game. The stone now leaves the tee toward the open sea, and the throw frame shows the plumes on that water. The references did not.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`.

v51 on that machine: about 133 ms p50, 144 ms p95, 149 ms max. Idle on the tee was 48 draws and 66,748 prims. The heaviest view was 90,790 prims. Four crouch throws each settled at 7 skips and 30.58 m, and the first contact was inland (`z=-21.2` against a tee at `z=-27.48`). A stand throw was not measured. Pitch was 32.4°.

v52, one touch session (walk, run, orbit, shore stop, bench sit / lie / stand, pier crouch, throw, rapid throw, two more crouch throws, two stand throws, then the east beach):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 122.07 ms | 129.92 | 142.59 | 148.68 | 48 | 66,748 |
| walk | 129.09 ms | 133.36 | 142.27 | 148.68 | 52 | 67,772 |
| orbit, finger down | 130.35 ms | 133.09 | 142.59 | 148.68 | 100 | 80,108 |
| after the orbit | 126.53 ms | 133.36 | 142.61 | 148.68 | 90 | 83,126 |
| toward the meadow, heaviest | 140.05 ms | 133.45 | 142.74 | 148.68 | 58 | 90,790 |
| lie | 144.78 ms | 133.03 | 144.78 | 148.68 | 50 | 81,522 |
| pier, before the throw | 136.75 ms | 132.66 | 145.50 | 148.64 | 13 | 53,326 |
| throw | 131.55 ms | 132.18 | 145.50 | 148.64 | 68 | 56,542 |
| east beach, open | 128.56 ms | 133.22 | 144.42 | 149.02 | 5 | 52,936 |

The session settled at about **133 ms p50, 145 ms p95, 149 ms max**. Idle on the tee is still **48 draws and 66,748 prims**. The heaviest sampled view was **90,790 prims**, under 93,000. Shadow draws stay **0** on SwiftShader.

Sampled physics on this run peaked at **12.23 ms**, on the walk out to the beach. `TIME_PROCESS` still jumps while the presented frame does not: **691 ms** on the orbit (frame deltas in that burst 131, 141, 123), **574 ms** walking back, **543 ms** on the throw. The presented-frame max on the session is 149 ms.

Crouch on the tee printed `CROUCH gap_cm=0.00/0.00` and every later sample in the log stayed on `0.00` or `-0.00` (under half a millimetre). Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found`. The throw camera printed `THROW_PITCH deg=33.0`. Screenshots are in `screenshots/v52/`.

The stone self-check, printed at startup, is `STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. That is the same nominal crouch launch as v51 (height 1.22 m, speed 10.4, lift 0.35) at 1/120 s, 1/60 s, and 0.133 s. The integrator, the bounce coefficients, release phase 0.58, and both launch speeds were not edited.

Live throws, tee marker `z=-27.48`, release forward `(0, 0, -1)`:

| throw | skips | dist | first contact | later contacts, z |
| --- | --- | --- | --- | --- |
| crouch | 7 | 30.58 m | x=0.5 z=-33.0 | -38.8, -43.1, -46.6, -49.7, -52.4, -54.8 |
| crouch, rapid | 7 | 30.53 m | x=0.5 z=-32.9 | same band, overlapping the previous stone |
| crouch | 7 | 30.58 m | x=0.5 z=-33.0 | -38.8, -43.1, -46.7, -49.7, -52.4, -54.8 |
| crouch | 7 | 30.58 m | x=0.5 z=-33.0 | same |
| stand | 8 | 34.93 m | x=0.5 z=-33.6 | -39.8, -44.5, -48.3, -51.6, -54.5, -57.0, -59.3 |
| stand | 8 | 34.93 m | x=0.5 z=-33.6 | same |

The pier's sea end is about `z=-29.9`. Every contact is past that end, and each skip's z is more negative than the one before it. The hand left from about `(0.47, 1.12, -27.6)` on the crouch and `(0.48, 1.14, -27.6)` on the stand, seaward of the tee marker. The 30.53 m figure is the rapid throw that was still in the air with another stone; the two clean crouch throws after it, and the first, matched at 30.58 m. The two stand throws matched each other. Stand speed is still 11.2 and lift 0.45, so 8 skips and 34.93 m is what that launch does. It was not pulled back to 30 m.

`17_shore.png` is the east beach, boy on the sand, wet band and the foam lip in front of him. `11_sit.png` and `13_lie.png` are the same bench plant as v51.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3987 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`.

## What changed

v51 released along `-basis.z`. On this skeleton that is the back of the head, so yaw 0 sent the stone inland up the pier and the open sea in the upper frame stayed dry. The release now uses `basis.z` (the face, world −Z at yaw 0) and character-right is `-basis.x`, so the sidearm stays on the throwing arm as the aim turns out to sea. The hip, chest, and shoulder yaws that used to coil for the inland release are flipped with that aim, and the head tracks `+Z` instead of the back of the skull. Phase is still 0.58. Crouch speed 10.4 / lift 0.35 and stand speed 11.2 / lift 0.45 were not edited. The fixed `1/120` s step was not put back on the frame delta.

The throw camera looks down the line of the throw from behind the boy. Field of view eases to 56°. On this run the pitch was **33.0°**, inside 30–40°. It still holds from the windup until the stone is gone, then eases back. `15_throw_1.png` and `16_rapid.png` show the boy low in the portrait and the skips in the sea above him: a tall white column, a second column further out on the rapid shot, and concentric white rings. A bright disc sits on the water at the contact. That is the skim you can see. It is not a long foamy trail you can follow for several skips.

The splash columns are taller, they last longer so a previous hop is still up when the next one lands, the droplets are larger, and each contact also lays a flat white streak along the velocity. The sea shader's skip ring is a harder white edge, the skim band is wider, and the sun glint was pulled in so the water stays blue and the white reads on top of it. The cheap sea path was not turned on.

The still crouch drops the hips 0.30 m instead of 0.34 m, the thigh pitch is 0.82 instead of 1.05, the knee is −1.02 instead of −1.35, and the knees splay a little wider. That is the pose that was folding a thigh out through the yellow cuff in v51's `16_rapid.png`. FootIK still plants both soles. The logged gap on the tee stayed at 0.00 cm. Walk speeds were not retuned. The bench sit was not moved.

The grass is still 306 clumps and 39 flowers, 8,124 triangles. The blade's bow and droop were reshaped. No instances were added. The heaviest view stayed at 90,790 prims.

`boy_flateyes` was not decimated. VRAM compression for the web export is still off. Nothing is hollowed.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v51. The throw finally hits the water the camera is looking at, and the plumes and rings are readable in `15_throw_1.png` and `16_rapid.png`. The boy's hat, shirt, shorts and throwing arm read in that frame; his sandals sit on the bottom edge and are easier to see in `14b_crouch.png` than in the throw. The skim is a bright patch on the contact, not a wake you can track. One rapid crouch landed 5 cm short of the other three while two stones overlapped. `TIME_PROCESS` still jumps by most of a second. The bench sit is still not a one-pixel-clean frame. That is the step, not the bar.
