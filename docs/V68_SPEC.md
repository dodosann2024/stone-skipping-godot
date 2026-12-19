# 海岛打水漂 · v68

Cut from v67. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

v67 is not that game. The bar above is unchanged.

## What v67 measured, and what it did not

SwiftShader, 390×844, this machine: web route p50 median 132.93 ms. Highest web `vis_prim` 83,600. Meadow frame 83,882. Route `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Walk camera on the pier passes 35°. Throw camera 32° on the true right, 3.03 m, 10.1° down, chest at 40% of the portrait. Native crouch 7 skips / 31.42 m. Native stand on the shipped stills 8 skips / 35.98 m. An earlier run of the same speeds printed 36.20 m. The web determinism line is still 7 / 30.83 m. Glyphs `missing=0`.

The throw is still `throw_crouch`, `throw_crouch_ready`, `throw_stand` and `throw_stand_ready` on the `AnimationPlayer`, 60 keys a second, 1.40 s. `side_arm.gd` only times the clip. The right-rear eye is `Vector3(-fwd.z, 0, fwd.x)`. Do not put it back on `Vector3(fwd.z, 0, -fwd.x)`. Do not start the stone pan before the first bounce, and do not move the throw eye off the tee to chase the stone.

Portrait and landscape pier corners came inside 0.5 m on two loads each. Walkway stops stayed inside 0.5 m of `z=-16`, feet `y=0.77`–`0.78`. A headless native route on this machine still printed a skate around 0.56 cm, and v66 did the same here. The web route is the 0.00 pass. Do not retune walk speed to hide a skate.

`16_chain.png` keeps the boy at about 10% of the portrait width and the skip-4 stone at `x=0.88`. The flight mark is a faint mist arc, peak opacity 0.38, not a white laser. The far crowns are still small near the horizon. Do not grow those rings back into a white sheet, and do not pan before the first bounce. The boy at 10% is the near edge of the 10–18% hold. If a later still crops the hat, ease the pan, do not move the throw eye.

The night moon is the v66 disc, with a crisp limb and mare. The shader still does not read `TIME`. The stars do not twinkle. If a phone wants motion in them, it has to be done without rebuilding the radiance cubemap every frame.

The web frame is still about 133 ms. That is the gap. The debug overlay still prints `v63`. Leave it unless a phone is confused by it. The next pass should spend itself on frame time, on the far skip marks that still flatten near the horizon, and on whatever the phone still shows as cheap: the hat through the whip, the far water, the feet. Do not add a mode, a menu, or a new throw.
