# 海岛打水漂 · v53

Branch `cursor/v53-skip-polish-362c`, cut from main `a0ff887` (merged v52 / PR #54). `docs/index.html` stays on v35. Trial build is `docs/game_v53/game_v53.html`. No new gameplay beyond the aim and power controls that used to exist. Walk and explore stay inside 30–40° down. The throw camera does not. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v53 is not that game. The cones and the bullseye discs are gone, the throw sits behind the boy looking out to sea, and the wide end of the pier can be walked. The references did not.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`. `boy_flateyes` was not decimated.

v52 on that machine: about 133 ms p50, 145 ms p95, 149 ms max. Idle on the tee was 48 draws and 66,748 prims. The heaviest view was 90,790 prims. A clean crouch throw was 7 skips and 30.58 m. A stand throw was 8 skips and 34.93 m. Throw pitch was 33.0°.

v53, one touch session (walk, run, orbit, shore stop, bench sit / lie / stand, pier corner walk, crouch, throw, rapid throw, two more crouch throws, two stand throws, then the east beach):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle, before the first walk | 133.25 ms | 133.79 | 138.56 | 140.15 | 46 | 66,854 |
| walk | 135.62 ms | 134.55 | 141.60 | 146.20 | 50 | 67,878 |
| orbit, finger down | 123.40 ms | 133.58 | 142.89 | 146.20 | 55 | 77,094 |
| after the orbit | 131.35 ms | 133.39 | 142.89 | 146.20 | 89 | 83,188 |
| toward the meadow | 126.89 ms | 133.25 | 143.52 | 148.23 | 58 | 91,144 |
| lie | 138.56 ms | 133.08 | 144.66 | 149.11 | 52 | 81,102 |
| walk back, heaviest | 139.86 ms | 132.83 | 144.13 | 149.11 | 84 | 92,710 |
| pier, before the throw | 118.96 ms | 133.25 | 144.62 | 149.11 | 8 | 53,252 |
| throw | 137.52 ms | 133.34 | 143.56 | 149.11 | 10 | 53,438 |
| east beach, open | 144.02 ms | 133.46 | 145.07 | 149.85 | 8 | 61,810 |

The session settled at about **133 ms p50, 145 ms p95, 150 ms max**. Idle is **46 draws and 66,854 prims**. The heaviest sampled view was **92,710 prims**, under 93,000. Shadow draws stay **0** on SwiftShader. The sea mesh gained a coarse skirt past the old 90 m plane. That is most of the extra prims.

Sampled physics peaked at **17.18 ms**, on the walk toward the bench, not on the throw. `TIME_PROCESS` still jumps while the presented frame does not: **662 ms** on the orbit, **548 ms** on the throw, **544 ms** walking the pier, **537 ms** approaching the bench. The presented-frame max on the session is 150 ms.

Crouch on the tee printed `CROUCH gap_cm=0.00/0.00`. Later samples stayed on `0.00` or `-0.00`. Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found`. The throw camera printed `THROW_PITCH deg=8.7`. Screenshots are in `screenshots/v53/`.

The stone self-check is `STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1` and `STONE_AIM nominal=7/30.83 soft=6/24.93 loft=7/32.67 differ=1`. The integrator, the bounce coefficients, release phase 0.58, and both launch speeds were not edited. Default power 1 and extra elevation 0° still feed `(10.4, 0.35)` and `(11.2, 0.45)`. A softer launch and an 8° loft move the self-check off that pair.

Live throws, tee marker `z=-27.48`, release forward `(0, 0, -1)`, aim sliders at their defaults (方向 0°, 仰角 0°, 力度 100):

| throw | skips | dist | first contact | later contacts, z |
| --- | --- | --- | --- | --- |
| crouch, overlapping the next | 7 | 31.26 m | x=0.2 z=-33.3 | -39.3, -43.6, -47.2, -50.4, -53.1, -55.4 |
| crouch | 7 | 31.17 m | x=0.2 z=-33.2 | -39.2, -43.6, -47.2, -50.3, -53.0, -55.4 |
| crouch | 7 | 31.17 m | x=0.2 z=-33.2 | -39.2, -43.5, -47.1, -50.3, -53.0, -55.3 |
| crouch | 7 | 31.17 m | x=0.2 z=-33.2 | same |
| stand | 8 | 35.53 m | x=0.2 z=-33.8 | -40.3, -44.9, -48.8, -52.2, -55.1, -57.6, -59.9 |
| stand | 8 | 35.53 m | x=0.2 z=-33.8 | same |

The pier's sea end is about `z=-29.9`. Every contact is past that end, and each skip's z is more negative than the one before it. The wrist left from about `(0.21, 1.26, -27.60)` on the crouch and `(0.21, 1.28, -27.59)` on the stand. v52's wrist was about `y=1.12` / `1.14`. The low sidearm still releases higher than that, so the same speeds travel a bit farther: 31.17 m and 35.53 m instead of 30.58 m and 34.93 m. The two clean crouch throws matched each other. The two stand throws matched each other. The 31.26 m figure is the throw that was still in the air when the next one started.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3978 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`.

The pier corner walk, after arriving at the tee and before the crouch, reached all four corners of the wide platform (sea-left, sea-right, inland-right, inland-left). The log line is `PIER_CORNERS sea_left:ok d=0.04 sea_right:ok d=0.00 in_right:ok d=0.07 in_left:ok d=0.04 jump=0 off=0 feet=8 plantedBad=0 settled=5 skateBad=0`. Settled samples on the planks are `gap=0.00/0.00` and `skate=0.00`. A stride still lifts one sole. The planted sole stayed within 1 cm. No sample jumped more than 4 m, and none left the platform.

## What changed

### Pier colour and walking

The walkway box used to run under the whole tee. Two coplanar tops shared about 3.4 m of deck. On a phone that reads as the planks strobing between two colours, and the doubled triangles snag a CharacterBody so the stick cannot finish a step into a corner. The walkway now ends where the tee begins. They share an edge, not a face. The ramp treads still overlap a few centimetres, but those treads sit at different heights, so that joint is not the same fight.

The wood shader no longer uses `floor`, `hash`, or a high-frequency `sin` on world position. Those terms lose the fraction of a large world z in mediump, which is what an iPhone WebGL shader has, and the planks flipped. The grain is the plank texture plus a low-frequency sine. This run cannot see an iPhone. The mesh overlap and the mediump pattern are the two causes that were in the project. They are both gone.

The stick itself was not rewritten. It is still camera-relative, the same mapping the audit uses. What fought the corners was the deck. Rail posts started on the wide tee at x=±1.05, inside the planks. They now start inland of the tee, at x=±1.22, just outside the 1.15 m walkway. The lantern collider was a capsule of radius 0.48 on a post a few centimetres wide. It is 0.045, and the post sits at x=1.32. Falling off the pier still returns the body, but only after a real drop (`y < DECK_Y - 0.55`), and the safe spot stays near the lip he left instead of the middle of the boards.

### Throw camera, crouch, sidearm, aim

Walking and exploring stay inside 30–40° down. Aiming and watching the stone do not. The throw eye sits behind his back, a short step to his right so his body does not hide the lane, about 8° down. This run printed **8.7°**, inside 5–12°. The old 30–40° check on the throw frame was the thing that pinned the lens up in the air. `15_throw_0.png` is the windup from that eye. `15_throw_1.png` and `16_rapid.png` are the same eye on the water.

The still crouch is a lower ready stance, not the folded ball. Hip drop is 0.16 m, the spine leans 0.14 rad, the thigh is 0.42 and the knee −0.50, with a wider splay. FootIK still plants both soles. The logged gap stayed at 0.00 cm. The bench sit was not moved. Walk speeds were not retuned. On the tee, crouching turns him to face the sea.

The throw is a low sidearm. The arm stays near knee height through the coil, the whip, and the follow-through. Release is still phase 0.58, still along `basis.z`. The flat pebble is placed from the hand pose, thin face up, and hidden once the stone leaves. `15_throw_0.png` shows it in the right hand while that arm is back. A frame hitch no longer skips the windup: the pose advances at most 1/30 s per frame. At 60 fps and at 30 fps that cap does not change the timing.

方向, 仰角 and 力度 sit on the left of the tee, clear of the right-hand buttons and of the debug panel. Defaults are 0°, 0° and 100, which is power 1. Yaw turns the body before the release, so it is not added again inside the velocity. Elevation and power scale the existing launch: `Vector2(speed, lift).rotated(elev) * lerp(0.62, 1.0, power)`. At the defaults that is the old vector.

### Water

The splash pool no longer builds cylinder cones, annulus discs, or crumb streaks. A contact gets a low forward crown, about 0.36–0.72 m, and a handful of ballistic droplets. The sea shader's rings are soft crests that fade, not solid white discs, and a short trail joins the last contacts. The sea plane extends with a skirt, and the far water fades into the same warm horizon colour as the sky, so the old hard edge and the dark teal band above it are gone in `15_throw_1.png`. The still shows one small crown, not a foamy line you can trace across all seven skips.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v52. The heaviest view is 92,710 prims, close to the 93,000 cap, because of the sea skirt. The live crouch is 31.17 m, not 30.58 m, because the wrist sits higher. The pier fix is the overlapping deck and the mediump wood pattern; a phone has not confirmed the strobe is gone. The splash in the stills is small. `TIME_PROCESS` still jumps by half a second. The bench sit was not moved. That is the step, not the bar.
