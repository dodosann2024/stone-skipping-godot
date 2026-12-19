# 海岛打水漂 · v67

Branch `cursor/v67-mist-trail-camera-a616`, cut from main after merged v66 / PR #68. `docs/index.html` stays on v35. Trial build is `docs/game_v67/game_v67.html`. No new gameplay. Not merged.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

The first sentence stays the standing bar for play, controls and picture. The second sets the references: Monster Hunter for how specific the picture and the animation have to be, Breath of the Wild for how the walk, the stick and the camera have to feel. Both sentences go into the next version's spec, unchanged, until the game is actually there.

v67 is not that game. This pass replaces the white skip laser with a soft mist arc, keeps the thrower in the chain frame, and pulls a walkway step back onto the boards. SwiftShader at 390×844 still presents a web frame at about 133 ms p50. That is the measurement, not the bar. These stills are from this machine, not from an iPhone.

## What was measured

Same machine, SwiftShader, device pixel ratio 1. Web export keeps VRAM compression off and threads off. Walk speeds were not retuned. Launch speeds `(10.4, 0.35)` and `(11.2, 0.45)`, release phase 0.58, and the bounce coefficients were not edited. `boy_flateyes` was not decimated. The four throw clips and `_throw_frame` were not edited. `side_arm.gd` still does not call `_solve`.

`STONE_DET step=0.00833 slow=7/30.83 mid=7/30.83 fine=7/30.83 match=1`.

Glyph check: `checked chars=488 font_glyphs=488 missing=0`.

The highest native meadow `vis_prim` on the capture that wrote these stills was **83,882**. The web route peaked at **83,600**. Both are under 93,000.

Route, the full 110 m pass, from the web build, portrait 390×844:

`ROUTE_DONE m=110.0 stance=3697 in_1cm=100.0 skate_max_cm=0.00 walk_skate_cm=0.00 shin_min=1.00`

A headless native route on this same machine printed `skate_max_cm` about 0.56, and the v66 tree printed the same band. The web route is the pass that stayed at 0.00.

Walk camera on the pier passes stayed at 35°, inside 30–40°.

Pier joystick, portrait 390×844, two fresh loads: all four tee corners came inside 0.5 m (worst 0.47 m, then 0.37 m). The walkway stops were `z=-15.88` and `z=-15.73`, feet `y=0.78` and `y=0.77`. Landscape 844×390, two fresh loads: all four tee corners came inside 0.5 m (worst 0.24 m, then 0.43 m). The walkway stops were `z=-16.13` and `z=-16.29`, feet `y=0.78`. No pier sample on those four loads dropped below `y=0.77`. A later landscape shove reached `x=1.13` on the walkway and came back to `x=0.93`, `y=0.78`.

Throw camera, the posed frames: `az=32.0 pitch=10.1 dist=3.03` and the chest unprojects at `xfrac=0.40`. Pitch is inside 5–12°. `throw_cam_crouch.jpg` keeps that right-rear frame from ready through follow-through.

Presented frame on the web route: p50 median 132.93 ms. Shadow draws stay 0 on SwiftShader.

Native crouch, same speeds: 7 skips / 31.42 m. Native stand, the run that wrote these stills: 8 skips / 35.98 m. Earlier runs of the same speeds printed 36.20 m. The speeds were not edited.

## Mist arc

v66 `16_chain.png` drew a bright white line on the water between the bounce rings. The sea shader no longer joins those knots. Each bounce keeps a short wake, and the flight itself is a camera-facing ribbon in `stone_trail.gd`.

The ribbon is unshaded, ignores depth so the grazing throw eye does not bury it in the sea, and fades along its length and across its edges. Peak opacity is 0.38. The tail is thinner than the head. It is a pale mist hint, not a stroke. `screenshots/v67/16_chain.png` is skip 4. The stone unprojects at `x=0.88 y=0.45`. The boy unprojects at `x=0.10`. The concentric rings stay the bright marks. The arc between them is the faint mist.

## Chain camera

The v66 pan looked all the way onto the stone and pushed the boy off the left edge. The free-camera look now blends only 20% of the way from the held throw look toward the stone, and the skip lens opens to 70° so the portrait can hold both. The eye stays on the throw frame. The pan still starts only after `phase >= 0.58` and the first bounce.

`固定视角` still holds the ready frame and does not pan. Ready, windup, whip, release and follow-through stay on the v66 frame.

`16_rapid.png` is still the follow-through. `16_result.png` is the boy back on that frame with `弹跳 7 次 / 31.4 米 / 新纪录!`.

## Walkway feet

The old pier pull-back ignored any drop smaller than 0.55 m. A landscape step off the walkway that landed at `y=0.32` stayed there. Deck samples sit at `y=0.78`. The body now returns to the boards once it drops below `y=0.74`, and only while it is still within 1.3 m of the inset. A body still standing at deck height is not yanked, so the route skate stays 0.00 on the web pass. Walk speed was not retuned.

## Far rings

Bounces 4–7 keep a little more splash power, a slightly larger late plume, and a small extra glint, so the distant crowns stay separate marks. The rings were not grown into a sheet.

## Night moon

`screenshots/v67/night_pier.png` keeps the v66 moon: smaller than v65, crisp limb, mare inside the disc. The button reads 白天. The shader still does not read `TIME`.

`docs/index.html` was not edited.
