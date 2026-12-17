# funality

Source modules for the existing Roblox client script. The standalone script remains the executable artifact; source files share a lexical runtime during assembly and are not independent Roblox ModuleScripts.

## Build

Node.js 18 or later; no npm dependencies or private source attachments required.

```sh
npm run build
```

Output: `dist/funality.luau`. Run its full contents in the supported client environment. Menu key: M. Bootstrap failures display a stage and error.

## Structure

- `src/features/`: one file per feature; edit Car Suit in `car-suit.luau` without rewriting Wings, Tail, UFO, or Cat Mech.
- `src/core/`: lifecycle, ownership, spawn queue, recovery, inventory, house helpers, configuration and cursor/editor input.
- `vendor/airflow.luau`: original Airflow UI. Its MIT notice is preserved in the bundle.
- `scripts/library-lifetime.cjs`: scoped cleanup and PlayerGui compatibility patches.
- `modules.json`: deterministic dependency order. A feature uses its existing local scope; shared helpers remain in the common assembled scope.
- `tests/`: offline regression tests, including the actual Airflow menu API and startup diagnostics.

## Checks

Install the official Luau CLI and compiler, then run `npm test`. If not on PATH, set `LUAU_BIN` and `LUAU_COMPILE_BIN` to their executable paths. Tests model client behavior and do not verify live replication or appearance in Roblox. Shared-runtime changes can still affect multiple features; the full regression suite must pass before publishing.

## GitHub workflow

1. Edit the relevant source module.
2. Run `npm test` and inspect the generated bundle.
3. Commit both source changes and `dist/funality.luau` together.
4. Publish to the selected public repository. Never publish account credentials or personal config files.

A GitHub loader can download the single generated bundle, avoiding a separate HTTP request for every feature. Its real repository URL is configured after repository connection. For reproducible releases, use a commit SHA in the raw URL; a branch URL intentionally follows updates. A public repository makes all included source visible.

## Source provenance

Feature implementations were migrated from the current working funality build and the user-provided scripts. Airflow is credited in `vendor/Airflow-LICENSE.txt`. No blanket license is asserted for third-party feature code; confirm redistribution rights before publication.

Generate a loader after the repository exists: `node scripts/loader.cjs OWNER/REPO COMMIT_SHA_OR_BRANCH`. It writes `dist/loader.luau` with the provided URL; no account or repository is guessed.
