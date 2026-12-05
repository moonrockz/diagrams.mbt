// Load the installed entry point in the pinned Chromium, render one diagram
// (design TEST-1), then walk, project and decide with host callbacks. Usage: node browser.mjs <installed package directory>. The page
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
    const source = "flowchart LR\n  A[Browser] --> B[SVG]\n";
    const rendered = mermaid.renderSvg(source);
    // Observation, a host policy and a decider in the browser runtime.
    const kinds = [];
    const outcome = mermaid.walk(source, (o) => { if (o.phase === "Enter") kinds.push(o.element.value.kind); });
    const failed = mermaid.renderWith(source, [(o) =>
      o.element.value.kind === "Node" && o.element.value.value.id === "A" ? { status: "Failed" } : undefined]);
    const decider = mermaid.createDecider({
      initial: 0,
      decide: (command) => command === "add" ? ["added"] : [],
      evolve: (state, event) => event === "added" ? state + 1 : state,
    });
    const handled = decider.handle(decider.initial, "add");
    return {
      mediaType: rendered.mediaType,
      start: rendered.output.slice(0, 4),
      length: rendered.output.length,
      outcome,
      kinds,
      changed: failed.output !== rendered.output,
      baseline: mermaid.renderProjection(source).output === rendered.output,
      replayed: decider.replay(decider.initial, handled.events),
    };
  });
  assert.deepStrictEqual(errors, []);
  assert.equal(result.mediaType, "image/svg+xml");
  assert.equal(result.start, "<svg");
  assert.equal(result.outcome, "Completed");
  assert.deepEqual(result.kinds, ["Diagram", "Node", "Node", "Connection"]);
  assert.ok(result.changed && result.baseline);
  assert.equal(result.replayed, 1);
  console.log(`browser consumer: Chromium ${browser.version()}, SVG ${result.length} characters`);
} finally {
  await browser.close();
}
