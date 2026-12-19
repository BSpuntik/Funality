# funality

<img src="assets/funality-logo-8175eb3b67a5.png" alt="funality" width="120">

Source modules for the existing Roblox client script. The standalone script remains the executable artifact; source files share a lexical runtime during assembly and are not independent Roblox ModuleScripts.

## Build

Node.js 18 or later; no npm dependencies or private source attachments required.

```sh
npm run build
```

Output: `dist/funality.luau`. Run its full contents in the supported client environment. Menu key: M. Bootstrap failures display a stage and error.

## Structure

- `src/features/`: one file per feature; edit Tail in `tail.luau` without rewriting Wings, UFO, or Realistic Cat.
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


Item Animate parses the toy currently held through the game GrabParts weld: hold it first, then press Parsing Item. It releases DestroyGrabLine and transfers that same toy to the animator. Supported HoldPart items use the bounded drop remote. Pick Item with mouse remains an explicit alternative, and no spawn controls are provided. Choose the body anchor (for example Right Arm or RightHand), scrub to a frame, and edit XYZ/RXYZ or use world gizmos. Numeric angles support complete turns such as 0 to 360 degrees. Play uses linear, smooth or step interpolation. World edit has Previous/Next/Play buttons and RMB camera rotation. The item editor freezes the local root while editing and restore its prior anchored state on Done/Stop/Unload. Item parts are massless/noncolliding, receive explicit NoCollisionConstraints against the avatar (including streamed parts), and use zero physics velocities instead of rotation feed-forward. Cross-avatar welds are disabled while the item is animated. Stop returns selected toys to their initial pose; this editor never creates or deletes replacement toys.

The item editor saves JSON presets in `funality/animations` when filesystem APIs exist, with session fallback otherwise. Their timelines are also included in full configs. A loaded item preset requires each track to be rebound to an existing matching toy with Parsing Item before Enable/Play. Presets do not contain live Roblox instance references. New editors and old feature regressions are checked offline; live physics/visibility must be verified in the target place.

The branch loader resolves the current GitHub commit through the public API (with a unique request ID), then downloads the immutable SHA URL. This avoids stale raw branch bundles. It makes two requests per launch and reports API/network failures instead of silently falling back to an old version. Use a commit-pinned loader for a reproducible offline release URL. The loader itself can be referenced by an immutable commit URL while still resolving the latest application revision.

## Car Suit

Car Suit uses the supplied turquoise block-car screenshot and the verified catalog items TetracubeI (5 SpacePoints) and TractorGreen (10 SpacePoints). The reference reconstruction contains 80 body rods and 24 tyre rods plus one native tractor: 530 points. A 15-point reserve leaves 55 free points in a 600-point house. Existing house contents are checked before spawning.

The reference was inspected at enlarged scale. Its identifying landmarks are a narrow, elongated body, a short broad roof, sloped A pillars, open trapezoidal windows, a short flat deck in front of the windscreen, and a convex nose which bends downward and wraps around the sides. The previous broad constant-slope slab has been removed. The new physical envelope has a length/width ratio checked between 2.2 and 2.8 (rather than the previous wide layout). Side panel centerlines move inward from plus/minus five to plus/minus 3.3 cube units. The roof returns to a four-unit depth and 6.4-unit width, with the driver still enclosed above the native tractor seat.

The nose is a closed shell: eight central crosswise bands follow a quarter-ellipse in side view, four tangent crown pieces blend into eight shoulder pieces, four skirt pieces close the lower sides and six lower pieces close the underside. Surface normals turn from upward to forward, and the lateral crown normals turn outward rather than retaining one flat ramp normal. Two chin pieces finish the lower edge. The flat hood/deck is only six longitudinal rods. Central door skins, fenders, rear quarter caps/deck and A/C pillars complete the body. Model previews inspect the layout in three-quarter, side and front projections; these box-based fixtures do not render the native sculpted mesh.

Native front-face orientation remains explicit: TetracubeI's sculpted front normal is mapped to each target's outward UpVector. Side and tyre normals face outward, roof/deck faces point up, and nose face normals follow its curvature. Sizes come from measured native rods and are never resized. Offline assertions check physical visible-part normals after attachment, including independent assemblies.

Each inset tyre uses six intersecting four-cube rods. Their centers move inward with the narrower body and remain behind the side skins. Measured radius aligns their lower edge to native tractor ground contact. Signed travel drives rotation; reverse unwinds it, parked throttle does not animate it, and long teleports are ignored. Front wheels smoothly steer; rear axles keep their direction. The native tractor wheels and suspension retain traction/collisions without hover/flight actuators. Automatic boarding, Board/Exit Car Suit, native speed, independent rod holds/gravity compensation, a 12-request-per-second ownership budget, Stop cleanup and failed-spawn retry are retained.

The offline suite now checks the long/narrow physical envelope, short roof/deck, curved top/front/lateral normals, closed nose sections and inset tyre proportions, in addition to the existing native tractor, placement, boarding, driving-follow, wheel, cleanup and retry checks. It does not establish an exact pixel match to a live Roblox rendering or recover geometry hidden by the supplied single view.

## Visual

The Visual tab contains three independent local effects. They do not spawn toys, change ownership or alter collision/physics. All controls persist through the existing configuration system; enabling saved effects remains opt-in when loading a config.

- **Shader** controls Lighting brightness/time/exposure, ambient/outdoor/fog colors, shadows/softness, diffuse/specular strength, color correction, bloom, atmosphere, sun rays, blur and depth of field. Presets are Natural, Anime, Galaxy, Chaos and Cinematic. Anime/Galaxy/Chaos sky asset IDs and reference parameters come from the shader section of the user-provided source; the lifecycle and manual controls are implemented here. Choose Default to preserve the place sky, or Custom to enter the six skybox image IDs. Original skies and atmospheres are temporarily detached and restored rather than destroyed; existing unrelated post effects are temporarily disabled and restored on Stop.
- **Reflected World** applies Glass, SmoothPlastic, Metal or Foil with adjustable reflectance, minimum transparency and optional tint. A toggle includes/excludes spawned toys. Player characters, invisible helpers and Terrain retain their appearance. This is native sky/environment reflection, not a real-time mirror of surrounding players or buildings; see [Roblox's Glass explanation](https://devforum.roblox.com/t/introducing-new-material-glass/64231). World updates are queued in batches of at most 120 parts per heartbeat, including streamed objects.
- **Pallet Custom** targets PalletLightBrown in owned toy folders/house by default, with an All pallets scope. Choose material/color, transparency from 0 to 1, reflectance, glow and bloom settings. Add an image using a Roblox image ID, local file path or a direct PNG/JPEG URL. External/local images require getcustomasset or getsynasset; web images also require writefile. Direct downloads validate PNG/JPEG signatures and a 10 MB response limit and cache under funality/images. Webpages are rejected, errors keep the last valid image, and late responses cannot overwrite a newer selection. Images stretch as decals or tile as textures on top/bottom or all six faces of visible physical pallet parts; existing decals are hidden temporarily and restored. Native gaps between slats remain. Tile size, image tint and image transparency are adjustable.

Pallet styling takes precedence over world reflection. Turning either effect off recomputes the remaining layer and restores the original material, variant, color, reflectance and transparency when neither applies. New pallets are styled automatically; Refresh visual objects rescans after changes to plot ownership. Neon plus a separate bloom effect provides pallet glow, but [Roblox bloom](https://create.roblox.com/docs/reference/engine/classes/BloomEffect) also affects other bright areas in the view. Stop/Unload removes owned images/effects and restores original appearance. No live rendering or multiplayer-visible appearance is claimed by the offline suite.

Tests exercise actual Airflow menu construction, shader presets/live settings/original sky restoration, both appearance-layer toggle orders, streaming, native decal restoration, transparent pallet re-editing, URL/cache/error and stale-response paths, Color3 JSON round trips and validation, zero toy spawns and full Unload restoration. Color pickers are reconstructed from encoded Color3 values when configs load.

## Realistic Cat

A separate large animated cat built in an owned or free house from 83 PalletLightBrown pallets, 21 Flatscreen Televisions and 11 LadderLightBrown ladders (115 toys). Its overlapping shell forms a rounded torso, haunches, four legs and broad paws, a shorter muzzle with cheeks, recessed dark pupils and separated pointed ears. Four ladders connect the paws to the legs, four form whiskers, and three form a long articulated tail. All visible geometry comes from the requested game toys; invisible targets only control placement.

The torso is a dense wooden shell: five overlapping eight-panel pallet rows, eight end-cap panels and an inner panel. Alternating rows turn the pallet grain across adjacent rows. The head has eight side panels and eight top/bottom cap panels; neck, ears, cheeks and haunches also use pallets. Televisions are reserved for lower legs, toes, eyes, brows and nose. Spacing is scaled once from the first pallet's measured bounding dimensions, keeping overlap when runtime toy sizes differ. Offline radial/end-cap coverage samples check for gaps between panel footprints; normal slat gaps in the original pallet asset remain part of the material.

The layout has a hard maximum of 115 toys at five points each: 575 points. With 15 reserved points, it uses 590 of a 600-point house, leaving 10 spare. Before spawning, the builder checks the layout and counts existing house toys, allowing for matching unclaimed toys it can reuse. A full house fails before creating a partial model.

The default television identifier is the verified game-catalog key `TelevisionFlatscreen` (FakeName `Flatscreen Television`, price 200, SpacePoints 5). It is spawned directly; no existing television or visible runtime catalog is required. The Materials textbox remains an optional exact-name override.

For televisions the rig waits for a visible physical part instead of accepting an early SoundPart marker as the root. The main panel is placed and held immediately. The controller validates physics ownership through the executor's isnetworkowner function when available, falling back to ReceiveAge instead of trusting a stale PartOwner label. Bounded ownership renewal is proactive, with priority for lost assemblies; steady-state requests are limited to 12 per second with a small token budget. Root/stand holding also reports the failing part name and state if the server refuses control. Offline fixtures include an invisible sound marker, a delayed visible panel and an independent stand, without requiring any pre-spawned television.

Toy holding keeps position/orientation constraints active for owned parts, with gravity compensation at every independent assembly. Separate television stands and other unwelded pieces retain their captured offsets instead of only moving the toy root. Late-arriving pieces are added to the hold set and ownership is periodically checked. Temporary ownership loss keeps the original toy and uses a fair, bounded request queue; it never deletes or respawns an existing panel. Missing local constraints are rebuilt on the surviving toy at its current target without visiting the house. Only a genuinely removed toy needs replacement. A rejected replacement leaves the rest of the cat active and retries after a 15-second cooldown. Newly created holds are removed on repair/Stop. Stabilization uses no local Anchored changes and adds no spawned toys, so the 115-toy budget is unchanged. Offline checks displace the real fixture assemblies, apply falling/spinning velocities and verify active constraints, gravity balance, ownership recovery and unwelded/late-part handling.

Movement is enabled by default. The native R6 character sits inside the head and drives the model through ordinary Humanoid movement with adjusted HipHeight, WalkSpeed and JumpPower. WASD walks with a four-beat gait, eased stance/swing curves, rounded foot lifts, filtered paw positions and smoothly rolling paws. Subtle shoulder sway and breathing keep the torso from looking rigid. The three connected ladder tail sections rise and sway more strongly while walking. Each segment uses its own measured toy length; smoothed joint directions and transported width axes avoid roll flips during upright/crouched pose changes. Three close-fitting television panels per leg share the ladder frame, including its movement and tilt, to give the legs volume without detached panels. Space (or the Jump button) first crouches for an adjustable preparation interval, then launches a native jump with a configurable one-shot horizontal pounce. The hind legs push off and both pairs blend into a tuck. A filtered descent blend reaches the front paws forward without an abrupt velocity-sign pose switch, then a 0.38-second landing phase compresses and releases the body. C toggles sitting on the haunches with rear paws tucked forward and the tail wrapped near the feet. Whiskers sway from their roots, each ear pair pivots near its base, eyes glance sideways, the brows close over the eyes for periodic blinks, and the two muzzle panels form a moving lower jaw. These reuse the existing 115 toys. Facial animation strength and blinking can be adjusted. Controls also adjust walk speed, gait tempo, turn smoothing, jump power, forward dash, preparation duration, tail sway/speed and the sit key. Turning uses a horizontal heading, exponential smoothing and a maximum angular rate; default responsiveness is 3 with a 135-degree-per-second cap. Cat assembly velocities are bounded to 60 studs/second and 4 radians/second, while other features retain their own defaults. Turning Cat movement enabled off leaves a fixed sculpture. Stop restores character settings, jump availability and input bindings. Repair trips suspend motion while the builder briefly visits the house.

Offline checks cover the player/head alignment, separated ears, connected ladder legs and tail, walking stance/swing and paw roll, five facial groups and disabling expressions, sit pose, prepared native forward pounce and gradual landing reach, fair recovery of 40 assemblies during sustained ownership loss, in-place head-constraint rebuilding, nonfatal rejected replacements with retry cooldown, limited 180-degree turns, repair and character/input restoration, along with spawning, material counts, collision handling, failed-build cleanup and Retry. These use mocked Humanoid physics. Runtime asset dimensions, television stands, surface text and actual Humanoid floor handling can affect the result, so appearance and movement still require checking in Roblox. The old Cat Mech feature has been removed.

## Centipede

Enable Centipede directly builds the default Mini layout: 24 overlapping pallet sections at 3.5-stud spacing, one leg pair every two sections (12 pairs), two front antenna pairs and one rear pair, totaling 24 pallets and 30 ladders. It builds in a house, at height 8 and speed 80. There is no separate reference-build button. Saved custom configurations can override defaults.

The reference is the supplied 52-second clip: the dense body and walking wave at 11–13 seconds, paired end antennae, and sequential bends during the climb at 18–20 seconds. This is a recreation from visible motion, not extracted source code. Small phase-shifted sweeps and foot lifts travel along the body. Both front antenna pairs start inside the measured head pallet bounds. The upper pair attaches near the outer edges and angles upward; its adjustable spread is capped at the pallet edge to keep the bases connected. The lower pair starts closer together and extends almost horizontally. Separate smooth yaw/pitch phases move both pairs even while stationary. Original ladder lengths are preserved. Front antenna height controls the upper tip elevation, and all selected values persist in configurations.

Upper antennae and Lower antennae have independent angle, spread and motion-speed controls. Angles range from -45 to 70 degrees; speeds range from 0 to 6. Phase advances by elapsed time at the chosen speed, so changing speed does not reset animation and zero freezes only that pair. Spread is capped at the measured pallet edge so antenna bases remain connected.

Separate upper and rear FireworkSparkler toggles place two real sparklers on the selected antenna tips. A running Centipede automatically rebuilds after these toggles change. Each sparkler costs 20 inventory points (80 points for all four); capacity is checked before spawning. Pallets/ladders build in the house, while sparklers spawn outside it with movement paused, then the character returns to the assembly. Sparkler attachment does not change the measured ladder length. Stop, failed capacity checks and cancelled builds restore movement and inventory mode; removed sparklers can repair and failed builds can Retry.

Fix wall is enabled by default and can be disabled. It uses a stable upward/downward basis on vertical walls (W climbs, S descends), probes beside missing center rays at seams, rejects opposite-facing surface hits and prevents immediate reversal to the previous surface during a corner transition. This supplements the existing smoothed, sequential segment climb. Offline tests cover a near-parallel camera and missing center wall rays; live map geometry still needs in-game verification.

Body count supports 3–32 sections, spacing 3–14 studs and leg interval 1–3. Gait sweep (0–25 degrees), wave spacing (2–12 sections), antenna lift and rear antennae are adjustable. Disabling gait sweep retains a straight local leg plane. Body count, spacing, leg interval and rear-antenna changes require rebuilding. Mini and Big remain separate modes.

Centipede has two modes using real PalletLightBrown segments and LadderLightBrown legs/antennae. Mini uses one ladder per leg; up to six segments at spacing 10 or less builds on the spot. More segments or wider spacing automatically claim/enter an owned or free house. Big uses two-piece legs and always builds in a house. Body count, leg interval and rear antennae determine the toy count. Repairs temporarily enter the house inventory and restore the walking body's position.

Body segments form a chain with shared endpoints and fixed link lengths. Links intersect the recorded head route at their own positions, preserving the surface normal there: front segments climb first while rear segments stay on the floor until they reach the bend. The head approaches wall clearance before climbing; ledge transitions have bounded travel, avoiding sudden position jumps. Surface queries subdivide movement into steps of at most two studs. Speed is 40–500 studs/s (default 80), applied directly without reducing travel through position smoothing.

Live controls include body height (3–40, slider or numeric input), leg hip height (-8–8), leg sweep angle (-70–70 degrees), Big knee bend angle (-60–80 degrees), step lift (0–20), turn response, body response and swing fraction. Numeric height updates the same saved slider, so configuration reloads have one source of truth. Body-height changes blend over time and update the full stored route. Segment rotations also blend while preserving shared endpoints. Lower body response gives slower, smoother turns.

Legs lift in alternating waves within each segment's local stance plane, keeping their forward/back angle instead of dragging a planted world-space foot behind a moving body. Mini uses one rigid ladder per leg; Big uses two-link IK in the same plane. Knee angle changes stance reach rather than twisting a leg out of that plane. Ladder alignment uses its longest and thinnest bounding axes; roll remains tied to the segment even near a vertical leg pose. Original toy dimensions are preserved.

Surface queries exclude every player's SpawnedInToys folder, all PlotItems, character bodies and feature resources. Unanchored hits are skipped and rays continue to the map behind them. Small same-plane offsets up to 2.5 studs and slight normal variations are ignored; short vertical obstacles do not trigger wall climbing. Surface rays handle floor/wall/top-ledge transitions; missing support holds the previous contact. Jump is disabled, and Stop restores movement, jump settings and collisions. Mode, segment count and spacing require rebuild. Close the menu for WASD or mobile controls. Movement is mutually exclusive with Spider Legs, Blobman Control All, UFO and Realistic Cat.

Saturn Frozen mode locks its center only. Planet and ring rotation continue at the configured speed.

The header uses the supplied custom PNG logo. It is cached at `funality/assets` via executor filesystem APIs and registered using `getcustomasset` (or `getsynasset`). Loading runs after GUI creation and never blocks menu startup; unsupported executors report the missing capability without stopping features.
