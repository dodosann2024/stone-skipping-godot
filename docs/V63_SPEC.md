# 海岛打水漂 · v63

Cut from v62. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`.

“耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。”

“打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。”

v62 is not that game. The bar above is unchanged.

## What v62 measured, and what it did not

SwiftShader, 390×844, this machine: p50 about 133 ms, p95 about 145 ms, max 149.21 ms. Highest `vis_prim` 87,414. Route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Crouch 7 skips / 30.83 m on the web build, stand 8 skips / 35.53 m native. Glyphs `missing=0`.

The throw was rebuilt from the sidearm chain and checked on stills: bent elbow at the hip, low release, arm in front of the vest, back heel up. Those stills are not an iPhone. v60 was rejected on a phone after the stills had looked acceptable. v63 starts by playing this throw on a phone.

If the phone still says the motion is strange, change the curves in `rebuild/character/side_arm.gd` from the v62 keyframes. Do not put the hand back on the v61 circle (`theta` through +70°, reach stuck near 0.86, arm through the vest). The side row of `screenshots/v62/zoom_crouch.jpg` is the view that shows the bend. From dead behind, the follow-through sits on the chest silhouette because the hand is in front of the vest, not because the arm is inside it.

If the phone accepts the chain, leave the curves alone and spend the pass on whatever the phone still shows as cheap: the hat through the whip, the held stone from behind, the night pier (the lantern is lit, the camera still looks along the planks), or the frame time. Do not add a mode, a menu, or a new throw.

Walk camera stays 30–40° down. Throw camera stays behind the back, 5–12° down. The result pill and the phase pills stay where v61 put them.
