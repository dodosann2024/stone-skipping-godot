# 海岛打水漂 · v51

Branch `cursor/v51-skip-feel-ebc0`, cut from main `c0808dd` (merged v50 / PR #52). `docs/index.html` stays on v35. Trial build is `docs/game_v51/game_v51.html`. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen. Not merged.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v51 is not that game. The stone's step is now the same at 7.5 Hz and at 120 Hz, the throw frame holds, and the meadow gained a curve and a second flower color. The references did not.

## What was measured

Same machine, SwiftShader, 390×844, device pixel ratio 1. SwiftShader is not an iPhone. Web export keeps VRAM compression off. The sea and the ground stay on `cheap=0`.

v50 on that machine, one touch session: about 133 ms p50, 145 ms p95, 149 ms max. Idle on the tee was 48 draws and 66,748 prims. The heaviest view was 88,850 prims. The rapid throw recorded 弹跳 4 次 · 最远 29.5 米, and an earlier session on the same speeds had recorded 31.4 m, because the stone stepped on the frame delta.

v51, one touch session (walk, run, orbit, shore stop, bench sit / lie / stand, pier crouch, throw, rapid throw, then two more crouch throws):

| moment | frame | p50 | p95 | max | draws | prims |
| --- | --- | --- | --- | --- | --- | --- |
| idle on the tee | 136.51 ms | 133.27 | 136.70 | 137.72 | 48 | 66,748 |
| walk | 130.34 ms | 133.27 | 144.48 | 146.92 | 53 | 67,836 |
| orbit, finger down | 137.56 ms | 133.20 | 144.63 | 146.92 | 98 | 80,034 |
| after the orbit | 133.25 ms | 133.31 | 144.48 | 146.92 | 92 | 81,562 |
| toward the meadow, heaviest | 140.11 ms | 133.27 | 144.79 | 147.18 | 58 | 90,790 |
| lie | 129.18 ms | 133.40 | 144.63 | 148.16 | 58 | 81,700 |
| walking back | 135.36 ms | 133.38 | 144.63 | 148.88 | 92 | 87,596 |
| pier, before the throw | 122.46 ms | 133.38 | 143.85 | 148.88 | 15 | 53,348 |
| throw | 125.03 ms | 133.19 | 143.83 | 148.88 | 9 | 53,168 |

The session settled at about **133 ms p50, 144 ms p95, 149 ms max**. Idle on the tee is still **48 draws and 66,748 prims**. The heaviest sampled view was **90,790 prims**, under 93,000. Shadow draws stay **0** on SwiftShader.

Sampled physics on this run peaked at **5.95 ms**. An earlier session of the same integrator, before the last camera pass, printed **14.26 ms** once on a walk-back frame. Neither number is a reason to retune the walk. `TIME_PROCESS` still jumps while the presented frame does not: **926 ms** on the throw (the frame deltas in that burst were 140, 137, 130, and one 48 ms), **769 ms** going into the lie, **727 ms** on the orbit. The presented-frame max on the session is 149 ms.

The web route (`?debug=1&route=1`) finished `ROUTE_DONE m=110.0 stance=3979 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`. Crouch on the tee printed `CROUCH gap_cm=0.00/0.00` and the samples kept in the log stayed on `0.00`. Glyph check: `chars=488 missing=0`. Touch audit `FAILS 0`. The log has no `Animation not found`. The throw camera printed `THROW_PITCH deg=32.4`. Screenshots are in `screenshots/v51/`.

The stone self-check, printed at startup, is `STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`. That is one nominal crouch launch (height 1.22 m, speed 10.4, lift 0.35) integrated at 1/120 s, at 1/60 s, and at 0.133 s. Four live crouch throws in the touch session each printed `STONE skips=7 dist=30.58`. The banner read 弹跳 7 次 · 30.6 米. The first contact of those throws was about `x=-0.1 z=-21.2`. The tee marker is `z=-27.48`, so the stone traveled inland along the pier, not out into the open sea in front of the lens. A stand throw was not part of this session. The release phase is still 0.58 and the launch speeds were not edited.

## What changed

Stone flight and the water bounce now share one fixed step, `1/120` s, at most 24 steps a frame, with the leftover time kept and only a backlog above 0.50 s clipped. Replaying the v50 bounce on that step does not land in the 30 m band: it locks 12 short hops at about 25 m. The water response was changed so the fixed step sits in the band the variable step used to hit only on a slow frame. `BOUNCE_KEEP` is 0.32 (was 0.38), `BOUNCE_POP` is 1.50 (was 0.45), `BOUNCE_DRAG` is 0.88 (was 0.90), `INC_MAX` is 0.56 (was 0.62). `FLAT_MIN` stays 2.4. The higher pop is a real change in the hop, about a hand's width instead of a skim, and it is why a 120 Hz step can travel ~31 m instead of dying in short hops. Crouch speed 10.4 and lift 0.35, stand speed 11.2 and lift 0.45, and release phase 0.58 were not edited.

The throw camera eases into a closer pose and stays there until the stone is gone, then eases back. v50 cleared the frame when the arm animation finished, which is why `15_throw_1.png` had already snapped. This run's `16_rapid.png` is still that closer frame, with the boy large enough to read the hat, the face, the red shirt and the shorts, low in the portrait. Pitch on the run was **32.4°**. It is not a shot of the open sea with the bounces across the upper two-thirds. The stone is inland of the tee, and the water at the top of the frame does not carry a readable ring. Splash droplets are whiter, the foam rings grow a little faster, and the sea shader's skip ring is a thicker white edge with a short glint. Those are in the water the stone actually touches.

The meadow is still two `MultiMeshInstance3D` draws. **306** grass clumps and **39** flowers, **8,124** triangles, up from v50's 6,288 because each blade is four segments instead of three. The blade narrows toward the tip, bows, and droops, and the lighting is wrapped instead of a flat lambert. Up close it is still a stylized clump, not Breath of the Wild foliage. About half the flowers take a warm instance color on the same mesh, so some read as cream-yellow buttercups and the rest stay white daisies. That is not a new draw. The ground shader darkens a wet band where the sand meets the sea and runs a soft foam wash along that lip. The pier shots do not show that lip.

The sit still plants the hips at bench-local `(0, 0.50, 0.24)`. The calf swing is 0.48 and the thigh pitch is −0.26, only while seated. In `11_sit.png` the calves hang in front of the front rail and the sandals meet the grass. This is not claimed as a one-pixel-clean frame. Walk and run constants were not retuned.

Skip audio is eight prebuilt streams: a lower sink, then a short plip whose pitch steps up with the skip, plus a little noise. Footsteps keep the old sand, grass, wood and water clips, and add a second layer so the plank is a short tick, the grass a softer thump, and the sand grainier. `prime()` still plays every one of them once at −80 dB after the ocean starts. No listening test was done on this machine. The cost is CPU, not GPU.

`boy_flateyes` was not decimated. VRAM compression for the web export is still off. Nothing is hollowed.

## What this is not

Not 60 fps. Not an iPhone measurement. Not Monster Hunter. Not Breath of the Wild. The presented frame on SwiftShader is the same band as v50. The grass is a curved clump, not a soft meadow. The throw frame holds and the boy is readable, and the skips are 7 and 30.58 m every time this session threw, but they travel inland along the pier. The open sea in the upper frame is not the water the stone is hitting. `TIME_PROCESS` still jumps by most of a second. That is the step, not the bar.
