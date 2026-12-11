// Renders the README images into docs/assets/.
//   node docs/assets/src/render.cjs                     the cards
//   SITE=https://onyx.testnets.gno.land node docs/assets/src/render.cjs --shots   also screenshots of the live wiki
// Needs playwright-core (npm i playwright-core, or NODE_PATH to a copy) and Chrome or Edge (CHROME=path).
// ONLY=banner,results renders just those cards.
const { chromium } = require("playwright-core");
const path = require("path");
const fs = require("fs");
const { pathToFileURL } = require("url");

const CHROME = process.env.CHROME || "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const SITE = (process.env.SITE || "https://onyx.testnets.gno.land").replace(/\/$/, "");
const REALM = "/r/nym-zhenyan030/lorekeeper";
const here = (f) => path.join(__dirname, f);
const out = (f) => path.join(__dirname, "..", f);

async function card(browser, name) {
  const page = await browser.newPage({ viewport: { width: 1900, height: 600 }, deviceScaleFactor: 2 });
  await page.goto(pathToFileURL(here(`${name}.html`)).href);
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(300);
  await page.locator(".card").screenshot({ path: out(`${name}.png`), omitBackground: true });
  await page.close();
  console.log("wrote", `${name}.png`);
}

async function framed(browser, raw, url, png) {
  const page = await browser.newPage({ viewport: { width: 1700, height: 600 }, deviceScaleFactor: 2 });
  const q = new URLSearchParams({ img: pathToFileURL(raw).href, url });
  await page.goto(`${pathToFileURL(here("frame.html")).href}?${q}`);
  await page.evaluate(() => document.fonts.ready);
  await page.waitForFunction(() => document.getElementById("shot").complete);
  await page.locator(".window").screenshot({ path: out(png), omitBackground: true });
  await page.close();
  fs.rmSync(raw);
  console.log("wrote", png);
}

async function shots(browser) {
  const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, colorScheme: "light" });
  const page = await ctx.newPage();
  const host = new URL(SITE).host;
  const shoot = async (route, png) => {
    await page.goto(`${SITE}${REALM}${route}`, { waitUntil: "networkidle" });
    await page.waitForTimeout(1000);
    const raw = here(`.${png}.raw.png`);
    await page.screenshot({ path: raw });
    await framed(browser, raw, `${host}${REALM}${route}`, png);
  };
  await shoot("", "screen-home.png");
  await shoot(":ai-context", "screen-page.png");
  await shoot(":welcome/history", "screen-history.png");
  await ctx.close();
}

(async () => {
  const browser = await chromium.launch({ executablePath: CHROME });
  if (process.argv.includes("--shots")) await shots(browser);
  const only = process.env.ONLY ? process.env.ONLY.split(",") : null;
  for (const name of ["banner", "results", "round2", "how-it-works", "architecture"]) if (!only || only.includes(name)) await card(browser, name);
  await browser.close();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
