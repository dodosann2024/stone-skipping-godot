# 海岛打水漂 · v57

Cut from v56. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. Walking and exploring stay inside 30–40° down. Aiming on the tee and watching the stone stay behind the boy, low, about 5–12° down, looking forward across the sea. Do not put the throw eye back inside the 30–40° walk clamp. The grounding core stays frozen unless a new route says otherwise: v56's full route is `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v56 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 133 ms p50 and 145 ms p95, with a max near 150 ms. The highest logged primitive count was 90,676, and one on-screen counter read about 90,876. Both are under 93,000. The sea and the ground stay on the full shader. That is the starting point, not the bar.

## Do this next

1. Read the frame on a real iPhone, with 帧时间. SwiftShader is not that phone. The right rail is placed from the live viewport (`x = viewport.x - 136`). On this machine a 390×844 page reported `HUD_VP 390 844` and the rail at x=254. An 844×390 page reported `HUD_VP 1826 844` and the rail at x=1690, because `expand` keeps the project height. A 430×932 window still reported `HUD_VP 390`. Confirm on the phone that 观景 through 帧时间 hug the right edge in portrait and in landscape.
2. Walk the pier on that phone with the left joystick: all four tee corners and back down the walkway to z=−16, standing and crouching. v56's touch drag on this machine landed inside 0.5 m of each corner and at (0.19, −16.41) portrait and (0.20, −16.31) landscape, deck `y=0.78`, with the walk camera behind him. One earlier portrait drag stopped at (0.18, −16.73), 0.73 m short, when the gesture budget ran out. The route maximum stayed 0.00. Do not retune walk speeds. Pull-back stays `y < DECK_Y - 0.55`, and it still does not apply past the sea lip.
3. The stone step stays fixed at 1/120 s. `STONE_DET` still matches at 7 skips and 30.83 m from a 1.22 m start. Live releases are inside the bands: crouch wrist y=1.31 (0.51 m above the 0.8 m deck), stand y=1.43 (0.63 m). Crouch finished at 7 skips / 31.42 m. Stand finished at 8 skips / 36.20 m. Both went seaward. Do not retune `(10.4, 0.35)` or `(11.2, 0.45)`, and do not move phase 0.58. From behind, the balance arm now reads about chest height and stays off the neck. The side 3/4 still shows that arm nearer the waist than the chest. If a phone still reads it as hanging, lift it in the pose without folding it into the chin. Do not stack the spine past 60°. Do not move the bench sit.
4. `16_rapid.png` is deep blue, about `(10, 43, 70)` in the open water above the boy. The sun column down the lane is gone. The still shows the latest rings and a small droplet cluster beside the hat. It does not show five to eight bounces you can count. The 8° eye stacks those impacts into that short band. The next water pass has to make them readable there, as separate marks, without a white sheet and without moving the camera out of 5–12°. Do not raise the glint past 0.07 and 0.045. Do not flip the sea winding. The high walk camera still shows a bright shore-foam band. That is not the throw lane.
5. Carry both sentences above into v58, unchanged, with whatever this version actually measured.
