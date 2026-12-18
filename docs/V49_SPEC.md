# 海岛打水漂 · v49

Cut from v48. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen: route audit 100% within 1 cm, walk skate 0.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v48 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95. Idle on the tee is 48 draws and 66,748 prims. Physics on those frames is under 3 ms, with one inland sample at 16.37 ms. The sea and the ground stay on the full shader. The grass is no longer a square grid and the palm trunks are no longer banded cylinders, and neither is Monster Hunter detail. That is the starting point, not the bar.

## Do this next

1. Read the frame on a real iPhone, with 帧时间. SwiftShader is not that phone. The idle cost that did not move is still the skinned `boy_flateyes` plus the scene. Do not decimate that mesh. Do not put the sea or the ground on the cheap path. Do not turn on VRAM compression for the web export without that phone in hand.
2. If the phone is still over 16.7 ms, time the shadow atlas and the skinning on the device before changing a shader. v48's contact shadow is still 18 m and the counter stays at 0 draws on SwiftShader. One inland sample spiked to 16.37 ms of physics and 535 ms of `TIME_PROCESS` while the rest of the session stayed under 3 ms of physics. Confirm whether that spike repeats before touching the loop.
3. The close grass is a smooth shaded sheet. It is not blades, and it will not read as a lush ground until something sits on that sheet without blowing the prim budget. The palm trunks are round and unbanded. The bark is still a gradient, not a surface.
4. The pier crouch now reads from the play camera and the soles measured 0.00 cm on the tee. Keep that. The throw follow-through, the idle weight and the camera are still short of the Breath of the Wild bar. Do not retune the walk speeds or the route to chase the feel.
5. Carry both sentences above into v50, unchanged, with whatever this version actually measured.
