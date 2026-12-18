# 海岛打水漂 · v48

Cut from v47. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. The play camera stays inside 30–40° down. The grounding core stays frozen: route audit 100% within 1 cm, walk skate 0.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v47 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with the same 49 draws and 66,808 prims on the idle dock as v46. Physics on those frames is under 2 ms. The sea shader compiles and stays on the full path next to the boy. That is the starting point, not the bar.

## Do this next

1. Read the frame on a real iPhone, with 帧时间. SwiftShader is not that phone. The idle cost that did not move is the skinned `boy_flateyes` plus the scene, not a GDScript loop. Do not decimate that mesh. Do not put the sea or the ground on the cheap path. Do not turn on VRAM compression for the web export without that phone in hand.
2. If the phone is still over 16.7 ms, time the shadow atlas and the skinning on the device before changing a shader. v47's contact shadow is 18 m and the counter stays at 0 draws on SwiftShader even while the blob is on the planks.
3. Make the crouch readable from the play camera without lifting or sinking the feet. v47 drops the hips about 13 cm and leans the spine, and from behind it still looks like a stand. The route does not cover the crouch, so check the feet on the tee after the pose is stronger.
4. Stop the empty animation play. Standing up from the bench prints `Animation not found: ""` seven times. The body does stand clear; the message should not be there.
5. Keep the throw's second ripple and the early finger open, and stop building a new splash instance per drop. The presented frame stayed near 130 ms through a throw. The process monitor still jumps past 300 ms and is not the presented frame, but the allocation is the hitch left to remove.
6. Carry both sentences above into v49, unchanged, with whatever this version actually measured.
