# funality

Source modules for the existing Roblox client script. The standalone script remains the executable artifact; source files share a lexical runtime during assembly and are not independent Roblox ModuleScripts.

## Build

Node.js 18 or later; no npm dependencies or private source attachments required.

```sh
npm run build
```

Output: `dist/funality.luau`. Run its full contents in the supported client environment. Menu key: M. Bootstrap failures display a stage and error.

## Structure

- `src/features/`: one file per feature; edit Tail in `tail.luau` without rewriting Wings, Tail, UFO, or Cat Mech.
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

## Animation editors

Player Animate uses the Figure Grab physics approach from the supplied source and supports only R6. Its neutral pose comes from the R6 joints (with canonical R6 offsets as fallback), never the current ragdoll positions. A hidden local animation-evaluation rig plays the character Animate idle/walk assets, falling back to classic R6 assets; its joint transforms drive the real physical figure while self ragdoll is active. The evaluator is not a visible replacement model. Self movement rotates the figure toward travel; Stop and re-enable assemble the same bind pose. The server must grant ownership of the physical body parts. Auto prepare figure uses the supplied game RagdollRemote for your character, and the bounded pallet method for another figure. It verifies the real Ragdolled flag; rejected preparation reports an error and allows retry. Self ragdoll started here is refreshed during playback and released on Stop. Add a body-part track, edit frames/XYZ/angles, and enable the figure. Copy Anim layers a track on your current avatar pose; disabling it uses the target's captured pose. This is a physical figure with ground-supported self movement using WASD while the menu is closed; missing floor holds the last supported position. It is not the normal Humanoid walk animation. Server-side ownership policy controls what replicates.

Item Animate parses the toy currently held through the game GrabParts weld: hold it first, then press Parsing Item. It releases DestroyGrabLine and transfers that same toy to the animator. Supported HoldPart items use the bounded drop remote. Pick Item with mouse remains an explicit alternative, and no spawn controls are provided. Choose the body anchor (for example Right Arm or RightHand), scrub to a frame, and edit XYZ/RXYZ or use world gizmos. Numeric angles support complete turns such as 0 to 360 degrees. Play uses linear, smooth or step interpolation. World edit has Previous/Next/Play buttons and RMB camera rotation. Both animation editors freeze the local root while editing and restore its prior anchored state on Done/Stop/Unload. Item parts are massless/noncolliding, receive explicit NoCollisionConstraints against the avatar (including streamed parts), and use zero physics velocities instead of rotation feed-forward. Cross-avatar welds are disabled while the item is animated. Stop returns selected toys to their initial pose; this editor never creates or deletes replacement toys.

Both editors save JSON presets in `funality/animations` when filesystem APIs exist, with session fallback otherwise. Their timelines are also included in full configs. A loaded item preset requires each track to be rebound to an existing matching toy with Parsing Item before Enable/Play. Player presets require an available physical target. Lost limb ownership pauses only that part, with requests bounded to five seconds; Retry figure ownership starts another attempt. Presets do not contain live Roblox instance references. New editors and old feature regressions are checked offline; live physics/visibility must be verified in the target place.

The branch loader resolves the current GitHub commit through the public API (with a unique request ID), then downloads the immutable SHA URL. This avoids stale raw branch bundles. It makes two requests per launch and reports API/network failures instead of silently falling back to an old version. Use a commit-pinned loader for a reproducible offline release URL. The loader itself can be referenced by an immutable commit URL while still resolving the latest application revision.
