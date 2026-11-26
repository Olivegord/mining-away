# Work together in the same project

The shared project is **https://github.com/Olivegord/mining-away**. Its integration branch is **`main`**. (Until Nov 23 it was `codex/restore-feel-prestige`; that branch is kept but no longer updated. A worktree branched from it should `git merge main` before installing.) Work in that repository; there is no second GitHub project or separate friend version.

## Open with Codex

1. Open the shared repository link and its current integration branch.
2. Use that repository as the project in Codex. For local desktop work, select its working folder; local changes must be committed and pushed back to this same shared repository. GitHub remains the shared source.
3. Start with this prompt:

   > Read AGENTS.md, docs/OWNER_REQUIREMENTS.md, docs/PROJECT_STATE.md and docs/COLLABORATION.md. Tell me the current game file, shared Roblox destination, last verified gameplay revision and publication status, then work on my requested change in this same project. Use Script Sync and save the canonical snapshot for routine work. Publish only when I ask for a release.

`AGENTS.md` supplies repository instructions to Codex; the linked handoff supplies the project's decisions and current state. The original private chat is not copied into another person's account. See [OpenAI's guidance on repository instructions](https://developers.openai.com/cookbook/examples/codex/iterating-development-workflows-with-codex#agents-and-plans).

The canonical map/recovery snapshot is **`build/DRONE_GAME.rbxl`**. Normal script work uses the existing shared **DRONEREVOLUTION** cloud document with native Script Sync; do not reopen/overwrite a local file for each source change. Do not use `assets/*.rbxl`, an old review ZIP or another game as a working copy.

## Installing changes into Studio (any chat, several at once)

Run `python3 tools/studio_apply.py` after committing. It talks to the MCP server inside Roblox Studio directly, so it works from any chat on this Mac while **DRONEREVOLUTION** (place 124078027733625, universe 10774898335) is open in Edit.

| Situation | What the tool does |
| --- | --- |
| Two chats apply at the same time | The second waits for the first (lock in the shared `.git` folder), then installs on top. |
| Another chat has unfinished edits in the same folder | Ignored: the bundle comes from `git archive` of the commit, not the working files. |
| Studio holds a script that matches no recent commit (someone edited in Studio) | Stops with the script's name; nothing is changed. Bring the edit into `src/` first. |
| The owner is in Play | Stops, or waits with `--wait SECONDS`. It never stops Play. |
| The wrong place, or two copies, are open | Stops. |
| Something fails midway | Scripts already replaced are put back, and nothing is saved. |
| Run from a worktree | Requires your branch to contain the integration branch, fast-forwards it, then installs. |

**"not open in Studio. Open sessions: none" while the place is open in Edit** (seen Nov 23): the tool starts Studio's connector (`StudioMCP`, port 13469) and lists sessions at once, but Studio only reconnects to it every few seconds, so with no other program holding a connector open the tool looks before Studio has connected. Hold one open first, wait about 10 seconds, then run the tool as usual, and stop the helper afterwards: `tail -f /dev/null | /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP >/dev/null 2>&1 &`. This changes nothing the tool checks.

It never publishes. Sources travel through the connector in 60 KB pieces because Studio's assistant refuses localhost HTTP; the reassembled text must match the commit's fingerprint before any script is touched. `docs/studio-installed.json` records the last installed commit, time and hashes. The section below describes the older Script Sync path, kept for reference; it is not the install path while its roots error in Studio.

## Watching a change in Play (agents)

- Start every agent Play with `tools/studio_play.py` `muted_play()` (it mutes, and always stops Play).
- To review motion, record with the connector's `video_capture` tool (start, act, stop; the stop result names the .mp4) and turn it into contact sheets with `tools/video_sheet.swift` (build it once with `swiftc`; its header has the usage). `screen_capture` takes about half a second a shot, too slow for motion.
- The connector resets `CameraType` to Custom after each `execute_luau`. For a test camera, leave the type alone and set the camera's CFrame from `RunService:BindToRenderStep` at `Enum.RenderPriority.Camera.Value+1`. Check the result with the game's own camera too: rubble that looked fine from a test camera hid the player from the real one.
- Studio in the background ran at about 15 fps in every recorded run, so frame cost cannot be read from an agent Play.
- `tools/studio_apply.py` adds an install commit to `main` each time, so from a worktree run `git merge main` before every apply, not only the first.

## Native Script Sync

Studio is connected to the three tracked folders under `studio/`: **ServerScriptService**, **Shared** (ReplicatedStorage.Shared), and **StarterPlayerScripts**. Run `python3 tools/script_sync.py` after editing `src/`, or keep `python3 tools/script_sync.py --watch` running. It bundles only the seven managed Sources, refuses unmerged disk/Studio edits, and leaves additional files alone. Merge edits to generated bundles back into `src/` before exporting again. Commit generated Sources with their modular inputs. The ignored `build/script-sync-state.json` records the last exported hashes locally.

On another computer, open the existing shared place, select each corresponding service/folder, choose **Sync to...**, and select the repository's `studio` directory. Confirm existing-file merge choices only after comparing Sources. Verify `InstanceFileSyncService:GetStatus(root) == Enum.InstanceFileSyncStatus.SyncedAsRoot`. Sync paths are machine-local and require this initial connection per checkout. This workstation has F8 assigned to **Sync to...**.

Files can create scripts directly: `.legacy.luau` is a Legacy Script, `.local.luau` a LocalScript, and `.luau` a ModuleScript. New server/client RunContext scripts may use `.server.luau`/`.client.luau`. Deleting/renaming files also changes Studio instances. Existing disabled backup LocalScripts remain disabled; do not recreate or enable them. The three roots were verified, and disposable ModuleScript creation, disk-to-Studio editing, Studio-to-disk editing and deletion were tested in the actual shared Edit session. See [Roblox Script Sync](https://create.roblox.com/docs/scripting/sync).

Script Sync updates the open Edit document. A new Play session loads that document's Sources. Before a gameplay handoff, verify the three roots, match all seven installed Sources to the canonical file, and confirm the shared Edit save. If the owner is playing the previous revision, leave the session running and have them end Play when ready so the handoff can finish in Edit. When the owner asks for a release, publish the existing shared place after tests and verify the successful publish in the Studio log, including the exact place ID. The owner has prohibited opening the Version History panel. The canonical native snapshot must still preserve authored map and unrelated scripts.

## Read access and contribution access

The owner requests a public repository so the project and context can be read from one link. To push changes and work as a collaborator in the same repository, the friend needs a GitHub invitation with Write access. The owner will supply their GitHub username; do not assume it is MideDibber just because that is their Roblox account.

Roblox and GitHub access are independent. MideDibber's Playtest/Edit access to DRONEREVOLUTION was verified, but that does not add their GitHub account. Do not make a new repository or require a fork to work around a pending invitation.

## Avoid overwriting each other

- Start from the current integration revision and inspect local modifications before synchronizing. Preserve each contributor's uncommitted work.
- Keep code changes in `src/`, with relevant verification and a concise handoff. Use a `codex/` contribution branch and review PR in this repository when working concurrently; branch ownership is not a separate project.
- Only one contributor at a time saves/refreshes the native `.rbxl` or publishes. Work without cross-chat messaging and reconcile diffs at final integration. Code-only tasks can proceed independently.
- Before editing Sources, retain the exact currently installed Git revision or a `tools/build.py --source-payload` export as the refresh baseline. Use `python3 tools/build.py --previous-commit <installed-revision>` or `--previous-payload <exact-payload>` to apply changes to the canonical file. Never guess a baseline for unknown Studio edits.
- Commit the synchronized Sources and **the same** `build/DRONE_GAME.rbxl` together. A normal save to disk is not a GitHub update; a GitHub push is not a Roblox publication.
- If the native binary conflicts, preserve both contributors' edits for reconciliation in the canonical document. Do not text-merge the binary or silently pick a side.
- Update `docs/PROJECT_STATE.md` with actual changes and validation limits. Check and record whether Roblox Studio is already running before starting work, without launching it just to check. If it was already open, leave it open when finished. If it was closed and you open it for the task, close it when finished. Stop your own Play/Run before handoff and verify Edit. While the owner is playing, continue work that does not require Edit and save after the owner ends their session.

## Updating the shared Roblox game

Local saves are sufficient for routine work. Only publish when the owner asks for a release. Reconcile newer shared edits, verify the selected shared document IDs, then use **File → Publish** in that existing shared Studio document. Use Publish As only when recovering from the canonical native snapshot, targeting **DRONEREVOLUTION → existing start place 124078027733625 → Overwrite**. The universe must be **10774898335**. Check for newer collaborator edits before replacing the online contents.

Verify publication success and the destination, then record the exact Git revision/native hash, publication time and Roblox version or other direct verification evidence in `docs/PROJECT_STATE.md`. If publication is not observed, say **unverified**. Do not create a new game, change sharing permissions, or delete/archive either experience as part of an ordinary update.

## Background saves

Do not open **Download a Copy**, **Save to File**, or a replacement dialog during routine work. The owner reported that it covers their browser. Source-only changes already have a background path: run Script Sync and then the native seven-Source refresh. Keep publishing separate from saving the local recovery snapshot.

The outward Crystal Run uses [the Edit staging script](../tools/studio_outward_crystal_run.lua). From the `8781d91` baseline, extract `shared.OutwardCrystalRun.route`, `.archive` and `.translations` into `route.b64`, `archive.b64` and `translations.json` in a scratch directory. Run [the scoped saver](../tools/refresh_outward_crystal_run.py) with that directory and `--baseline-sha256 6bb6d90410885c6630e3425a7596bf576cb140fbbf3c605d6b84ec29755df65b`. After the checked report, apply `shared.OutwardCrystalRun.apply()` in shared Edit, record its receipt as `verified.json`, and rerun the saver with `--write`. The stage restores the old route automatically if its geometry checks fail. Refresh the seven Sources separately after the map is saved.

The rock masses between the Crystal Run beds are authored by [the seam outcrop stage](../tools/studio_crystal_outcrops.lua). Prepend the `ResourcePlacement` and `CrystalCuts` bundles. Export `shared.CrystalOutcrops.scenery` into `scenery.b64` in a scratch directory. Run `python3 tools/refresh_native_scenery.py <export-directory> --crystal-outcrops --baseline-sha256 <verified-sha256>` to check the scoped append. Call `shared.CrystalOutcrops.apply()` in Edit to install the native geometry and verify both crossings around each seam, then rerun the saver with `--write`. Clear the transient export and refresh the managed Sources separately. The stage and runtime placement share the same outcrop footprints in `ResourcePlacement.seamOutcrops`.

The primary colours on the hub's key objects use [the colour-only saver](../tools/refresh_primary_world.py). `python3 tools/refresh_primary_world.py --stage` prints the Edit-mode Luau; run it in shared Edit, then `shared.PrimaryWorld.check()`; `shared.PrimaryWorld.apply()` returns the receipt to save as `verified.json` in a scratch directory. Check with `python3 tools/refresh_primary_world.py <directory> --baseline-sha256 <current canonical sha256>`, then rerun with `--write`. Only `Color3uint8` on existing Parts and `TextColor3` on the two shop signs' labels change. `shared.PrimaryWorld.revert()` restores the old colours in Edit.

The blocky sell stations use [the Edit stage](../tools/studio_sell_stations.lua) and [the scoped saver](../tools/refresh_sell_stations.py). Run the stage in shared Edit, read `shared.SellStations.snapshot.scenery`, `.archive`, `.moves` and `.edits` in chunks into `<section>.b64` in a scratch directory, and check with `python3 tools/refresh_sell_stations.py <directory> --baseline-sha256 <current canonical sha256>`. Then call `shared.SellStations.apply()` in Edit (`undo()` reverts) and rerun the saver with `--write`. It appends `Map.SellStations` and `ServerStorage.SellStationArchive`, moves 14 allowlisted roots into the archive, and sets Transparency 0 → 1 on the Converter and the PackStation only.

Save verified authored changes promptly, including when a playtest is active. Stage the Edit export before starting Play where possible. Once the export is on disk, the scoped saver can write the canonical file while Studio is running a test. A fresh Studio test reads the current Edit map and lighting. For a change made inside the simulated Client or Server, capture the intended change and apply it in Edit before saving it as part of the authored game.

For the quarry depth pass, [the Studio authoring script](../tools/studio_quarry_depth.lua) exports only its new scenery and material instances using Studio's `SerializationService`. It also records old and new values for its existing-part edits and the exact archive moves. The four compressed exports (`scenery`, `variants`, `archive`, `edits`) live in the Studio tool context at `shared.QuarryDepthSnapshot`, outside the place. Read them in chunks (for example, `return {data = shared.QuarryDepthSnapshot.scenery:sub(1, 10000)}`) and join each section in a temporary `<section>.b64` file. Retain the pre-edit canonical SHA-256 and reconcile any newer shared edits before mirroring.

Run `python3 tools/refresh_native_scenery.py <export-directory> --baseline-sha256 <verified-sha256>` with Zstandard available. Inspect the checked report, then add `--write` to update the existing canonical file atomically. It appends the new native binary model exports without reserializing the original place. It checks the old properties and preserves unrelated properties and Sources. Validate the result with `python3 tools/build.py` and inspect the shared Edit view. Clear the transient Studio export after verification.

The [contrast pass](../tools/studio_quarry_contrast.lua) uses the same workflow with two sections (`variants` and `edits`) at `shared.QuarryContrastSnapshot` and the `--contrast` flag. These helpers are allowlisted for their own changes. For future map work, extend the scoped export and verify the affected values and old baseline. Do not silently fall back to a file dialog for edits that need a different method.

The [basin pass](../tools/studio_quarry_basin.lua) exports `scenery` and `edits` at `shared.QuarryBasinSnapshot`. Use `--basin` for both the checked report and the write. This scope adds the basin folder and updates only color values on existing turf. Its Studio authoring command checks clearance above the mining beds and routes before applying the turf edits.

The [woodland pass](../tools/studio_quarry_woodlands.lua) exports a single `scenery` string at `shared.QuarryWoodlandsSnapshot`. Use `--woodlands` for the checked report and the write. This scope adds only `Workspace.MiningAway.Map.QuarryWoodlands`, including the five forest shelves and their tree models.

The [block rim pass](../tools/studio_quarry_block_rim.lua) exports `rim`, `archive`, and `moves` at `shared.QuarryBlockRimSnapshot`. Use `--block-rim`. This scope adds the rectangular rim and moves only the five former rim sections and selected outer woodland trees to `ServerStorage.QuarryRimArchive`. The exporter uses a child part position to distinguish trees with the same name.

The [biome extension pass](../tools/studio_quarry_biome_reaches.lua) exports the `scenery` string at `shared.QuarryBiomeReachesSnapshot`. Use `--biome-reaches` to append only the six authored biome extensions under `Workspace.MiningAway.Map.QuarryBiomeReaches`.

The [color and shape pass](../tools/studio_quarry_color_shapes.lua) exports `scenery`, `variants`, and `edits` at `shared.QuarryColorShapesSnapshot`. Use `--color-shapes` to save these scope-limited changes. If the Quartz or Impact woodland placement differs from the canonical baseline, the optional `woodland` section contains both current woodland folders. The saver verifies the forest shelf surfaces and foliage edits, then archives the old copies in the canonical file before installing the current branches.

The [arrival accents pass](../tools/studio_quarry_visible_accents.lua) exports the `scenery` string at `shared.QuarryArrivalSnapshot`. Use `--arrival-accents` to append only the spawn and field approach accents.

The [block quarry pass](../tools/studio_quarry_blockscape.lua) stages a scenery export and archive plan at `shared.QuarryBlockscape.snapshot`. Extract the `scenery`, `archive`, `moves`, and `finishes` sections. Run [the checked saver](../tools/refresh_quarry_blockscape.py) with the export directory and `--baseline-sha256` before applying the staged change. `shared.QuarryBlockscape.apply()` installs the authored steps and scatter, archives the displaced scenery, and restores the previous state if a protected route or bed check fails. After a successful apply, rerun the saver with `--write`, then verify the canonical file with `python3 tools/build.py`. Clear the transient snapshot after verification.

The [continuous ground pass](../tools/studio_quarry_continuous_ground.lua) stages `scenery`, `archive`, and `moves` at `shared.QuarryContinuousGround.snapshot`. Extract those sections and run [the scoped saver](../tools/refresh_quarry_continuous_ground.py) with the export directory and `--baseline-sha256`. After the checked report, call `shared.QuarryContinuousGround.apply()` in Edit. It restores the prior scenery automatically if a protected surface or terrace grid check fails. Once it passes, rerun the saver with `--write` and verify the canonical file before clearing the transient Studio stage.

The [quarry motif pass](../tools/studio_quarry_motifs.lua) stages `scenery` and `variants` at `shared.QuarryMotifs.snapshot`. Run the native saver with `--quarry-motifs` to check the export against the current canonical hash. After `shared.QuarryMotifs.apply()` succeeds in the shared Edit document, write the scoped export, verify the canonical file and clear the transient stage.

The [courtyard pass](../tools/studio_quarry_courtyard.lua) stages `scenery`, `variants`, and `edits` at `shared.QuarryCourtyard.snapshot`. Run [the scoped saver](../tools/refresh_quarry_courtyard.py) with the export directory and `--baseline-sha256`. After checking the export, call `shared.QuarryCourtyard.apply()` in Edit, rerun the saver with `--write`, and verify the canonical file.

The [flat plot ring pass](../tools/studio_flat_plots.lua) stages `plots`, `pit`, `archive` and `moves` at `shared.FlatPlots.snapshot`. Check with `python3 tools/refresh_flat_plots.py <export-directory> --baseline-sha256 <verified-sha256>`, call `shared.FlatPlots.apply()` in Edit (or `undo()`), then rerun with `--write`. It appends `ServerStorage.FlatMapArchive`, `Map.PlotPit` and `Map.PlotRing` and moves only the quarry terraces, mesas and the old `DigPit` into the archive.

The [Toy World pass](../tools/studio_toy_world.lua) stages `scenery`, `archive`, `moves`, `edits`, `sky`, `air` and `lighting` at `shared.ToyWorld.snapshot`. Read each section in chunks into `<section>.b64`, then run `python3 tools/refresh_toy_world.py <export-directory> --baseline-sha256 <verified-sha256>` for the checked report. Call `shared.ToyWorld.apply()` in Edit (or `undo()` to revert), save, then rerun the saver with `--write`. It only appends `Map.ToyWorld`, `ServerStorage.ToyWorldArchive` and two Lighting children, moves an allowlist into the archive, recolors an allowlist of gameplay parts and sets five Lighting properties after checking their old values.

## Runtime gem API access

The owner approved enabling **Allow Mesh / Image APIs** for DRONEREVOLUTION on November 14, 2026. The setting was saved and verified by reopening Experience Settings → Security. GemAppearance needs that experience setting for runtime EditableMesh construction. Tool-context Edit samples can succeed while game scripts are blocked, so inspect the actual Play-session logs when diagnosing fallback to the original gem.

## Mineral comparison row

The November 14 owner-requested specimens are authored in Workspace.MiningAway.Map.MineralLineup. Stage tools/studio_mineral_lineup.lua with the CrystalCuts and RockFinish bundles and tools/studio_bake_gem.lua, then export shared.MineralLineupStage.snapshot.scenery to scenery.b64. The native saver supports --mineral-lineup and only appends that exact folder. Check against the verified canonical SHA before applying the stage or writing. Do not serialize runtime EditableMesh content into the native file; the persistent Edit specimens use native geometry derived from the same description, and the Play renderer substitutes the cached gem meshes locally.

### Refreshing the mineral row

For revision 387e854, tools/studio_mineral_lineup.lua stages a replacement row and a MineralLineupArchive folder. Export both shared.MineralLineupStage.snapshot.scenery and .archive. Check with `python3 tools/refresh_mineral_lineup.py <directory> --baseline-sha256 <hash>`, apply the stage in Edit, then run with `--write`. The scoped saver archives only the old row in ServerStorage, appends the new row, and preserves every old instance/property and all 50 Sources. The current visible row has 59 descendants; the baked shell/grain previews are consolidated unions. Runtime comparison uses PickupView itself. Use tools/studio_mineral_preview_checks.lua for the native sample/drop comparison and clean shared.MineralPreviewCheck.close() afterward. These are Edit component checks, not Play sessions.

### Amber / Quartz / Diamond row refresh

The current row uses `tools/studio_rock_variety.lua` and `tools/refresh_rock_variety.py`. Bundle RockFinish and studio_bake_gem.lua before the stage, extract its scenery/archive sections, check the exact preceding native SHA, apply, then write. This archives the previous row as `ServerStorage.RockVarietyArchive.MineralLineup` and preserves the existing map and Sources. The runtime order comes from GemGeometry.order; production tier economics come from Workshop.CRYSTAL_TIERS. Keep legacy cargo entries in CRYSTAL_BY_MATERIAL so saved cargo is neither discarded nor revalued.

### Reference rework after owner rejection

The replacement row uses `tools/studio_gem_reference_rework.lua` and `tools/refresh_gem_reference_rework.py`, archiving the preceding row in `ServerStorage.GemReferenceReworkArchive`. Its checked pre-edit native SHA is recorded in PROJECT_STATE. GemRefinement supplies irregular cut planes and the deterministic optical texture function. GemAppearance creates and caches two small EditableImages during preparation; the native Edit bake samples their colors into persistent unions. Runtime sample/drop comparison still uses PickupView. Do not serialize an object-backed TextureContent into a saved native mesh or claim the coarse Edit texture approximation is pixel-identical to Play.

### Compact gem comparison row

Bundle RockFinish and tools/studio_bake_gem.lua before tools/studio_gem_cut_rows.lua. This replaces only MineralLineup and preserves its predecessor in ServerStorage.GemCutRowsArchive. Export shared.GemCutRowsStage.snapshot.scenery and .archive. Check tools/refresh_gem_cut_rows.py against the exact baseline SHA, call the stage apply function, then write the checked export. The secondary row sits behind the pads along negative DisplayPad.LookVector; the row itself runs along world Z, so a Z-only shift would overlap specimens. Native component checks in tools/studio_mineral_preview_checks.lua now cover both sets. Close shared.MineralPreviewCheck before saving.

### Gem finish correction

The follow-up stage is tools/studio_gem_finish_match.lua with tools/refresh_gem_finish_match.py; export shared.GemFinishMatchStage.snapshot.scenery and .archive. It updates the existing ten specimens without duplicating or moving the compact row and archives the predecessor as GemFinishMatchArchive. Use the same checked stage/apply/write sequence. The native check now verifies cross-cut appearance inheritance as well as sample/drop equality.
