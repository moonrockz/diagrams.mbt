# Contributing to diagrams.mbt

Read [the README](README.md) first to set up the toolchain. This guide tells you how
to plan a change, track it, and get it ready for review.

## How work moves

1. Write or update an OpenSpec change. It holds the requirements and the design.
2. Track the implementation in beads (`bd`). Each task group in the change has one bead.
3. Implement one bead at a time. Tick its tasks in the change.
4. Run the checks and open a pull request. The pull request that lands the last
   task group also archives the change.
5. After the merge, close the beads and sync them. See [Land a change](#land-a-change).

A typo fix, a dependency bump or a build-only change does not need an OpenSpec change.
A change to public behavior, a public API or a requirement needs one.

## OpenSpec

[OpenSpec](https://github.com/Fission-AI/OpenSpec) is pinned in
`.config/mise/config.toml`. `mise install` installs it. Run it through mise:

```shell
mise exec -- openspec list                  # changes in progress
mise exec -- openspec list --specs          # accepted specifications
mise exec -- openspec show <change>         # one change
mise exec -- openspec view                  # interactive dashboard
mise exec -- openspec validate --all --strict
```

The files are in `openspec/`:

| Path | Contents |
| --- | --- |
| `openspec/config.yaml` | Project context and rules that every change follows |
| `openspec/specs/<capability>/spec.md` | Accepted requirements, one folder for each capability |
| `openspec/changes/<change>/` | A change in progress |
| `openspec/changes/archive/` | Changes that are complete |

A change folder has these files:

| File | Contents |
| --- | --- |
| `proposal.md` | Why the change is necessary, what it changes, and what is out of scope |
| `design.html` | How the change works. Each decision has a label: "Owner" for a maintainer decision, or "Call" for a decision of the author |
| `specs/<capability>/spec.md` | Requirement changes under `## ADDED`, `## MODIFIED` or `## REMOVED Requirements` headings. Each `### Requirement:` uses SHALL or MUST and has one or more `#### Scenario:` blocks with **WHEN** and **THEN** lines |
| `tasks.md` | Task groups. Each group is one story and has a `Bead:` line with its beads ID |

### HTML design documents

New HTML designs use the shared self-contained template in
`openspec/schemas/html-design/templates/design.html`. It has inline CSS and
opens offline without asset path changes. Historical designs still use
`.agents/templates/assets/`; repair their paths when archiving them. Keep their
license and attribution records. See `openspec/README.md` for bundle maintenance.

The schema and document template come from `finos/morphir-moonbit` at
`bd3adc52e6b8f6368fdaee50f76535799732f8d6`, under Apache-2.0.
The copied highlight.js assets retain their BSD license and upstream record in
`.agents/templates/assets/highlight/`. Repository tracker and landing rules take
precedence over the source project's rules.

### Write a change

Use kebab-case names that start with a verb, for example `add-configuration-core`.

The repository includes OpenSpec entry points for Codex, Claude Code, Grok Build,
Cursor and GitHub Copilot. Muse uses the portable workflow in `AGENTS.md` and the
shared skills in `.agents/skills/`. All agents use the same specifications,
project configuration and beads tracker.

| Workflow | Shared skill name | Purpose |
| --- | --- | --- |
| explore | `openspec-explore` | Examine an idea before writing a change |
| propose | `openspec-propose` | Create a change and its planning artifacts |
| update | `openspec-update-change` | Revise an existing change |
| apply | `openspec-apply-change` | Implement tasks |
| sync | `openspec-sync-specs` | Copy requirement changes into accepted specifications |
| archive | `openspec-archive-change` | Archive a complete change |

Use the invocation syntax of your agent. These examples select the apply workflow;
substitute the workflow or skill name from the table above.

| Agent | Installed skills | Invocation |
| --- | --- | --- |
| Codex CLI / IDE | `.agents/skills/` | `$openspec-apply-change <change>` |
| Codex desktop | `.agents/skills/` | Select `openspec-apply-change` from Skills in the sidebar |
| Claude Code | `.claude/skills/` | `/openspec-apply-change <change>` |
| Grok Build | `.grok/skills/` | `/openspec-apply-change <change>` |
| Cursor | `.cursor/skills/` | `/openspec-apply-change <change>` |
| GitHub Copilot | `.github/skills/` | `/openspec-apply-change <change>` |
| Muse / portable agents | `.agents/skills/` | Ask it to read the matching `SKILL.md` and follow it for `<change>` |

If skill discovery is unavailable, use this prompt with any agent:

> Read AGENTS.md, CONTRIBUTING.md and
> .agents/skills/openspec-apply-change/SKILL.md. Follow that workflow to implement
> change `<change>`, including its beads and verification steps.

The paths and invocation syntax follow the
[OpenSpec tool matrix](https://openspec.dev/docs/supported-tools). Codex discovers
repository skills in `.agents/skills/`, as described in the
[official OpenAI documentation](https://learn.chatgpt.com/docs/build-skills).
Muse has no built-in OpenSpec adapter; its portable entry point does not require
a particular Muse client or slash-command system.

### Refresh agent integrations

After changing the pinned OpenSpec version, or to restore missing entry points, run:

```shell
mise run openspec:setup
mise exec -- openspec validate --all --strict
```

The setup task installs the six core workflows as skills for the supported
clients. It uses temporary OpenSpec settings with `profile: core` and
`delivery: skills`; your machine-wide profile and
delivery settings stay unchanged. It preserves `openspec/config.yaml`, existing
specifications and changes. Review and commit the generated files with the setup
task. Keep repository-specific instructions in `AGENTS.md`, `CONTRIBUTING.md` and
`openspec/config.yaml`, rather than editing generated skills.

Restart or reload the agent if the new entry points do not appear. In Codex CLI
or the IDE extension, check `/skills` or type `$openspec-` to select a workflow.
In Codex desktop, check Skills in the sidebar. With a portable client, explicitly
load `AGENTS.md` at the start of the session.

The task configures Copilot editor skills. GitHub-hosted Copilot
environment setup is separate; it is not installed by this task.

### Claude skill reference

Claude Code exposes these installed skills:

| Command | Use |
| --- | --- |
| `/openspec-explore` | Examine an idea or a problem before you write a change |
| `/openspec-propose` | Make a change and write all of its files |
| `/openspec-update-change` | Revise the files of a change and keep them consistent |
| `/openspec-apply-change` | Implement the tasks of a change |
| `/openspec-sync-specs` | Copy the requirement changes into `openspec/specs/` without archiving |
| `/openspec-archive-change` | Archive a complete change |

Without an agent, run `mise exec -- openspec new change <name>`. Then run
`mise exec -- openspec instructions <artifact> --change <name>` to see the template
and the rules for each file.

Follow these rules:

- Write in ASD-STE100 Simplified Technical English.
- Make each scenario specific enough that a test can check it.
- Put the first task group as a tracer bullet: a thin path through the full change.
  If a decision depends on something nobody has tried yet, make the first group a
  spike that tries it.
- Do not put the content of `openspec/config.yaml` into the change files.
- Run `mise exec -- openspec validate <change> --strict` before you ask for review.

### Track the work in beads

After a maintainer approves the change, make one bead for each task group. Put the
beads under one epic for the change, and write each ID on the `Bead:` line of its group.
Add a dependency between beads when one group needs the result of another.

```shell
bd ready                     # beads with no open blockers
bd show <id>                 # one bead and its dependencies
bd update <id> --claim       # start work on a bead
bd close <id>                # after its tasks are done and verified
```

### Implement a task group

1. Claim a bead. Do the tasks of its group, then tick each one in `tasks.md` (`- [x]`).
2. Run `mise run format` and `mise run check`.

### Land a change

A pull request is not landed until the specification and the beads show its result.
Do these steps for each pull request, also for a bug fix that a bead tracks.

In the pull request:

1. Tick the tasks of each group that the pull request completes.
2. If no open task stays in the change after this pull request, archive the change
   in the same pull request: `mise exec -- openspec archive <change> --yes`. This
   moves the change to `openspec/changes/archive/` and merges its requirement
   changes into `openspec/specs/`. Update the links that point to the old folder.
3. Run `mise exec -- openspec validate --all --strict`, `mise run format` and
   `mise run check`.
4. In the description, name each bead that the pull request completes.

After the merge:

1. Close each bead that the pull request completes. Give the pull request and the
   merge commit as the reason:
   `bd close <id> --reason "Landed in #<pr> (<sha>)"`.
2. If all the child beads of an epic are closed, point the epic to the archived
   change and close it:
   `bd update <epic> --spec-id openspec/changes/archive/<folder>`, then
   `bd close <epic> --reason "All stories landed; change archived in #<pr> (<sha>)"`.
3. Run `bd dolt pull`, then `bd dolt push`. Make sure that the push succeeds.
4. Delete the branch.

Do not close a bead before its pull request merges. Do not close an epic while it has
an open child bead, for example a bug that a review found.

## Public packages

A package under `pkgs/` is public when a consumer module can import it. The file
`pkgs/public-api.toml` declares each public package in one table for its tier:

| Tier | Contents | Promise |
| --- | --- | --- |
| `contract` | Models, facades, the query language, theme, raster and playback | The stable surface. A language binding maps this tier |
| `syntax` | The CST and AST packages of Mermaid and PlantUML | Typed trees for tool authors. A binding maps this tier too |
| `geometry` | The layout packages of `diagrams-svg` | Layout results and legibility checks. A binding can leave this tier out |

Put each other package under an `internal/` directory of its module. MoonBit lets only
the parent of that directory, and the packages below the parent, import it.

- A new package starts under `internal/`. To make it public, add it to a tier in the
  same pull request and give the reason in the pull request.
- A type that a public function returns or accepts must be in a declared package. A
  consumer cannot read the fields or call the methods of a type from an internal
  package. When a facade needs such a type, define it in the facade or in a declared
  package.
- Keep a declaration `pub` only when a consumer has a use for it. A helper that only
  sibling packages call goes to an internal package.
- `mise run validate:surface` checks the table against the directories and the
  `pkg.generated.mbti` files. `mise run test:surface-consumer` proves the boundary from
  a fresh module on all four targets.
- When a package becomes internal or a declaration is removed, add the old import and
  its replacement to the migration table in `CHANGELOG.md`, and add the API route or
  anchor to the retirement lists in `apps/site/fixtures/compatibility/routes.json`.

## Releases

Releases run only in GitHub Actions (`.github/workflows/release.yml`, adapted
from [Smithy's release flow](https://github.com/moonrockz/smithy/blob/main/.github/workflows/release.yml)).
Ask the owner before opening or merging a release pull request; merging it is
the publication approval. The pull request sets the shared version with
`scripts/versions.mbtx set X.Y.Z` and adds the `## X.Y.Z` section to
`CHANGELOG.md`, and the workflow dry-runs its checks on it. After the merge the
workflow runs `mise run check`, publishes `pkgs/diagrams`
with the `MOONCAKES_USER_TOKEN` organization secret (an existing version counts
as published), and then creates the GitHub release `vX.Y.Z`.
Repository access to that secret must be verified before the first run.

### Python package

The PyPI project `diagrams.mbt` has its own version: `__version__` in
`apps/python-native/python/diagrams_mbt/__init__.py`. Ask the owner before you
change it. When a change of that version merges to `main`, the same Release
workflow cross-builds the wheels with zig, tests each wheel on its native
runner, and uploads them with PyPI trusted publishing from the job environment
`pypi`. It uploads nothing when PyPI already has the version. A PyPI version
cannot be uploaded again, so do not merge a version change before the
`Python wheels` checks pass on the pull request. Build the wheels locally with
`mise run python-native:wheels`. See [the Python docs](docs/python/how-it-works.md).

### npm packages

The npm packages `@moonrockz/diagrams` (`apps/npm/package`, compiled to JavaScript) and
`@moonrockz/diagrams-wasm` (`apps/npm/package-wasm`, compiled to WebAssembly) have one
version, independent of the library version: `version` in
`apps/npm/package/package.json`, and the same value in
`apps/npm/package-wasm/package.json`. `mise run validate:npm-versions` and the build fail
when the two differ. Ask the owner before you change the version or remove
`"private": true` from a manifest; the merge of that pull request is the publication
approval. The version change touches only the two `package.json` files: the build writes
the root entry point `index.js` of each package, which holds the version, so it is not
tracked. When the change merges to `main`, the same Release workflow builds both packages,
runs `test:npm` and `test:npm-consumer` (`npm-package.yml`), and publishes each verified
tarball with provenance from the job `npm` in the environment `npm`,
`@moonrockz/diagrams` first. It publishes nothing for a private package, for version
0.0.0 or for a version that the registry has, so a run that failed after the first
package publishes only the second when it runs again. An npm version cannot be published
again, so do not merge a version change before the `npm package` checks pass on the pull
request.

The job publishes with npm trusted publishing: the trusted publisher of each package
names the workflow `release.yml` and the environment `npm`. The trusted publisher allows
`npm publish` and not `npm dist-tag`; `npm publish` gives the new version the tag
`latest`. `@moonrockz/diagrams` requires two-factor authentication and refuses tokens, so
a publication from outside the workflow needs the owner's login.

npm configures a trusted publisher only for a package that is on the registry, so the
first publication of `@moonrockz/diagrams-wasm` uses the organization secret `NPM_TOKEN`
in its step of the job `npm` (design REL-3 of `add-npm-wasm-entry`). After that
publication:

1. The owner adds the trusted publisher of `@moonrockz/diagrams-wasm` (organization
   `moonrockz`, repository `diagrams.mbt`, workflow `release.yml`, environment `npm`,
   publish allowed) and sets the package to require two-factor authentication and refuse
   tokens.
2. A follow-up pull request removes `NODE_AUTH_TOKEN` and the `.npmrc` line from that
   step.
3. The owner deletes the secret `NPM_TOKEN` and revokes its token.

See [the JavaScript docs](docs/npm/getting-started.md).

## Commits and pull requests

- Use [Conventional Commits](https://www.conventionalcommits.org/), for example
  `feat(mermaid): add the flowchart parser` or `docs(openspec): propose add-diagram-model`.
- Do not add AI attribution lines to commits, pull requests or issues.
- Install the hooks with `mise run hooks:install`. Pre-commit checks formatting,
  compiler warnings and generated interfaces of the staged files. These checks read the
  working tree, so pre-commit first fails when a MoonBit file (`.mbt`, `.mbt.md`,
  `.mbti`, `.mbtx` or a `moon.*` manifest) is untracked, has unstaged changes, or is
  ignored by git but still read by moon. Build and dependency output in `_build/` and
  `.mooncakes/` does not count. Stage those changes, or set them aside, and commit again. Pre-push runs lint, workspace
  validation and tests.
- Commit the `pkg.generated.mbti` file of each package, as MoonBit convention
  recommends. `mise run lint` writes these files and fails when one is new or changed
  and not staged. Review the interface change, stage the file, and run lint again.
  Moon writes an interface only from a module's canonical backend, so a package that
  cannot build on that backend has no interface.
- CI must pass. The `ci-ok` job is the aggregate check.
