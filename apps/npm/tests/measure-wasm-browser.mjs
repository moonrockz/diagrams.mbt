// The browser measurements of design MEAS-1 (openspec change add-npm-wasm-entry): the time
// from the start of the import to the first result, and the median time of renderSvg, for
// the JavaScript entry point and the WebAssembly entry point in the pinned Chromium. Run
// `mise run npm:build`, then `node apps/npm/tests/measure-wasm-browser.mjs`. The page gets
// the files through a request handler, so no server and no network are used. Each variant
// runs in a new browser context, so no compiled code is cached between runs.

import { readFile } from "node:fs/promises";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const packageDir = resolve("apps/npm/package");
const wasmPackageDir = resolve("apps/npm/package-wasm");
const wasmFile = resolve("_build/npm/mermaid.wasm");
const playwright = resolve("apps/site/node_modules/playwright/index.mjs");
const { chromium } = await import(pathToFileURL(playwright).href);
const origin = "http://diagrams.test";
const runs = 5;

const median = (values) => [...values].sort((a, b) => a - b)[Math.floor(values.length / 2)];

const variants = {
  "JavaScript entry point": async () => {
    const start = performance.now();
    const m = await import("/pkg/mermaid.js");
    m.renderSvg("stateDiagram-v2\n  [*] --> A\n  A --> B : go\n");
    const first = performance.now() - start;
    return { first, render: m.renderSvg };
  },
  "WebAssembly entry point (embedded gzip as base64)": async () => {
    const start = performance.now();
    const m = await import("/wasm-pkg/mermaid.js");
    m.renderSvg("stateDiagram-v2\n  [*] --> A\n  A --> B : go\n");
    const first = performance.now() - start;
    return { first, render: m.renderSvg };
  },
  "WebAssembly module from a separate file (compileStreaming)": async () => {
    const start = performance.now();
    const module = await WebAssembly.compileStreaming(fetch("/wasm/mermaid.wasm"), {
      builtins: ["js-string"],
      importedStringConstants: "_",
    });
    const constants = {};
    for (const item of WebAssembly.Module.imports(module)) if (item.module === "_") constants[item.name] = item.name;
    const instance = await WebAssembly.instantiate(module, { _: constants, console: { log: console.log } });
    instance.exports.renderSvg("stateDiagram-v2\n  [*] --> A\n  A --> B : go\n", "{}");
    const first = performance.now() - start;
    return { first, render: (source) => instance.exports.renderSvg(source, "{}") };
  },
};

const browser = await chromium.launch();
try {
  console.log(`Chromium ${browser.version()}\n`);
  console.log(`| Variant | First result (median of ${runs}) | renderSvg of docs/020.mmd (median) |\n| --- | --- | --- |`);
  const source = await readFile("tests/corpus/mermaid-states/docs/020.mmd", "utf8");
  for (const [label, variant] of Object.entries(variants)) {
    const firsts = [];
    const renders = [];
    for (let i = 0; i < runs; i++) {
      const context = await browser.newContext();
      const page = await context.newPage();
      await page.route("**/*", async (route) => {
        const url = new URL(route.request().url());
        if (url.origin !== origin) return route.abort();
        if (url.pathname === "/") return route.fulfill({ contentType: "text/html", body: "<!doctype html><title>measure</title>" });
        if (url.pathname === "/wasm/mermaid.wasm") return route.fulfill({ contentType: "application/wasm", body: await readFile(wasmFile) });
        const file = url.pathname.startsWith("/wasm-pkg/")
          ? join(wasmPackageDir, url.pathname.replace("/wasm-pkg/", ""))
          : join(packageDir, url.pathname.replace("/pkg/", ""));
        return route.fulfill({ contentType: "text/javascript", body: await readFile(file) });
      });
      await page.goto(`${origin}/`);
      const result = await page.evaluate(
        async ([body, text]) => {
          const variant = new Function(`return (${body})`)();
          const { first, render } = await variant();
          const samples = [];
          for (let j = 0; j < 30; j++) {
            const start = performance.now();
            render(text);
            samples.push(performance.now() - start);
          }
          samples.sort((a, b) => a - b);
          return { first, render: samples[15] };
        },
        [variant.toString(), source],
      );
      firsts.push(result.first);
      renders.push(result.render);
      await context.close();
    }
    console.log(`| ${label} | ${median(firsts).toFixed(1)} ms | ${median(renders).toFixed(2)} ms |`);
  }
} finally {
  await browser.close();
}
