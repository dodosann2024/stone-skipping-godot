# 海岛打水漂 · v70

Cut from v69. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

v69 is not that game. The bar above is unchanged.

## What v69 measured, and what it did not

The throw source is CMU `124_02`, frames 388 to 446, after the leg kick. Phase 0.58 is source frame 410. The bake leans the trunk, drops the right shoulder, and lays the throwing hand at hip height. Native crouch printed 7 skips / 31.42 m. Native stand printed 8 skips / 35.71 m. `STONE_DET` stayed 7 / 30.83 m, match=1.

Web route printed `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Native headless route printed the same zeros. Walk camera 35°. Throw camera `az=32.0 pitch=10.1 dist=3.03`. Glyphs `missing=0`. Native meadow `vis_prim` 83,886. Web route peak `vis_prim` 84,514.

Portrait and landscape each walked all four tee corners onto the walkway, `SEAM_DONE failed=0`. The inland walks stopped between `z=-16.53` and `z=-16.13`.

`side_arm.gd` still does not solve the arm. These stills are from this machine, not from an iPhone.

## Next gaps

The side audit release shows the arm out in front, level with the dropped shoulder, stone leaving flat. The front audit looks from the sea, so that same reach points at the camera and reads as an arm behind the torso. A later pass can check the front still against the side still without moving phase 0.58 and without a runtime arm solver.

The throw camera and the back audit are covered by the straw hat at release. The rear zoom is mostly brim. The head still turns toward the sea through the whip. Do not square the chest back to the sea just to show the face.

The follow-through folds the chest forward. The result still shows that fold over the front leg. The crouch is the stand retarget plus a hip drop and a knee bend. The knees stay apart. The ready feet are about 0.25 m apart, not a wide stride.

The web route frame is still about 133 ms p50 on SwiftShader. That is this machine's headless browser, not a phone measurement.

The picture is not yet Monster Hunter, and the walk is not yet Breath of the Wild. Do not add a mode, a menu, or a new throw to cover that.
