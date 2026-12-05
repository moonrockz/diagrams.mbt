// Load the installed entry point in the pinned Chromium and render one diagram
// (design TEST-1). Usage: node browser.mjs <installed package directory>. The page
// gets the package files through a request handler, so no server and no network are
// used. Playwright is the locked package of apps/site.

import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const packageDir = resolve(process.argv[2]);
const playwright = resolve("apps/site/node_modules/playwright/index.mjs");
const { chromium } = await import(pathToFileURL(playwright).href);

const origin = "http://diagrams.test";
const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  const errors = [];
  page.on("pageerror", (error) => errors.push(error.message));
  await page.route("**/*", async (route) => {
    const url = new URL(route.request().url());
    if (url.origin !== origin) return route.abort();
    if (url.pathname === "/") {
      return route.fulfill({ contentType: "text/html", body: "<!doctype html><title>npm consumer</title>" });
    }
    const file = join(packageDir, url.pathname.replace("/pkg/", ""));
    return route.fulfill({ contentType: "text/javascript", body: await readFile(file) });
  });
  await page.goto(`${origin}/`);
  const result = await page.evaluate(async () => {
    const mermaid = await import("/pkg/mermaid.js");
    const rendered = mermaid.renderSvg("flowchart LR\n  A[Browser] --> B[SVG]\n");
    return { mediaType: rendered.mediaType, start: rendered.output.slice(0, 4), length: rendered.output.length };
  });
  assert.deepStrictEqual(errors, []);
  assert.equal(result.mediaType, "image/svg+xml");
  assert.equal(result.start, "<svg");
  console.log(`browser consumer: Chromium ${browser.version()}, SVG ${result.length} characters`);
} finally {
  await browser.close();
}
