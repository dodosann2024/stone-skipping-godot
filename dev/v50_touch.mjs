/**
 * v50 touch audit at 390×844, SwiftShader.
 * Walk/run, stick, orbit and return, occlusion console, bench sit/lie/stand,
 * pier crouch/throw/rapid throw. Optional route=1 pass.
 *
 *   node dev/v50_touch.mjs [probe|full|route]
 */
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");
const W = 390;
const H = 844;
const MODE = process.argv[2] || "full";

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
    if (t.includes("ERROR") || t.includes("SHADER") || t.includes("ROUTE_") || t.includes("FAIL") || t.includes("PROFILE") || t.includes("SIT_") || t.includes("MARK") || t.includes("CROUCH") || t.includes("PIER_CLIP") || t.includes("SPIKE") || t.includes("MEADOW") || t.includes("Animation")) {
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

async function seek(page, lines, x, z) {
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
        if (Math.hypot(dx, dz) < 1.7) break;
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

  // Walk, then a full-deflection run. Stick base is (54, 754).
  await client.send("Input.dispatchTouchEvent", {
    type: "touchStart",
    touchPoints: [{ x: 54, y: 754, id: 4 }],
  });
  await sleep(60);
  await client.send("Input.dispatchTouchEvent", {
    type: "touchMove",
    touchPoints: [{ x: 54, y: 714, id: 4 }],
  });
  await sleep(1200);
  await shot(page, path.join(outDir, "03_walk.png"));
  await client.send("Input.dispatchTouchEvent", {
    type: "touchMove",
    touchPoints: [{ x: 54, y: 684, id: 4 }],
  });
  await sleep(900);
  await shot(page, path.join(outDir, "04_run.png"));
  await client.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
  await sleep(1100);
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
  await tap(client, 78, 642);
  await sleep(9000);
  await shot(page, path.join(outDir, "12_up.png"));

  // Back down the middle. A straight line from the bench clips the hut.
  await seek(page, lines, 0.2, -6.0);
  await seek(page, lines, 0.15, -27.48);
  await sleep(400);
  await shot(page, path.join(outDir, "14_pier.png"));
  await tap(client, 312, 310);
  await sleep(1100);
  await shot(page, path.join(outDir, "14b_crouch.png"));
  await tap(client, 312, 258);
  await sleep(650);
  await shot(page, path.join(outDir, "15_throw_0.png"));
  const skipStart = Date.now();
  while (Date.now() - skipStart < 4500 && !lines.some((l) => l.includes("SKIP 1"))) {
    await sleep(40);
  }
  await sleep(140);
  await shot(page, path.join(outDir, "15_throw_1.png"));
  await tap(client, 312, 258);
  await sleep(500);
  await tap(client, 312, 258);
  await sleep(500);
  await tap(client, 312, 258);
  await sleep(2200);
  await shot(page, path.join(outDir, "16_rapid.png"));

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
  return bad.length + (gapBad ? 1 : 0) + pier.length;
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
  const out = path.join(ROOT, "screenshots/v50");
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
  const server = await startStatic(path.join(ROOT, "docs/game_v50"), 18950);
  const browser = await launch();
  if (MODE === "sit") {
    const { page, client, lines } = await openGame(browser, 18950, "game_v50.html", "v=50&debug=1");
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
  if (MODE === "route") {
    const { page, lines } = await openGame(browser, 18950, "game_v50.html", "v=50&debug=1&route=1");
    await routePass(page, lines, out);
  } else {
    const { page, client, lines } = await openGame(browser, 18950, "game_v50.html", "v=50&debug=1");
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
