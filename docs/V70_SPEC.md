# 海岛打水漂 · v70

Cut from v69. `docs/index.html` stays on v35. No new gameplay. Do not retune launch speeds, release phase 0.58, walk speeds, or the route soles. Do not decimate `boy_flateyes`. Do not turn VRAM compression or threads on. Heaviest `vis_prim` stays under 93,000. Chinese UI stays `missing=0`. Do not turn the runtime 2-bone solver back on.

「耐玩度要达到3A制作水准，操作细节和画面要细到离谱。新的版本做完要把这个要求放到下一个版本的要求中。直到达到这个水准。」

「打水漂的游戏制作标准我给你一个参考对象。要做到怪物猎人的游戏水准。塞尔达传说旷野之息的流畅度。」

v69 is not that game. The bar above is unchanged.

## What v69 measured, and what it did not

The throw source is CMU `124_02`, after the leg kick. Ready is frame 388, with the mocap lean-back pitched out so the chest sits over the hips. Phase 0.48 is the sidearm at frame 406. Phase 0.58 is frame 408, elbow about 153°, hand still out with the stone. Follow is frame 462. The left arm reaches seaward on the ready and the windup, then tucks beside the ribs. The crouch drops the hips 15 cm and closes the knees to about 136°. Native crouch printed 7 skips / 30.53 m. Native stand printed 8 skips / 35.53 m. `STONE_DET` stayed 7 / 30.83 m, match=1.

Web route printed `in_1cm=100.0`, `skate_max_cm=0.00`, `walk_skate_cm=0.00`. Native headless route printed the same zeros. Walk camera 35°. Throw camera `az=32.0 pitch=10.1 dist=3.03`. Glyphs `missing=0`. Native meadow `vis_prim` 83,900. Web route peak `vis_prim` 84,514.

Portrait and landscape each walked all four tee corners onto the walkway, `SEAM_DONE failed=0`. The inland walks stopped between `z=-16.53` and `z=-16.08`.

`side_arm.gd` still does not solve the arm. These stills are from this machine, not from an iPhone.

## Next gaps

The front audit looks from the sea, and the side audit looks down the throwing arm, so the whip foreshortens on both of those stills. The throw-camera release shows the arm still out with the stone. A later pass can check those three views against each other without moving phase 0.58 and without a runtime arm solver.

The throw camera and the back audit are covered by the straw hat at release. The rear zoom is mostly brim. The head still turns toward the sea through the whip. Do not square the chest back to the sea just to show the face.

The follow-through folds the chest forward. The side follow is cropped by that camera. The crouch is the stand retarget plus a 15 cm hip drop and a knee bend near 136°. The crouched ready span is about 0.42 m.

The web route frame is still about 134 ms p50 on SwiftShader. That is this machine's headless browser, not a phone measurement.

The picture is not yet Monster Hunter, and the walk is not yet Breath of the Wild. Do not add a mode, a menu, or a new throw to cover that.
