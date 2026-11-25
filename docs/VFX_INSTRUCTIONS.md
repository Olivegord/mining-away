# VFX instructions — owner feedback and implementation

## November 25 (late) — showcase attacks from the place's own VFX pack; the current dig laser in the showcase

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md) (look at well-liked Roblox VFX on YouTube, make a few from this game's assets, show them with drones in the showcase, and add the current laser drones there). Code: `src/ShowcaseVFX.lua` (embedded in `LaserShowcase` by `tools/build.py`), stations in `src/LaserShowcase.lua`.

- **Research** (videos with hundreds to 1.7K comments, e.g. nearunderstandings "the 4 steps people use to make amazing particles", Ampro "Roblox VFX Tutorial 5k Special", Twist VFX "How to Make Slash VFX", dantealacarte on impact frames; Roblox's Beam and ParticleEmitter docs): one emitter per job (core, flash, sparks, ring, smoke, embers); stacked beams (wide soft outer, textured middle, white core, small ZOffsets, LightEmission 1); shockwave meshes scaled up while they fade; streak sparks (VelocityParallel, Squash); fade in and out so nothing pops; a slow anticipation, an instant release, a slow aftermath; an impact frame on the target.
- **Assets used** (all already in the place; nothing uploaded): flipbooks from `Workspace.Model` (Grid8x8 lightning `10546855182…10546953217`, strikes `10547087675…10762069832`, hit sparks `10536437810/10536326678/10536249118`, flame `10768400687`; Grid4x4 explosion `12782553831`), its beam textures (`5320395241`, `5830549480`, `4537255327`), and meshes from `Workspace.VFX` drawn with SpecialMesh by id (brush rings `6026280687/6026279643/6026280813`, swirl rings `5922911757/5922911934/5922912225`, blade arcs `5697180112`, spike crown `5926727048`, inward shock `6220387416`, fireball `6553027596`). A flipbook particle plays its frames once over its lifetime (`OneShot`), so lifetime sets its speed.
- **RAILGUN** (cyan, Lancer body): three swirl rings spin in under the muzzle while motes are pulled in and the light swells, the drone trembles; the slug is three stacked beams (soft outer, textured, white core) at full width for 0.42 s; hit-spark flipbook at the muzzle, strike flipbook, colour and white brush rings, streak sparks, smoke, a white flash on the rock; embers lift for 2 s; the drone recoils up.
- **TESLA ARC** (violet, Resonator body): small lightning flipbooks snap around the drone faster and faster; three strikes 0.3 s apart, each a hand-drawn bolt (upright flipbook sized to the gap) with two arcs that take a new curve each frame; a strike flipbook and a white brush ring to finish; arcs crawl over the rock for 1.8 s.
- **METEOR** (orange, Starforge body): a flare beam goes up; a red brush-ring target spins and tightens on the rock; a fireball with flame flipbooks and a trail drops on a slant; the explosion sheet (kept at 8.5 studs: it is low resolution), a strike, a crown of blade arcs, two rings, spray, seven rubble pieces on code arcs; smoke and embers after.
- **VORTEX DRILL** (teal, Singularity body): a column of swirl rings screws down to the rock, then spins hard and tightens while the rock throws sparks; an inward shock collapses into it; a burst of rings, a strike and a low spike crown.
- **Lights** are kept small (impact 3.5–7 brightness, 13–18 studs) after the first pass lit the whole grid (owner, Nov 19/22: no flashbang light).
- **DIG LASER (CURRENT)**: the field's Striker (`DigCube.STYLES.Striker`, orange) on its `FunFX.paintCube` body, drawn by `Presentation:queueMiningBeam` with `dig=true`, `cube=true` (the reference laser path the field uses), plus the field's contact sparks. The old blue BeamVFX laser stays as FIELD LASER (OLD).
- Seen in two muted recorded Plays (contact sheets of the clips); not judged by the owner.

## November 23 (evening) — the Nov 22 12:45 debris is the standard again; depth ramp; pits

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). **This supersedes the debris sections below** (aimed throws, further/higher throws, hinged halves and chain hops, scorched rubble, light chips): they are kept in code behind `V.CLASSIC_RUBBLE=false` only.
- **Debris** (`CLASSIC_FX` in `DigCubeView.lua`, from `578ded8`): the rock's own colour (lerp to `SHARD_DARK` by .06-.3 at random), `SHARD_GAP` .9, release velocity out 6-12 + up 14-24 studs/s with angular (+-9, +-5, +-9), `PhysicalProperties(2.6,.6,.12)` (owner later that night: "some force ... just not nearly as much"; `578ded8` itself was out 2-6, up 5-11, friction .8), rests until `RUBBLE_REST` 1.15 s then lowest first every `RUBBLE_STEP` .07 s. Do not make rubble fly, darken it by the hit, or add per-type throws without the owner asking.
- **Depth**: `DigCube.LAYER_HUES` is the pastel rainbow of `pastel-dim/pit.png` (owner, later that night), a different hue per layer and dimmed toward the bottom (`LAYER_DEEPEN`); keep neighbouring layers clearly different. Do not brighten the lighting to get the pastel look. Plots are stepped pits (`DigCube.plotCells`), never undercut.
- **Target outline**: `TARGET_LINE` own .2 / other .65, `TARGET_FILL` own .84.

## November 23 — no hold before the rubble; freezes; frantic radial jitter

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md).
- **No rock-only pause:** `SPLIT_HOLD` 0; a split half releases at its hop (`CHAIN_STEP` .05, + ≤.015) with angular velocity `SPLIT_SPIN` 7–12 rad/s about its hinge axis and `SPLIT_PUSH` 3–6 studs/s off its side (not for column, crumble or levitate). Every hold of your own non-gem break now calls `ctx.freeze(hold,{light=true})` (`frozeFor` guards a double freeze with the big-break pause). `freezeGame` light scans `DigCubeFX` and the local FX folder for particle emitters; the full freeze still scans the workspace. The Striker's char split keeps its own open-then-crumble motion.
- **Frantic** (`FRANTIC_*`, `RockChunks.step` `s.frantic={amp,fps,center}`): fr = progress^1.7 × mined. Chunks: a per-frame radial shove (noise + .35, × amp) out from the hit with .45 sideways and .5 upward kicks; stop-motion at 10→30 fps (instead of 8). Whole piece: .008→.11 studs at 28→70 Hz, a little vertical. The beam ripple's amplitude follows overall progress too.

## November 23 — target only while mined; aimed rubble; ore crystals

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md).
- **Target** (`TARGET_*`): `proxy.mined` eases toward 1 while the drone's `cutting` flag is set and back to 0 otherwise (.18 s); the raise (.55) and the Highlight (disabled at 0) scale with it. Own outline .45, others .8; own fill .9, others none; a gentle 7 Hz pulse toward white while cut.
- **Aimed rubble** (`V:aimShard`, `DEBRIS_REACH` 2.5–6 studs × the role's spread × near, `DEBRIS_APEX` 1.4–9 studs × the role's height × near): the landing height comes from a ray onto the chunk holder's rock; vy reaches the apex, vh lands it there. `DigRubbleFresh` (server-registered, collides with nothing) while rising; the client switches a piece to `DigRubble` when its vertical speed turns negative. Slowness doesn't start a shrink while rising. Light chips rise 3.5× the chunks' highest arc.
- **Ore** (`buildGeode`, `ORE_*`): socket (cell top lerped .62 toward `SHARD_DARK`), root glow (cell polygon at .42 scale, Neon), 3–5 crystals (more with tier): the middle one upright, `ORE_HEIGHT` 1.5–3.4 studs by cell radius, the rest .5–.78 of that leaning .32–.62 rad outward, sunk 25%. Each is a `GemAppearance.make` gem with its inner parts welded so shake and rise move it whole. Emergence in `stepGeodes` (ease-out-back, a quarter turn of untwist); motes and glints stay off until settled, then a glint `lightFlash`. `sealBeat` throws a .37-stud crust slab of the cell as rubble with the cutting role's throw. `tenseGeode`, arcs, rays and the opening are unchanged and act on the crystals.

## November 23 — raised targets, every cell splits in a chain, debris thrown by physics, bigger cells

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md) (readability: "clear standout targets"; keep the debris but make it fly further with physics and a visible cause; a split per cell and a chain from the beam cell; bigger, deeper cells).
- **Target** (`DigCubeView`, `TARGET_*`): every crack proxy rises `TARGET_RAISE` .7 studs over `TARGET_RISE` .22 s on top of each role's own motion. Its Highlight is the drone's primary color (fill .78 own / .9 others, outline .15 / .55, pulsing to white while cut); others' pieces get one too while fewer than 24 are live (Roblox draws at most 31).
- **Split and chain** (`SPLIT_*`, `CHAIN_STEP`, in `V:shards`): unless the role has its own break (Striker char plane, Halver halves, Gridcutter grid, Singularity implosion, Bubbler glass), each cell is cut along the line through its middle that points at the hit, each half is split into the role's pieces, drawn whole (k .985) and tipped open on a hinge at its outer foot by `charPose` (angle .2–.3 rad, start = hop × .085 s; hops by BFS over same-layer neighbors from the cell nearest the hit). The piece cap keeps cells in hop order so the chain always starts at the beam. Release = start + `SPLIT_HOLD` .2 s (+ ≤.04); the role's ring/waves/rows timing is replaced by the chain, crumble/levitate/fountain add theirs.
- **Throw** (`DEBRIS_*`): out speed × 1.6, up × 1.2, both × up to 1.35 for cells by the hit (1 at 10 studs); direction is away from the beam, leaning to the half's side. Light chips get the strongest throw. Rubble collides with the new `DigRock` group (server sets it on every BasePart under `DigField`), so it lands on the real rock; the invisible hole floor stays (margin 14 studs).
- **Cells** (`DigCube`): `LAYERS` 9, `CELL_SCALE` 1.4 on each layer's cut size, `HP_SCALE` .23, `BASE_CUT_AREA` 94, line lanes scaled, gems per volume kept (`GEM_MAX_PER_CELL` 2).
- Not seen in Play: the hinge angles, hold, throw strength and how rubble settles on the rock need an owner look.

## November 22 — no Striker char split at all; thinner dig layers

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). The large/huge-chunk Striker variant (`ROLE_FX.Lc`: blacken toward (28,22,22), two charred halves falling open) still ran, so it is removed with its `charStriker`/`cellChar` plumbing. Every Striker now cuts the classic terraces with the light warm scorch (`ROLE_FX.L`). Do not bring the char split back for the laser miners. The Dig Cube keeps its 44-stud depth but has 14 layers (about 3.1 studs each, was 10 at 4.4); hardness, depth pull, hues, ore tiers, treasure depth and the shot's deep layer are scaled by depth, so the bottom is as hard as before and the crater walls slope about 30 degrees. Tests: dig cube (terrace fingerprint refreshed, stage structure unchanged), dig flow, rock chunks, fun FX, beam VFX. Not seen in Play.

## November 22 — char split only for big-chunk Strikers; smoother painted attacks

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md).
- **Black rock / split:** every starter drone is a Striker, so the Striker's char split (piece darkens toward black, two charred halves fall open) ran on nearly every rock. Now only Strikers whose `DigChunkSize` is `large` or `huge` char and split (`ROLE_FX.Lc`, chosen per cell from the drone that cut it: `DigCubeView.charStriker`, `cellChar`, `V:roleFx`). Tiny/medium Strikers (`ROLE_FX.L`) cut the classic terraces with a light warm scorch (tone (112,84,62), cap .22) and plain rubble.
- **Choppy attacks:** the crescent crossfades between twelve painted frames sampled from its key poses (was six hard swaps); the bolt drifts every frame (was quantized to 24 fps), with no 61 Hz width wobble, one crown per strike (no 14 fps flicker) and a gentle light flicker; the star's size twinkle is 7 Hz and ±6% (was 37 Hz ±12%); the gallery moves its star every frame (the display rocks still step at 30 fps). The Crescent shear, Stormcaller jolt and Starfall heave on the rock ease continuously instead of in steps.
- Tests: rock chunks, dig cube, dig flow, fun FX and beam pass. Not seen in Play.

## November 22 — Crescent, Starfall and Stormcaller (painted attacks)

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Branch `codex/new-attacks`. Code: `src/StrikeArt.lua` (embedded in RoleEffectView by `tools/build.py`; the client bundle is at Luau's 200-local limit, so it is not a top-level module; DigCubeView uses `RoleEffectView.StrikeArt`).

- **Slots:** the three dormant types are repurposed, so saved fleets and persistence are untouched: Gridcutter → **Crescent** (`G`, pulse kernel), Starforge → **Starfall** (`M`, shot kernel, shape `Star`, keeps its gem tier-up), Resonator → **Stormcaller** (`V`, pulse kernel, keeps its chain into neighbours). All three are in `DroneCatalog.ACTIVE`, the dig test crew and the drone gallery. Field (non-dig) behaviour of these kinds is unchanged.
- **Rendering rule learned in Studio:** a Beam (and a Trail) ignores an EditableImage `TextureContent` (draws a blank sheet); Decals, SurfaceGui and BillboardGui images do show it. Painted shapes therefore go on SurfaceGui/BillboardGui images (unlit, so they glow); beams use plain colors or built-in textures.
- **Crescent:** six painted frames (192², EditableImage): an outer circle minus an offset inner one; gradient blue-violet tail → lilac → pink → cream leading tip; cloud-shaped bites from the inner edge, full gaps near the tail, a few floating holes; a cream glow outside the bright rim. Frames sweep the tip in, then dissolve the tail and widen the gaps (0.34 s). The sheet stands in a plane tilted 14–32° from upright through the hit, turning ~30° through the cut; a neon seam glows where it crosses the surface; four-point sparkles shed off the bright edge. Rock (`SIG.G`): each slash leaves a cut line at a new angle; the rock past it slides off along the cut in three stop-motion steps and sinks; the cut glows pale pink 0.45 s. Final break: pieces thrown along the slash (`jet`) with pastel motes.
- **Starfall:** a star (BillboardGui of the game's approved lens glint `rbxassetid://77624818077620`, `assets/drone-vfx/striated-four-point-glint.png`, in a soft blue glow; owner rejected a painted flare: "there already exist lens flares in the files of the game") charges under the drone, then flies a swooping cubic with a slowing wobble (0.72 s). Trail per the owner: a Trail whose `WidthScale` saw-tooths into barbs (`featherWidth`), blue, plus a thin white quill trail; blue dots and twinkles. Impact: the `VERSION 2` Pressure Strike (`src/PressureStrikeV2.lua`, a copy of `tools/vfx_version2/PressureStrikeV2.lua` because the installer bundles `src/` only) in a cool blue palette, scale 0.15, only t 0.84–1.72 at 1.55× speed, light ×0.3; two pooled rigs. The rock does not react until the star lands (`SIG.M`), then heaves up and out.
- **Stormcaller:** five joints (three elbows) that swing across the camera's view, drifting on smooth noise sampled at 24 fps while it holds (0.36 s), straight strokes of steady width tapering toward the bite, joined at each bend by round caps (camera-facing violet and white discs). Owner rejected the first elbows (flared plates and pinched joints: "the elbows of the electric look bad"). Layers: deep blue glow (glowLight), violet rim, white core. A short fork, violet sparks, a flickering light, and at the bite a BillboardGui electric crown (three painted variants: white blades fanning from a hot orb in a magenta glow). Rock (`SIG.V`): scorches around each bite (wider every strike) and jolts violet for 0.3 s. Chain links get a small arc from the last Stormcaller break.
- **Preview:** `python3 tools/studio_strike_preview.py OUT_DIR` poses all three in shared Edit (temporary, non-archivable, removed after; holds the install lock). Stills in `docs/review/media/new-attacks/`. Motion, the feather trail and particles are not judged by stills. **Not seen in Play.**
- Tests: dig cube, dig flow (14 roles incl. throughput band, star shots, pulses), fun FX, beam, geodes, mining flight pass; rock chunks passes every new check but fails the pre-existing Striker ripple-delay check (fails identically on the untouched integration commit).

## November 22 — the piece being mined reads dark at once; depth gradient kept

Owner: "some blackening is still needed. its impossible to see what you are mining" and "make sure the color gradient as you dig still exists". While a drone cuts, a piece shows `MINING_MARK` (.4) of its role's darkening at once, then deepens with the work (`DigCubeView.crackStage`). Striker: tone (34,26,24), cap .68, start .5 (about a third dark as the beam bites, two thirds by the break; never black, no split). The lilac-to-slate depth ramp is unchanged; the even-layer bands sit on top of it (top layer about (148,147,172), bottom about (70,64,94)).

## November 22 — Striker blackening and layer bands back

Owner: "there should still be blackening of rock and color differences between layers!" after the char split was removed. Striker `proxy` tone (34,26,24), cap .5 (the cut cell goes about halfway to charcoal, never black, no split); rubble dark .06–.16, near .35, dcap .45. Even layers are `DigCube.LAYER_BAND` (.14) darker and slightly warmer so thin neighbors read apart. Do not bring back the full black char split.

## November 23 — rubble timed + velocity mix; dark scorched rubble back (supersedes the shrink and black caps below)

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). `DigCubeView` loose rubble: `shrinkAt` when speed < `RUBBLE_SLOW` 3 after `RUBBLE_SETTLE` 0.3 s, or when `stepSinks` reaches it (from `RUBBLE_REST` 1.15 s, lowest first, one per `RUBBLE_STEP` 0.07 s; loose pieces are no longer anchored by it, they shrink while tumbling), or at 2.8 s. `RUBBLE_SHRINK` 0.85 → 0.42 s. `DARK_MAX` .5 → .9; Striker rubble `dark={.06,.2},near=.6,dcap=.85`; Ramiel rubble `dark={.7,.8},dcap=.9,scorch=(12,6,10)` as before `5fc5cfc`. Proxy (piece being cut) shading unchanged. Tests: `test_rock_chunks.py`. Not seen in Play.

## November 22 — first pastel light restored (supersedes the lighting part below)

Owner: "revert the FIRST instance of the pastel look. with the blue sky, bright sun, washed colors". `Fun.DARKEN` is gone; `Fun.colorPop` only adds the `53ebe40` grade (saturation −.16, contrast .03) over the authored washed daylight from `6ff08f1` (13:30, brightness 2.6, exposure .15, pale blue haze). Do not reintroduce client darkening without a request. The strata note below still applies.

## November 22 — pastel strata and midday sky reverted

Owner: "fully revert the pastel colors and the blue sky". `d74413c` is reverted: `DigCube.LAYER_HUES` the cool pastel family again (`LAYER_MUTE` .14, `LAYER_VALUE` .86, stone (150,150,166)), and `FunFX.DARKEN` back to sun ×.72, ambient ×.8, outdoor ×.74, haze ×.7, density ×.9, clock 14.2, shadow .32, exposure −.12, contrast .08, saturation −.04 (the 13:30, haze ×.85 midday light gave the bright blue sky). Do not bring the rainbow strata or that midday light back without a request.


## November 22 — no black rocks; rubble shrinks while tumbling

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Supersedes the near-black Ramiel char, the near-black Striker char halves (now at most 45% toward black, piece tone (28,22,22) cap 0.6), and both the rest-then-vanish and the shrink-once-stopped ("rubble never rests") rubble below.
- **Black:** Ramiel's rubble went 70–80% (up to 90%) toward (12,6,10), and its charred piece 82%; every type's scorch near the hit could reach 85–90%. Now any rubble darkens at most `DARK_MAX` 0.5 toward its scorch. Ramiel's burnt tone is (44,28,32): rubble dark 0.3–0.42, char 50%, piece tone cap 0.5.
- **Shrink while tumbling:** before, 1.15 s after a break every loose piece was anchored where it was (even in mid-air), lowest first, and shrank in 0.18 s. Now physics keeps running. A piece starts shrinking once it is slow (under 7 studs/s) near the floor of the hole after 0.8 s, or under 14 studs/s after 1.8 s, or at 2.8 s regardless. It shrinks to 10% over 0.85 s (smoothstep), fading in the last quarter. Its parts are joined by `Weld`s whose offsets scale with it, so the piece stays whole. Friction 0.5 (was 0.8) and bounce 0.2 (was 0.12), so pieces tumble a little longer. The invisible rubble floor lasts 2 s longer.
- Tests: `test_rock_chunks.py` checks no near-black rubble and the shrink timing under physics doubles. Not seen in Play.

## November 22 — shake retune, big-break pauses, char split, rubble never rests, Ramiel hull

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md).
- **Why it shook so much:** dig chunks are big (bulk, the cube root of volume: tiny ≈4, medium ≈6, large ≈7.5, huge ≈9 studs), and a break counted as heavy at bulk 3.75, so nearly every break played `HeavySplit`; each crack pop also played a `Split`.
- **Camera beats (`Presentation` `cameraBeats`, now `{amount,duration,attack,heavy,range}`):** routine beats roughly halved (Split .18→.085, Sale .115→.07, shots/hits ~35–45% lower); `HeavySplit` .49→.30. New `Crack` (crack pops), `Hit` (stage breaks, each Lancer punch), `Pop` (Bubbler bubble), `Slam` (.36, felt to 95 studs) and `Blast`. Ordinary cap .135→.08, total .52→.40, `kick` cap .16→.09, field crystal recoil ×0.6, Ramiel prism kick 3.0→2.3.
- **Big vs small:** a dig break shakes heavy only for C/P/A/Y or bulk ≥ 8 (`BIG_ATTACK`, `BIG_BULK`); `splitBeat` takes that `big` flag, and the combo grows the shake but never promotes it to heavy. Field rocks: heavy from strength 1.6 (was 1.35).
- **Smasher:** its slam now plays `Slam` for your own (and a third of it for others'), felt across the dig instead of fading out at 47 studs.
- **Big-break pause:** your own non-gem full break of bulk ≥ 6.8 (≥ 5.3 for the big attackers) freezes the game for 2–5 frames (+1 for big attackers), at most every 0.5 s, via `hitStop.freeze(t,{light=true,shake=.035,punch=1.5})`. `light` skips the whole-place particle scan so a short pause cannot hitch.
- **Char split (Striker, `ROLE_FX.L` `char`):** the piece darkens to near black over its progress (cap .82), then the chunk breaks into two charred halves across `DigCube.split`. Each half tips over its own outer foot (≈26° and 36°, ease-out cubic over 0.24 s, then +0.10 rad settle), drawn whole; at 0.42 s they crack into physical rubble. The outer-foot hinge keeps them out of the pit floor.
- **Nomad:** rubble pattern `levitate` (lifted, held, hurled down), no longer the same blast as Ramiel.
- **Rubble never rests:** a loose piece whose linear speed < 1.2 studs/s and spin < 1.5 rad/s for 0.05 s (checked from 0.15 s after release) shrinks away over 0.32 s. The pebble kept to collect is the exception. Hand-animated rubble no longer waits on the ground.
- **Ramiel:** the per-frame camera-obstruction fade reset `LocalTransparencyModifier` on every part, undoing the rig's hull/slice switch; it now keeps `ClosedHull` hidden while the slices animate and the slices hidden while closed.

## November 22 — no floating regular cells (sealed gem cells may float)

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md).
- **Cause, from the owner's Studio logs:** hundreds of `[DigCube] carve failed; rebuilding block … nil` warnings while the carve stats said `fails=0`. When a cut removes everything left of a block, `SubtractAsync` now returns nil without an error. `scene.digCarve` took that as a failed cut and rebuilt the region, and the rebuild got nil too. Its last resort then put a **plain box of rock** back whenever the cell at the region's middle was not removed, typically one carved ahead of its break. That box covered dug space and stayed (the carved cell's break skips its cut). These were the floating rocks.
- **Fix (`Server.lua`):** an empty result (nil, or the old "empty" error) drops the block in both `digCarve` and `digRebuildBlock`. The last resort never builds a box. It rebuilds only the cells still there (not dug, not carved ahead) as plain wedges, one block per wedge, so later cuts still subtract from them.
- **Safety net (`DigCube.resting`/`DigCube.collapse`, `scene.digCollapse`):** after every break and every gem opening, any regular cell left with less than 45% of its footprint on rock (`RESTING_SHARE`) breaks with it. It breaks in the same breaker's style, pays its rock to the same player, and a secret gem in it bursts out. The old pick rule only required any rock under the cell's middle. Sealed gem cells are untouched: they may float, and they hold nothing up. In the dig-rule simulations (4 × 400 chunks) and the 14-role server run, no cell fell, so this only catches what geometry or a new pick path might leave.
- Tests: `test_dig_flow.py` checks that an empty cut drops its block, that an all-failing rebuild puts no box over a dug or carved-ahead cell, and that no regular cell is left resting under 45%. Not seen in Play.


## November 22 — nothing reacts to a charge; what each attack leaves on the rock; the ore combo

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Extends the reaction rule below: **the rock reacts only once something touches it**, and **debris carries what the attack did to it** (burn smoke, embers, dust).
- **Charging (server):** Ballcaster and Ramiel published their charge as `DigProgress`, so the rock swelled, charred and popped chunks before anything hit it. Now progress is 0 while charging. The Ballcaster's rock reacts only at the ball's break. Ramiel's beam burns the cluster from contact to the blast over `breakDelay` 0.4 s (was 0.12), which drives the char and lift.
- **Spray and trails (`ROLE_FX.<code>.spray`, `.rubble.trail`, `specEmitter`):** plain particle specs. They are marked `Randomized`/`RoleParticle`, so the global randomizer's drag and the role particle look leave them as designed.
  - Ramiel (a giant laser): rubble pattern `blast`, up 30–44, out 24–38 studs/s; 70 hot embers at 45–85 studs/s (low drag, gravity) plus 24 short ones; up to 12 pieces trail embers and dark smoke; `ramiel_blast` under the split; streaks lift ×1.8, speed ×2.2.
  - Ballcaster: 26 purple sparks and 7 large, very faint (0.84) purple smoke puffs at the hit; up to 10 pieces trail a faint wide purple smoke, as if burnt.
  - Charger: up to 8 pieces trail light dust.
- **Ores (sealed gem cells):** the idle shiver steps on `RockChunks.FPS` (8 fps), amplitude 0.012–0.022 rad. The shell is tinted 22% toward its gem with reflectance 0.32, and four-point stars twinkle on it (3/s). About 25% rarer (`GEM_P_ORE` 0.30, `GEM_P_STONE` 0.026, about 0.95 per 1000 cubic studs).
- **Crack particles:** dust-sized. Quick sparks 0.11, streaks 0.15, glitter 0.1, motes 0.09 (were 0.4/0.5/0.35/0.32); `GemReward`/`CrystalBreak` ×0.45/×0.5; streak fireworks ×0.9 (were ×2.4).
- **Midair combo (`comboPower(n)` = min(1.4, 0.45 + 0.27(n−1))):** the first opening is toned down: a 4-frame freeze (was 8), no long bolts, 3 short ones, quieter crack, smaller shake, light, halo, rays and blast. Each next opening before you land: freeze +2 frames (max 14), one more long bolt (max 4), more short bolts, louder, brighter. Bounce 52 studs/s +10 a step (max 105, was a flat 62); walk speed +1.5 a step (max +8), taken back when the combo ends (0.25 s on the ground or 4 s idle).
- Tests: rock chunks (Ramiel now checks a far blast), dig cube (new gem density), dig flow, beam, fun FX and geode suites pass. Not seen in Play.


## November 22 — reactions from the attack's physics; old Ramiel, Needler and Ballcaster back

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Branch `codex/rock-reactions`.

**Old effects first (`c8bb2e5`).** Since the cube drones (`World.cubeDrone`, every dig drone), Ramiel, the Needler and the Ballcaster were cubes, so the code for Ramiel's glass rig (`DroneConfig.ramielRig`/`poseRamiel`), its charge flare (`RoleEffectView.ramielCharge`) and the guns' slide and recoil (`SpecialDroneMotion`) never ran.
- Client `registerDrone`: these three keep their original decorated bodies (`DroneConfig.decorate` + `fitBody`) on cube drones. No `FunFX` cube body for them.
- Ramiel's dig charge is its original 4.94 s (`DigCube.STYLES.Ramiel.volley.charge`), so the glass transformation runs on its filmed beats. Budget 5.4 and 8 cells keep its dig rate.
- The Needler is the old yellow (255,195,94) again; secondary warm white.
- Dig shots get their fire/hit camera beats back, and Ramiel its charge shake and beam pressure. Its star light peaks at 5 (range 18), not 9 (23), because of the earlier "flashbang" note. The full-screen release grade stays off (owner rejected full-screen flashes).

**The rule for every drone (use it for new types):** a rock reacts to what the attack physically is, and every stage of the reaction (before, impact, between hits, final break, sound, particles, camera) follows from that.

| Attack | Before the hit | Each hit | Final break | Sound | Particles |
| --- | --- | --- | --- | --- | --- |
| Mass (Charger) | the drone hauls up slowly, hangs straining | stamp down + rebound, a ring of rock slabs bursts out, dust rolls out | launched highest of all, slow heavy tumble, wide shockwave, dust column | metal clang, low thud | dust (smoke), heavy squares; no sparks |
| Heat (Striker) | warmup glow | steady ripple, scorch near the beam | pops near the beam, terraces | crack, split | sparks, glow |
| Puncture (Needler) | gun cocks | one small chip knocked out per dart | crumbles in place, no throw | small ticks | tiny needles |
| Energy charge (Ballcaster) | the cell swells, darkens, shivers | — | thrown straight up in a column | split | rising diamonds |
| Pulse (Lancer) | charge | each pulse drills deeper | everything blown along one line | sharp pulse | long needles |
| Cold (Frostbite) | ice front spreads | frozen rock shivers | shatters into glass shards | snap | snow diamonds |
| Prism (Ramiel) | 4.94 s glass charge and flare | the cluster chars black | lifted, held, hurled down | blast | big hanging diamonds |

**Charger (the breaker), built here:**
- Timing (`DigCube.STYLES.Charger.slam`): hover 7, lift 13.5, windup 1.1 s, dive 0.2 s, hold 0.32 s, recover 0.5 s. One slam still does the whole cycle's work, so the dig rate is unchanged.
- Lift (`Feel.heavyLift`): smootherstep over the first 80% of the windup (zero speed at both ends), then it hangs. Server and clients evaluate the same curve from `BreakerLiftFrom`/`BreakerLiftTo`/`BreakerLiftFor`. During the hang the client shivers the body (0.07 studs, 0.035 rad). The drop is the existing powered dive (`Feel.powerDive`), now 0.2 s; `BreakerDiveDuration` publishes the dig value.
- Each slam (`DigCubeView:slamHit`): `metal_land` at pitch 0.52, `breaker_contact`, a low `crystal_impact`; your own slams hit the camera (`HeavySplit` 0.9). The piece stamps down 0.34 studs and rebounds.
- Shockwave (`V:shockwave`/`V:stepWaves`): 2 rings of rock slabs (raycast onto the rock around the hit, none over dug-out space) burst up as the front passes (12 studs/s), tip outward 24–42° and sink back, on the 8 fps grid; a ring of smoke-texture dust rolls out. The final break: 3 rings to 8.5 studs, 1.6× taller slabs, 15 studs/s, plus a dust column. Other players' waves have fewer slabs and quieter sounds.
- Final break (`ROLE_FX.C`): rubble up 46–60 studs/s (was 4–7), out 4–8, spin 1.2–2.6 (slow, heavy), streak lift ×2. The spark discs (`breakCloud`) are replaced by the shockwave and dust. Sounds: fracture at 0.78, the big split, a metal clang at 0.5.

Tests: `test_rock_chunks.py` (now checks the Charger launches higher than any other break), `test_dig_cube.py` (new slam timing), dig flow, beam, mining flight and fun FX pass. `test_smooth_animation.py` fails on the untouched integration commit too (pre-existing). Not seen in Play: the look, weight and sound need the owner's eyes.

## November 22 — one process and one body per type; pastel light; fewer effects

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Supersedes the shared darken/crack-pop/terrace progression for every type except the Striker, the cube-plus-trim looks, the late-afternoon darkening, the relief rock variant, the 2.4× role particles and the rock mesh test area below.

- **Rock processes (`DigCubeView` `SIG`, `V:stepSignature`, `RockChunks.step` `s.sig`):** per chunk tile an offset, turn, color, hidden flag and material from the chunk's progress, on the 8 fps stop-motion grid. Slams and pulses ring the rock (`def.ring`); the Resonator rings on a timer. The shared crack pop, lift, strain jitter and crack chips are skipped for these types; the crack is only heard. Halver draws a glowing seam, Gridcutter neon grid lines (`def.build`/`def.extra`). Needler pieces are cut finer (`tileArea` 1.3).
- **Server:** `STYLES.early` types call `digCarvePiece` from `digAhead` as soon as they are on station, committing the job (as shots did).
- **Bodies (`FunFX.BODIES`, `ROLE_SCALE`, `ROLE_BELLY`, `MOTION`):** the hull stays the invisible pivot; animated parts ('spin', 'bob', 'part', 'hum') are placed in `stepCube` after the model is posed. `Presentation`'s per-frame color/transparency reset still applies to them. `WorkEffects:flight` skips trails and wisps for dig drones.
- **Breaks:** no CrystalBreak or Touchdown `ImpactParticles` on dig breaks; `breakCloud` 4 cells, 4+1.5×bulk discs at .5 size; `ROLE_PARTICLE_SCALE` 1.45; contact sparks 7/s (3/s others).
- **Sealed gems:** rays, glints and full motes only within `GEODE_NEAR` (20 studs); otherwise glowing cracks, a dimmer halo and a few motes.
- **Lighting (`FunFX.DARKEN`):** sun ×.72, ambient ×.8, outdoor ×.74, diffuse ×.9, haze ×.7, clock 14.2, shadow softness .32, exposure −.12, grade saturation −.04 contrast .08. `MiningEnergyBloom` .38/16/1.3; pit fill .72, pit exposure −.18.
- **Rock:** `DigCube.ROCK_VARIANT=''` (SmoothPlastic); `LAYER_HUES` cool pastel, `LAYER_MUTE` .14, `LAYER_VALUE` .86, stone tone (150,150,166).
- **Gallery (`SHOWCASE`):** the active types only, 8 studs apart, signs readable within 34 studs, each looping its real process through a stand-in proxy.

## November 22 — carve-ahead for every role, one look per drone type, animated rock chunks

Owner request in [OWNER_REQUIREMENTS](OWNER_REQUIREMENTS.md). Supersedes "the cube body, trail and sparks use the drone's own palette color" below.

- **Rubble and hole together (server, `scene.digAhead`/`scene.digCarvePiece`):**
  - Cause: the break op published at once, so rubble spawned, but beam, slam and pulse roles only queued the CSG cut at the break (`PreciseConvexDecomposition`, then replication), so the old rock stayed visible a moment after the rubble.
  - Now each role carves the piece about to break ahead: beam roles when the work left fits in the carve lead (after the warmup), a Charger when the windup starts and the coming slam will finish the piece, a Lancer when the pulses due within the lead will.
  - The lead is `scene.dig.carveLead`, the measured carve p90 + 0.3 s (0.6–2.5 s, 0.9 s before the first report).
  - A stage pit carved ahead skips its carve in `digChip`. A dropped job whose stage was carved ahead still breaks that stage. A final piece carved ahead commits the job (as for shots).
  - The first-break-into-a-layer gem is chosen at carve time (`dig.promised`) so its cell is never carved and can still seal. Shots and volleys keep their old behavior: that gem bursts out.
- **Client hold:** a stage piece stays up, popped and straining, until its own `S` op lands (`crackStage` caps at `cutStage+1`), because the server has already cut the pit under it. Every piece is grown 0.3 studs to cover the cut and has the invisible collision copy (`DigCrackHold`).
- **Drone looks (`FunFX.paintCube`, `FunFX.LOOKS`):**
  - The body is the type's attack color, muted. Trail, motes and beam sparks take `FunFX.ROLE_SECONDARY`. `FunFX.ROLE_SCALE` sizes the cube per type.
  - Silhouettes:
    - Striker: visor and mast
    - Charger: ram and horns
    - Ballcaster: orb in a collar
    - Needler: needle and fins
    - Bubbler: glass dome
    - Halver: seam and side blades
    - Gridcutter: corner prongs and lit grid
    - Singularity: dark cube in a ring
    - Starforge: spike crown
    - Frostbite: ice shards
    - Resonator: tuning fork
    - Ramiel: floating diamond
    - Nomad: rocket fins
    - Lancer: lance and tail fins
  - `Fun.colorFor` is no longer used for drones.
- **RockChunks (`src/RockChunks.lua`, embedded in DigCubeView), replacing the first EditableMesh version:**
  - The owner's Play log showed "Failed to create empty EditableMesh … memory budget limits" after six display rocks, so every mined piece fell back to plain wedges. The owner then asked for animations, not editable meshes, and for something that scales. The worked piece is now plain anchored wedge parts, cut into Voronoi chunks (about 3.6 sq studs each, at most 14). Each chunk moves rigidly by CFrame (`workspace:BulkMoveTo`). There is no mesh memory budget, and the test harness measured about 5× less per-frame work than the mesh.
  - Beam roles: a pulsing ripple from the drone's `DigPoint`. Chunks bob up on the crest and never sink, because the rock under the piece is still solid until the carve. The crest tints toward the attack color. Singularity runs inward, Gridcutter is square, Resonator is fast and tight, Bubbler bulges.
  - **The crack pop is the core effect** (owner: "phenomenal, reuse it everywhere"). `RockChunks.burst` is a shock ring plus chunks pried up on an edge or lifted out, at angles snapped to 7.5°. Popped chunks stay out until the break. Each role has its own version (`DigCubeView` `BURST`: count, strength, pry or lift, ring size, speed and glow; Singularity's ring runs inward). It plays:
    - beam roles: small bursts at each third of a piece's work, and a big one at the crack;
    - Charger: every slam (×1.3);
    - Lancer: every pulse;
    - Needler: every dart, near the hit;
    - Ballcaster, Ramiel and Nomad: as the charge builds.
  - Halver halves slide apart, Singularity squeezes, and Frostbite turns to Ice. Reduced Motion halves the bursts and drops the ripple.
  - Owner follow-up ("too colorful", "too smooth, animate them at like 8fps"):
    - Only chunks within 1.9 studs of the hit take the attack color, at most 42%. The rest stay rock-colored.
    - Chunk motion is stop-motion on an 8 fps grid (`RockChunks.FPS`). A hit draws on its own frame, with the pop already at its overshoot; the next frame settles it.
    - The piece's whole-body pose (lift, jitter) is unchanged.
  - Owner follow-up on stages and big breaks:
    - At each stage break, every chunk of the next piece jumps and twists, then lands (`RockChunks.hop`, three 8 fps frames). A smaller hop comes with each crack.
    - Break effects for many-cell breaks: only the 3D streaks spread out (`V:spreadPoints`): up to 6 points, about one per 12 sq studs, picked far apart, each sized for its share. Round things stay at the beam (owner: "SOME particles should only stay near the beam"): contact particles, specialist contacts, the ground ring, the light, and the spark discs (only cells within 3.5 studs of the chunk's middle).
  - Owner follow-up, "less color is not exactly applied":
    - The tint now goes by rank, not radius (small pieces had every chunk within the old radius). Only the 3 chunks nearest the hit take color: full, 60%, 30%, at most 35%.
    - A colored role shade (Ballcaster purple, Starforge orange, Frostbite ice) reaches only the 5 nearest chunks. Darkening still covers the whole piece.
- **Particles (`FunFX.particles`, `FunFX.ROLE_PARTICLE`):** owner: no default or other circle particles, only straight circles; each drone its own particle look, some squares.
  - Client-wide, every ParticleEmitter in the workspace using the default sparkle, an empty texture, `sparkle.png`, `glow.png`, `flare_main` or `glowLight` becomes the plain antialiased circle (`circleWhite.png`), as it appears and if its texture is set again. Smoke, fire, the vortex and the star texture are not circles and are kept.
  - Per drone type (shape, spin, stretch):
    - circle: Striker; Bubbler (grows); Resonator (pulses)
    - square: Charger (tumbling); Gridcutter (still); Nomad (fast spin)
    - diamond: Ballcaster; Singularity (spinning); Frostbite (stretched); Ramiel (slow spin)
    - bar: Halver
    - needle: Needler; Lancer (longer)
    - star: Starforge
  - The look applies to the drone's motes, its dig contact sparks, its break spark cells, and every particle its break effects create (`Fun.withRole` around the break beat). Gem effects keep their own.
- **Owner: "rocks read as plastic", "lots more randomness", "unique particles much larger", "breaking dynamics look different, not reskins":**
  - **Material:** first Slate. Then the owner asked to remove the rock texture but keep the normals and reflectiveness. The look is now `DigCube.rockLook()`: the authored MaterialVariant `DigRock_Relief` (base Slate, no color map, a normal and a roughness map copied from an existing variant in the place) when the place has it, else plain SmoothPlastic. Server blocks (CSG results and rebuilds keep the variant), worked chunks, wedge fallback, rubble and sealed gem pieces all use it, so they match. Frostbite still turns to Ice and its rubble to Glass.
  - **Randomness (`Fun.randomize`, every client particle as it appears, once):**
    - size envelope ±45%;
    - lifetime ×0.6–1.5 and speed ×0.55–1.45;
    - spread +18°;
    - any starting angle, and spin either way (at least 40°/s) unless the particle flies along its velocity.
  - **Drone particles** are 2.4× their effect's base size (Needler 0.8 of that), with a ±50% size spread.
  - **Break dynamics (`ROLE_FX.<code>.rubble.pattern`):** when each piece lets go and how it flies.
    - Striker: tips over (default).
    - Charger `ring`: a shockwave, pieces letting go 0.035 s per stud from the middle, thrown flat and far.
    - Ballcaster `column`: straight up, fast.
    - Needler `crumble`: smaller pieces, no throw, dropping in place over 0.35 s.
    - Gridcutter `rows`: a sweep across, 0.045 s per stud.
    - Starforge `fountain`: a staggered molten fountain straight up.
    - Frostbite `shatter`: many tiny glass shards scattering fast with wild spin.
    - Resonator `waves`: rings stepping out every 1.5 studs, 0.12 s apart.
    - Ramiel `levitate`: lifted and held about 0.5 s, then hurled down.
    - Nomad `blast`: far and high with wild spin.
    - Lancer `jet`: everything along one line.
    - Halver (halves), Bubbler (float) and Singularity (implosion) as before.
- **Drone particles, second pass:** owner: "not unique in size, texture, everything; some too fast and linear; either floaty and lingery, or lots of drag and initial speed".
  - Each type has its own shape, size (0.55–1.9× on top of the 2.4× base) and one of two motions:
    - **float:** speed ×0.2–0.35, drag 1.4, 2.2 s or more of life, its own rise or settle;
    - **burst:** a hard initial speed (×0.6–2.2 of the base) against drag 5–10, with a long linger and slight gravity.
  - Float: Ballcaster (rising diamonds), Bubbler (large growing circles), Gridcutter (tiny hovering squares), Singularity (settling spinning diamonds), Starforge (rising stars), Frostbite (falling snow diamonds), Ramiel (big hanging diamonds).
  - Burst: Striker (circles), Charger (big heavy squares), Needler (tiny needles), Halver (bars), Resonator (pulsing circles), Nomad (spinning squares), Lancer (long needles).
  - The global randomizer no longer speeds anything up (speed ×0.5–1), and any particle over 10 studs/s gets drag 4 or more.
- **Sightline removed:** the dig drones' red targeting line and dot (`SightLine`, `SightGlow`, `SightDot`) never show (owner: "you can probably remove it altogether"). This supersedes "sight only while charging" and the red sights in earlier entries. The contact sparks are unchanged.
- **Spritesheet particles:** supported natively. `ParticleEmitter.FlipbookLayout` (grids such as 2×2, 4×4, 8×8), `FlipbookMode` (Loop, OneShot, PingPong, Random), `FlipbookFramerate` and `FlipbookStartRandom` play a sheet's frames over each particle's life. The sheet must be an uploaded image asset, square and power-of-two (up to 1024). This repo uploads none yet; it can be uploaded through Studio's Asset Manager.
- **Gems are only opened by jumping (owner, Nov 22):**
  - Drones never break a gem open. Every gem found seals for its owner; the per-break (`SEAL_PER_BREAK`) and per-player (`SEAL_LIVE`) caps no longer apply. Only a cell already carved away (never a gem cell in practice) bursts out.
  - The first-break-into-a-layer gem only picks a cell that is still whole. If every cell was carved ahead, the next break in that layer gets it.
- **The hit (`V:tenseGeode`, `V:arcs`):**
  - During the freeze, the ore blazes at once: the core is fully lit and lightened, the pieces are tinted toward the gem, a 16-stud point light shines, and the halo is brighter and 1.6–2.2× larger.
  - 1–4 extra long lightning bolts (11–19 studs, 10 kinked segments) each fork out in their own random direction and keep crackling 0.35 s after the break.
  - The god rays stretch to 2.4–4.5× their length and get wider.
- **Crack after the pause, midair combo (`V:geodeCombo`, `V:stepCombo`):** when the freeze ends, a crack (`crystal_split`) and a tink play. Each gem you open before standing on solid ground (0.25 s grounded, or 4 s without an opening, ends it) rings 12% higher, up to 2.2×, and a little louder.
- **Darker baseline (`FunFX.colorPop`, client only):** owner: "even darker, ambient down, revert the color changes, still pastel but very dark, sun at sunset". Changes relative to the authored lighting:
  - after "still reads as far too dark → nighttime": `ClockTime` 16.3 (late afternoon), sun brightness ×0.9, ambient ×0.5, outdoor ambient ×0.48, environment diffuse ×0.7, haze ×0.5, shadow softness 0.15, grade contrast 0.12 (saturation stays −0.16). This replaces the 17.7 sunset and the stronger dimming;
  - atmosphere haze ×0.45, density ×0.8, its color unchanged;
  - Sun brightness, haze and clock time are held: a later change from elsewhere is darkened again. Ambient is set once, because the pit lamp drives it in the pit.
  - Emissive things (Neon, beams, particles, lights, gems) are unaffected, so they stand out more. The authored place lighting is unchanged.
- **Tests:**
  - `test_rock_chunks.py`: exact 3D doubles, running RockChunks, the real DigCubeView pieces and the test area.
  - `test_dig_flow.py`: a carve-ahead section.
  - `test_fun_fx.py`: per-type looks.
  - Looks, real mesh cost and Play feel are not verified.

## November 22 — 14 dig roles, per-cell gems, 3D streaks, latency, Lancer

Owner request above. Designed by a three-proposal judge panel (spec kept in the session scratchpad and summarized here), built in `777b3a5` (shared rules), `92a6d8a`/`2e91781` (server), `ba2a32a`/`815a50d` (dig view), `d0117e5`/`c9c4303` (effects and glue), and integrated in `a73eaf3`. Installed (Studio save 488). Not published.

- **Roles (`DigCube.STYLES`, one entry per worker, code letter in every op `c<ids>~<code>|tier|flag`):**

  | Role | Code | Kernel | What it does in the dig |
  | --- | --- | --- | --- |
  | Striker | L | beam | chunks by slot, terraces |
  | Lancer | Z | pulse | new; 0.7 s pulses, each bites 36% of a medium chunk; the reference video's squash/stretch/shake shot |
  | Charger | C | slam | dives onto huge chunks; the quake shakes nearby crew chunks |
  | Ballcaster | B | shot | purple ball one-shots one small cell; dark rubble thrown high |
  | Needler | N | shot | dart stream wears cells down; reveals nearby gem cells (`DigHints`) |
  | Bubbler | U | beam | rubble floats, then pops; its dust collects from anywhere |
  | Halver | H | beam | edges and walls; the chunk splits into two halves; 1.5× rock |
  | Gridcutter | G | beam | zips along a line of cells (`C<n>` ops); grid rubble |
  | Singularity | Y | beam | digs deepest; the rubble implodes |
  | Starforge | M | beam | molten rubble that cools; 40% +1 gem tier |
  | Frostbite | I | beam | leaves brittle frost cells (`Brittle`) that everyone cuts at 0.6 HP |
  | Resonator | V | beam | each break chains to up to 3 small neighbours |
  | Ramiel | P | volley | prism beam on an ore cluster (no full-screen flash in the dig) |
  | Nomad | A | volley | high rocket that clears a cluster |

- **Colors:** the attack and belly glow use the role's primary (`STYLES.color`). The cube body, trail and sparks use the drone's own palette color as an accent (`FunFX.accentFor`), so drones of one type still differ.
- **Gems:** secret per-cell gems placed by the server (`DigCube.placeGems`; about 1.27 per 1000 cubic studs, weighted by cell volume, ore cells .40, stone .035). A gem is found when its cell gets its final break:
  - It seals, with a crack-seal beat (`K` op), at most 3 per break and 4 live per owner; treasure always seals.
  - Otherwise it bursts out at once.
  - Value uses the gem cell's own volume.
  - Geodes go public after the owner leaves or stops digging for 90 s, so they never stick.
- **Old 3D rectangles:** these are `CrystalFireworkStreak` boxes. Each own final break plays 3 rock-colored and 2 primary-colored boxes. The `SquareParticle` debris and the `breakPieces` wedges are removed from dig breaks.
- **Wait before breaking:**
  - Carves only touch blocks a shape really enters (about 3× fewer CSG calls).
  - Ops publish in the same tick.
  - Shot and volley roles carve ahead under the proxy.
  - The pop comes at 0.85 of each piece.
  - Orphaned outlines clear in 0.3 s.
  - The holder attribute `CarveLag` (p90) and a Studio print report carve times.
- **Gem arcs:** the electric arcs are shorter (5 bolts, 1.8–3.6 studs, 0.2 s after), and the high gem launch is `vy*1.1+2`.
- **Testing:** the Fleet menu's **Dig crew** button (`RoleLoadout {dig=true}`) gives all 14 roles. DevAdd covers the specialists and Lancer. The prestige rewards table now includes Ballcaster, Needler, Frostbite, Resonator, Starforge and Lancer.
- **Verified with API doubles:** every role breaks with its own code; shots release cleanly; replay matches; no cell floats; carve-ahead; strict Y; same-tick publish. Throughput is .53–1.42× a medium Striker.
- **Not seen in Play:** an agent-started Play was refused again.

## November 22 — floating slabs fixed at the carve, instant rubble pop, shorter pauses, music level

Owner on `b382d33`. Built in `c03a747`.

- **Floating layered rock.** Most likely cause: a block whose CSG cut failed. `digCarve` used to leave that block whole while its cells counted as dug (only the first failure was ever logged), so the crew dug under it and a layered slab hung in the air. The dig-rule simulation showed almost no overhangs, which pointed away from the support rule. Now a failed cut calls `scene.digRebuildBlock`:
  - It rebuilds the region from a fresh box minus every dug cell, at default fidelity.
  - If that fails, it splits the region into quarters, up to twice.
  - As a last resort it keeps a plain box only over undug rock.
  - Failures are logged, the first 20.
  - Sealed gem cells no longer count as support (`DigCube.supported`), so nothing can rest on a floating gem cell.
  - Not confirmed in Play: if slabs still appear, check the Output for `[DigCube] carve failed`.
- **Rubble:** all pieces release together the moment the pause ends, nudged up 0.12 studs with a 10–15 studs/s upward pop plus the outward throw.
- **Pauses:** 1/2/3/6 frames (stage piece, split, heavy, gem); sealed gem freeze 8 frames (`HOLD_GEODE`); server gem launch 0.08 s after the request. Hit-stop guides put a medium hit around 5–8 frames.
- **Music:** group volume 0.27 (menu 0.16, combat 0.105), was 0.14/0.085/0.055. Unity's mixing tutorial puts music around −30 to −20 dB and effects around −10 to −5 dB, so music sits roughly 10–15 dB under effects ([Unity audio mixing](https://learn.unity.com/tutorial/audio-mixing-1)). For loudness targets, see [Audiokinetic](https://blog.audiokinetic.com/loudness-processing-best-practice-chapter-3-scalable-loudness-processing-for-games/) and [Krotos](https://krotos.studio/blog/how-to-balance-music-and-sound-effects). 0.27 is about 11 dB under the effects (0.14 was about 17 dB). These are guide values, tuned by ear afterwards.

## November 22 — gem freeze: loud crack, frantic shake, electric arcs; rectangles back; smaller discs

Owner on `aa36f3b`. Built in `b382d33`; supersedes the decaying shake and camera fade-in below.

- **First frame:** `crystal_split` with `rockSize` 9 (the large Downloads crash cuts) at level 1.7, a heavy `crystal_impact` (1.4) and `CrystalAudio:playCrack`.
- **Shake:** frantic for the whole freeze. Amplitude 0.17 easing to 0.11, a new random pose every frame on all three axes, while the pieces strain apart.
- **Electric arcs (`V:arcs`, `V:stepArcs`):** 7 jagged bolts, 5–9 studs long, 7 kinked segments each, white tinted toward the gem. They re-strike every frame from the cell in all directions and keep crackling, fading, for 0.4 s after the break.
- **Camera:** the full −5° FOV punch and the tremble start on the first frame; the tremble eases only 60% by the end. Nothing fades in.
- **Rectangles:** "the old lingering rectangle particles" are the spinning `SquareParticle` debris in `breakCloud` (2.8–4.2 s, 12 + 6·bulk). They are back; the tumbling `breakPieces` stay as well.
- **Circles:** `EnergyDisc.SCALE` 0.6 (also inside `Disc.full`). This shrinks most round disc particles: contact, charge, break and gem.

## November 22 — terraced stages, scorched rubble, a freeze that reads as tension

Owner on `d3f37c7`. Built in `aa36f3b`.

- **Terraces:** each stage cuts its whole cell one step down (0.22 of the layer; 0.34 when there is only one stage) and deepens everything the earlier stages opened by another step. The first hole stays as a deeper pit inside the second. `piece.centerDepth` is the deepest terrace, where the beam aims. The final piece is the rock under and around the terraces.
- **Scorched rubble:** pieces darken toward the shard dark by up to 0.6 extra, falling off as exp(−distance/2.6) from the beam's point.
- **Research on a pause reading as tension rather than lag:**
  - Sakurai shakes the hit object during hit-stop: biggest at the start, shrinking toward the end ([Source Gaming translation](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/), [GoNintendo summary of his 8 techniques](https://www.gonintendo.com/contents/13581-sakurai-s-latest-game-dev-video-features-8-hit-stop-techniques)).
  - Freeze both sides of the hit together, or it looks like a hiccup or lag ([bugnet hit pause guide](https://bugnet.io/blog/how-to-use-hit-pause-to-make-impacts-feel-powerful), [game juice hit-stop article](https://gamejuice.pages.dev/articles/hit-stop-frame-trick)).
  - Pair the freeze frame with an impact cue on the same frame ([bugnet](https://bugnet.io/blog/how-to-use-hit-pause-to-make-impacts-feel-powerful)).
  - Medium hits around 5–8 frames; past about 20 frames starts to feel like a bug ([bugnet](https://bugnet.io/blog/how-to-use-hit-pause-to-make-impacts-feel-powerful)).
  - These are practitioner guides, not studies. For a broader survey see [Pichlmair & Johansen](https://arxiv.org/abs/2011.09201) and [Lin et al.](https://faculty.washington.edu/zkwen/articles/lin22features.pdf).
- **What the 12-frame freeze does now:**
  - The sealed cell stays on screen and shakes hard, then settles, while its pieces strain 0.18 studs apart (`V:tenseGeode`).
  - The crack glow and halo blaze and the rays flare wider and longer.
  - A deep crack and split sound play on the first frame.
  - The camera punches in 4° (in the first fifth of the freeze) with a tremble that decays as (1−u)^1.5.
  - A gem-tinted grade (saturation −0.3, contrast +0.18, brightness −0.03) holds over the world. No full-screen flash: the owner rejected those.
  - Flash, rubble, the blast and the bounce come at the release. Reduced Motion drops the camera motion.
- `hitStop.freeze(duration,{tint=,onFrame=})` is the API for any later use.

## November 22 — instant gem pause, pulsing outline, gem blast, rubble away from the beam

Owner on `c4c2708`. Built in `d3f37c7`.

- **No delay before the pause:** the owner's client detects its own landing (`V:landedOn`: falling at 8 studs/s or more over its sealed cell). It freezes that same frame, plays the break locally and sends `DigOpen`. The server (`scene.digRequestOpen`, owner and a loose 3-stud proximity check) opens the cell at once and launches the gem `GEODE_LAUNCH` 0.12 s later. When the server's op arrives, its effects are skipped (`localOpened`). The server landing check stays as a fallback. `Geodes` is now `id:tier:owner:treasure`.
- **Outline:** pulses at 9 rad/s, transparency 0.7→0.02 and color toward white, while the beam is on the piece (`DigMining`); steady at 0.55 while charging.
- **Sealed cell glow:** motes 24/s, quick glints (10/s), a breathing halo about 3.4× the cell radius.
- **Gem blast (`V:geodeBlast`)**, on top of the gem break:
  - quick: 60 sparks and 36 streaks (0.2–0.55 s)
  - lingering: 70 glitter (2.4–4.2 s) and 30 drifting motes
  - reused: two more `GemReward` waves with rings, a `CrystalBreak` burst, `fireworks` (16) and `breakPieces`
- **Stages:** cut depths 0.2 and 0.44 of the layer (0.34 for a single stage).
- **Rubble:** thrown 4–8 studs/s out from the beam's point (the chunk center) and rolled about `up × out`, so the tops tip away from where the beam hit.

## November 22 — sealed gem: shiver, short rays, jump to open, full-game hit-stop

Owner on `a77a01b`. Built in `c4c2708`; replaces the wiggle, rays and arc of the entry below.

- **Shiver:** pieces jitter with `math.noise` at 30–44 rad/s, tilting 0.007–0.014 rad (growing over 3 s), with a tiny vertical jitter. No sway or lift.
- **Rays:** 9 short rays (2.2–4 studs, width 0.14→0.75). Each starts from a point on the cell top, points anywhere from flat to straight up, lives 0.9–1.8 s, fades in and out, turns a little, then returns in a new direction.
- **Arc:** high launch is vx, vz ×0.8 and vy ×1.25 + 2.
- **Jump to open:** the owner's root must be moving down at least `GEODE_LANDING` (8 studs/s) over the cell; standing or walking on it does nothing.
- **Full-game hit-stop (`Client.lua` `hitStop.freeze`):** the world presentation step (drones, beams, rocks, pickups), the dig/crew/sale step, camera shake and the command view are skipped. Every `ParticleEmitter` gets TimeScale 0. Loose dig rubble, local presentation parts and the player's root are anchored and their velocities restored afterwards. Animations are held and the camera is held (Scriptable). The sealed opening freezes 12 frames (`HOLD_GEODE`), then breaks and bounces the player; the server launches the gem 0.2 s after the landing (`GEODE_PAUSE`). Purely local; the server keeps running.
- The client bundle is at Luau's 200-local limit at top level. New Client.lua state must go inside an existing table or closure, never a new top-level local (`test_beam_vfx.py` catches it).

## November 22 — sealed gem cells, progressive holes back, no text

Owner on `3365b45`. Built in `a77a01b`; supersedes the "whole growing stage cells" entry below (stages are progressive holes again, as in `cfae949`).

- **No text:** no combo counter, gem name banners, `+GEM` or `LUCKY x` pop text. The combo still escalates the tink and the shake.
- **Sealed gem cell (server):** when a chunk's gem roll hits, `scene.digBreak` keeps one cell (its ore cell, else the one farthest from the chunk middle, which the stages hollowed least) and breaks the rest as a plain break. `dig.geodes` is replicated on the holder as `Geodes` = `id:tier:owner;...`; `digPick` treats these cells as taken. `scene.digGeodeStep` opens one when its owner's root is within the cell radius + 1.2 and from 1 stud into the cell to 5.5 above its top: the cell is removed with op flag `G` (`X` for treasure), and the gem(s) launch `GEODE_PAUSE` 0.16 s later with `high` (vx, vz ×0.7, vy ×1.9 + 6) and the `GeodeGem` attribute.
- **Sealed gem cell (client, `DigCubeView`):** the cell is drawn as 5 Voronoi pieces, narrowed to 0.93 so the cracks show. They wiggle with two detuned waves, getting faster and larger over 3 s. A thin Neon sheet just under the tops glows through the cracks. Glowing sparkle motes rise at 12/s, and 5 god-ray beams stand out of the cracks (6–10 studs, swaying and breathing). Opening: `HOLD_GEODE` 10 frames, then the gem break, and the owner is bounced straight up (62 studs/s, client-side).
- **Geode gem trail (`PickupView`):** trail half-width 0.6, lifetime 1.1 s, max length 40; sparkle comet 140/s.

## November 22 — whole growing stage cells, attached drone effects, old rectangles, bigger gems

Owner on `cfae949`. Built in `3365b45`.

- **DOF:** `PlayFocus` FarIntensity 0.06 (was 0.22), in-focus radius at least 110 studs. Keep it faint.
- **Stages:** each nested stage's `shell` (crack piece, outline, flash) is the whole stage cell, not the stage minus the previous one; the final piece's shell is the whole cells. Carving (`parts`) is unchanged. The beam lands on top of the piece (`scene.digAim`, cell top at the chunk center). Do not draw the previous stage as a cutout.
- **Attached:** drone-end energy (`WorkEffects` origin sparks and glow) and the charge's vapor, sparks and glitter (`BeamVFX`) are `LockedToPart`, so they move with the drone.
- **Rectangles:** "the old rectangle particles" are read as the old field break's eight tumbling pieces (`CrystalImpactView:breakPieces`), back on every full dig break. The square-texture debris in `breakCloud` is removed; `breakCloud` is now beam sparks only. If the owner meant the earlier chunky square texture particles instead, see `25ef015`.
- **Gems:** rare gem pickups draw 1.5× (`GEM_SCALE`) and 0.14 more opaque. The halo is 4.4–5.5 studs at brightness 2, with bigger comet, motes and twinkles. The gem light stays dim.

## November 22 — follow-up: dim lights, rubble only at the end, centered cuts, gem aura

Owner on `ed8ee05`. Built in `cfae949`; supersedes the matching rows of the entry below.

- **Lights:** break lights are scaled 0.22× and capped at brightness 1.6 (`LIGHT_SCALE`, `LIGHT_PEAK`). The break flash is never Neon (0.3 own, 0.45 others). Beam contact light 0.9–1.2, range 10. Break sparks brightness 1.5. Do not raise light brightness again without a request.
- **Rubble:** physics rubble (`V:shards`) only for the final cut. A nested stage shows only its shell flash (its outline growing), a sound, a dim light and a small beat.
- **Centering:** `DigCube.chunkCenter` (the chunk's area centroid when inside one of its cells, otherwise its nearest cell's middle) centers the nested stages, the beam contact (`scene.digAim`, at the rock surface below any carved stage) and the drone's hover (straight above, no per-slot offset).
- **Outline:** the rock's color toward white (0.4), not the beam's.
- **Dropped gems (`PickupView` gem aura):** gem-colored sparkle comet in flight (70/s), a wider (0.3) and longer (0.5 s) trail, then a breathing camera-facing halo, a dim light (≤0.55), rising motes and twinkles, and a twinkle burst on landing. Launch adds a `CrystalBreak` burst; landing uses `GemReward` 1.25 plus a ring. The dig gem break has two particle waves and two rings again.

## November 22 — one beat per break, lights instead of piles of particles

Owner: mining is visually confusing, too many extraneous effects when breaking rock; simpler, make the important things pop, better lighting and glows. Built in `ed8ee05` (`src/DigCubeView.lua`, `src/WorkEffects.lua`).

**Rule:** each event plays one clear beat in two colors: the rock's (rubble, debris rectangles) and the cutting drone's beam (flash, light, sparks, ring). A gem replaces the beam color with its own. Do not stack a second burst, firework or stand-in pieces on top of the real rubble again. Your own crew's breaks get the light, ring and camera hit; other players' breaks play smaller without them.

| Event | Keeps | Removed |
| --- | --- | --- |
| Crack pop (inside a stage) | piece pops loose, crack sound, 1–2 chips, small beat (own only) | dust puff, ring; nothing for other players' pieces |
| Stage break | plain flash (0.3), rubble, small debris + sparks, 0.3 s beam light (own), small beat | chips, two fireworks, two `CrystalBreak` bursts, ring |
| Full break | frame pause, **Neon** flash (own), rubble, debris + beam sparks, combo/camera hit, beam light 0.45 s, one ring, one `CrystalBreak` | both fireworks, `breakPieces` (duplicated the rubble), second `CrystalBreak`, cloud dust and glitter |
| Gem | gem-colored Neon flash, gem light (range 20+3·tier, 1.4 s), one `GemReward`, one firework, ring, gem cloud, heavy + follow-up hit, banner | the rock's own beam burst, second `GemReward`, `CrystalBreak`, second ring, second firework, puff |
| Beam contact | beam sparks 14/s own (4 others), circles 1.7× (was 2.6×), contact glow 1.6× (was 2.2×), stone discs 5/s (was 11), drone-end energy 3.5 / 1.4, contact light range 12, brightness 3–4.2 | the chips and ring every 0.23/0.45 s; first-hit extras cut to 5 discs, 3 sparks, a 12-spark burst |

- Your crew's target outline is the cutting beam's color toward white and pulses 0.02–0.32 transparency.
- **Pit light:** about a stud below the cube top and deeper (full at 12 studs), the client lowers `Ambient`/`OutdoorAmbient` to 55% and `ExposureCompensation` by 0.35, smoothed, so the pit reads as shaded and the beams, gems and break lights stand out. The authored daylight is restored on climbing out, with Reduced Motion, and on teardown. The player lamp goes up to 0.65.
- Break lights are pooled (`LIGHT_MAX` 6) and fade as (1−t)².

Compiles; `test_dig_cube.py`, `test_dig_flow.py` and `test_beam_vfx.py` pass. **Not seen in Play**: an agent-started Play check was refused in this session, so brightness of the lights in daylight, the pit darkening and whether the break now reads clearly are unverified.

## November 19 — VERSION 2: the Pressure Strike showcase

Owner: recreate one attack from the [Wind Moveset video](https://www.youtube.com/watch?v=-RYr9ZNJPGM), looking closely at how the layers progress, as a second version built without collaborating with the chat doing Version 1. The first pick (the green whirlwind at 25.7 s) was rejected because it is built around the character. **Pick effects that land on a spot in the world.** Version 2 is the ranged strike at 30.07–33.30 s. It lives in `Workspace["VERSION 2"]` at (0, 3.8, 135), on the open baseplate south of the hub, and replays by itself for anyone within 420 studs.

What the video does, read at 30 frames per second (`t` = video time − 30.07 s):

| t | What happens |
| --- | --- |
| 0.05–0.66 s | Five pulses about 0.135 s apart. Each: a pale drum (radius ~10.5, 4.6 tall) is faint and high, bright as it passes head height, soft as it lands; a curtain of pointed streaks hangs under it; a thin ground ring flashes and holds faintly. The ring grows from 4.5 to 8 studs across the five, and the last two curtains are dark. |
| 0.66–0.86 s | Nothing. |
| 0.86–0.96 s | A larger faint drum falls from about 27 studs; core flame, dark tube and sky halo for two frames; **one frame** of a huge white tulip of streak sheets; then only a thin shock ring (21 → 31 studs), a dark spike crown and thrown rock. |
| 1.13–2.73 s | Seven follow-up hits at 1.13, 1.33, 1.73, 2.12, 2.33, 2.53 and 2.73 s, each a ground ring with some of: a thin white pillar, a faint tulip, a sky halo one frame early. A second full tulip at 1.93 s. Low sparks at 1.23 and 2.36 s. |
| 2.80–3.25 s | A white column drops; a bright puck lands (radius 11.5) and runs out as one ring: 16.5 at +0.04 s, 22.5 at +0.07, 30 at +0.10, 37 at +0.14, 47 at +0.21, 52 at +0.27. The spike crown sinks away after it. |

The red boxes that blink during the pulses in the video are the author's hitbox display and are left out.

**Implementation.** `tools/vfx_version2/PressureStrikeV2.lua` draws every layer from the time alone (`rig:Seek(t)`), so any moment can be posed in Edit and compared with its video frame; `rig:Step(t)` adds the only particles (pale specks, one smoke curl). Rings and arcs are curved Beams (`Ribbon`), everything upright is a camera-facing Beam (`Streak`), rocks are 28 anchored Parts on a ballistic path. No uploaded textures or meshes. One strike costs about 1.6 ms a frame with 224 beams. `Replay.client.lua` loops it with a 1.6 s rest. `python3 tools/studio_vfx_version2.py` rebuilds the model in Edit (`--wait` for Play, `--save` to save); it replaces only its own model. Edit shows the strike frozen at 1.74 s (`EditPreview`), which the replay script removes at run time.

Checked in Studio Edit by posing at 0.20, 0.90, 0.93, 0.97, 1.14, 1.335, 2.81, 2.865, 2.905 and 2.97 s against the video frames, and by one real-time run of `Step` in Edit with no errors. **Not seen in Play**, so real-time pacing, the particles and how it reads from a player's camera are unverified. Things learned: a Beam with `FaceCamera=false` is as wide along its attachments' Y axis; `TextureSpeed` defaults to 1 and scrolls even a stretched glow; a glossy floor mirrors the strike light as a long smear, so the stage is Concrete.

## November 18 — ordinary rock breaks get the full older break again

Owner: get the older Codex rock-break effects with lots of different types back. Since `4679617` (Nov 15) rocks whose cargo is Stone skipped the gem-release glint spray and slow colored discs and the release chime, and got a burst at 0.52 instead of 0.83. That gating is removed in `src/CrystalImpactView.lua`: every ordinary break plays chips, split spark, floor pulse, full `CrystalBreak` burst, release spray, colored discs and chime. The confetti layer from `6c631ff` is gone too. Do not tone ordinary breaks down again without a request.

## November 18 — all mining and rock particles back to the original

Owner, after the partial restore below: "those are the new ones. i want the circles, the sparks, all that". By "rock breaking" they meant the laser working the rock as well as the final break. `src/WorkEffects.lua` and `src/RoleVisuals.lua` are byte-identical to 95bff48 again (the round contact discs at full size and rate, origin sparks and glow, contact glow balls; no added smoke or streak layers), `EnergyDisc` scaling is neutral (`SCALE=1`, no cap, no fade), and the cube belly sparkles and confetti twinkle have their original size and rate. **The owner's first request ("too busy, large circles") is withdrawn in practice: do not shrink, fade or replace these particles again unless asked for a specific one.** Only the drone charge and its release burst are new.

## November 18 — rock-break particles back to the original

Owner: "get back the old particle effects please for rock breaking". Rock breaks and impact bursts (`RoleVisuals` `ImpactParticles`, `WorkEffects:burst`) run inside `EnergyDisc.full`, which restores the original full-size, full-opacity discs for that call. The confetti twinkle is back to 0.9. Only continuous effects (mining contact, cube belly sparkles, the charge) keep the toned-down discs. Do not shrink or fade break bursts again.

## November 18 — no crossfades

Owner, right after the fifth pass: "no crossfades". The glitch colors are exact palette entries again and switch outright; **do not blend between colors**. The switch is timed to the moment the blotches and wisps have melted away. Everything else from the fifth pass stays: eased sizes, melting blotches, blended handovers of size and radius, feathered spikes, eased release. Read "no hard edges or linear cuts" as being about motion, size and opacity, not color.

## November 18 — fifth pass: no hard edges or cuts anywhere; invisible-drone work

Owner: "tune the effect so there are no hard edges or linear cuts ANYWHERE", and some drones are still occasionally invisible. **This replaces the older "hard color cuts, never blend" rule.** Nothing in the charge or release may appear, vanish, change color or change size in a single step, and fades use eased curves rather than straight lines.

- (Superseded for color, see above.) Glitch colors crossfaded into the next palette frame; blotches and the RGB-split offset melt out and grow back (`h.melt`). Each pop grows out of what the previous one shrank to. Wisps melt with the blotches.
- The build-up hands over to the glitch through one blend weight (`glitching`), used for void size and ring radius as well as opacity. Rings, wisps and spikes bow out (`final`) before the flash instead of being switched off at ignition.
- Spikes have a feathered base and tip. Bolt and ribbon heads use the soft glow image.
- Release: lightning forks swell and fade and overlap by half a beat; shock arcs ease in; cube shrink, flash, void and fragment fades are eased.
- **Invisible drones.** One cause was the dark backdrop: it sat three studs behind each charging drone and blacked out any drone farther from the camera, worst when the crew charges together. `B.voidPlacement` now puts it up to twelve studs back along the view line (never below the rock), enlarged to look the same, at 78% opacity. Any remaining cause is unknown; the client now writes a `[DroneVisibility]` line to the output once per affected cube (state, hull opacity, camera fade, size, distance from its server position), which can be read after a playtest.

## November 18 — fourth pass: expressive motion, a release burst, a shorter charge, no bucking

Owner on the third pass: "pretty good", but some effects were too linear, everything just disappeared when the beam started, the whole thing was a little too much for tiny drones, and the drones bucked constantly in flight.

- **Where the energy goes.** At ignition the reference throws the lifted cubes outward with a flash, lightning, shock arcs and lingering smoke. `LaunchAftermath.drawBlast` now does this on its own clock: the cubes continue from where the charge left them (hard launch, heavy braking, spin, shrink out by 0.85 s), a soft flash blooms and tints to the beam color, two lightning forks re-strike for 0.3 s, three shock arcs run out across the firing plane for 0.5 s, the dark void blows open, and nine smoke puffs linger. A quick re-ignite gets a small flash and puff only. Up to eight tails run at once (`A.LIMIT`).
- **Less linear.** The core and its glow beat like a heart that quickens (`q²`), and flare each time a bolt lands. Cubes swirl faster as the charge builds, tremble, breathe in and out, and are sucked toward the core in the last 5% before being thrown. Rings speed up. Each glitch pop lands with a 20% overshoot and the orb shakes slightly per frame.
- **Shorter, not faster.** The first ignition is 1.9 s (`scene.FIRST_CHARGE`). The sequence is authored for 2.6 s (`B.DESIGN_CHARGE`) and aligned to ignition, so a shorter charge trims the opening (the lone core and first bolts) and every remaining element moves at its authored speed. The orb is 1.05 studs in radius and the void about 15% smaller.
- **Bucking.** Cube lean was 3.2× the raw acceleration between snapshots, up to 16°/13°. It is now low-pass filtered with a dead zone and capped at 6° bank and 5° pitch; the hover bob is one slow wave of 0.12 studs. Server side, the flock's home radius and trail offset used to jump when the player crossed 0.5 studs/s; both now blend in.

`tools/studio_vfx_preview.py --release 0.02,0.07,0.15,0.4` renders the burst. [Preview sheet](review/media/charge-preview.png) is from this revision.

## November 18 — third pass: the charge finally checked in Studio

Owner feedback on the second pass: "really bad, and choppy", "no anticipation and cool effects like the original video", and "some drones are like invisible". **Read this entry first; it supersedes the sizes and timings in the entry below (the video stage table there is still right).**

What was actually wrong, found by rendering it in Studio Edit (`python3 tools/studio_vfx_preview.py OUT_DIR`; see [the preview sheet](review/media/charge-preview.png)):

- **No time.** In the square fields a laser miner's warmup is 0.1–0.4 s per rock. The whole sequence was being squeezed into that, which is the choppiness and the missing anticipation. Now the server gives a miner's **first ignition after six seconds without a beam a 2.6 s charge** (`scene.FIRST_CHARGE`, `scene.FIRST_CHARGE_REST`); moving to the next rock keeps the short warmup. The client plays the full sequence only for charges of 1.4 s or longer (`B.FULL_CHARGE`) and a compact single-pop re-ignite for shorter ones. Never compress the long sequence into a short charge.
- **Daylight ate the glow.** Additive beams vanish over a bright field. A soft dark "void" circle now grows behind the charge, always facing the camera, with a soft colored aura on the core. Colored glows use low `LightEmission` so they keep their color in daylight. This is a local backdrop, not a screen effect.
- **Hidden inside the cube.** The charge gathers at `B.focus`: up to 1.7 studs below the emitter on the beam line.
- **Single-frame flicks.** Slashes, bolts, spikes and the pops ease in and out. Bolts are comets that fall in faster as the charge builds.
- **Too small.** Sizes are in studs: orb up to 2.5 across, cubes hover 2.3–4.3 studs out, bolts start 5.5–8 studs out, void up to about 13 across. Up to eight drones get the full rig.
- Beams with a transparency gradient need more than one segment (the flares were invisible with `Segments=1`).

**Invisible drones.** The client fades hulls that sit between the camera and the avatar by up to 86%. With the flock behavior, cubes cross that line constantly. Cubes now fade to 40% of that at most. This is the likely cause; it was not reproduced in Play.

**Rule for future VFX work:** render it with the preview tool and look at the screenshots before installing. API-double tests passed for both rejected passes.

## November 18 — quieter circles, and a startup rebuilt from the video frame by frame

Owner feedback on the first pass (6228027): a regression. The particles were simplified far too much, the screen flash was unwanted, and the charge was "NOTHING like the video". The owner **likes the circle particles**; they were only overpowering. Do not replace the discs with streaks or smoke again, and do not add full-screen flashes.

**Particles.** `EnergyDisc.configure` draws the same round discs as before at 55% size (cap 1.25 studs) and 0.14 more transparent (`Disc.SCALE`, `Disc.MAX`, `Disc.FADE`). Smoke and little sparks are *additional* layers: `EnergyDisc.smoke` and `EnergyDisc.sparks`. The mining contact has round discs (rate 4, 2 when crowded), fine hot streaks and stone-tinted rising smoke. The contact glow balls stay smaller.

**What the video does** (read at 15 frames per second; sheets can be regenerated from the owner's file). Use this list, not quarter-second stills:

| Video time | What happens |
| --- | --- |
| 0.2–1.0 s | Tiny dark core with a violet aura. Dark cubes lift off the floor in a wide ring and tumble. Short crescent slashes flick around the core for a few frames each. Fat white bolts shoot *into* the core from far away; these keep coming for the whole charge. |
| 1.1–1.8 s | Long cyan ribbons with dotted glitter arc through the air and spiral into the core. |
| 2.1–2.9 s | A blue and a violet horizontal lens flare orbit on opposite sides and close in. Thin rings circle the core. |
| 3.0–3.5 s | The core swells into a black orb with a bright rim, throws white wedge spikes, and shrinks. |
| 3.5–4.4 s | The neon glitch is a series of **pops**: the orb jumps to full size in one frame as a flat two-color posterized ball (yellow/red, pink/black, green/black, blue/green), shrinks over about three frames, then pops again in new colors, each pop a little smaller. Wedge spikes flash at each low point and blue wisps swirl around it. |
| 4.47–4.53 s | Two full-screen threshold frames. **Not implemented: the owner rejected screen flashes.** |

**Implementation** (`BeamVFX` rich charge, all driven by normalized charge time `q`, so shorter charges compress): cubes from `q` 0.02, slashes 0.03–0.76, bolts 0.10–0.985, ribbons 0.20–0.56, flares 0.42–0.76, rings from 0.48, black-orb swell 0.64–0.78, four pops starting at `B.GLITCH_STARTS` = 0.78, 0.835, 0.89, 0.94 with sizes `B.GLITCH_AMPS`. Each pop shows two flat frames from `B.GLITCH_PAIRS`; colors never blend. The last pop keeps collapsing for 60 ms over the beam. `B.ChargeScale` (2.2) sets the overall size for ordinary drones: the orb peaks at about 1.8 studs across, cubes hover within about 5 studs and bolts start about 6.5 studs out. Reduced Flashing shows one translucent frame per pop. The earlier slow curls, focus vanes, Glass lens and single slow-shrinking ball are gone.

Verification: beam suite (29 checks, rewritten for the pops), fun, flat-field, rock-damage, pickup, geode, flight, field-pickup and selling suites pass with API doubles, and a numeric dump of the rig at 13 charge times matches the table above. **None of this has been seen in Studio.** Scale, brightness and busyness with several drones charging at once need the owner's eyes.

## November 18 — colorful cubes, confetti breaks and field motes

Owner direction: more colorful, less flat, very simple, more particles. Cubes keep the cube silhouette but each takes a vivid palette color with a light top cap, a glowing belly, simple eyes, a cruise trail and mining sparkles; its laser uses the same color. Rock breaks add a field-colored confetti and twinkle burst on top of the existing two-piece split, chips and audio. Square fields get slow colored motes; a mild client color grade lifts saturation. All of it lives in `src/FunFX.lua`, is client-only, bounded and disabled by Reduced Motion. Do not restore the plain gray cube shells.

## November 17 — overhead cube laser assignment

The original quarry's helper offsets can sit beyond a rock's footprint while still contributing damage. Cube laser miners reserve one overhead spot per rock and start cutting close to that spot in both routes. Native rays against the original union hit every sampled center station and missed every sampled helper offset. See [project state](PROJECT_STATE.md) for the verification limits.

## November 17 — continuous contact through short mining interruptions

A cube laser that briefly loses and regains the same contact merges back into one line at the current taper width. When the target actually changes, the old beam can finish its taper while the new target begins. A saved fracture contact yields to a newly active target. Cube render clones clear their inherited local visibility override, and the emitters level out during warmup before firing.

## November 17 — vertical cube miner lasers and field-scoped battery display

Cube miner lasers use the emitter's X and Z for the visible contact, including each Double Beam ray. The laser taper and particle tails still finish after the cut. In the square fields, hide the over-drone battery and the player's battery HUD row while retaining real charge behavior. Keep the battery indicators in the original quarry.

## November 17 — finish mining beams and particle tails

Mining lasers narrow to zero when work stops. A retiring beam can finish its taper in world space if a target, branch or drone disappears first. Stop mining particle emission when work ends, and allow existing sparks, contact dust and charge smoke to complete their lifetimes. Keep drone shells simple gray cubes for the flat-field test. See the flat-field entry in [project state](PROJECT_STATE.md) for verification.

## November 17 — restore the two-piece rock release

Ordinary field rocks and sealed geodes open with the original two solid halves swinging outward from the bottom seam. Use the last rendered size and pose of the rock and the matching fracture cut. The sealed geode keeps its irregular exterior, anticipation and player-controlled opening. Drop trajectories, dust, chips and reward timing still use the existing gameplay paths.

## November 16 — restore every drop arc; reject hinges and oversized prompts

All field stone and gem cargo uses the full existing launch arc. Sealed geodes use the original irregular rock cut and a visible 0.75-second launch, with restrained warm motes/light, no spherical hinged shell or giant halo. Opening trembles briefly and shatters into the existing reward effects; ordinary stone shatters directly. Contents stay hidden until the server accepts opening after landing. The field E prompt is 132×34 px, aim-selected, with the existing white object highlight and selection burst. Thinking means holding position with a tiny float; only that state gets a spinner. Batteries stay visible throughout the accepted plot. This supersedes the shallow stone hops, hinged shell treatment and broad busy-state spinner rules below. Final live visual/motion acceptance remains unverified.

## November 16 — sealed discoveries and object-anchored E prompts

This supersedes the continuous-field power-test/hinged-mining direction below. Ordinary rocks finish and break automatically, with occasional smaller sealed geode drops. Their neutral shell and soft light do not expose the rolled contents. The shell stays nearly closed until the player's 0.85-second opening anticipation; existing field gem geometry, launch particles and audio reveal the actual rewards. Field E prompts sit above their rendered target with a dark compact caption, white keycap and white target highlight. Interaction emits a short bounded burst of white sparkles; reduced-effects mode lowers its count. This is interaction feedback, not client authority to grant a reward. Native component behavior passed; final in-Play appearance, touch and motion remain unverified.

## November 16 — geode shells and ready rewards

Geodes use two spherical native CSG halves sharing a lower hinge. Their dimensions stay fixed while the opening grows to about 24 degrees per half. The field stone finish is lightly shifted; the mineral-colored core appears through the opening. Progressive seams emit small counts of the existing chip, streak/ember, spark, glint, afterglow and dust families. Rejection reverses the hinge quickly and uses a distinct low impact cue plus bounded shake. A ready gem/geode has a large camera-facing glow, local light and spatial hum. E starts a 0.24-second gem or 0.85-second geode anticipation before the server releases the reward. Geodes use the stronger existing split camera envelope and a dedicated lower, longer break cue, followed by gem sounds. Reduced effects/flashing and reduced motion remain respected; loops and shells are cleaned up on removal and at range. No Fortnite audio is copied.

The native Edit component check verifies actual spherical CSG, increasing hinge angle, unchanged size, one recoil cue, ready glow and the requested hum/windup calls with muted audio doubles. It does not establish live sound balance, multiplayer appearance or player satisfaction.

## November 16 — rock gallery, selected value and footer receipts

The owner rejected the preceding separate-panel pass. Use a gallery in which each real rock has its name, final money value and modifier names directly beneath it. Before selling, click a rock to inspect its base money, actual rounded multiplier/bonus and named material rewards in one consistent detail area. Preview footer totals show the quoted complete bag; confirmation resets the cosmetic adding receipts to zero. Each currency retains its own stack, rule and total across the footer, with earlier addends rolled into the subtotal. Narrow screens scroll currencies horizontally. Bags over ten rendered pieces page through the gallery; the animation follows the active page automatically.

While selling, emphasize the active rock and expose its base amount before its modifier. A meaningful bonus appears after 0.22 seconds, and its rock breaks at 0.58 seconds; plain rocks break after 0.24 seconds. Then final currency amounts travel for 0.32 seconds and post together, with only 0.04 seconds before appraisal of the next rock. Keep the 80 ms break, surrounding gem particles, damped number impact and velocity-preserving currency pull. Screen-space impact also moves the gallery itself, since camera-relative ore otherwise cancels world camera motion. Ordinary sale cracks now use the approved imported rock recording with bounded natural-tail sample regions; the old short cue started fading after about 50 ms. Gem and credit tails are longer too. No new audio uploads.

Native Edit validation drove the production update loop continuously: three mixed rocks completed in 2.83 seconds, the modifier preceded its break by 0.35 seconds, and cosmetic currency tokens peaked at six. The actual rock sale voice used a 1.735-second bounded cut from asset 96292866549392. The audio check was muted; this does not claim a listening test. The actual three- and ten-item preview layouts were inspected in Studio, including the prices, modifiers, selected detail and non-overlapping footer. This layout and timing supersede the rejected panel arrangement below. Existing research links remain rationale, not proof of satisfaction.

## November 16 — itemized sale stacks and payout impact

The owner rejected the flat sale and shared addition rule. Each currency now has its own name, separated stack, colored rule and total. Ore captions stay beside the actual field models, the active piece gets a marker, and its name/modifiers remain readable through its payout. Every addend names its source ore. Earlier/hidden terms roll into a displayed subtotal, so the visible arithmetic remains explainable. Short layouts show fewer individual terms with that subtotal; unusually varied cargo can scroll. The world stays visible beneath a light darkening layer.

The design follows proximity grouping and redundant text/color identification: [NN/g proximity](https://www.nngroup.com/articles/gestalt-proximity/), [Microsoft game accessibility metadata](https://learn.microsoft.com/en-us/gaming/game-publishing/concepts/metadata-accessibility). The pacing interpretation follows [Lin et al.'s impact-feedback study](https://arxiv.org/abs/2208.06155), [Fabre et al.'s Juicy Text](https://arxiv.org/abs/2512.13695), and [Kao et al.'s action/feedback experiment](https://people.csail.mit.edu/dkao/pdf/3613904.3642656.pdf). These support coherent action-outcome feedback and readable text; they do not establish that this specific sale is fun or prescribe its timings.

Keep the 0.58-second lead-in and 80 ms break. Anticipation compresses the next rock over 150 ms, followed by a brief outward expansion and collapse. Break sound, bounded camera beat and the existing gem particles coincide. Plain payouts travel for 0.48 seconds. Modified payouts expose the base for 0.30 seconds, then hold the multiplier/travel beat for 0.58 seconds. After posting, wait 0.24 seconds before the next break (plus gem windup). Coins and distinct material flecks burst outward with exponential drag, then use a Hermite pull retaining their outgoing velocity; trails derive length from speed rather than frame count. They arrive at their named addition stack, with no authority to grant money. The total has a damped scale impulse, the addend kicks upward, and the rule thickens briefly with the louder credit tick. Slightly stronger break shake remains limited to manual sales; reduced motion/effects suppress the relevant motion and particles. Final totals persist until E/Close.

Verification: automated sale/persistence checks and native Edit component checks cover exact credit, delayed addition, multiplier separation, token-path continuity, cleanup and separate named stacks. Actual Studio overlay inspected at preview and multiplier phases without starting Play. Live sound balance, continuous gameplay motion, small-device usability and multiplayer satisfaction still need an owner Play check.

## November 16 — handwritten sale totals and glowing ore

Manual sales keep the backdrop in the world. A loose cluster on the left uses the pickup renderer for the field cut, shade, outline, glints and modifier effects, with a camera-facing glow so the ore reads at sale-camera distance. Portrait screens stack the receipt below the rocks. Each roughly 80 ms break triggers the shared gem particles. The base addend appears in its currency column. A modified payout gets a detached, tilted name and multiplier, which fades as the adjusted value posts. The prior addends slide up and the total sits beneath the rule. The payout chime and HUD balance tick coincide with the addition. The totals remain visible until **E** or Close. Automatic sales keep the compact token flights.

## November 15 — sale pacing and larger payout text

The strongest cue should explain the action and its value. Kao and colleagues found in their action RPG experiment that success-dependent feedback helped, while stronger amplification alone reduced the measured motives. Fabre and colleagues found that animated text conveyed feedback reliably in their experiment with text and particle effects. Lin and colleagues identified hit stops, coherent sounds and camera control as important candidates for impact in their observational study. The working interpretation for selling is to put the amount at the center of the break, use a brief windup, and save the strongest accents for gems and the final counter arrival. [CHI feedback experiment](https://people.csail.mit.edu/dkao/pdf/3613904.3642656.pdf), [Juicy Text](https://arxiv.org/abs/2512.13695), [impact-feedback study](https://arxiv.org/abs/2208.06155).

A manual sale waits 0.58 seconds after confirmation and compresses the next rock over its last 0.15 seconds. A normal ten-piece bag uses 0.23 seconds between breaks, with up to 0.115 seconds of extra windup for a gem. Each rock still breaks in roughly 80 milliseconds. Payouts target 33–39 px for cash and 23–27 px for materials, with short mineral names on narrow cells. Amounts hold fully readable for about 1.3 seconds, then fade by 1.68 seconds. The same gem sparks linger longer. Coins drift for 0.31–0.45 seconds before a slower pull. Materials follow in 0.23-second waves after the last break. The final real arrival has a deeper cue and a longer HUD pulse. Treat these timings as game-specific tuning for the next Play test, not results from the cited studies.

## November 15 — currency token flight and arrival

Colored payout amounts linger beside their rock for 0.92 seconds. Green round coins and tinted angular material flecks drift independently of the text and existing gem shatter. Random launch angles, speeds, spins and curves vary the trajectory. A decaying drift carries velocity into the pull. Coins start pulling first, and after the final break the material flecks leave in resource waves. The final motion aims at the current digits of the corresponding HUD counter. Arrival plays a coin tick or material chime and advances the displayed balance by the token's share of the confirmed reward.

## November 15 — sequential sale breaks and gem particles

Each sale rock shrinks and fades in about 65 milliseconds. The grid advances only after that rock is gone, including when the renderer has a slow frame. The existing gem reveal's colored discs and four-point glints replace the sale's square particles. Sale particles use a smaller spread in world space and live for 0.6 to 1.17 seconds, independent of the rock. The reward amounts still pause before flying to the HUD.

## November 15 — selling anticipation and gem reveal

A sale opens a large grid and waits for E. After server confirmation, hold the grid for 0.38 seconds, then cascade through it. Each sale has an impact pose, a camera beat, colored particles and its own crack. Reward icons hold for 0.38 seconds before departing. Courier and automatic transactions retain compact notifications. Reduced Motion removes the shake and particles.

Ordinary rocks hop from near the floor immediately, with a quiet clack and muted break debris. The rare gem keeps its taller arc, launch trail, resting effects and mineral geometry. A distinct reveal sound and mineral-colored launch burst signal the drop, followed by a separate shimmering landing cue. Ballcaster's projectile renderer plays its charge, imported spaceship release, and heavier impact at the corresponding authoritative phases.

## November 15 — owner-supplied rock and weapon audio

Use the Downloads artninja crashes as eight randomized size-aware break cuts,
classified jointly by duration and loudness. Choose size from the full rock,
not its depleted visual stage. Elementus low-mid replaces laser ignition;
distorted spaceship replaces only Ballcaster firing. Preserve Ramiel's base
blast and Orbital's base cue and add synthesized explosion plus cinematic boom
to both. Keep native bounded clip regions, spatial/mute/voice limits, natural
decay and existing authoritative event timing. Nomad remains unchanged. Asset
provenance, measurements and upload receipts are in `assets/audio/downloads/`.

## November 15 — rapid selling grid and immediate field stone

Sell over the actual world with a mild far-depth blur. Raise the sorted ore into a camera-facing grid, then burst and sell each cell in reading order. Small money and material icons travel from the actual cell to its HUD counter. Manual/backpack sales use a short camera beat per piece; the small courier receipt skips blur and camera beats so automated trips do not repeatedly interrupt mining. Honor Reduced Motion and Reduced Effects. Material counters fade after receipt and can be revealed by hovering the wallet area.

Ordinary field rocks appear at rest immediately, with a mineral-specific stone tint and outline. They do not use the crystal launch arc, trail, or idle sparkle. Rare crystals retain their accepted mineral geometry and launch treatment. Emptiers retain the stone appearance while carrying it; Compactor outputs preserve both currency and material yields. The owner-requested Compactor ejection arc remains separate from the instant ordinary mining drop.

## November 15 — two continuous grapples and a visible pickup outline

Use a separate cable from each Compactor winch to a claw on its own rock. Keep both cables drawn through the buffered reel and remove them at seating. Add screen shake when the claws latch, the jaws press and the larger gem ejects. Use the actual ejection point for the burst. Temporarily render highlighted gem shells opaque so the native white or amber outline draws around their faceted shape.

## November 15 — Compactor grapples and the rapid Needler

The Compactor reaches clear space before marking the pair. Two cables cast together and reel the real drops in. When the merge bar fills, eject the larger gem in its normal rising and falling arc, with existing trailing particles and landing effects. Needler fires four times as often with smaller hits, recoil and camera beats. Keep Ballcaster's slower release and heavier contact. The selected plot floor stays white; status color belongs on the edges.

## November 15 — direct reel on capture

Use a taut cable and lift the rock straight into the cradle on capture. The courier keeps climbing and turning while reeling in. The owner removed the slack and dragging effect.

## November 15 — reel from the moment of capture

The cable begins slack and shortens continuously from the grip. The cargo starts to slide as the flying Emptier takes up that slack. The shortening cable lifts the rock once it can no longer reach the ground. The standard clear test route begins lifting around two seconds. Seating still plays the mineral chips.

## November 15 — the rock trails on the ground before the reel

The grappling claw pulls the rock along a checked ground path behind the moving Emptier. The returning hull keeps turning and climbing during the two-second drag. The winch then draws the rock up to its moving cradle, where the existing seating chips play. The return arc keeps its exit velocity into regular delivery flight.

## November 15 — ground-only selection

The two-click preview still expands on the ground and highlights the stones inside it. Confirmation flashes the rocks and leaves the full footprint visible after the floor wash fades. The owner removed the custom hovering cursor, selection walls and wall particles, superseding the older selection effects below.

## November 14 — one continuous reel and a crystal-colored seating impact

A visible Roblox RopeConstraint follows the claw and hull. The approach and reel position the endpoints on the render clock so a physics handoff cannot tug them away from the visible drone. The confirmed grab starts the reel from the last drawn claw pose and carries the ore's resting rotation into the cradle. A small burst samples the mineral color at seating. It lasts up to 1.2 seconds and survives rope cleanup. Needler and Ballcaster load vertically and fire at the rock from overhead. Their original shot timing and flight recoil remain. Cut selection walls to two thirds of their former height while keeping their flash, visible floor, and edge sparks.

## November 14 — flash the selected rocks and leave the walls on the pin

The cursor uses a thin outline. On click, one white pulse drives the floor fill and the visible rocks whose authored centers sit inside that field and square. The accepted pin alone owns the full walls and border. Mining outlines share the same rock Highlight and keep pulsing independently. Walls rise on a fast fourth-power ease, stay bright for 0.12 seconds, then fade linearly for 0.46 seconds to a visible idle level, including up close. The upward edge burst lasts up to 1.24 seconds. Reduced Flashing softens the peak; Reduced Motion shows the full wall height immediately and skips the burst, and Reduced Effects also skips the burst. This supersedes the hover fill and zero visibility at close distance in the older entries.

## November 14 — grappling rope and winch

The fly-through pickup lowers the claw on a visible RopeConstraint. At the confirmed grab, the rock starts stationary on the same payload as the claw. The winch pulls them toward the moving body and the rope allows the payload to swing before it seats in the cradle.

## November 14 — swooping claw contact

The dotted pickup cue now tracks a moving approach. The claw closes as the drone passes the rock; a damped suspension reacts to capture and flight acceleration, swinging the grasped mineral with the same claw. The previous stationary scan and vertical grab are superseded.

## November 14 — gun recoil comes from flight

Needler and Ballcaster keep their loading motion, projectile timing and effects. The server pushes their actual hulls opposite the shot at release, with a stronger impulse for Ballcaster. Motion after release comes from momentum and the station controller. Do not restore the previous animated recoil of the hull and guns.

## November 14 — field click, attack and ore pickup cues

Pending field selection uses a faint surface fill. Click raises the fill immediately, then fades it over 0.27 seconds. The accepted square keeps a separate thin border; tall walls retain their distance fade. The only rock outlines added here indicate real attacks or recent damage, with a soft pulse and a steady reduced-motion/reduced-flashing setting. Emptiers stop about six studs above the claw's grab pose, show a short dotted line aimed at the ore, descend after the scan, close the claw at contact and lift before flying to the counter. The guide fades during descent and shares the existing per-drone cleanup. This leaves the existing mining beam and mineral effects in place.

## November 14 — correct compact finish inheritance and reject polygon spectrum

Owner screenshots reject the previous comparison and Diamond. Compact gems now take opacity, vertex alpha, material, texture, palette function and inclusion count/colors/sizes from their original description. Inclusions are remapped into the compact volume. Ruby's accidental .12 opacity is corrected to the original .72, with its 30 fixed specks restored. Violet's original .76 opacity and inclusions are restored; Quartz keeps its optical texture and blue/gold grains. Original non-Diamond cuts and appearances are unchanged by this correction.

The flat triangle spectrum and transparent cutouts are removed. Diamond retains broad external cutting planes but uses continuous spectral gradients, smoked body color, broad pale highlights and a deeper inset layer. Texture alpha is uniformly .94 so dark regions no longer appear as triangular holes. Both textured layers are Neon for the luminous spectral style, at .72 outer and .56 inset opacity. Detached rim ribbons are removed in both runtime and authored previews; localized flares remain. This is a stylized layered render, not physically simulated optics or a claimed photo match. Owner approval is pending.

Native checks now compare compact finishes directly to originals in addition to comparing each sample with its own drop template. This catches the material/opacity/palette/inclusion mismatch missed by the previous tests. Runtime screenshots show both Ruby cuts with the same red/peach body and white specks. No new Play session was started.

## November 14 — broad Diamond and compact comparison cuts

Diamond now uses twelve broad unequal cutting planes, a wider aspect, a thin SmoothPlastic outer surface and a separated reflective Glass inset with outward face normals. Native component inspection showed a Glass outer surface hiding the Glass inset, so the outer surface deliberately uses SmoothPlastic. The spectrum is a fixed straight-edged color field with clear dark windows, not noisy patches or eight abruptly swapped camera-angle patterns. Rims remain opaque and back faces culled. This is a stylized approximation, not physically simulated dispersion; the latest render still has a graphic geometric appearance and is not owner-approved as a photo match.

Amber, Quartz, Ruby and Violet receive stronger diagonal gradients while keeping their existing geometry. The second row has five 12-face rhombic compact cuts with each mineral's palette, placed seven studs behind the original row along the pad facing direction. GemCut=Compact selects their shared cached mesh templates. Both rows use the real PickupView launch/land/hover path, private negative IDs and no rewards. Production drops retain their usual cuts. The same description supplies durable Edit unions, which remain a coarse color approximation rather than exact runtime textures.

Native checks cover ten specimen/drop matches, equal compact geometry with twelve broad planes, child alignment over 120 poses, fixed texture selection, depth/material settings and reduced effects. No new Play/device test; temporal flicker, low graphics and multiplayer remain unverified.

## November 14 — angle-driven layered refraction

The owner rejected the opaque inner cut as painted on. Diamond restores the earlier spectrum structure with restrained fine noise, smoked transparent gaps and bright colored reflections. Texture alpha ranges from .30 in dark zones to .94 in saturated windows; the mesh opacity is .90. Inner and outer cut faces now share one MeshPart, so there are no two separate translucent body objects to exchange draw order. The inner faces retain offset UVs and lower vertex alpha. Opaque separated rims, back-face culling and removal of the extra white outline remain.

Eight cached 256² RGB/alpha patterns (about 2 MiB raw pixels before engine overhead) are created once. Each local gem selects a pattern from the camera direction in gem space, including pitch. A hysteresis margin prevents small movements from flipping back and forth at an angle boundary. Turning the gem or walking around it changes the pattern; returning to the same view restores it. No texture pixels are generated in the update loop. Shared textures are reused across diamonds; individual selection state uses weak instance keys. This is a discrete artistic refraction approximation, not physical ray tracing or a continuously deforming shader.

Native checks cover camera changes, rotation, tiny-motion stability, same-view repeatability and darker-zone transparency. The authored static preview uses coarsely sampled colors and overall translucent unions; only Play shows view-driven patterns. Previous preview is archived in ServerStorage.DiamondAngleArchive. Amber/Quartz are unchanged.

## November 14 — cleaner spectrum and stable depth

The owner approves the dark spectral Diamond but reports mottled texture and flickering edges/inner cut. The texture now retains broad dark/rainbow windows without fine grain, branching fracture noise or high-frequency hue distortion; only two faint planar fractures remain. Diamond texture alpha is fully opaque. The inset cut and rim meshes render opaque at full visibility; the outer shell alone remains translucent, and Diamond meshes cull their back faces. This avoids the overlapping translucent-part ordering documented by [Roblox BasePart](https://create.roblox.com/docs/reference/engine/classes/BasePart). The outer shell opacity is .80 so the inset stays visible.

Partial colored rims are slightly broader, moved farther off their facet planes, trimmed away from corners and deduplicated across shared edges. Diamond no longer stacks a Highlight outline over them. Existing timed sparkle/rays remain intentional animation. Native checks verify opaque aligned children through 120 sampled production poses, but do not prove a temporal flicker-free full Play session. Amber/Quartz geometry, color and texture are unchanged. Previous Diamond preview is retained in ServerStorage.DiamondStableArchive.

## November 14 — dark spectral Diamond replaces pale glass

The latest two owner references call for deep dark faces with bright rainbow reflections inside. Diamond now uses a cached 256² RGB optical texture: indigo shadows, localized spectral bands, sparse fine fractures and small cloudy variations. Unequal facet values and a complete inset cut with shifted texture coordinates create overlapping color planes and parallax. This is an authored approximation of internal refraction, not physical ray tracing. A failed texture allocation samples the same colors onto vertices. The thin highlights occupy selected partial edges; the previous continuous outline is removed. Existing facet rays/star flares and local spill remain, while Diamond rising dots are smaller/fainter. No per-frame texture generation or new asset upload.

Amber and Quartz geometry/colors/texture remain exact matches to the preceding revision. The authored Diamond preview uses coarsely sampled spectral colors on persistent unions; Play uses the full texture and shared pickup renderer. Only Diamond PreviewGeometry is replaced; its predecessor is retained in ServerStorage.DiamondSpectrumArchive.

## November 14 — luminous Diamond follow-up; preserve approved Amber

Diamond optical texture now stays pale rather than producing charcoal patches. Its internal reflections have lower opacity. Narrow mesh ribbons add pink/cyan/mint/peach facet rims; three normalized edge anchors carry white-to-color rays, small star/halo sprites and the existing four-point particle glint. A pooled, Diamond-only local light adds short-range spill. Hide/distance/Reduced Effects disable rays, flares and light; Reduced Motion keeps their intensity steady. No gameplay change. Amber and Quartz geometry/colors/texture were compared exactly against the prior revision.

The Diamond-only authored preview has a SmoothPlastic shell/cloud union to avoid the native Neon union washing out its vertex colors, plus Neon rims. Play retains the luminous textured mesh and effects. This static Edit approximation has no animated flare, and is not a pixel-exact representation of Play. Only Diamond PreviewGeometry is replaced; its predecessor is archived in ServerStorage.DiamondLightArchive.

## November 14 — rejected regular cuts and floating diamond patches

The owner rejected the first Amber / Quartz / Diamond pass. GemRefinement now derives their uneven planar cuts from half-space intersections. Amber has a tilted cut and a strong burnt-orange to honey gradient. Quartz has a broken crown, smaller blue grains contained inside its cut volume, a pale middle and gold base. Diamond replaces five floating patches with near-shell fracture surfaces, brighter pink/cyan/mint/peach planes and deterministic cloudy texture. Two cached EditableImages (256² Diamond, 128² Quartz) supply fine fixed optical detail; no per-frame texture generation or new uploaded asset. The existing Mesh/Image API permission applies. Image allocation failure retains the colored mesh and logs a texture fallback.

Ruby/Violet retain their palettes and general cuts with unequal sector widths/heights. The three optical stones keep the pickup display, with a fainter outline and smaller rising discs to expose their surfaces. Diamond keeps its short rays and four-point glints. Native Edit previews bake coarse texture samples into colored unions; Play uses the full image texture on the actual pickup mesh. Never describe that Edit approximation or an API-double pass as exact photorealism, gameplay acceptance or a multiplayer test.

## November 14 — distinct Amber, Quartz and Diamond finishes

The new five-field order is Amber, Ruby, Quartz, Violet, Diamond. Amber uses SmoothPlastic, low transparency and no interior specks. Quartz has a clear blue-to-gold shell, 76 blue/white crown dots and 85 much finer golden base grains. Diamond has pink/cyan/green/orange facets, five irregular triangulated translucent mineral clouds, sparse fixed grains, three short colored light rays and a faster small four-point sparkle cadence. Rays share the existing display pool and obey hide/distance/Reduced Effects; Reduced Motion holds their brightness steady. The GemKind attribute identifies the finish after PickupView renames the part.

The east plaza row uses these same production pickups in Play. Authored Edit shells/inclusions/clouds are static colored union approximations of the same geometry, without runtime EditableMesh serialization. Previous specimens remain in ServerStorage.RockVarietyArchive. Existing Cobalt/Emerald geometry and saved cargo values remain supported. Native component comparison verified all five sample/drop meshes, material/opacity and effects; no full Play or multiplayer test was started.

## November 14 — rejected string rays and preview mismatch

Revision **387e854** replaces the 22 parallel crack beams with two short, textured, fading shafts, tightens/tapers the actual shell openings, and lowers mote rate/speed. Preserve the inner core and surface occlusion. Plot boundary opacity uses camera-to-pin distance: hidden through 42 studs, smooth fade to full visibility by 70; the initial reveal and previous pin obey the same gate.

The five spawn specimens now enter the actual PickupView registration/update path with private negative local IDs. They cannot grant rewards or attract drones, and do not expire. Their mesh, opacity, hover, outline, ground glow, strand, motes and glints share the production renderer. The owner’s Play logs showed Emerald failing at CreateEditableMesh; each generated mesh is now converted to FixedSize and the dynamic allocation released before building the next. Cobalt no longer allocates an unused grain mesh. [Roblox fixed-size mesh memory guidance](https://create.roblox.com/docs/reference/engine/classes/AssetService#CreateEditableMeshAsync).

Durable Edit specimens bake the same transformed triangles and grain coordinates into nine colored unions, fixing the previous bismuth scaling mismatch and oversized Edit grains. They are static, discretized-color approximations in Edit; Play uses the exact pickup renderer. Native Edit component checks compared all five sample/drop meshes, materials, opacity and display rigs. No new full Play or multiplayer validation was performed.

## November 14 — open shell/core light and distinct specimen geometry

The latest owner request rejects the inset strips below. Preserve the existing rock silhouette while hollowing its center and cutting a thin, irregular opening through the shell. One smaller, solid luminous mineral sits inside. Native Beam fans project parallel, slightly varied rays from the lips of the crack, with a faint wider wash and slow round motes. The reference is the owner's attached light-shaft photograph. There is no emissive strip on the rock skin. Fourteen nearby rocks within 80 studs can show this local detail. Reduced Effects retains the inner core but disables rays/motes; Reduced Motion holds brightness steady and disables motes. All eight templates passed a native query proving that sight lines through the openings hit the inner core before the shell, plus pose/scale and cleanup checks.

Dropped mineral designs are now strongly different: three-point quartz cluster, broad ruby, metallic cobalt with hollow square bismuth terraces, a long narrow violet needle, and mostly black emerald with concentrated green/gold glow at its bottom. These derive from one shared GemGeometry description. Fixed interior grains remain in the four crystalline minerals; opaque metallic bismuth has geometric steps instead. Couriers use the same appearance and each mineral's own opacity.

Workspace.MiningAway.Map.MineralLineup is the requested authored row near spawn, from x=-18.5 to 18.5 at z=-12. It contains five labeled mineral specimens and a cracked-core sample. Native Part/WedgePart specimens derived from the geometry description persist in Edit and the canonical file. During Play, the client hides those baked specimens locally and uses the same cached meshes/gradients as actual pickups, with the existing slow hover/turn. The row has no PickupId, rewards, attraction, expiry or gameplay Scripts. Runtime teardown restores the authored presentation. Native component inspection and serialization round-trip passed; a full Play check remains separate.

## November 14 — mineral silhouettes, visible grains and inset channels

Latest owner request supersedes the all-red loose ore and mineable-rock modifier outlines below. Five cached gem meshes use different cuts and height/width proportions, broad vertical color gradients and 30 fixed white octahedral grains in a separate opaque interior mesh. The grain mesh follows the shell's exact pose, scale and lifetime; it does not sparkle or drift. Quartz uses mint/cyan/lilac, Ruby rose/coral, Cobalt blue/cyan/violet, Violet purple/pink/blue, Emerald green/gold/teal. Couriers carry the same gem appearance. Pressed blocks retain their existing presentation. Native mesh construction failure keeps the original pickup and logs the affected mineral.

Shape references reviewed on the owner's [Mines board](https://www.pinterest.com/soren460540/mines/) on November 14: [irregular silhouettes and cluster](https://www.pinterest.com/pin/968344357402992938/), [colored prism studies](https://www.pinterest.com/pin/968344357402992931/), [quartz shapes](https://www.pinterest.com/pin/968344357402992925/), and [warm crystal cluster](https://www.pinterest.com/pin/968344357402992924/). The original [volume/gradient/inclusion reference](https://www.pinterest.com/pin/968344357402992555/) remains the material target.

Mineable Crystal Run rocks draw from mineral-specific pairs of existing shapes. The server carves two irregular recessed channels once per cached shape using GeometryService, then stores normalized core positions. Existing crystal geometry and the fracture sequence remain. Nearby client effects place narrow emissive cores inside those channels, with soft outward rays and low-rate slow round motes. Twenty rocks within 76 studs can carry this detail. Reduced Effects retains the inset cores and disables rays/motes; Reduced Motion disables motes and the slow brightness modulation. Effects follow stage shrink/rotation and are destroyed on break, removal or leaving range. Modifier silhouette and ground outlines are removed from mineable rocks; white aiming highlights and other modifier particles remain.

Native Edit checks verify all five meshes, opaque grain depth/pose/fade/scale, all eight carved shapes, measured open space above the cores, channel following, reduced settings and cleanup. These are component checks, not a Play or multiplayer acceptance result.

## November 14 — reference-inspired gem volume and release particles

The owner selected https://www.pinterest.com/pin/968344357402992555/ as the primary gem reference. Fixed interior specks must keep their local positions as the gem turns. The implemented loose ruby uses one cached client mesh with individually shaded, gradient-colored facets, translucent emissive faces and 26 small embedded inclusions. Original pickups are the fallback when mesh creation is unavailable. Ordinary crystal breaks add a brief glint spray and slower colored discs. Pickup glints have a fast expansion and eased-looking decay, and rising motes drift laterally while cooling toward violet. Native Edit samples verified the geometry and finish. Gameplay motion and multiplayer remain unverified.

## November 14 — modifiers preserve mineral color

Keep the original mineral color, material and crystal silhouette for rocks and loose ore. A Frosted ruby remains red. Use native Roblox Highlights with transparent fill and layered ground outlines instead of attached pieces. The white selector highlight is confined to the live aiming preview. Charged sparks use tiny, fast, opaque rectangles that disappear at expiry. Cold vapor and rock dust are larger, softer background particles. Let the short arc, fracture spray and lingering smoke read as separate beats. [Riot Games’ visual effects guide](https://www.riotgames.com/en/artedu/visual-effects) · [Roblox ParticleEmitter reference](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter)

## November 14 — stone debris and red dust

Take the tint and material for physical shavings from the rendered stone. Use soft, muted dust at contact and in the initial break burst. Tint the small flying rectangles and the lingering motes to the rock’s ore color. Begin darkening steadily as health falls, and cap the reduction at 38% through the split so the faces stay readable.

## November 13 — colored fracture and polished red drops

Keep the rock’s stone color visible through damage, Ramiel’s cluster contact, and the split. The matte sides and darker base remain readable as the rock shrinks. Raw crystal drops are glossy red with timed landing and idle glints. Preserve the separate chips and sparks on impact.

## November 13 — matte stone and neon ore contrast

Ordinary rocks have lightly mineral-tinted gray stone faces, a smooth darker base and no idle sun glints. Keep the existing shapes and let the damage tint carry the stone and its base shadow to black. Keep active contact effects and the larger neon drops.

## November 13 — rock opening and damage shade

At the release beat, show the last-stage silhouette opening from its foot into two black halves. Keep the existing chips, fireworks, and landing tails. Smooth the main rock shade toward black from the authoritative remaining work, and attenuate white hit flashes as the surface darkens. Keep discrete launch and hit feedback small. Reduce the stronger split shakes and let Ballcaster and Needler launch cues play even when their projectile head is outside the visual budget. Make the loose reward larger and neon.

## November 13 — local hitstop and bullet gradients

Hold the intact rock while the camera, characters, and surrounding action continue. Use about 17 ms for ordinary breaks, 33 ms for heavy breaks, and 55 ms for Nomad's cluster. Ramiel uses the 55 ms post-beam beat on its own. Release the split sound and fireworks with the actual break. Open projectile rings at fully opaque white, then transition through a continuous color and opacity gradient. Soften the initial flash when Reduced Flashing is enabled. Vary cue pitch around the authored pitch, with a smaller stable variation on sustained work loops.


## November 13 — Orbital and Ramiel ground-landing tendrils

The large strokes in the reference launch at impact, arc upward in world space, and bend back down to the ground. Let the glowing head draw the full trail before its tail starts to retract. Vary the height, reach, sideways hooks and arrival times. The thin impact flash and scattered sparks have their own timing.

## November 12 — layered silhouettes and particle variety

Use the supplied still for Inkbeam's visual composition: a warm luminous taper that ends in lime/cyan, a dark asymmetric sweep with broken angular offshoots, occasional bright contact glints and loose turquoise circles. Draw smooth changes in the underlying motion while letting individual silhouettes keep hard corners. Maintain the working point on the real crystal. Reuse the principle of distinct light, shadow, and particles on other attacks in their own palettes and rhythms. Preserve the regular mining sequence, the physical crystal break, and the restored specialist sequences.

## November 12 — shrink on one curve

When an effect shrinks away, use one continuous size curve from the start of its lifetime. Keep the rock shards' bounce and ground motion while their size changes. Dropped ore should bob on a stable 1.4-second cycle and send larger motes higher. Use the four-point star as the active mining laser's flare texture, with local light and normal world occlusion.

## November 12 — apply the supplied game-feel reference selectively

Reference: Design Diary, [10 Ways to Improve Game Feel](https://www.youtube.com/watch?v=qCj9CZoAvFY), especially particles (2:29), lighting (3:29), surface impacts (4:30), hit reactions (5:25), squash/stretch (6:51) and camera shake (8:02). Its demonstration comes from [Deepnight's game-feel tool](https://deepnight.net/games/game-feel/), which isolates cosmetic feedback without replacing the mechanics.

The simple abstract scene is deliberate. UI belongs to the owner. Preserve original models, precise laser paths, the existing mechanical gun recoil, projectile stretch, crystal hit reaction, final compression/split and level, reduced-motion-aware camera feedback. Do not add platformer movement, gun inaccuracy, rubber deformation to rigid drone hulls, scenery filler or global ambient-light changes to satisfy a checklist.

This pass gives ordinary crystal contact chips their source material/reflectance and a stronger mineral hue; they fall, briefly settle and then fade, with room reserved for the final fracture. Needler uses a rounded muzzle streak and a thin rounded contact flash instead of a cuboid. Needler/Ballcaster briefly light nearby surfaces on release and contact, bounded to six live flash lights and disabled by reduced flashing. Shot particles and trails retain their independent tails. Circular pressure fronts retain continuous opacity across their four internal joins and fade as one circle. These changes preserve the restored `44f061c` Nomad renderer and its attack behavior.

Production-code checks cover contact timing, landing before fading at 30/60/144 FPS, cleanup, fragment budgets, reduced flashing, circular joins, Nomad/Ramiel regression and the beam suite. They are not a native motion or visual-acceptance result.

## November 12 — corrected rollback: one revision earlier

The owner corrected the rollback: restore **`44f061c`**, the version immediately before `4bbbc70`. This supersedes the preceding visible-drone restoration selection. Use the smaller 14.2-stud hull, broad wing/ring/keel projector banks, original attack-only scanner cuts, original flight and immediate five-rock blast/mushroom effect. Do not retain the middle-teeth apertures, 2.5× enlargement, cruise scanning or larger delayed particle blast introduced by `4bbbc70`. Preserve unrelated later work.

## November 12 — current Nomad direction: historical visible-drone restoration

The owner explicitly confirmed returning Nomad to `4bbbc70f830f0b4009955b1319df67571b525208`. Restore its renderer exactly, with the corresponding visible model, cruise scanner, slow capped arc flight, physical projector attachments, 4.05-second windup, .95-second missile flight, 13-stud/up-to-five-rock blast and .50-second delayed shatter. Later Nomad patrol/field-fixed/camera compensation experiments and their timing are superseded. Keep later Ramiel, other attacks, map, UI and progression changes. This is a historical restoration, not a newly approved visual redesign.

Read this before changing drone beams, charge effects, launch effects, particle aftermath or their sound/camera feedback. It consolidates the owner's critiques in the November 4, 2026 beam iteration. Read [OWNER_REQUIREMENTS.md](OWNER_REQUIREMENTS.md) first; new explicit owner instructions override this snapshot. Historical review documents describe experiments, including rejected ones, and must not silently override the final direction below.

**November 12 Nomad rejection — rigid geometry and repeated cycling.** The owner rejected save 224's camera correction and the lost cycling. Remove camera-dependent deformation: world-vertical edges, equal widths at both ends, and the original pre-teeth glow from `44f061c`. Use the old 6.30-second phase clock for repeating hard pattern cuts during the slow inbound pass; approach distance must not stretch the pattern cadence. Finish once with keel sheets, two filaments, then exactly 1.8 seconds of darkness before the visible drop. Keep the off-screen patrol, slow movement, field blast and delayed shatter. Keep the wide banks aligned across the quarry fields' long X axis independently of side-entry direction. Native cosmetic replay verified repeated cuts and the 1.8-second cutoff-to-drop gap; full server-dispatched gameplay and owner visual acceptance remain separate.

**November 12 attack contact pass.** Keep the laser's short hot contact, Needler's narrow snap and Ballcaster's wide ripple distinct. Time specialist sparks and audio to each confirmed hit and use the floor rubble on depletion. Separate Breaker's touchdown grit and thud from the later crystal fracture. Keep Ramiel's thick pressure front on the firing beat and shatter on the later beat. Carry Nomad's ground dust outward with the field-sized blast. Keep Orbital's local tremor active during the burn and reserve its closing pulse for a completed strike. Scrap bots and field tools use smaller, material-specific contacts. Distance, particle budgets, stale-event checks and reduced-effects settings limit cosmetic work.

**November 12 Nomad's restored scanner and slower approach.** Use the old drone's fixed projector positions and widths for the outer, middle, rear, joined and keel banks. Keep each filament vertical and align the curtain between its edge filaments. Fade the visible column out above the field. Cap the visible sweep at 9 studs per second and keep the scanner audio, two-beam hold and blackout synced to the strike clock.

**November 12 instant slabs and Ramiel's aim.** Show the full tilted slab ring on the impact frame. Hold the slabs in place until they sink and fade. During Ramiel's charge, show a thin pink line and a small mark where the beam meets the selected crystal. Build the line's intensity through the charge and clear it on confirmed fire. Add a small late-charge tremor and stronger firing shake while keeping the camera level.

**November 11 Nomad's high patrol and field strike.** Nomad keeps its permanent slot and circles the map out of sight. During an inbound pass, the original broad rake, stagger and diagonal curtains sweep in from beyond the field. The three curtains keep fixed widths per arrangement, with pale edges, cobalt halos and lit ground rails. Cut to two filaments, then darkness, then the warm release light. Use a pulsing low rumble and a short electrical burst at each arrangement change. Cut the hum at blackout and follow the release with a descending turbine whine and an airy shriek. The arrival flashes once and shatters exposed eligible crystals across the field half a second later. The spatial cues use Creator Store audio. [Film sound design interview](https://www.asoundeffect.com/the-creator-film-sound/)

**November 11 Ramiel's wider beam and heavy impact rubble.** Start the wider red beam, pale core, broad glow and expanding ground shockwave together. Let the shockwave fade with the 0.42-second beam. On the confirmed cluster shatter 0.50 seconds after firing, play the deep crack once and throw sparks, dust and tilted ground-colored slabs around the strike. Let the uneven rim settle, then sink and fade over the next few seconds. Use the same grounded rubble for Nomad's delayed shatter, completed Orbital strikes, Breaker impacts and the other prestige mining drones' finishing hits. Scale the rim to the impact and sample the actual quarry floor. Keep the slabs local and noncolliding.

**November 11 Nomad cruise and impact.** The tracker cycles from the middle teeth while the enlarged hull is in flight. Keep the fixed projector banks and the pre-release blackout from the close-up. Approach in a slow, wide arc and settle over the selected rock. At contact, use one white screen flash and a fast fireball. Let a particle stem lift into rolling smoke and spread ground dust across the field. Hold the blackened rocks intact for half a second, then break the cluster together with its own crack, pressure ring and heavier level shake. [Cruise close-up](https://www.youtube.com/watch?v=S1Zffn_XO08&t=16s)

**November 11 Nomad's hull-mounted tracker.** The reference switches abruptly from the broad pattern around 30.18 seconds and replaces that arrangement with other fixed banks. The hull close-up around 31.5 shows paired sheets from the inner struts. The sheets and their outer edges disappear by 31.95, leaving two vertical inner lines. Both are dark by 32.11. A warm point appears under one wing around 32.62 and separates as the payload. Preserve fixed slit widths and world-vertical filaments during all pattern switches. Keep the brief dark beat before the starboard bay lights. [Frame-stepped sequence](https://www.youtube.com/watch?v=S1Zffn_XO08&t=29s)

**November 11 Ramiel's restored slab animation and quick shot.** Use the sampled slab tracks from `b4360f4`. The same facets pinch, pack in, open into crossed slabs, recoil, and close into the solid diamond. The red beam begins at peak visibility and fades over 0.42 seconds. Rocks blacken at contact and shatter together 0.50 seconds later with a stronger, level shake. [First transformation](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19s)

**November 11 polished gems and a firm landing.** Cut gems use SmoothPlastic at reflectance 1 for sky reflections on their faces. One small, transparent four-point glint peaks 45 ms after landing and repeats about every 2.65 seconds at rest. The gem falls quickly, stops on contact, plays one deeper spatial clink, and stays planted for 0.16 seconds before collection. [Roblox Reflectance](https://create.roblox.com/docs/reference/engine/classes/BasePart#Reflectance) · [Glint asset](https://create.roblox.com/store/asset/6997866346)

**November 11 Ramiel's cluster blast and heavy flight.** Show one solid glass diamond in travel. Ramiel has slower thrust, turns and top speed, and flies without a hover bob or recall hop. At beam contact, blacken every eligible rock within 11 studs of a ray contact. At the end of the brief post-beam pause, shatter the cluster together with deep sound, level camera shake and crimson debris and sparks.

**November 11 Ramiel's delayed break.** Keep hit rocks intact at their current health through the 2.55-second beam. At cutoff, end the beam's light, sparks, rumble and shake. Hold the first star at peak size as it flickers in opacity and fades. The smaller star flickers independently in size and opacity through the firing window.

**November 11 Ramiel's outward sweep and beam hold.** Keep the glass layers on a shared axis. Stagger their changes in width and rotation so the corners sweep outward. The diamond pinches into a column, closes around the core, then widens as the shoulders rotate into crossed slabs. Start the star's charge while the glass is still moving. Use a faster level camera tremor with the existing spatial rumble, contact light and sparks. Leave temporary char at confirmed ground hits. [First attack, including the outward sweep](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19)

**November 11 cut gem landing.** Dropped raw gems have reflective cut faces, an octagonal table and a tapered base. Flash one thin dotted four-point glint on a facet at a time. The higher arc falls faster and ends in one audible clink at a fixed pose on the floor. The floor is resolved before the server sends the trajectory, including drops over an edge.

**November 11 Ramiel's firing pose and flash.** Hold the intersecting blue slabs steady with jagged prisms clustered between the two halves. The pink-white cross accelerates into a brief scene-wide lighting flash. Its tapered rays continue turning as the pink pressure ring expands away from them. Use local light on the glass and client-side color correction and bloom for the flash. Reduced flashing skips the flash.

**November 11 Ramiel waves and beam reach.** The first and third waves roll outward through the glass layers. The middle wave packs inward and the lower stack follows slightly behind. The single red beam pierces eligible crystals along a server-traced line. The sustained sound and light linger through the beam, with a short heat tail.

**November 11 Ramiel morph timing.** Follow the first attack from about 19.04 through 24.04 seconds at the reference pace. Upper and lower equators, shoulders and caps use separately sampled inner and outer edge positions, radii, and rotation. The equator reaches its narrowest around 20.04, packs around the core by 20.84, then expands rapidly around 21.51–21.67. The smaller mirrors telescope in and out on their own track. Hold the settled shape before the flare, give the slices a brief outward impulse on contact, and let the local pressure rim continue after the core flare fades. [Reference playback](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=19)

**November 11 Ramiel reference correction.** Use the first attack in the [short reference clip](https://www.youtube.com/watch?v=US5yoHbv-6Q&t=18). Six rigid cobalt glass slices separate and turn into two vertical stacks. Smaller mirrors turn around the red core between them. The core flare uses the timing sampled around 22.8–24.04 seconds in the clip. Keep the bloom near the aperture. The fine red beam holds for a 1.80-second envelope, and the stacks close after it. This replaces the earlier star transformation.

**November 11 large translucent circles.** Use the verified plain antialiased circle as the main cosmetic particle shape, with wider, sparser motes and moderate opacity. Keep inward charge, brief launch and surface contact, and separately timed fallout. Physical rock pieces, thin beam cores, sights, planes and the collectible's four-point glints retain their own shapes. The old advice to make attack particles mostly tiny streaks, cuboids or smoke textures is superseded. Six tiny chromatic accents still carry the ordinary laser's hard color cuts, and the larger launch discs carry the beam color.

**November 11 connected Ramiel rig and ore sound.** Keep the same glass facets from the closed diamond through the five-point firing shape and back. The usual charge lasts 2.48 seconds; the single red beam has a small gap and a transparency gradient at the aperture, a 0.67-second envelope, and a short translation-only camera kick. Ramiel has the largest idle hull and highest hover. Orbital, Singularity and Halver get a smaller size and lift increase, with ground work mounts kept at their normal height. Gun sights reveal world-spaced dashes whose brightness and position drift during aiming; clear them after firing. Ordinary scattered ore and large cargo both get one spatial clink at first landing, on the same buffered clock as the displayed arc. Do not consume the cue before the contact data arrives or replay stale landings.

**November 11 animation timing and scale.** Give each attack a readable preparation pose, a loaded hold, a faster release, and a settling motion. Ramiel pulls inward before it opens. The outer facets hold the firing shape while the core and aperture finish gathering light, then the single red beam fires. Needler cocks a round quickly. Ballcaster holds a brighter charged orb and recoils more heavily. Enlarge the cutter's focusing vanes, visible rock chips and impact sparks. [Motion study and timing](review/CRYSTAL_RUN_PAYOFF.md#anticipation-and-effect-size)

**November 11 beam hold and hovering ore.** Ordinary cutters retain the confirmed final contact until the rock splits. The collectible brakes into a steady hover 0.68 studs above its previous resting pose and gives off four-point glints. Heavier breakup debris falls faster, settles once, and plays a bright tick at release and small tinks at selected contacts. Needler and Ballcaster draw a thin red sight with unequal gaps and a contact dot while they have an assigned firing target.

**November 11 gameplay recording follow-up.** Crystal breaks use one small translation with zero camera roll, pitch or yaw. The larger split pieces, airborne sparks, dust and gem glints must read against a busy Ruby field. Orbital uses descending pressure rings, a bright initial ground impact and local fallout after shutdown. Ramiel has separately timed folding outer facets, a rotating inner aperture and a late build in light before the single red beam. See [the motion and gameplay review](review/CRYSTAL_RUN_PAYOFF.md#gameplay-recording-follow-up).

**November 11 hit stop and Ramiel:** finish the compression and hold the rock for about 90 ms. The visible split gets a deep impact under the original RockBreak sound, and a brief camera recoil for the nearby owner. The rising gem gets staggered glints and a separate chime. Use Ramiel’s five-pointed glass firing pose and single red beam from the Operation Yashima sequence. This supersedes the silent split and unfolding pane directions below. See [the payoff notes](review/CRYSTAL_RUN_PAYOFF.md).

**November 11 break payoff:** the last stretch of a cut warms the rock. An authoritative final hit leads to a grounded compression, outward split and pressure ring. Final-hit sound belongs to contact; the split itself stays silent. The gem follows the split by 25 ms, arcs and skids once, and then holds its pose. The regular laser keeps its inward motion and single hard color pop with four converging vanes and a visible native neon release. Ramiel opens glass panes before a confirmed lance; Orbital marks the target before the column arrives. See [the payoff notes](review/CRYSTAL_RUN_PAYOFF.md).

**November 11 work effects:** the ordinary miner uses the existing inward charge, single color pop and independent planar aftermath around the original beam. The launch rig releases its lease after ignition. Needler and Ballcaster have distinct wakes, muzzle sparks and contact effects tied to the server receipt. The Compactor closes around its docked inputs, holds pressure, and ejects cargo at 0.82 seconds. Its jaws reopen after ejection. See [the saved revision and verification limits](PROJECT_STATE.md#november-11--refine-pack-timing-crew-selection-and-work-effects).

**November 10 discrete-hit follow-up:** a confirmed projectile, specialist strike or Breaker contact gets a 70 ms whole-rock flash. An intermediate fracture can hold its prior shape for 45 ms before the original crack and shape change. A final impact can still play its own contact sound. The subsequent breakup is silent. Sustained laser contact keeps the slower opening flash and synchronized faint pulse. Reduced flashing lowers the white response independently of the fracture hold, which reduced motion skips.

**November 10 ore and beam follow-up:** remove projected crystal seams. Physical cargo arcs up and out, leaves a short tapered ribbon in its own color, lands, then can home. The first sustained contact fades across 0.30 seconds. The rock's faint subsequent white pulses and the hot contact light share a 0.34-second beat. The beam stays on between pulses. Coexisting contacts use the strongest tint, and reduced effects softens the flash and omits the trail.

**November 10 Crystal Run override:** accepted discrete shots get a brief white rock flash, planted jolt and layered spatial hit. Continuous cuts keep the fine original beam and add a white-hot contact, restrained vibration and chips. Health stages retain visible seams and progressive size changes. The final cut has a short local tension beat, several non-reward pieces and a distinct split sound; one separately tracked cargo object holds the reward. This overrides the earlier Crystal Run ban on cosmetic fragments and silent final break. No camera freeze or ordinary shot shake was added.

**November 8 closer cut:** the Mining Away primary pivot is three studs below the visible crystal center, so a ten-stud primary offset gives a seven-stud visual center offset. Preserve the shorter gap and the original warm core/soft halo at the contact. Play the intermediate crystal cracks from the primary position on the unprocessed crystal channel. The final break is silent. Keep world depth of field disabled.

**November 8 damage appearance:** use the enabled Mining Away server's shade calculation within each health band. The crystal carries the old band's darker shade through the shrink and turn, then uses the brighter new band on the next hit. The beam follows the visible surface. Fresh starter crystals use the reference's opaque red SmoothPlastic union. Gameplay models and rock targeting have no outlines. Targeting retains its fill cue.

**November 8 beam contact:** the owner wants the tip to follow the turning crystal like Mining Away. Primary mining beams on original crystal meshes aim at the reference's off-center marker, sample the visible surface beneath it, and keep the verified hit in crystal coordinates. That endpoint turns and shrinks with the rock immediately, while the muzzle stays attached to the drone. The ray budget, obstruction checks, width ramp and fade remain in use. Other contacts keep their existing aiming rules.

**November 8 crystal override:** the owner wants Mining Away's quick direction changes back. Original crystal meshes now snap to a seeded new facing at each damage stage and use the reference crack/break sounds. Only collectible ore fragments leave a mined rock; no decorative rock debris or traveling collapse fragments. See [crystal feedback](review/CRYSTAL_FEEDBACK.md).

**November 6 override for rocks:** the owner rejects shrinking/spinning animations. Resource size and grounded height snap to the authoritative stage immediately, with a fixed upright orientation; skipped stages and final breaks do not replay synthetic shrink steps. Keep the existing spawn growth and original drone charge sequence. Currency starts above/outside the current rock footprint, launches up/out, and cannot home during its initial arc. See [rock interactions](review/ROCK_INTERACTIONS.md). Historical settling/tilting directions below are superseded.

Implementation baseline: `b00e1d26f2c18a74644d5e6d7e04a5f94229a01a`. “Implemented” means a response was built and installed, not that the owner approved its visual quality. Numerical values below describe this revision; they are tuning choices, not independently requested requirements.

Subsequent broad overhaul: see [VFX overhaul](review/VFX_OVERHAUL.md) for the November 4 pass across specialist choreography, role pressure waves, contact particles, beam flow and flight trails. It preserves the resolved regular flash/charge/release direction below. The review records changed budgets, exact saved verification and remaining native validation limits; it is not owner approval.

Latest audio correction: the owner found the laser grating. Charge, ignition, cutting hum and stop now receive laser-only EQ (mid −9 dB, high −20 dB), lower pitch and volume. Ignition has a 70 ms fade-in; the charge pitch rises only from about 0.65× to 0.74×. The existing assets are retained but their timbre is filtered; unrelated sound templates are unchanged. Renderer-owned ignition suppresses the redundant state-observer cue. Audio/beam regression suites and saved Source equality are checked; this is not a listening endorsement. See `build/soft-laser-native.json` for the saved checksum.

Latest physical mining pass: Bubbler now removes visible spherical portions of the rock, Smasher leaves a progressively larger/deeper bowl, and ordinary shrinking settles with material chips/dust without blackening the rock. Preserve the shared cutter/bubble placement and the local cut MeshPart lifecycle; do not revert to changing only particles or substituting a primitive rock. Mining and pickup authority remain on the server. The accepted regular-laser sequence and audio above remain. See [physical mining integration and native captures](review/PHYSICAL_MINING.md) and [damage implementation](review/PHYSICAL_ROCK_DAMAGE.md) for the original union compatibility work and validation limits.

## What the owner is asking for

The effect should feel deliberate, forceful and physically connected from anticipation through aftermath. Study the reference in motion, especially its easing, suction, color contrast and handoff into the laser. The owner repeatedly rejected effects that were sloppy, choppy, floaty, weightless, unreadable or built from the same spinning beams and ugly parts. More geometry and more layers do not by themselves answer that criticism.

Primary reference: `/Users/sorenwidman/Downloads/sailent_sfx_7681643165253717261.mp4`. The owner said both “look at what makes the effect good and not just copy frames” and “just copy the video.” Apply these together: match its actual motion and sequence closely rather than inventing extra stages or reproducing disconnected still-frame shapes.

The owner also supplied a small image of dark/violet curls beneath a drone and said these could work if made more organic. Its original temporary path was `/var/folders/qd/j6sbn3793wb55vb8xvjtjzr80000gn/T/codex-clipboard-1965080f-0c20-4674-9b50-01c3ca9b51b4.png`; it may not survive cleanup. This request permits small organic curls, not a return to large spinning sculptures.

## Critiques, requirements and the responses implemented

| Owner's critique or request | Direction to preserve | Implemented response |
| --- | --- | --- |
| All the existing beams looked horrible and sloppy because of choppy spinning parts. | Smooth, readable motion; stop using rigid spinning decoration as the main effect. | Removed oversized looping sculptures, orbiting debris and the spherical launch treatment. Removed stepped beam-body opacity. Curved paths use continuous samples and pooled render objects. |
| The first implementation was best; subsequent revisions were worse. | Recover the preferred starting point without wiping out unrelated improvements. | Identified the other chat's first installation as `765a107`; restored smaller proportions and the inward/planar direction. That commit predates the chromatic lens, so it was not used as a whole-file rollback for the later flash request. |
| “The particles just swirl in and get sucked up and then it lasers”; no initial drift. | Inward motion must begin immediately and converge on the emitter. | `PullMotion` caches eight trajectories with inward and tangential initial velocity, central attraction and drag. Trails follow prior positions along those trajectories. No initial outward drift or prescribed endless orbit. |
| Be more creative and use physics-based pulls. | Shape motion through forces, momentum and capture, keeping the cost small. | Cosmetic point masses are simulated once and interpolated from authoritative charge progress. This is local force-based animation, not server physics, collidable debris or gameplay force. |
| All lasers should be much finer and skinnier. | Keep thin bodies and fine cores across laser families. | Narrowed beam layers, including support/specialist and orbital treatment. Shared beam width scale is `0.4`; the regular sustained body is about `0.12` studs at scale 1. |
| Remove the little jump animation. | No firing hop or recoil displacement of the drone. | Removed the added firing hop from gameplay flight and the home preview. The original subtle hover remains; it is separate from the removed firing jump. |
| Replace the explosion with a plane-based spread like the video. | Release should read as pressure across a circular plane. | `PlaneBurst` uses four fixed cubic quadrants perpendicular to the shot. The ring expands; its attachments do not orbit, and it does not billboard toward the camera. |
| Effects disappear at release, including the growing cloud; show the aftermath. | Smoke, ring and fragments need their own continuing lifetimes. | `LaunchAftermath` owns the launched tails independently of the charge lens and emitting drone. Ending a short attack or returning the lens to its pool does not erase an already launched tail. |
| Push the existing cloud away like real smoke when the laser starts. | Release must act on the cloud that was already gathering. | Existing smoke receives a short radial acceleration impulse and drag. It is not cleared and replaced at ignition. Sparse charge emission keeps the longer buildup from obscuring the pop. |
| Shoot tiny cubes/rectangles downward in a cone to carry the pop's color. | Small colored fragments should spread broadly around the shot direction. | Eighteen tiny cuboids launch with radial and axial velocity. Their sideways spread is greater than their downward travel; the result is a broad cone, not a straight downward column. |
| Reuse the physics-based particles for cheap electrical jitter. | Fast impulses with irregular lateral motion, not expensive physical objects. | Cached discharge trajectories receive small lateral velocity kicks and drag. Fragments are noncolliding local visual parts; no constraints or per-frame random rebuilding. |
| The disk and particles are too floaty; the disk must move much faster, brake faster and stay closer. | Decisive initial acceleration followed by strong braking, with compact travel. | Ring radius uses a rapid exponential expansion followed by a small continuing expansion. Dust launches at roughly 24–32 studs/second radially and 11–15.4 axially, then brakes strongly. |
| The particles fall; they should have no gravity. | Keep electrical dust suspended in a slowly moving outward cone after its initial impulse. | Removed gravity and ballistic falling. Drag approaches a small outward/downward current; downward displacement comes from the launch/current, not accumulating gravitational acceleration. |
| Sparks do not contain the pop's colors. This was raised repeatedly. | Preserve distinct saturated chromatic fragments; do not tint the entire spray beam-blue. | Dust uses blue, cyan, magenta, green, yellow and red. It includes the restored flash's yellow/cyan/magenta inputs; smoke and ring use the beam's palette separately. Native samples observed all six dust colors in the preceding retained aftermath revision. |
| Smoke and related effects should match the beam: blue. | Regular-laser smoke should be blue, not the earlier purple cloud. | Smoke takes the owning beam color; regular preview blue is RGB `(114,201,255)`. The ring uses that color with a small white mix. The requested dark/violet curls and multicolor pop/dust remain distinct accents. |
| The ring and downward particles should linger and keep moving. | Strong braking must not become a frozen tail or abrupt disappearance. | Ring continues expanding during its 1.1-second fade, ending near 2.52 studs radius at scale 1. Fragments continue moving and jittering for about 1.25–1.46 seconds. Smoke can persist up to 1.8 seconds. |
| Add tiny screen shake and sound; later, replace the sounds with something fitting a laser turning on. | Restrained, synchronized charge/ignition feedback. | Replaced generic pulse/pressure/crackle layers with a rising charge loop and laser ignition clip. Launch requests a `0.028`-stud camera impulse before distance attenuation, respecting reduced motion. Existing spatial mixing, cooldowns, mute controls and voice limits remain. |
| The whole animation can be longer, beginning with the inward swirl. | Give anticipation room without stretching the original brief color pop into a long glow. | Effective base warmup is 3.2 seconds through a runtime multiplier; saved base traits remain 0.8 seconds and startup cards still shorten warmup. The preview uses 3.2 seconds charge, 4.5 seconds attack and 0.2 seconds rest. Longer warmup adds pre-attack downtime; active DPS is unchanged. |
| “The color pop lost its point”; restore how the flash originally looked and its original timing, keeping all other changes. | Restore only the pop, not the whole effect system or an unrelated old build. | Recovered the original single flash curve from the saved pre-revision planar payload. Removed later repeated threshold/pulse redesigns. Restored its proportions and Glass/Highlight envelopes, with the original approximately 0.288-second duration independent of the longer inflow. |
| The pop must still have distinct colors and must not animate smoothly between them. | Hard color switches; smooth geometry does not imply blended color. | Removed color interpolation. Mask inputs switch yellow → cyan → magenta → yellow. The native distortion's visible output also depends on scene and renderer; property values alone do not prove the desired look. |
| Bring back the tiny swirling things, but make them organic. | Small irregular curls that deform and get pulled in. | Added three dark/violet tapered curls with separate arrival times, force-derived paths and smoothly varying breadth. They have no shared rigid rotation, spinning part or visible loop reset. |
| Start the beam and related animations before the color switching has fully finished so there is less of a gap. | Overlap anticipation and release instead of waiting for every charge layer to vanish. | Shifted the unchanged flash curve 80 ms later relative to ignition. Beam, planar ring, dust and launch feedback start while the final color cuts finish. Inward paths and charge audio end on release; only the lens remains for the brief overlap. |

## Color-pop history: do not confuse experiments with current instructions

The owner first described a medium swell/collapse, then a larger swell/collapse, then smaller/faster collapses to build anticipation. A three-peak version was implemented. They then asked for faster, shrink-only repetitions, with each new full-size reset smaller than the previous one. A six-pulse version was implemented and rejected as unreadable. They requested the old look revised so it could collapse and reset larger a few times; further thresholded and repeated-pop attempts were also rejected.

The final rollback instruction was explicit: restore the original flash and timing, keeping all the other work. The subsequent instructions retained distinct, unblended colors and added a short overlap with laser ignition. **The current baseline is the restored single flash, hard color cuts and ignition overlap. Do not reintroduce the three-, five- or six-pulse experiments based on earlier messages.** Their motivation—readable anticipation, contrast and a meaningful collapse—still matters, but their discarded implementations are not standing requirements.

The original single-flash envelope begins at normalized flash time `0.64`, peaks at `0.79`, and finishes at `1`. Its normal duration is 0.288 seconds, with regular maximum diameter about 1.8 studs. At the current baseline it begins approximately 0.208 seconds before ignition and finishes 0.080 seconds after ignition. The geometric easing remains smooth; palette changes are discrete. Charges shorter than 0.8 seconds compress the flash and overlap proportionally.

## Rules for the next VFX edit

November 7 texture pass: solid specialist chips keep the source ore finish, and Halver's moving jaws use the same ribbed finish as drone hardware. Treat smoke, glass and glowing energy separately from solid materials. Preserve the established timings, colors, thin beam bodies and independent aftermath.

November 7: The home demo and working specialists should carry their startup into the first work gesture. The Orbital uses a 2.4-second red sight and a pressure circle sized to the rock; its strike column stays grounded while contact particles follow the melting top. Gridcutter scores a three-by-three layer and separates the fitted blocks with an outward push. Halver sheds two wider ore pieces; the giant sword divides its detached slice into six. Keep the original rock surface on those pieces. See [effect and economy review](review/EFFECTS_AND_ECONOMY.md).

- Watch the supplied reference at normal speed and inspect easing around transitions. Identify which layer leads, follows, contracts, accelerates or survives release before changing it. Do not invent an initial drifting stage.
- Treat charge, ignition and aftermath as one connected sequence. Smoke displacement, the planar impulse, colored dust, audio and tiny shake should communicate the same release event.
- Preserve compact scale, thin lasers and readable silhouettes. Avoid large rotating structures, arbitrary orbiting parts, spherical release replacements, opaque clutter and broad featureless glow.
- Keep geometric motion continuous and organic while preserving deliberate hard color cuts. Do not “smooth” those color switches into a rainbow tween.
- Let the smoke and fragments outlive the flash and keep moving as they fade. Keep dust gravity-free, compact and broadly radial. Do not clear the existing smoke at ignition.
- Keep changes scoped to the requested layer. A color-pop rollback must not revert smoke, ring, dust, audio, charge duration, narrow beams, removed hop or unrelated game work.
- Preserve the original drone assets, gameplay feel and distinct specialist behavior. The ordinary laser's chromatic pop is not a blanket replacement for Bubbler/other specialist startup styles.
- Sample cosmetic motion locally from replicated authoritative timing. Do not move damage/rewards to the client or change gameplay timing accidentally to repair a visual handoff.
- Keep bounded reuse: four active rich charge rigs, six cached charge rigs, four active aftermath rigs and four cached aftermath rigs at this revision. Retain distance/reduced-effects handling, cancellation, idle disconnection and cleanup. Never replay missed bursts or audio cues for a late observer.
- Use the existing home preview to inspect repeat cycles without chasing drones. It is cosmetic; display rocks and drones must not affect fleet ownership, resource health, rewards or progression.
- Follow the root project rules: verify the exact shared place and connected roots, use Script Sync for routine changes, and refresh only the allowlisted Sources in `build/DRONE_GAME.rbxl`. Preserve unrelated edits. Use the local save and shared Edit checks for routine work. Publish only when the owner asks for a release.

## Where the implementation lives

| File | Responsibility |
| --- | --- |
| [BeamVFX.lua](../src/BeamVFX.lua) | Thin beam vocabulary, charge (core, lifted cubes, slashes, incoming bolts, glitter ribbons, orbiting flares, rings, wedge spikes), popping neon glitch orb, charge rig pooling and cue lifecycle. |
| [EnergyDisc.lua](../src/EnergyDisc.lua) | Shared particle look: round discs (toned down), plus separate spark and smoke helpers. |
| [PullMotion.lua](../src/PullMotion.lua) | Cached inward attraction and gravity-free electrical discharge trajectories. |
| [PlaneBurst.lua](../src/PlaneBurst.lua) | Fixed circular plane, fast expansion, braking and continuing fade. |
| [LaunchAftermath.lua](../src/LaunchAftermath.lua) | Existing smoke pressure response, saturated cuboid cone and independent pooled tail lifetimes. |
| [StartupFX.lua](../src/StartupFX.lua) | Specialist startup vocabulary and inward motion. |
| [Presentation.lua](../src/Presentation.lua), [LaserShowcase.lua](../src/LaserShowcase.lua) | Gameplay/preview rendering and charge-duration handoff. |
| [Cards.lua](../src/Cards.lua) | Effective warmup scaling without rewriting permanent base traits. |
| [Client.lua](../src/Client.lua), [Soundscape.lua](../src/Soundscape.lua) | One renderer-owned charge loop, ignition cue and small camera impulse. Charge asset `139131445232833`; ignition asset `139620337204036`. |

## Verification and remaining limits

At baseline `b00e1d2`, `python3 tools/test_beam_vfx.py` passed 22 production behavior checks plus startup/repair checks and client/server compilation. These include path continuity, repeated reuse, discrete palette values, original flash envelope, ignition overlap, independent tails, no-gravity cone behavior, cancellation and cue lifecycle. They use API doubles; they do not establish visual quality.

The saved canonical native file matched all seven current allowlisted Sources. An 8.2-second Studio sample observed 491 rendered frames, five with beam and pop simultaneously enabled, the three exact unblended mask colors and enabled tiny curls. Console was empty. Earlier retained-aftereffect checks observed moving tails, all six dust hues and loaded/playing replacement audio. Those observations establish operation, not a subjective motion or listening endorsement. Full owner visual/audio acceptance, mobile/low-quality rendering and multiplayer appearance remain unverified.

Review a complete charge → ignition → aftermath → next-charge cycle in the actual engine, including ordinary viewing distance. Check color readability, gap-free overlap, attached endpoints, compact motion, persistent moving tails and absence of hop/spinning clutter. Inspect busy scenes and reduced-effects behavior when changing budgets or layering. Do not describe a screenshot, source inspection or passing automated check as a motion or multiplayer playtest.

Historical detail: [inward/planar changes](review/INWARD_PLANAR_BEAMS.md), [fast burst iteration](review/ELECTRIC_BEAM_POLISH.md), [longer charge and replacement sounds](review/REFERENCE_COLOR_POP.md), and [final flash rollback/overlap](review/ORIGINAL_FLASH_OVERLAP.md). The first three contain superseded settings; use the resolved direction in this file for future work.
