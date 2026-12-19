/**
 * v61 touch audit at 390×844, SwiftShader.
 * Walk/run, stick, orbit and return, occlusion console, bench sit/lie/stand,
 * pier corners, crouch/throw/rapid throw. Throw pitch is 5–12°.
 *
 *   node dev/v61_touch.mjs [probe|full|route|frame|corners]
 */
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");
const MODE = process.argv[2] || "full";
const LAND = MODE === "land";
const W = LAND ? 844 : 390;
const H = LAND ? 390 : 844;

function contentType(p) {
  if (p.endsWith(".html")) return "text/html";
  if (p.endsWith(".js")) return "application/javascript";
  if (p.endsWith(".wasm")) return "application/wasm";
  if (p.endsWith(".pck")) return "application/octet-stream";
  if (p.endsWith(".png")) return "image/png";
  return "application/octet-stream";
}

function startStatic(dir, port) {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      let urlPath = decodeURIComponent((req.url || "/").split("?")[0]);
      if (urlPath === "/") urlPath = "/index.html";
      const file = path.join(dir, urlPath);
      if (!file.startsWith(dir) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
        res.writeHead(404);
        res.end("not found");
        return;
      }
      res.writeHead(200, {
        "Content-Type": contentType(file),
        "Cache-Control": "no-store",
        "Cross-Origin-Opener-Policy": "same-origin",
        "Cross-Origin-Embedder-Policy": "require-corp",
      });
      fs.createReadStream(file).pipe(res);
    });
    server.listen(port, "127.0.0.1", () => resolve(server));
  });
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function launch() {
  const puppeteer = await import("puppeteer-core");
  const browser = await puppeteer.default.launch({
    executablePath: process.env.CHROME_PATH || "/usr/local/bin/google-chrome",
    headless: "new",
    args: [
      `--window-size=${W},${H}`,
      "--no-sandbox",
      "--disable-dev-shm-usage",
      "--enable-webgl",
      "--ignore-gpu-blocklist",
      "--use-gl=angle",
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
    ],
  });
  return browser;
}

async function openGame(browser, port, html, query) {
  const page = await browser.newPage();
  const lines = [];
  page.on("console", (msg) => {
    const t = msg.text();
    lines.push(t);
    if (t.includes("ERROR") || t.includes("SHADER") || t.includes("ROUTE_") || t.includes("FAIL") || t.includes("PROFILE") || t.includes("SIT_") || t.includes("MARK") || t.includes("CROUCH") || t.includes("PIER_CLIP") || t.includes("PIER_FEET") || t.includes("SPIKE") || t.includes("MEADOW") || t.includes("Animation") || t.includes("STONE") || t.includes("THROW_PITCH") || t.includes("CAM_PITCH") || t.includes("SKIP ") || t.includes("RELEASE ") || t.includes("THROW_FACE") || t.includes("ARM_WIND") || t.includes("PEBBLE") || t.includes("AIM_PANEL") || t.includes("AIM_GUIDE") || t.includes("AIM_RECT") || t.includes("SUN_DIR") || t.includes("HUD_VP") || t.includes("HUD_BTN") || t.includes("HINT_FIT") || t.includes("SHADER") || t.includes("GALLERY") || t.includes("BALANCE") || t.includes("BANNER_RECT") || t.includes("POSE ") || t.includes("PLANTED") || t.includes("HEAD_ROLL")) {
      console.log("CON", t.slice(0, 240));
    }
  });
  page.on("pageerror", (err) => {
    lines.push("PAGEERROR " + err.message);
    console.log("PAGEERROR", err.message);
  });
  await page.setViewport({ width: W, height: H, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
  const url = `http://127.0.0.1:${port}/${html}?${query}`;
  console.log("OPEN", url);
  await page.goto(url, { waitUntil: "domcontentloaded", timeout: 180000 });
  await page.waitForSelector("canvas", { timeout: 180000 });
  const client = await page.createCDPSession();
  await client.send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
  return { page, client, lines };
}

async function tap(client, x, y) {
  await client.send("Input.dispatchTouchEvent", {
    type: "touchStart",
    touchPoints: [{ x, y, id: 1 }],
  });
  await sleep(40);
  await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

async function drag(client, x0, y0, x1, y1, steps, holdMs, mid) {
  await client.send("Input.dispatchTouchEvent", {
    type: "touchStart",
    touchPoints: [{ x: x0, y: y0, id: 3 }],
  });
  for (let i = 1; i <= steps; i++) {
    const t = i / steps;
    await client.send("Input.dispatchTouchEvent", {
      type: "touchMove",
      touchPoints: [{ x: x0 + (x1 - x0) * t, y: y0 + (y1 - y0) * t, id: 3 }],
    });
    await sleep(30);
    if (mid && i === Math.ceil(steps / 2)) await mid();
  }
  if (holdMs > 0) await sleep(holdMs);
  await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

async function seek(page, lines, x, z, tol = 1.7) {
  const from = lines.length;
  await page.evaluate((gx, gz) => {
    window.__gx = gx;
    window.__gz = gz;
  }, x, z);
  const start = Date.now();
  while (Date.now() - start < 90000) {
    const recent = lines.slice(from).reverse().find((l) => l.includes("NAV "));
    if (recent) {
      const m = recent.match(/NAV ([-\d.]+) ([-\d.]+)/);
      if (m) {
        const dx = parseFloat(m[1]) - x;
        const dz = parseFloat(m[2]) - z;
        if (Math.hypot(dx, dz) < tol) break;
      }
    }
    await sleep(400);
  }
  await page.evaluate(() => {
    window.__gx = null;
    window.__gz = null;
  });
  await sleep(600);
}

const PIER_CORNERS = [
  ["sea_left", -2.72, -29.78],
  ["sea_right", 2.72, -29.78],
  ["in_right", 2.72, -26.78],
  ["in_left", -2.72, -26.78],
];

function navPoints(lines, from) {
  const pts = [];
  for (const l of lines.slice(from)) {
    const m = l.match(/NAV ([-\d.]+) ([-\d.]+)/);
    if (m) pts.push({ x: parseFloat(m[1]), z: parseFloat(m[2]) });
  }
  return pts;
}

async function pierCorners(page, lines, shotFile) {
  const from = lines.length;
  const reached = [];
  for (const [name, x, z] of PIER_CORNERS) {
    const mark = lines.length;
    await seek(page, lines, x, z, 0.55);
    const pts = navPoints(lines, mark);
    const last = pts.length ? pts[pts.length - 1] : null;
    const dist = last ? Math.hypot(last.x - x, last.z - z) : 99;
    reached.push(`${name}:${dist < 0.6 ? "ok" : "MISS"} d=${dist.toFixed(2)}`);
    if (name === "sea_right" && shotFile) await shot(page, shotFile);
  }
  const pts = navPoints(lines, from);
  let jump = 0;
  let off = 0;
  for (let i = 1; i < pts.length; i++) {
    const d = Math.hypot(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z);
    if (d > 4.0) jump += 1;
    if (Math.abs(pts[i].x) > 3.35 || pts[i].z < -30.35 || pts[i].z > -26.15) off += 1;
  }
  const feet = lines.slice(from).filter((l) => l.includes("PIER_FEET"));
  let plantedBad = feet.length === 0;
  let skateBad = false;
  let settled = 0;
  for (const l of feet) {
    const m = l.match(/gap=([-\d.]+)\/([-\d.]+) skate=([-\d.]+)/);
    if (!m) continue;
    const g0 = Math.abs(parseFloat(m[1]));
    const g1 = Math.abs(parseFloat(m[2]));
    // The stride lifts one sole. The planted sole stays on the plank.
    if (Math.min(g0, g1) > 1) plantedBad = true;
    if (g0 <= 1 && g1 <= 1) settled += 1;
    if (Math.abs(parseFloat(m[3])) > 0.05) skateBad = true;
  }
  const gapBad = plantedBad || settled < 1;
  const miss = reached.some((r) => r.includes("MISS"));
  const bad = miss || jump > 0 || off > 0 || gapBad || skateBad;
  console.log(
    "PIER_CORNERS",
    reached.join(" "),
    `jump=${jump} off=${off} feet=${feet.length} plantedBad=${plantedBad ? 1 : 0} settled=${settled} skateBad=${skateBad ? 1 : 0}`,
  );
  if (bad) console.log("PIER_CORNERS_BAD");
  return bad;
}

async function seekDuring(page, lines, x, z, whenZ, file) {
  const from = lines.length;
  let shotDone = false;
  await page.evaluate((gx, gz) => {
    window.__gx = gx;
    window.__gz = gz;
  }, x, z);
  const start = Date.now();
  while (Date.now() - start < 90000) {
    const recent = lines.slice(from).reverse().find((l) => l.includes("NAV "));
    if (recent) {
      const m = recent.match(/NAV ([-\d.]+) ([-\d.]+)/);
      if (m) {
        const px = parseFloat(m[1]);
        const pz = parseFloat(m[2]);
        if (!shotDone && whenZ(pz)) {
          shotDone = true;
          await shot(page, file);
        }
        if (Math.hypot(px - x, pz - z) < 1.7) break;
      }
    }
    await sleep(200);
  }
  await page.evaluate(() => {
    window.__gx = null;
    window.__gz = null;
  });
  await sleep(500);
  if (!shotDone && file) await shot(page, file);
}

function lastNav(lines) {
  for (let i = lines.length - 1; i >= 0; i--) {
    const m = lines[i].match(/NAV ([-\d.]+) ([-\d.]+) ([-\d.]+) ([-\d.]+)/);
    if (m) {
      return {
        x: parseFloat(m[1]),
        z: parseFloat(m[2]),
        fx: parseFloat(m[3]),
        fz: parseFloat(m[4]),
      };
    }
  }
  return null;
}

function viewMap(lines) {
  let gw = W;
  let gh = H;
  for (let i = lines.length - 1; i >= 0; i--) {
    const m = lines[i].match(/HUD_VP ([-\d.]+) ([-\d.]+)/);
    if (m) {
      gw = parseFloat(m[1]);
      gh = parseFloat(m[2]);
      break;
    }
  }
  return { ox: (54 * W) / gw, oy: ((gh - 90) * H) / gh, reach: (64 * W) / gw };
}

async function stickTo(page, client, lines, x, z, _viewH) {
  const joy = viewMap(lines);
  const start = Date.now();
  const nav0 = lastNav(lines);
  const dist0 = nav0 ? Math.hypot(nav0.x - x, nav0.z - z) : 8;
  const budget = Math.max(36000, 10000 + Math.min(dist0, 14) * 2800);
  let ok = false;
  // One finger direction per gesture. The game latches that direction, so
  // sliding the finger every frame fights the latch and walks in circles.
  // Near a lip the pulse is short, so a full run does not carry him off.
  while (Date.now() - start < budget) {
    const nav = lastNav(lines);
    const dist = nav ? Math.hypot(nav.x - x, nav.z - z) : 8;
    if (nav && dist < 0.48) {
      ok = true;
      break;
    }
    let sx = 0;
    let sy = -1;
    if (nav) {
      const dx = x - nav.x;
      const dz = z - nav.z;
      const len = Math.hypot(dx, dz) || 1;
      const wx = dx / len;
      const wz = dz / len;
      const rx = -nav.fz;
      const rz = nav.fx;
      sx = wx * rx + wz * rz;
      sy = -(wx * nav.fx + wz * nav.fz);
      console.log("STICK_AT", nav.x.toFixed(2), nav.z.toFixed(2), "fwd", nav.fx.toFixed(2), nav.fz.toFixed(2), "d", dist.toFixed(2));
    }
    const mag = Math.hypot(sx, sy) || 1;
    sx /= mag;
    sy /= mag;
    let power = 1;
    let hold = 1100;
    if (dist < 0.95) {
      power = 0.42;
      hold = 280;
    } else if (dist < 2.2) {
      power = 0.78;
      hold = 640;
    } else if (dist < 6) {
      power = 0.92;
      hold = 780;
    }
    await client.send("Input.dispatchTouchEvent", {
      type: "touchStart",
      touchPoints: [{ x: joy.ox, y: joy.oy, id: 7 }],
    });
    await sleep(70);
    await client.send("Input.dispatchTouchEvent", {
      type: "touchMove",
      touchPoints: [{ x: joy.ox + sx * joy.reach * power, y: joy.oy + sy * joy.reach * power, id: 7 }],
    });
    await sleep(hold);
    await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await sleep(180);
    // NAV is printed every few frames. Steering on the pre-gesture line
    // walks the correction the wrong way and he hunts the lip.
    const navMark = lines.length;
    const navWait = Date.now();
    while (Date.now() - navWait < 1400) {
      let fresh = false;
      for (let i = lines.length - 1; i >= navMark; i--) {
        if (lines[i].includes("NAV ")) {
          fresh = true;
          break;
        }
      }
      if (fresh) break;
      await sleep(40);
    }
  }
  const end = lastNav(lines);
  const endD = end ? Math.hypot(end.x - x, end.z - z) : 99;
  if (endD < 0.48) ok = true;
  if (end) console.log("STICK_END", end.x.toFixed(2), end.z.toFixed(2), "d", endD.toFixed(2));
  return ok;
}

async function holdStick(client, x, y, ms) {
  await client.send("Input.dispatchTouchEvent", {
    type: "touchStart",
    touchPoints: [{ x: 54, y: 754, id: 4 }],
  });
  await sleep(40);
  await client.send("Input.dispatchTouchEvent", {
    type: "touchMove",
    touchPoints: [{ x, y, id: 4 }],
  });
  await sleep(ms);
  await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

function profiles(lines) {
  return lines.filter((l) => l.includes("PROFILE "));
}

function fails(lines) {
  return lines.filter(
    (l) => /FAIL|SHADER ERROR|Parse Error|Animation not found/.test(l) && !l.includes("FAILS"),
  );
}

async function shot(page, file) {
  await page.screenshot({ path: file, type: "png" });
  console.log("SHOT", file);
}

async function waitBoot(page, lines, ms) {
  const start = Date.now();
  while (Date.now() - start < ms) {
    if (lines.some((l) => l.includes("BOY_CLIPS") || l.includes("Godot Engine"))) {
      // Engine is up. The start gate is still on screen until the tap.
      if (lines.some((l) => l.includes("BOY_CLIPS"))) return;
    }
    await sleep(250);
  }
}

async function probe(page, client, lines, outDir, tag) {
  fs.mkdirSync(outDir, { recursive: true });
  await waitBoot(page, lines, 90000);
  await shot(page, path.join(outDir, `${tag}_00_load.png`));
  await tap(client, 195, 420);
  await sleep(2500);
  await shot(page, path.join(outDir, `${tag}_02_idle.png`));
  await holdStick(client, 54, 714, 2200);
  await shot(page, path.join(outDir, `${tag}_03_walk.png`));
  await sleep(400);
  await holdStick(client, 54, 684, 1800);
  await shot(page, path.join(outDir, `${tag}_04_run.png`));
  const prof = profiles(lines);
  console.log("PROBE", tag, "profiles", prof.length);
  prof.slice(-4).forEach((l) => console.log(l));
  return prof;
}

async function full(page, client, lines, outDir) {
  fs.mkdirSync(outDir, { recursive: true });
  await waitBoot(page, lines, 90000);
  await shot(page, path.join(outDir, "00_load.png"));
  await tap(client, 195, 420);
  await sleep(2000);
  await shot(page, path.join(outDir, "01_start.png"));
  await sleep(1500);
  await shot(page, path.join(outDir, "02_idle.png"));
  const aimAtIdle = lastAim(lines);
  const guideAtIdle = lastGuide(lines);
  console.log("AIM_IDLE", aimAtIdle, guideAtIdle);

  // The tee eye looks out to sea, so a screen-up stick would walk off the end.
  // Seek inland (camera-relative audit stick), then a real full-deflection run
  // once the walk camera is behind him.
  await seekDuring(page, lines, 0.12, -15.5, (z) => z > -23.5, path.join(outDir, "03_walk.png"));
  await sleep(800);
  await holdStick(client, 54, 684, 1000);
  await shot(page, path.join(outDir, "04_run.png"));
  await sleep(900);
  await shot(page, path.join(outDir, "05_recenter.png"));

  // Orbit across the open dock, shot while the finger is down, then the return.
  await drag(client, 160, 480, 30, 430, 16, 250, async () => {
    await shot(page, path.join(outDir, "09_orbit.png"));
  });
  await sleep(1800);
  await shot(page, path.join(outDir, "09b_return.png"));

  // Stay on the planks. The shore palms stand just off the mouth, so this
  // stop frames the bark without walking into a trunk.
  await seek(page, lines, 0.15, -15.2);
  await sleep(500);
  await shot(page, path.join(outDir, "06_palm.png"));
  // The bench is off the pier's centerline. A single diagonal leaves the
  // planks and stops in the palms at the shore mouth. Walk the pier first.
  await seek(page, lines, 0.2, -6.0);
  await seek(page, lines, 0.4, 0.6);
  await seek(page, lines, 3.2, 2.2);
  await shot(page, path.join(outDir, "10_inland.png"));
  await tap(client, 312, 362);
  const sitStart = Date.now();
  while (Date.now() - sitStart < 12000 && !lines.some((l) => l.includes("SIT_READY"))) {
    await sleep(200);
  }
  await sleep(1200);
  await shot(page, path.join(outDir, "11_sit.png"));
  await tap(client, 312, 414);
  await sleep(2500);
  await shot(page, path.join(outDir, "13_lie.png"));
  await tap(client, 78, 806);
  await sleep(9000);
  await shot(page, path.join(outDir, "12_up.png"));

  // Back down the middle. A straight line from the bench clips the hut.
  await seek(page, lines, 0.2, -6.0);
  await seek(page, lines, 0.15, -27.48, 0.45);
  await sleep(400);
  await shot(page, path.join(outDir, "14_pier.png"));
  const cornerBad = await pierCorners(page, lines, path.join(outDir, "14c_corner.png"));
  await seek(page, lines, 0.15, -27.48, 0.45);
  await sleep(300);
  await tap(client, 312, 310);
  await sleep(1100);
  await shot(page, path.join(outDir, "14b_crouch.png"));
  const aimAtCrouch = lastAim(lines);
  const guideAtCrouch = lastGuide(lines);
  console.log("AIM_CROUCH", aimAtCrouch, guideAtCrouch);
  await tap(client, 312, 258);
  const windStart = Date.now();
  while (Date.now() - windStart < 8000 && !lines.some((l) => l.includes("ARM_WIND"))) await sleep(30);
  await shot(page, path.join(outDir, "15_throw_0.png"));
  const aimAtWind = lastAim(lines);
  const skipN = () => lines.filter((l) => /SKIP \d/.test(l)).length;
  const skipBefore = skipN();
  const skipStart = Date.now();
  while (Date.now() - skipStart < 6000 && skipN() < skipBefore + 3) {
    await sleep(40);
  }
  await sleep(160);
  await shot(page, path.join(outDir, "15_throw_1.png"));
  const aimAtSkip = lastAim(lines);
  await tap(client, 312, 258);
  await sleep(500);
  await tap(client, 312, 258);
  await sleep(500);
  await tap(client, 312, 258);
  const rapidBefore = skipN();
  const rapidStart = Date.now();
  while (Date.now() - rapidStart < 5000 && skipN() < rapidBefore + 6) await sleep(40);
  await sleep(140);
  await shot(page, path.join(outDir, "16_rapid.png"));
  const aimAtRapid = lastAim(lines);
  const guideAtWind = lastGuide(lines);
  let aimBad = aimAtWind !== "0" || aimAtSkip !== "0" || aimAtRapid !== "0";
  if (aimAtIdle !== "1" || guideAtIdle !== "1") aimBad = true;
  if (aimAtCrouch !== "1" || guideAtCrouch !== "1") aimBad = true;
  if (guideAtWind !== "0") aimBad = true;
  console.log("AIM", aimAtWind, aimAtSkip, aimAtRapid, aimBad ? "BAD" : "hidden");
  console.log("AIM_READY", aimAtIdle, guideAtIdle, aimAtCrouch, guideAtCrouch, guideAtWind);

  // Two clean crouch throws after the previous stone has settled.
  await sleep(6000);
  const aimBack = lastAim(lines);
  if (aimBack !== "1") aimBad = true;
  console.log("AIM_BACK", aimBack || "none");
  const stoneLines = () => lines.filter((l) => l.includes("STONE skips="));
  const before = stoneLines().length;
  await tap(client, 312, 258);
  const t0 = Date.now();
  while (Date.now() - t0 < 14000 && stoneLines().length < before + 1) await sleep(100);
  await sleep(500);
  await tap(client, 312, 258);
  const t1 = Date.now();
  while (Date.now() - t1 < 14000 && stoneLines().length < before + 2) await sleep(100);
  const crouchStones = stoneLines();
  console.log("STONES", crouchStones.join(" | ") || "none");
  console.log("DET", lines.filter((l) => l.includes("STONE_DET")).join(" | ") || "none");
  const pitch = lines.filter((l) => l.includes("THROW_PITCH"));
  console.log("PITCH", pitch.join(" | ") || "none");
  const parsed = crouchStones.map((l) => {
    const m = l.match(/skips=(\d+) dist=([-\d.]+)/);
    return m ? { skips: parseInt(m[1], 10), dist: parseFloat(m[2]) } : null;
  }).filter(Boolean);
  let stoneBad = parsed.length < 2;
  if (parsed.length >= 2) {
    const a = parsed[parsed.length - 2];
    const b = parsed[parsed.length - 1];
    if (a.skips !== b.skips || Math.abs(a.dist - b.dist) > 0.05) stoneBad = true;
    if (b.skips < 4 || b.dist < 28 || b.dist > 34) stoneBad = true;
  }

  // Stand throws. The pose button is 站立 while crouched.
  await tap(client, 312, 310);
  await sleep(1100);
  await tap(client, 312, 258);
  const s0 = Date.now();
  while (Date.now() - s0 < 14000 && stoneLines().length < crouchStones.length + 1) await sleep(100);
  await sleep(400);
  await tap(client, 312, 258);
  const s1 = Date.now();
  while (Date.now() - s1 < 14000 && stoneLines().length < crouchStones.length + 2) await sleep(100);
  const standStones = stoneLines().slice(crouchStones.length);
  console.log("STAND", standStones.join(" | ") || "none");
  const standParsed = standStones.map((l) => {
    const m = l.match(/skips=(\d+) dist=([-\d.]+)/);
    return m ? { skips: parseInt(m[1], 10), dist: parseFloat(m[2]) } : null;
  }).filter(Boolean);
  let standBad = standParsed.length < 2;
  if (standParsed.length >= 2) {
    const a = standParsed[standParsed.length - 2];
    const b = standParsed[standParsed.length - 1];
    if (a.skips !== b.skips || Math.abs(a.dist - b.dist) > 0.05) standBad = true;
    if (b.skips < 4) standBad = true;
  }
  if (standBad) console.log("STAND_DET_BAD");

  const sea = seawardGroups(lines);
  console.log("SEAWARD", sea.summary);
  sea.groups.forEach((g) => console.log("GROUP", g));
  const seaBad = !sea.ok;

  // Open east beach. A straight line from the pier crosses the palm at (9.2, -1.6).
  // Go inland first, then east, staying south of the lighthouse and that palm.
  await seek(page, lines, 0.2, -6.0);
  await seek(page, lines, 1.2, 2.4);
  await seek(page, lines, 14.0, -1.2);
  await seek(page, lines, 18.42, -3.73, 0.9);
  await sleep(900);
  await shot(page, path.join(outDir, "17_shore.png"));
  const pitchBad = !pitch.some((l) => {
    const m = l.match(/THROW_PITCH deg=([-\d.]+)/);
    if (!m) return false;
    const p = parseFloat(m[1]);
    return p >= 5 && p <= 12;
  });
  if (stoneBad) console.log("STONE_DET_BAD");
  if (pitchBad) console.log("THROW_PITCH_BAD");

  const bad = fails(lines);
  const route = lines.filter((l) => l.includes("ROUTE_DONE"));
  fs.writeFileSync(path.join(outDir, "log.txt"), lines.join("\n"));
  console.log("FAILS", bad.length);
  bad.slice(0, 20).forEach((l) => console.log("BAD", l.slice(0, 300)));
  console.log("PROFILES", profiles(lines).length);
  profiles(lines).slice(-6).forEach((l) => console.log(l));
  console.log("ROUTE", route.join(" | ") || "none");
  console.log("SIT", lines.some((l) => l.includes("SIT_READY")));
  const crouch = lines.filter((l) => l.includes("CROUCH gap_cm="));
  console.log("CROUCH", crouch.slice(-6).join(" | ") || "none");
  const pier = lines.filter((l) => l.includes("PIER_CLIP"));
  console.log("PIER", pier.join(" | ") || "clean");
  let gapBad = crouch.length === 0;
  for (const line of crouch) {
    const m = line.match(/gap_cm=([-\d.]+)\/([-\d.]+)/);
    if (!m) continue;
    if (Math.abs(parseFloat(m[1])) > 1 || Math.abs(parseFloat(m[2])) > 1) gapBad = true;
  }
  if (gapBad) console.log("CROUCH_GAP_BAD");
  return bad.length + (gapBad ? 1 : 0) + pier.length + (stoneBad ? 1 : 0) + (standBad ? 1 : 0) + (seaBad ? 1 : 0) + (pitchBad ? 1 : 0) + (cornerBad ? 1 : 0) + (aimBad ? 1 : 0);
}

function lastAim(lines) {
  let v = null;
  for (const l of lines) {
    const m = l.match(/AIM_PANEL (\d)/);
    if (m) v = m[1];
  }
  return v;
}

function lastGuide(lines) {
  let v = null;
  for (const l of lines) {
    const m = l.match(/AIM_GUIDE on=(\d)/);
    if (m) v = m[1];
  }
  return v;
}

function seawardGroups(lines) {
  const groups = [];
  let cur = null;
  for (const l of lines) {
    if (l.includes("RELEASE ")) {
      cur = { release: l, skips: [] };
      groups.push(cur);
    } else if (l.includes("SKIP ") && cur) {
      const m = l.match(/SKIP (\d+) x=([-\d.]+) z=([-\d.]+)/);
      if (!m) continue;
      const skip = { n: parseInt(m[1], 10), x: parseFloat(m[2]), z: parseFloat(m[3]) };
      if (skip.n === 1 && cur.skips.length) {
        cur = { release: cur.release, skips: [skip] };
        groups.push(cur);
      } else {
        cur.skips.push(skip);
      }
    }
  }
  const clean = groups.filter((g) => g.skips.length >= 4 && g.skips[0].n === 1);
  let ok = clean.length >= 2;
  let crouch = 0;
  let stand = 0;
  const notes = [];
  for (const g of clean) {
    let sequential = true;
    for (let i = 0; i < g.skips.length; i++) {
      if (g.skips[i].n !== i + 1) sequential = false;
    }
    if (!sequential) continue;
    const pose = g.release.includes("crouch") ? "crouch" : g.release.includes("stand") ? "stand" : "?";
    let outward = true;
    const zs = g.skips.map((s) => s.z.toFixed(1)).join(",");
    for (let i = 1; i < g.skips.length; i++) {
      if (!(g.skips[i].z < g.skips[i - 1].z - 0.2)) outward = false;
    }
    if (!(g.skips[0].z < -28.5)) outward = false;
    const fm = g.release.match(/fwd=([-\d.]+) ([-\d.]+) ([-\d.]+)/);
    if (!fm || parseFloat(fm[3]) > -0.5) outward = false;
    if (outward && pose === "crouch") crouch += 1;
    if (outward && pose === "stand") stand += 1;
    notes.push(`${pose} ${outward ? "out" : "INLAND"} z=${zs}`);
    if (!outward) ok = false;
  }
  if (crouch < 1 || stand < 1) ok = false;
  return {
    ok,
    summary: `clean=${clean.length} crouch_out=${crouch} stand_out=${stand} ok=${ok ? 1 : 0}`,
    groups: notes,
  };
}

async function routePass(page, lines, outDir) {
  fs.mkdirSync(outDir, { recursive: true });
  const start = Date.now();
  while (Date.now() - start < 240000) {
    if (lines.some((l) => l.includes("ROUTE_DONE"))) break;
    await sleep(1000);
  }
  fs.writeFileSync(path.join(outDir, "route_web.log"), lines.join("\n"));
  const done = lines.filter((l) => l.includes("ROUTE_DONE") || l.includes("SHADER"));
  console.log(done.join("\n") || "ROUTE_DONE missing");
  await shot(page, path.join(outDir, "route_web.png"));
}

async function main() {
  const out = path.join(ROOT, "screenshots/v61");
  fs.mkdirSync(out, { recursive: true });
  if (MODE === "probe46") {
    const server = await startStatic(path.join(ROOT, "docs/game_v46"), 18946);
    const browser = await launch();
    const { page, client, lines } = await openGame(browser, 18946, "game_v46.html", "v=46&debug=1");
    await probe(page, client, lines, out, "before46");
    fs.writeFileSync(path.join(out, "before46_log.txt"), lines.join("\n"));
    await browser.close();
    server.close();
    return;
  }
  const server = await startStatic(path.join(ROOT, "docs/game_v61"), 18961);
  const browser = await launch();
  if (MODE === "sit") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    fs.mkdirSync(out, { recursive: true });
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.2, -6.0);
    await seek(page, lines, 3.2, 2.2);
    await shot(page, path.join(out, "10_inland.png"));
    await tap(client, 312, 362);
    const sitStart = Date.now();
    while (Date.now() - sitStart < 12000 && !lines.some((l) => l.includes("SIT_READY"))) await sleep(200);
    await sleep(1200);
    await shot(page, path.join(out, "11_sit.png"));
    console.log("SIT", lines.some((l) => l.includes("SIT_READY")));
    console.log("SHADER", lines.filter((l) => l.includes("SHADER")).join(" | ") || "none");
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "corners") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    fs.mkdirSync(out, { recursive: true });
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    const cornerBad = await pierCorners(page, lines, path.join(out, "14c_corner.png"));
    console.log("SHADER", lines.filter((l) => l.includes("SHADER") || l.includes("ERROR")).slice(0, 8).join(" | ") || "none");
    await browser.close();
    server.close();
    if (cornerBad) process.exitCode = 2;
    return;
  }
  if (MODE === "layout") {
    const sizes = [
      [390, 844],
      [430, 932],
      [844, 390],
    ];
    let bad = 0;
    for (const [w, h] of sizes) {
      const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", `v=61&debug=1&w=${w}`);
      const mark = lines.length;
      await page.setViewport({ width: w, height: h, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
      await page.reload({ waitUntil: "domcontentloaded" });
      const bootStart = Date.now();
      while (Date.now() - bootStart < 90000 && !lines.slice(mark).some((l) => l.includes("BOY_CLIPS"))) {
        await sleep(250);
      }
      const boot = lines.length;
      await tap(client, Math.round(w / 2), Math.round(h / 2));
      await sleep(2500);
      const tag = `${w}x${h}`;
      await shot(page, path.join(out, `layout_${tag}.png`));
      const vp = lines.slice(boot).filter((l) => l.includes("HUD_VP")).slice(-1)[0] || "";
      const btns = lines.slice(Math.max(mark, boot - 5)).filter((l) => l.includes("HUD_BTN"));
      console.log("LAYOUT", tag, vp, "btns", btns.length);
      btns.slice(-12).forEach((l) => console.log(l));
      const m = vp.match(/HUD_VP ([-\d.]+) ([-\d.]+)/);
      const vw = m ? parseFloat(m[1]) : w;
      for (const l of btns.slice(-12)) {
        const b = l.match(/HUD_BTN \S+ ([-\d.]+) ([-\d.]+) ([-\d.]+) ([-\d.]+)/);
        if (!b) continue;
        const x = parseFloat(b[1]);
        const bw = parseFloat(b[3]);
        if (x + bw < vw - 24 || x < vw * 0.55) {
          console.log("LAYOUT_OFF", tag, l);
          bad += 1;
        }
      }
      await page.close();
    }
    await browser.close();
    server.close();
    if (bad) process.exitCode = 2;
    return;
  }
  if (MODE === "pose") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(1800);
    const shots = ["stand_ready", "crouch_ready", "stand_windup", "stand_whip", "stand_release", "stand_follow", "crouch_windup", "crouch_whip", "crouch_release", "crouch_follow"];
    for (const name of shots) {
      for (const eye of ["play", "side"]) {
        await page.evaluate((pose, view) => {
          window.__pose = pose;
          window.__eye = view;
        }, name, eye);
        await sleep(700);
        const file = eye === "side" ? `pose_${name}_side.png` : `pose_${name}.png`;
        await shot(page, path.join(out, file));
      }
    }
    await page.evaluate(() => {
      window.__pose = null;
      window.__eye = null;
    });
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "throws") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    await sleep(400);
    await tap(client, 312, 310);
    await sleep(900);
    await shot(page, path.join(out, "14b_crouch.png"));
    const stones = () => lines.filter((l) => l.includes("STONE skips="));
    await tap(client, 312, 258);
    const c0 = Date.now();
    while (Date.now() - c0 < 20000 && stones().length < 1) await sleep(150);
    await sleep(400);
    console.log("CROUCH_STONE", stones().join(" | ") || "none");
    console.log("RELEASE", lines.filter((l) => l.includes("RELEASE ")).join(" | "));
    console.log("PITCH", lines.filter((l) => l.includes("THROW_PITCH")).join(" | "));
    await tap(client, 312, 310);
    await sleep(700);
    await tap(client, 312, 258);
    const s0 = Date.now();
    while (Date.now() - s0 < 20000 && stones().length < 2) await sleep(150);
    await sleep(400);
    console.log("STAND_STONE", stones().join(" | ") || "none");
    console.log("SKIP", lines.filter((l) => l.includes("SKIP ")).join(" | "));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "rapid") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    await sleep(300);
    await tap(client, 312, 310);
    await sleep(450);
    await shot(page, path.join(out, "14b_crouch.png"));
    await tap(client, 312, 258);
    const skipN = () => lines.filter((l) => /SKIP \d/.test(l)).length;
    const start = Date.now();
    const chainAt = skipN() + 4;
    while (Date.now() - start < 8000 && skipN() < chainAt) await sleep(30);
    await sleep(90);
    await shot(page, path.join(out, "16_chain.png"));
    while (Date.now() - start < 9000 && skipN() < chainAt + 2) await sleep(30);
    await sleep(80);
    await shot(page, path.join(out, "16_rapid.png"));
    await shot(page, path.join(out, "15_throw_1.png"));
    const settled = () => lines.filter((l) => l.includes("STONE skips="));
    const before = settled().length;
    while (Date.now() - start < 16000 && settled().length < before + 1) await sleep(80);
    await sleep(350);
    await shot(page, path.join(out, "16_result.png"));
    console.log("SKIP", lines.filter((l) => l.includes("SKIP ")).join(" | "));
    console.log("PITCH", lines.filter((l) => l.includes("THROW_PITCH")).join(" | "));
    console.log("BANNER", lines.filter((l) => l.includes("BANNER_RECT")).slice(-8).join(" | "));
    console.log("STONE", settled().join(" | "));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "stick" || MODE === "land") {
    const viewH = LAND ? 390 : 844;
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, Math.round(W / 2), Math.round(H / 2));
    await sleep(1500);
    // Cross the tee inboard, then step out to each lip. A straight run along
    // the sea edge reverses through the water and steps off.
    const legs = [
      { x: -1.5, z: -28.2, corner: false },
      { x: -2.62, z: -29.55, corner: true },
      { x: -1.2, z: -28.15, corner: false },
      { x: 1.2, z: -28.15, corner: false },
      { x: 2.62, z: -29.55, corner: true },
      { x: 2.15, z: -27.7, corner: false },
      { x: 2.62, z: -27.05, corner: true },
      { x: 0.15, z: -27.35, corner: false },
      { x: -2.62, z: -27.05, corner: true },
    ];
    let miss = 0;
    for (const leg of legs) {
      const ok = await stickTo(page, client, lines, leg.x, leg.z, viewH);
      const tag = leg.corner ? "STICK_CORNER" : "STICK_WAY";
      console.log(tag, leg.x, leg.z, ok ? "ok" : "MISS");
      if (!ok) miss += 1;
    }
    const mid = await stickTo(page, client, lines, 0.15, -28.1, viewH);
    console.log("STICK_MID", mid ? "ok" : "MISS");
    if (!mid) miss += 1;
    const back = await stickTo(page, client, lines, 0.2, -16.0, viewH);
    console.log("STICK_BACK", back ? "ok" : "MISS");
    if (!back) miss += 1;
    await sleep(700);
    const shotName = LAND ? "14d_stick_land.png" : "14d_stick.png";
    await shot(page, path.join(out, shotName));
    await browser.close();
    server.close();
    if (miss) process.exitCode = 2;
    return;
  }
  if (MODE === "stand") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    await sleep(300);
    await tap(client, 312, 310);
    await sleep(400);
    await tap(client, 312, 310);
    await sleep(500);
    await tap(client, 312, 258);
    const windStart = Date.now();
    while (Date.now() - windStart < 8000 && !lines.some((l) => l.includes("RELEASE "))) await sleep(40);
    await sleep(900);
    console.log("FACE", lines.filter((l) => l.includes("RELEASE ")).join(" | "));
    console.log("SKIP", lines.filter((l) => l.includes("SKIP ")).join(" | "));
    console.log("PITCH", lines.filter((l) => l.includes("THROW_PITCH")).join(" | "));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "frame") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    const frameOut = "/tmp/v61_frame";
    fs.mkdirSync(frameOut, { recursive: true });
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    await sleep(400);
    await tap(client, 312, 310);
    await sleep(1100);
    await shot(page, path.join(frameOut, "14b_crouch.png"));
    await tap(client, 312, 258);
    const windStart = Date.now();
    while (Date.now() - windStart < 8000 && !lines.some((l) => l.includes("ARM_WIND"))) await sleep(30);
    await shot(page, path.join(frameOut, "15_throw_0.png"));
    const skipN = () => lines.filter((l) => /SKIP \d/.test(l)).length;
    const skipBefore = skipN();
    const skipStart = Date.now();
    while (Date.now() - skipStart < 6000 && skipN() < skipBefore + 3) await sleep(40);
    await sleep(160);
    await shot(page, path.join(frameOut, "15_throw_1.png"));
    console.log("PITCH", lines.filter((l) => l.includes("THROW_PITCH")).join(" | "));
    console.log("FACE", lines.filter((l) => l.includes("THROW_FACE") || l.includes("RELEASE ")).join(" | "));
    console.log("SKIP", lines.filter((l) => l.includes("SKIP ")).slice(0, 10).join(" | "));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "night") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(800);
    await seek(page, lines, 0.15, -27.48, 0.45);
    await sleep(400);
    await tap(client, 312, 194);
    await sleep(900);
    await shot(page, path.join(out, "night_pier.png"));
    console.log("NIGHT", lines.filter((l) => l.includes("PROFILE")).slice(-2).join(" | "));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "meadow") {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    await waitBoot(page, lines, 90000);
    await tap(client, 195, 420);
    await sleep(700);
    await seek(page, lines, 0.2, -8.0, 1.4);
    await seek(page, lines, 1.2, 6.0, 1.5);
    await sleep(1200);
    let maxP = 0;
    let best = "";
    for (const l of lines) {
      const m = l.match(/vis_prim=(\d+)/);
      if (m && Number(m[1]) > maxP) {
        maxP = Number(m[1]);
        best = l;
      }
    }
    console.log("MEADOW_PRIM", maxP);
    console.log(best);
    await shot(page, path.join(out, "meadow_prim.png"));
    await browser.close();
    server.close();
    return;
  }
  if (MODE === "route") {
    const { page, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1&route=1");
    await routePass(page, lines, out);
  } else {
    const { page, client, lines } = await openGame(browser, 18961, "game_v61.html", "v=61&debug=1");
    const n = await full(page, client, lines, out);
    if (n > 0) {
      await browser.close();
      server.close();
      process.exitCode = 2;
      return;
    }
  }
  await browser.close();
  server.close();
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
