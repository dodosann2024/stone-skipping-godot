# 海岛打水漂 · v51

Cut from v50. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen: route audit 100% within 1 cm, walk skate 0, crouch soles 0.00 cm on the tee.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v50 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, 149 ms max. Idle on the tee is 48 draws and 66,748 prims. The heaviest sampled view was 88,850 prims. Physics on the sampled frames stayed under about 5.2 ms. `TIME_PROCESS` still spikes once each while idle (597 ms), on the orbit (518 ms), walking inland (490 ms), going into the sit (510 ms), walking back (535 ms) and on the throw (442 ms). The v49 boot spike of 759 ms did not repeat. The sea and the ground stay on the full shader. The meadow is 306 curved clumps and 39 daisies, not a lawn. That is the starting point, not the bar.

## Do this next

1. Read the frame on a real iPhone, with 帧时间. SwiftShader is not that phone. The idle cost that did not move is still the skinned `boy_flateyes` plus the scene. Do not decimate that mesh. Do not put the sea or the ground on the cheap path. Do not turn on VRAM compression for the web export without that phone in hand.
2. The `TIME_PROCESS` spikes above are one frame each. On the v50 verification run the presented frame stayed inside 149 ms while the monitor jumped, so do not treat the monitor number as a stall until a frame delta moves with it. Do not retune the walk to chase a hitch. Leave the route alone: v50 finished `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`.
3. The close clumps in `screenshots/v50/11_sit.png` are still faceted ribbons. The lie frame reads better: curved clumps, small daisies, clover and moss in the ground shader. 88,850 prims leaves some room under 93k. Spend it on the silhouette of one clump, not on more instances. 39 flowers is a scatter, not a meadow. None of that is Monster Hunter detail.
4. The throw camera holds 38.6° and `15_throw_1.png` shows rings, droplets and a short wake, with the boy small at the bottom of the portrait. `15_throw_0.png` is the coil. Release phase and speeds were not changed. This session's rapid throw recorded 弹跳 4 次 · 最远 29.5 米, four skips. v49 recorded 31.4 m on the same speeds, because the stone still integrates on the frame delta. Do not retune the speeds to chase 31.4. Do not retune the walk. Keep the crouch soles at 0.00 cm. A closer throw frame that still holds 30–40° and still shows the skips is the next camera pass.
5. The bench sit in `screenshots/v50/11_sit.png` puts the calves in front of the front rail and the sandals on the grass. A zoom of the rail is wood. A raw pixel pass still finds a few saturated highlights where the calves cross, so do not call it one-pixel-clean and do not move the plant unless a device shot shows the rail cutting the leg. A lie from that sit still plays.
6. Carry both sentences above into v52, unchanged, with whatever this version actually measured.
