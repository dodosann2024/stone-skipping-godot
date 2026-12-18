# 海岛打水漂 · v48

Branch `cursor/v48-detail-polish-9af4`, cut from main `2ba71e1` (merged v47 / PR #49). `docs/index.html` stays on v35. Trial build is `docs/game_v48/game_v48.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v48 is not that game. The defects below are fixed. The references are not reached.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off.

v47 on that machine, idle on the tee: 142.02 ms, p50 129.65, 49 draws, 66,808 prims. The session sat near 133 ms p50 and 145 ms p95.

v48, one touch session (walk, run, orbit, bench sit / lie / stand, pier crouch, throw, rapid throw):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 134.19 ms | 134.19 | 143.96 | 144.20 | 48 | 66,748 |
| walk | 135.77 ms | 134.49 | 143.96 | 147.73 | 52 | 67,772 |
| orbit, finger down | 133.34 ms | 134.09 | 144.20 | 147.73 | 97 | 72,096 |
| after the orbit | 135.44 ms | 134.33 | 145.11 | 149.35 | 87 | 75,498 |
| sit | 123.99 ms | 133.38 | 145.10 | 149.35 | 77 | 74,696 |
| lie | 139.67 ms | 133.33 | 145.11 | 149.35 | 51 | 73,424 |
| walking back | 141.93 ms | 133.15 | 145.11 | 149.35 | 87 | 82,046 |
| pier, before the throw | 131.38 ms | 133.15 | 145.10 | 149.35 | 15 | 53,348 |
| throw | 126.59 ms | 133.09 | 144.57 | 149.25 | 14 | 53,496 |

The session settled at about **133 ms p50, 145 ms p95, 149 ms max**. Physics on those samples is **0.27–2.93 ms**, except one inland frame at **16.37 ms** (`TIME_PROCESS` 535 ms on that same sample). `TIME_PROCESS` on the other samples is still **220–340 ms** and is not the presented frame. Shadow draws stay **0** on SwiftShader. The floor did not move.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3994 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`. Crouch on the tee printed `CROUCH gap_cm=0.00/0.00` (both soles, three samples). Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found`. The rapid throw recorded 弹跳 4 次 · 最远 31.5 米. Screenshots are in `screenshots/v48/`.

## What changed

Standing up from the bench no longer blends from an empty animation. `play_clip` uses blend 0 when the player is stopped, and the wait no longer calls `get_animation("")`. The seven errors from v47 are gone. The body still stands and walks clear.

The pier crouch drops the hips 0.34 m and pre-bends the thighs and shins so the knees read from the rear camera. Foot IK still plants both feet. The measured sole gap on the tee is 0.00 cm. Walk and run constants were not retuned. The route is still 100% within 1 cm and walk skate is still 0.

Splash drops, discs, the column and the trail crumbs come from one pool on the game node. A throw does not allocate a mesh or a material per bounce, and it does not `queue_free` them. The second ripple (`add_ripple_aged` at -0.16) and the finger open at phase 0.58 are unchanged. Ripples are still the four shader slots.

The grass squares were flat 1 m face normals plus a `floor()` hash in the ground shader. Terrain corners now share one upward normal, and the close grain is smooth noise. The dock stays a second surface with face normals so the planks stay crisp. The sea shader was not cheapened, and `cheap` on the ground stays 0. The close grass in `11_sit.png` and `13_lie.png` is a shaded sheet, not a pixel grid. It is not blades.

Palm trunks are one tapered tube (12 rings, 16 sides) with a soft bark gradient, instead of eight overlapping banded cylinders. Fronds, coconuts and the card LOD are the same. They read round. They are not bark.

The rope coil sat on the tee. Looking inland it was the sprig on the left of the pier; looking out to sea it was the pale coil on the right. It now floats off the tee, and the mooring line stays in the water beside the boards. A deck audit printed no remaining clip through the planks.

The bench front beam sits lower and forward of the lap, and the sit plants the hips a little higher and further back. The shorts rest on the seat instead of being cut by that beam. The lie pose is the same.

The in-hand pebble was a near-white material with emission, rim and clearcoat, drawn at 2.4×. On the compatibility renderer that was the white disc. It is now a small grey-brown stone, one shared material, held in the fist. Release timing is unchanged.

`出手` sits under the debug panel, clear of the copy button and left of the action buttons. While he is lying down, `起来` moves to the lower left so it does not cover the hat. Sit and lie buttons stay where they were.

`boy_flateyes` was not decimated. VRAM compression for the web export is still off.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v47. The grass is smooth and the trunks are round, and both are still simple materials. The crouch reads and the feet stay down. That is the step, not the bar.
