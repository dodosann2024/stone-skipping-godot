# 海岛打水漂 · v50

Cut from v49. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen: route audit 100% within 1 cm, walk skate 0, crouch soles 0.00 cm on the tee.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v49 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 134 ms p50 and 145 ms p95, 150 ms max. Idle on the tee is 48 draws and 66,748 prims. The heaviest sampled view, walking back from the bench, was 92,218 prims. Physics on the sampled frames stayed under about 3 ms. One inland frame between samples reached 12.77 ms, and the boot window peaked at 8.21 ms. The v48 16.37 ms sample did not repeat. `TIME_PROCESS` still spikes once each at boot (759 ms), on the orbit (732 ms), going into the sit (673 ms), walking back (534 ms) and on the throw (525 ms). The sea and the ground stay on the full shader. The meadow is tufts, not a lawn, and the bark is a shader, not a surface. That is the starting point, not the bar.

## Do this next

1. Read the frame on a real iPhone, with 帧时间. SwiftShader is not that phone. The idle cost that did not move is still the skinned `boy_flateyes` plus the scene. Do not decimate that mesh. Do not put the sea or the ground on the cheap path. Do not turn on VRAM compression for the web export without that phone in hand.
2. The `TIME_PROCESS` spikes above are one frame each, not a sustained inland cost, and they survived moving the grass, bark and splash compiles to boot. Find the one that is still a shader variant or an allocation, and only then touch the loop. Do not retune the walk to chase a hitch. Leave the route alone: v49 finished `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`.
3. The meadow is 1,157 tufts and 78 flowers, two MultiMesh draws, with the sheet still showing between them. 92,218 prims on the walk back is under 93k and has almost no room. Do not add tufts until something else gets cheaper. The palm rings read up close and are still one tube. The pier grain and the shore caustic are a first pass. None of that is Monster Hunter detail.
4. The throw coils, follows through, and the head can track the stone. Idle breathes and glances. The camera eases the throw frame and the re-center. Release phase and speeds were not changed, and the rapid throw recorded 弹跳 4 次 · 最远 31.4 米. It is not Breath of the Wild. Do not retune the walk speeds. Keep the crouch soles at 0.00 cm.
5. The bench sit in `screenshots/v49/11_sit.png` puts the calves in front of the front rail and the sandals on the grass. Look at that frame before moving the plant again. A lie from that sit still plays.
6. Carry both sentences above into v51, unchanged, with whatever this version actually measured.
