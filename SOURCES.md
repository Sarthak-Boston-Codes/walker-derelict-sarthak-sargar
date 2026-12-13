# SOURCES.md — DERELICT

## Started from
Empty Godot 4 project (Godot 4.7.2, GDScript). Not an extension of Assignment 1 — different genre, clean start.

## Generative models used

| Model | Where run | License/terms (free tier) |
|---|---|---|
| Suno (music — attempted, not used) | suno.com, free plan | Personal, non-commercial use; attribution to Suno required. Acceptable for coursework; rejected here for an unrelated download-access reason (see log). |
| ElevenLabs Music (attempted, not used) | elevenlabs.io/music, free plan | Non-commercial use on free tier. Rejected here — WAV export gated behind a paid plan. |
| ElevenLabs Sound Effects (music loop + all 4 SFX) | elevenlabs.io/sound-effects, free plan | Non-commercial use; attribution required. Acceptable for coursework. |
| Gemini (all character art + environment art) | gemini.google.com, free account | Google does not claim ownership of generated output; commercial use is permitted on the free tier. Free-tier prompts/images may be used by Google for its own model training by default (opt-out available in account settings) — a data-privacy note, not a usage restriction. |

## Asset log

| Asset ID | Model | Prompt / settings | Outcome | Edits | Where used |
|---|---|---|---|---|---|
| char_reference (not a game asset) | Gemini | "Top-down 2D game sprite, lone scavenger character viewed directly from above, standing neutral pose, muted olive-gray gear, a flashlight mounted on one shoulder casting warm yellow light, holding a sidearm low and ready, simple clean silhouette, flat colors, no background, dark outline" | First attempt **rejected**: requested "transparent background," got a background drawn to look like a transparency checkerboard — not real alpha. Re-prompted for a solid green background instead; **accepted**. | Chroma-keyed green background to real alpha (`tools/chroma_key.py`, custom, no install). Rotated 180° on the assumption of a flat top-down view; later found the art has baked-in elevation. `godot/art/char_reference.png` is kept as originally keyed (rotated 180°); the in-game CHAR-IDLE, made from the same source image, was re-keyed without rotation once Option C (mirror + tilt facing) was adopted. | Reference only — compared against for every other pose (CHANGE-BRIEF failure case #1); not an in-game asset. |
| CHAR-IDLE | Gemini | Same reference image, used directly | Accepted | Chroma-keyed, scaled 0.12 (same factor as every pose, keeps relative zoom consistent), re-keyed without rotation | godot/art/char_idle.png |
| silhouette (design doc only) | Gemini | "now as a solid black silhouette, same pose" | Accepted | None beyond generation | CHARACTER-SHEET.md reference only, not an in-game asset |
| CHAR-AIM | Gemini | "now the same character, aiming a gun forward" | Accepted | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_aim.png |
| CHAR-SHOOT-FOLLOWTHROUGH | Gemini | "now the same character, shoot follow-through" | Accepted | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_shoot.png |
| CHAR-HURT | Gemini | "now the same character, hurt and flinching" | **Accepted despite being off-palette** (blue-grey, not the olive/tan from CONCEPT.md's palette) — kept as a documented color-consistency limitation, same as GRABBED | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_hurt.png |
| CHAR-GRABBED-FAIL | Gemini | "now the same character, grabbed/fail" | **Accepted despite being off-palette** (blue-grey, like HURT) — kept as a documented color-consistency limitation rather than spending another generation cycle, given time constraints | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_grabbed.png |
| CHAR-RECOVER | Gemini | "now the same character: getting back up from a crouch, re-gripping the gun, facing east (screen-right), same elevated angle and zoom as the aim pose, olive-and-tan palette matching the standing reference, flashlight on the same shoulder, no baked-in light beam or shadow" | Accepted | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_recover.png |
| CHAR-CELEBRATE | Gemini | First attempt: "now the same character, celebrating" | First attempt **rejected**: came back with blood drops and a dropped weapon, contradicting a "safe success" read. Re-prompted: "...celebrating, arms raised, no blood, no dropped weapon..." **Accepted.** | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_celebrate.png |
| CHAR-WALK | Gemini | "now the same character: walking, gun hand facing east (screen-right), same elevated angle and zoom as the aim pose, olive-and-tan palette matching the standing reference, flashlight on the same shoulder, no baked-in light beam or shadow" | Accepted | Chroma-keyed, scaled 0.12, no rotation | godot/art/char_walk.png |
| ENV-FACTORY-FLOOR | Gemini | "Top-down 2D game background, the floor of an abandoned derelict factory interior room, muted concrete gray with rust-orange stains, cracks, scattered debris and broken glass, flat colors, no characters" | Accepted | No background removal needed (the whole image is the floor, not a subject on a backdrop). Scaled 0.9375 and trimmed 20px per side to fit the 1280×720 room. | godot/art/env_factory_floor.png |
| MUS-LOOP | Suno (free, Simple mode, Instrumental) | "Sparse, tense ambient horror atmosphere, slow droning synth pads, distant metallic resonance, no strong melody, no percussion, built to loop quietly under exploration gameplay" | **Rejected** — got a usable track but could not download it. Suno changed its free-tier policy on Sept 3, 2026: accounts created on/after that date (this one) aren't guaranteed any trial downloads, unlike older accounts' automatic 7. Not a quality rejection. | — | Not used |
| MUS-LOOP | ElevenLabs Music (free) | Same prompt as above | **Rejected** — got a usable track, but WAV export (required by the assignment; MP3 is banned from the repo) was gated behind a paid plan even on free tier. | — | Not used |
| MUS-LOOP | ElevenLabs Sound Effects (free) | "Sparse, tense ambient horror drone, slow synth pad, distant metallic resonance, continuous atmospheric texture, no melody, no percussion, seamless loop"; duration 30s (max), Looping on | Accepted | Downloaded as WAV (free, no gate on this tool). Loop import setting in Godot set to Forward manually, since the file carries no loop marker of its own. | godot/audio/mus_loop.wav |
| SFX-SHOT | ElevenLabs Sound Effects (free) | "A single suppressed pistol shot, close-up, short and sharp, no echo"; ~2-3s, Looping off | Accepted (usable on first generation) | None — minor source clipping (~0.4% of samples) noted and left as-is | godot/audio/sfx_shot.wav |
| SFX-DOWN | ElevenLabs Sound Effects (free) | "A heavy body collapsing to a concrete floor, a final groan fading out"; ~2-3s, Looping off | Accepted (usable on first generation) | None — minor source clipping (~1.9% of samples) noted and left as-is | godot/audio/sfx_down.wav |
| SFX-HURT | ElevenLabs Sound Effects (free) | "A short pained human grunt, close-up, male voice"; ~2-3s, Looping off | Accepted (usable on first generation) | None — minor source clipping (~0.15% of samples) noted and left as-is | godot/audio/sfx_hurt.wav |
| SFX-CLEAR | ElevenLabs Sound Effects (free) | "A short two-note success chime, subtle, non-musical UI tone"; ~2-3s, Looping off | Accepted (usable on first generation) | None | godot/audio/sfx_clear.wav |

## Rejected outputs (thumbnails, not full-size — keep small per the assignment)
- Reference image, attempt 1: fake-transparent background (drawn checkerboard, not real alpha). Thumbnail: `design/character/rejected/reference-attempt1-fake-transparency.jpg`.
- CHAR-CELEBRATE, attempt 1: blood drops and a dropped weapon. Thumbnail: `design/character/rejected/celebrate-attempt1-blood-dropped-gun.jpg`.
- MUS-LOOP, Suno attempt: audio itself not rejected — the account's download access was the blocker.
- MUS-LOOP, ElevenLabs Music attempt: audio itself not rejected — WAV export was paywalled.

## Documented art/audio limitations (not fixed — see TEST-REPORT.md and CHANGE-BRIEF.md Revisions)
- CHAR-HURT and CHAR-GRABBED-FAIL kept in an off-palette blue-grey.
- CHAR-IDLE's baked-in flashlight beam points southwest while CHAR-AIM/CHAR-SHOOT-FOLLOWTHROUGH's implied light points east — inconsistent across states.
- CHAR-WALK/CHAR-RECOVER/CHAR-CELEBRATE were generated from a slightly different art angle and come out ~25% larger than the other five poses.
- The art's fixed-elevation perspective (not true top-down) means the sprite can't stay upright at every facing under free rotation; Option C (mirror + ±30° tilt, capped) was adopted so it's never upside-down, at the cost of the held weapon not always pointing exactly where the shot goes.
- Player readability against the final floor art, and the floor's visual detail (walls, machinery, doorway gaps) not matching the actual collision shapes — both cosmetic, collision behavior itself is correct.

## Assignment 3 — 3D asset tools

| Tool | Version | Notes |
|---|---|---|
| Blender | 5.2.2 LTS (build hash d13f752e3b9c) | Used with the Blender MCP, free, local |
| mcp-for-blender | Installed fresh today via `uvx mcp-for-blender install-addon` | Community MCP connecting Claude Code to a live Blender session via a local socket (port 9876). DISABLE_TELEMETRY=true set at registration. All asset-library/generation checkboxes (Poly Haven, Sketchfab, Poly Pizza, Hyper3D, Hunyuan3D, Tripo) left off — not used. |
| uv | Installed fresh today via the official installer script | Required by mcp-for-blender; not installed via pip, per the project's own warning. |

All three geometry assets (SupplyCrate, RustedBarrel, Medkit) were built from Blender's own built-in primitives (the built-in cube, and a cone with equal top and bottom radii to make the cylinder shape) directly through the MCP's `execute_blender_code` tool — no downloaded models, no AI-generated meshes, no asset-library or generation-service calls.

## Assignment 5 — shaders and materials

All shader code written by Sarthak Sargar

### External assets

| Asset | Source | Authors | Licence | Checked |
|---|---|---|---|---|
| `godot/textures/concrete/concrete_floor_worn_001_{diff,rough,nor_gl}_1k.png`, fixture `godot/tests/fixtures/normal_maps/concrete_floor_worn_001_nor_dx_1k.png` | Poly Haven, https://polyhaven.com/a/concrete_floor_worn_001 (via `api.polyhaven.com`) | Dimitrios Savva (photography), Rico Cilliers (processing) | CC0 1.0 | 2026-10-29; MD5s matched the API (`godot/textures/concrete/ATTRIBUTION.md`) |

### Tools

| Tool | Version | Used for |
|---|---|---|
| Godot | 4.7.2.stable.official.ed1daf0bf | engine, headless tests, windowed captures |
| Claude (chat) | Anthropic Claude, claude.ai | wrote the kit: `A5-RUNBOOK.md`, `CHANGE-BRIEF.md` (colour line, predictions, brief answers), the three shaders, `normal_map_check.gd`, the Windows adaptation of `scripts/run-test.sh` |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`) | executed the runbook: everything else listed below |
| Poly Haven API | `api.polyhaven.com` | texture search and download |
| Python 3 + Pillow 12.0.0 | local | evidence thumbnails and the sweep contact sheet only |

### Per-file contributions (A5)

| File | Written by | Notes |
|---|---|---|
| `CHANGE-BRIEF.md` (text above "Revisions") | Claude (chat); design decisions chosen by the student by accepting Claude's defaults | 
| `godot/shaders/low_ammo.gdshader` | Sarthak Sargar; the 2026-10-29 shadow fix by Claude Code | fix per CHANGE-BRIEF revision |
| `godot/shaders/concrete_surface.gdshader`, `godot/shaders/hint_experiment.gdshader` | Sarthak Sargar | unchanged |
| `godot/tests/normal_map_check.gd` | Sarthak Sargar; sign flip by Sarthak Sargar | calibration in A5-LOG |
| `scripts/run-test.sh` | the assignment's wrapper, adapted by Claude (chat) | |
| `godot/shaders/standard_generated.gdshader` | generated by Godot 4.7.2 from a StandardMaterial3D | saved by Claude Code's `godot/tools/dump_standard_shader.gd` |
| `godot/game3d/low_ammo_driver.gd`, the `attach_low_ammo` wiring in `hud.gd`/`game.gd`, the floor wiring in `level.gd` | Claude Code | |
| `godot/tests/low_ammo_test.gd`, `test_materials.gd`, `calibrate_normal_map_check.gd` | Sarthak Sargar | |
| `godot/materials/*.tres`, `godot/scenes/material_lab.tscn`, `godot/scenes/hint_experiment.tscn`, `godot/textures/hint_experiment/*` | Claude Code | |
| `godot/tools/a5_capture.gd`, `godot/tools/dump_standard_shader.gd` | Sarthak Sargar | |
| `CLAUDE.md`, `A5-LOG.md`, `godot/MATERIALS.md`, `LANGUAGE-NOTES.md`, `TEST-REPORT.md`, `HUMAN-CHECK-NOTES.md` (template), `README.md`, this section, `FRICTIONAL.md` A5 entries, `ATTRIBUTION.md`, `SUBMISSION.md` | Sarthak Sargar | |
| `youtube/claude-liam-derelict-a5-gamedev/` | Claude Code | the film |

## Assignment 6: two particle effects

Authorship, stated plainly: the brief (`CHANGE-BRIEF.md`), its predictions, budgets and answers, the tuning approvals and the process-shader notes were written by Claude. The effects, previews, trigger code, tests, cost and GPU scripts, strip readings, documents and film were written by Claude Code. The student ran the kit and accepted the two effects; the student has not yet performed any of the human checks (`HUMAN-CHECK-NOTES.md`).

### External assets

None. The only textures are the radial soft-dot `GradientTexture2D` resources written inside `godot/effects/impact_burst.tscn` and `godot/effects/wound_smoke.tscn` (a white-to-transparent radial gradient, 64 × 64). No image file was downloaded or generated.

### Tools

| Tool | Version | Used for |
|---|---|---|
| Godot | 4.7.2.stable.official.ed1daf0bf | engine, headless tests, windowed Movie Maker captures, GPU counter |
| Claude (chat) | Anthropic Claude, claude.ai | wrote the A6 kit: `A6-RUNBOOK.md`, `CHANGE-BRIEF.md` (above "Revisions"), the A6 `scripts/run-test.sh` |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`) | executed the runbook: everything in the table below marked Claude Code |
| Python 3 + Pillow 12.0.0, NumPy 2.3.4 | local | strip sheets (`tools/strip_sheet.py`) and the control-diff images |

### Per-file contributions (A6)

| File | Written by | Notes |
|---|---|---|
| `CHANGE-BRIEF.md` (text above "Revisions") | Claude | copied unedited from the kit (b23093e) |
| `CHANGE-BRIEF.md` Revisions (2026-11-08) | Claude Code | the reference check, the billboard-scale finding, tuning records; the tuning changes themselves approved by Claude (pre-authorised in the runbook) |
| `scripts/run-test.sh` | Claude (the kit's version) | |
| `godot/effects/impact_burst.tscn`, `godot/effects/wound_smoke.tscn` | Claude Code | values from the brief's tables + tuning B-r1, B-r2 |
| `godot/game3d/impact_fx.gd`, `godot/game3d/wound_smoke_driver.gd` | Claude Code | |
| `godot/game3d/player.gd` (the `bullet_hit` signal and one emit line), `godot/game3d/game.gd` (two attach lines) | Claude Code | the only gameplay-file edits |
| `godot/previews/*` | Claude Code | fixtures |
| `godot/tests/test_impact_burst_config.gd`, `test_impact_burst_state.gd`, `test_wound_smoke_config.gd`, `test_wound_smoke_state.gd`, `cost_effects.gd` | Claude Code | |
| `godot/tools/gpu_price.gd`, `dump_particles_shader.gd`, `probe_particle_scale.gd`; `tools/strip_sheet.py` | Claude Code | |
| `godot/shaders/particles_generated.gdshader` | generated by Godot 4.7.2 from a ParticleProcessMaterial | saved by Claude Code's `dump_particles_shader.gd`; unused |
| `captures/**` | Claude Code (fixture captures) | |
| TEST-REPORT.md "The process shader": which settings live where | Claude | marked in the file |
| `CLAUDE.md`, `A6-LOG.md`, `TUNING.md`, `TEST-REPORT.md`, `HUMAN-CHECK-NOTES.md` (empty template), `README.md`, this section, `FRICTIONAL.md` A6 entry, `SUBMISSION.md` | Claude Code | |
| `godot/shaders/` A5 shaders | unchanged in A6 | |

## Assignment 7: two animations

Authorship, stated plainly: the brief (`CHANGE-BRIEF.md` above "Revisions"), its predictions, the phase table, the cycle spec and every approval were written by Claude (the A7 kit, `A7-RUNBOOK.md`). The sheet generator, the clips, the rig, `HudAnim`, the tests, the pins, the previews, the captures, the strip readings, the documents and the film were written by Claude Code. The student ran the kit and handed the approvals to Claude; the student has not yet performed any of the human checks or tuning verdicts (`HUMAN-CHECK-NOTES.md`).

### External assets

None. The keycard sheet `godot/art/keycard_sheet.png` is generated by `tools/make_keycard_sheet.py` (Pillow), written and run by Claude Code on 2026-11-20; no third-party art, font or licence (ATTRIBUTION.md). The pistol rig's parts are `Polygon2D` shapes written in `godot/game3d/pistol_rig.tscn`.

### Tools

| Tool | Version | Used for |
|---|---|---|
| Godot | 4.7.2.stable.official.ed1daf0bf | engine, headless tests, windowed Movie Maker captures |
| Claude (chat) | Anthropic Claude, claude.ai | wrote the A7 kit: `A7-RUNBOOK.md`, `CHANGE-BRIEF.md` (above "Revisions"), the A7 `scripts/run-test.sh` |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`) | executed the runbook: everything below marked Claude Code |
| Python 3 + Pillow 12.0.0 | local | the sheet generator; strip sheets (`tools/strip_sheet.py`) |

### Per-file contributions (A7)

| File | Written by | Notes |
|---|---|---|
| `CHANGE-BRIEF.md` (text above "Revisions") | Claude | copied unedited from the kit (`b0f7569`) |
| `CHANGE-BRIEF.md` Revisions (2026-11-20) | Claude Code | the reference check, the sheet's face order, tuning r2 (approved by Claude), the two-clocks measurement |
| `scripts/run-test.sh` | Claude (the kit's version) | |
| `tools/make_keycard_sheet.py`, `godot/art/keycard_sheet.png` (+ `.import`) | Claude Code (script); generated by the script (PNG) | PNG committed unedited |
| `godot/animations/keycard_spin.tres`, `godot/animations/pistol_reload.tres` | Claude Code | resource text; values from the brief's tables, plus tuning r2 |
| `godot/game3d/keycard_icon.tscn`, `godot/game3d/pistol_rig.tscn` | Claude Code | |
| `godot/game3d/hud_anim.gd` | Claude Code | the one authority; plus tuning r1 (`RIG_OFFSET`) |
| `godot/game3d/game.gd` (4 added lines) | Claude Code | the only edit to an existing game file |
| `godot/previews/hud_anim_preview.gd`, `pistol_reload_preview*.tscn`, `keycard_spin_preview*.tscn` | Claude Code | fixtures |
| `godot/tests/test_pins_player.gd`, `anim_readback_lib.gd`, `test_keycard_spin_readback.gd`, `test_pistol_reload_readback.gd`, `test_hud_anim_structure.gd`, `test_hud_anim_state.gd`, `test_pistol_reload_edges.gd`, `test_two_clocks.gd` | Claude Code | |
| `captures/pistol_reload/**`, `captures/keycard_spin/**`, `docs/evidence/a7/**` | Claude Code (fixture captures, logs) | |
| `CLAUDE.md`, `A7-LOG.md`, `TUNING.md`, `TEST-REPORT.md`, `HUMAN-CHECK-NOTES.md` (empty template), `README.md`, `ATTRIBUTION.md` A7 section, this section, `FRICTIONAL.md` A7 entry, `SUBMISSION.md` | Claude Code | |
| `godot/shaders/`, `godot/effects/`, A6 drivers, `low_ammo_driver.gd`, `hud.gd`, `player.gd` | unchanged in A7 | |

## Assignment 9 (zombie FSM and the tutorial)

| Tool | Where run | Used for |
|---|---|---|
| Claude (chat) | claude.ai | the A9 kit: `CHANGE-BRIEF.md` text above "Revisions", `A9-RUNBOOK.md` (the pre-authorised approvals), the learning objectives and exercise designs |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`) | executed the runbook: everything below marked Claude Code |
| Godot 4.7.2 | local | the game, the teaching projects, every test and measurement |

No third-party assets: the teaching projects are greybox (capsules, boxes, a torus), made in scene text.

### Per-file contributions (A9)

| File | Written by | Notes |
|---|---|---|
| `CHANGE-BRIEF.md` (text above "Revisions") | Claude | copied unedited from the kit |
| `CHANGE-BRIEF.md` Revisions (2026-12-12) | Claude Code | reference check; wave zombies never lose the player; the first decision; exercise design as built (approved by Claude, pre-authorised) |
| `scripts/run-test.sh`, `teach/LICENSE` | Claude (the kit's versions) | |
| `godot/game3d/zombie_fsm.gd`, `godot/game3d/ai_debug_view.gd` | Claude Code | new |
| `godot/game3d/zombie.gd`, `waves.gd`, `game.gd` (3 lines), `godot/project.godot` (one input action) | Claude Code | the edits to existing game files |
| `godot/tests/test_pins_zombie.gd`, `test_zombie_fsm_rules.gd`, `test_zombie_fsm_structure.gd`, `test_ai_debug_view.gd`, `test_zombie_fsm_determinism.gd`, `cost_fsm.gd`, `tools/a9_cost.py` | Claude Code | |
| `teach/starter/**`, `teach/solution/**` | Claude Code | projects, scenes, scripts, checks |
| `teach/TUTORIAL.md`, `teach/REPORT.md` | Drafted by Claude; reworded by the student | the learning objectives, exercise designs and tutorial flow are the student's wording, copied verbatim; the other sections are Claude's draft text |
| `teach/DEBUGGING.md` | Claude (draft, via Claude Code) | labelled DRAFT; not reworded |
| `teach/README.md`, `CLAUDE.md` (A9 update), `A9-LOG.md`, `README.md` A9 section, this section, `SUBMISSION.md`, `docs/evidence/a9/**` | Claude Code | |
| `godot/shaders/`, `godot/effects/`, A6 drivers, `low_ammo_driver.gd`, `hud.gd`, `hud_anim.gd`, `player.gd`, the animations | unchanged in A9 | |
