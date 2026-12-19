# 海岛打水漂 · v62

Cut from v61. `docs/index.html` stays on v35 until a version is chosen for it. No new gameplay. Walking and exploring stay inside 30–40° down. Aiming on the tee and watching the stone stay behind the boy, low, about 5–12° down, looking forward across the sea. Do not put the throw eye back inside the 30–40° walk clamp. The grounding core stays frozen unless a new route says otherwise: v61's full route is `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v61 did not reach either reference. SwiftShader at 390×844 still presents a frame in about 129–134 ms p50 and 144 ms p95, with a max of 149.74 ms. The highest logged primitive count on this build was 88,384. The meadow camera peaked at 83,674. Both are under 93,000. The sea and the ground stay on the full shader. That is the starting point, not the bar. The throw was judged from SwiftShader stills on this machine. It has not been read on the iPhone that reported the old motion.

## Do this next

1. Read the throw on a real iPhone, standing and crouched: ready, the backward load, the whip, the release, and the follow-through. v61's stills are in `screenshots/v61/pose_*`. The hat counter-roll uses the Mixamo lateral axis (bone +Z), not bone +Z as a face. Crouch release went from −34.7° to −10.1°. Stand release went from −23.4° to −5.0°. If the phone still reads the brim as rolled, finish the last 15–25% on that same axis. Do not retune the arm sweep, the 0.082 m load, the 0.103 m surge, or phase 0.58.
2. The rear throw still of the whip still shows the flat stone just past the fist. The side still holds it in the fingers, 0.053 m from the hand bone. If the phone reads a lag, pull that palm offset in without moving the release origin off the grip. The stone step stays fixed at 1/120 s. `STONE_DET` still matches at 7 skips and 30.83 m. Live releases: crouch 7 skips / 31.42 m, stand 8 skips / 35.98 m. Do not retune `(10.4, 0.35)` or `(11.2, 0.45)`. The crouched release knee stays 0.134 m.
3. The horizon mist is real and it stays off the 0–70 m lane, but the 8° throw frame only gives it a few pixels. A throw-eye sample put the lip at about 150–175 m. If the phone still reads a hard navy line, lengthen the blend inside 88–175 m without whitening the skip lane and without a new mesh. Do not raise the glint past 0.07 and 0.045. Keep the far skip marks separate without standing a ring up.
4. Read the frame on that phone, with 帧时间. SwiftShader is not that phone. The right rail is placed from the live viewport (`x = viewport.x - 136`). On this machine a 390×844 page reported `HUD_VP 390 844` and the rail at x=254. An 844×390 page reported `HUD_VP 1826 844` and the rail at x=1690. A 430×932 window still reported `HUD_VP 390 845`.
5. Walk the pier on that phone with the left joystick: all four tee corners and back down the walkway to z=−16, standing and crouching. v61's touch drag landed inside 0.5 m of each corner in portrait and in landscape. Both walkway stops were `(0.19, −16.35)`, 0.35 m from z=−16. Deck `y=0.78`, skate 0.00, walk camera at 35°. Do not retune walk speeds.
6. `night_pier.png` shows the lantern lit, but the debug panel covers the post and the camera looks up the walkway, so the amber pool on the planks and the moonlit sea are easy to miss. Frame the lamp and the sea together on the phone, and only then raise the lantern energy if the pool is still dark. Night p50 was 132.98 ms. Do not add a shadow on that light.
7. Phase pills are 36 px at y=66. The result pill stayed `(172, 68, 84×92)`. Keep that clearance. Carry both sentences above into v63, unchanged, with whatever this version actually measured.
