# diagrams.mbt site consumer

`moonrockz/diagrams-site` is an unpublished native consumer of
[`moonrockz/telescope@0.7.0`](https://mooncakes.io/docs/moonrockz/telescope).
The published diagram libraries have no Telescope or UI dependency.

`consumer/` supplies compiled Mermaid and PlantUML fence callbacks to the released
`host.build` API. They preserve `figure.diagram`, the legacy SVG ID seeds, and one
occurrence counter for both `plantuml` and `puml`. The consumer records the actual
Git revision in `_build/site-config.json` for page and API source links.
`assemble/releases.mbt` owns GitHub tag selection, `versions.since`, and the
`site-<minor>.tar.gz` asset policy. Its host boundary downloads existing archives
and supplies them, together with `next`, to Telescope's offline assembler.

Telescope owns configuration validation, content parsing, API ingestion, routes,
HTML, navigation, search, themes, browser controls, static assets, checks, serving
and generic version assembly. There is no local copy of those engines.

## Pinned installation

Use the tools in `.config/mise/config.toml` and run from the repository root:

```shell
mise trust
mise install
mise exec -- moon update
mise run test:site-consumer
mise run test:site -- --tree next
```

`test:site-consumer` builds and checks root and `next`, compares the unchanged
77-route and 5,376-anchor compatibility baseline, and checks all 57 gallery
entries and the exact bytes of their 311 supplied artifacts. It writes
`_build/site-consumer-report.json`. `-- --existing-output` checks builds already
on disk. No Telescope checkout, path override or source build is used.

`scripts/telescope.mbtx` downloads CLI **v0.7.0** from the
[GitHub release](https://github.com/moonrockz/telescope/releases/tag/v0.7.0), verifies
both the pinned SHA-256 and companion checksum, extracts it below
`_build/tools/telescope/`, and checks `--version` before use. It supports the
release's qualified Linux x64 and macOS arm64 archives:

| Archive | SHA-256 |
| --- | --- |
| `telescope-0.7.0-linux-x64.tar.gz` | `1d084acb9aa039838b761ce5d2d6d22a028deb4a52b1fbfb395ede82387a4a68` |
| `telescope-0.7.0-macos-arm64.tar.gz` | `3b287b60ce922ab02026b35189fb546ce3fc6abef9da0e1e6a92f37e58814e13` |

The owner-approved [release run](https://github.com/moonrockz/telescope/actions/runs/46546386630)
published source `1f93f7bf7babef66f8b949fef1fef5ee76d12df3`
([release PR 29](https://github.com/moonrockz/telescope/pull/29)). See the
[0.7.0 release guide](https://github.com/moonrockz/telescope/blob/main/docs/release/0.7.0.md)
for the public-install qualification. Telescope 0.7.0 requires MoonBit 1.0.0-rc1,
and its search and version-switcher islands work with the 1.0.0-rc1 js target. The downloader never substitutes a
binary from PATH or rebuilds Telescope. The library and CLI embed their CSS and
browser islands; Bun installs only the locked browser test dependencies.
Telescope 0.6.0 added independent index-card Preview/Source tabs, exact original
syntax and filename selection while retaining mounted viewport state. Shared
viewport controls, public theme hooks, branding inputs and the host raster
adapter contract remain available. The library consumer supplies the
compiled portable raster worker as a local static asset.

## Commands and content

```shell
mise run build:site
mise run check:site
mise run test:site
mise run dev:site
mise run build:site -- --main --tree next
mise run check:site -- --tree next
mise run assemble:site
mise run check:site
```

`dev:site` invokes the released CLI at
`http://127.0.0.1:4173/diagrams.mbt/`. A local source watcher rebuilds changes.
`-- --port 4175 --no-watch` selects another port and disables watching.

| Input | Output |
| --- | --- |
| `docs/<path>.md` or `.html` | `/docs/<path>/` |
| Selected package README | `/docs/packages/<name>/` |
| `site/pages/index.html` | `/` |
| Dated `site/articles/` content | `/articles/<slug>/` and Atom feed |
| Selected `moon doc` metadata | `/api/<qualified-package>/` |
| `site/gallery.json` | `/gallery/` and `/gallery/<id>/` |

`site/site.json` declares schema version 1, explicit discovery roots, navigation,
API modules, static examples and the gallery artifact root. Local plans below
`docs/superpowers/` stay excluded. `build:site` runs `moon doc` for each selected
API module into `_build/site-api`; missing API prose remains visible as warnings.
Builds use Telescope's staged promotion, preserving the previous tree on failure.

`--tree <minor>` builds `_site/v/<minor>/` only for the root module's current
minor line. `assemble:site` downloads the newest eligible historical release in
each minor line, supplies its existing archive without rebuilding it, and writes
root, `next`, `v/<minor>`, `latest`, banners and `versions.json`. Historical trees
are staged in `_build/site-assembly-input`. New development builds deploy to
`/diagrams.mbt/next/`; root and `latest` retain the historical release presentation.
`check:site` checks the assembled output tree by tree. Assembly requires GitHub
read access through `gh`.

## Add and qualify an example

Update a tested renderer source or fixture first. The original 15-card baseline
is in `site_gallery_examples` in `scripts/gallery.mbtx`. Additional examples and
connector comparisons are in `tests/gallery-expansion-acceptance/`, which writes
qualified artifacts and inventory snapshots for the same exporter. The inventory
has 57 cards, including at least three additional distinct sources per family.
Theme, player and connector variants do not count as distinct sources.
Choose a stable ID and family,
state the implemented scope, name a source and light SVG, and optionally provide
a dark SVG, a qualified player and companion artifacts. BPMN players illustrate
structure or supplied scenarios; regex and EBNF evidence comes from external
engines. General PlantUML diagrams, Draw.io and DOT remain planned.

```shell
mise run gallery -- --site-assets
mise run validate:examples
mise run test:animation
mise run test:site-consumer
mise run test:site -- --tree next
```

The exporter owns `site/gallery.json` and `apps/site/assets/examples/`. Telescope
validates and renders that version 1 contract. Do not edit Telescope internals to
add an example. `consumer/gallery_wbtest.mbt` demonstrates adding a fixture
through this contract and rejects duplicate IDs, missing files, traversal and
symlinks escaping the artifact root. Provider tests cover real native rendering.
The browser suite covers the shared landing/docs/API/gallery palette, preview
cards, family and text filters, counts and reset, Preview/Source keyboard tabs,
clipboard failure fallback, downloads and scope labels. It checks both themes
at 360, 768 and 1440 CSS pixels and reading without JavaScript.

The reviewed compatibility inventory is `fixtures/compatibility/routes.json`.
Run `mise run check:site-compatibility -- --out _site/next` for a selected tree.
Do not recapture the baseline to accept removed routes or anchors.

An API route or anchor can retire only when its package became internal or its
declaration left the public interface. Name each one in the same pull request, in
`retired_pages` (route to reason) or `retired_anchors` (route to anchor list) of the
fixture. The check fails for a missing route or anchor that these lists do not name,
and for a list entry that the `pages` baseline does not have. A retired entry can
still be present, because released version trees keep their pages.

See the historical [0.2.1 adoption verification](verification-0.2.1.md) for the fresh public
consumer, browser matrix and unchanged historical archive assembly evidence.

## Branding and raster integration

`header_logo` and `favicon` name files relative to the active tree. Static brand
mapping supplies the selected Lunar drafter badge and bunny/pencil icons.
`gallery_raster_adapter` names `assets/raster/diagrams-raster.js`, generated by
`mise run raster-assets:generate`. Telescope loads this supported host adapter;
it uses the same portable raster library as standalone players. PNG/JPEG forms
retain original SVG actions and preserve filtering and viewport state. Scripts
disabled leaves static previews and source/download links usable. See
[gallery controls and exports](../../docs/guides/diagram-gallery.md).

The Telescope 0.6.0 adoption evidence is in
[pull request 46](https://github.com/moonrockz/diagrams.mbt/pull/46).
[0.5.0 adoption verification](verification-0.5.0.md) is the earlier record.
