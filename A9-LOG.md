# A9-LOG.md — Assignment 9 (teach one game-AI technique: a zombie FSM)

Work log written by Claude Code while executing `A9-RUNBOOK.md` (written by Claude). Approvals are "Approved by Claude, pre-authorised in A9-RUNBOOK.md". Nothing here records a check the student has not done.

**NEEDS ME:** (filled in as phases finish)

## Phase 0 — worktree and baseline (2026-12-12)

- Worktree `walker-a9` on `refs/heads/a9-ai` already existed at `b55976e` (= `refs/heads/a8-pitch`), clean. Used as is.
- Kit extracted to `C:\Users\sarth\Game Development\a9-kit` (files: `a9/A9-RUNBOOK.md`, `a9/CHANGE-BRIEF.md`, `a9/scripts/run-test.sh`, `a9/teach/LICENSE`).
- `scripts/run-test.sh`: the kit's version replaces the A7 one. It keeps every A7 behaviour (GODOT default path, `.tscn` as scene / `.gd` as `--script`, timeout, fail on `SHADER ERROR`, `SCRIPT ERROR`, `Failed loading resource`) and adds `GODOT_PROJECT` (default `godot`). One visible change: log names gain the project's folder name as a prefix (`logs/godot_<test>_<fps>fps.log`, `logs/starter_…`, `logs/solution_…`).
- `teach/LICENSE` copied from the kit (MIT, teaching materials only).
- Import: `"$GODOT" --headless --path godot --import`, clean.
- Free RAM at the start: about 2.7 GB of 16 GB (other applications open). Only one Godot process at a time.

### Baseline (before any A9 change), every existing suite through `scripts/run-test.sh`

| Suite | fps | exit | PASS lines |
|---|---|---|---|
| game3d_smoke_test.tscn | 60 | 0 | 1 (PASS summary) |
| game3d_soak_test.tscn | 60 | 0 | 1 |
| showcase_3d_test.tscn | 60 | 0 | 1 |
| trigger_count_test.tscn | 60 | 0 | 1 |
| low_ammo_test.gd | 30 / 60 / 144 | 0 / 0 / 0 | 36 / 36 / 36 |
| test_materials.gd | 60 | 0 | 75 |
| calibrate_normal_map_check.gd | 60 | 0 | 1 |
| test_impact_burst_config.gd | 60 | 0 | 109 |
| test_impact_burst_state.gd | 60 | 0 | 35 |
| test_wound_smoke_config.gd | 60 | 0 | 40 |
| test_wound_smoke_state.gd | 60 | 0 | 22 |
| test_pins_player.gd | 60 | 0 | 19 |
| test_keycard_spin_readback.gd | 60 | 0 | 32 |
| test_pistol_reload_readback.gd | 60 | 0 | 57 |
| test_hud_anim_structure.gd | 60 | 0 | 51 |
| test_hud_anim_state.gd | 60 | 0 | 34 |
| test_pistol_reload_edges.gd | 60 | 0 | 98 |
| test_two_clocks.gd | 60 / 30 | 0 / 0 | 3 / 3 |

21 runs, 21 exit 0, no FAIL line. Pre-existing noise, recorded not fixed: `test_materials.gd` prints `ERROR: Parameter "material" is null` (dummy renderer, `material_get_instance_shader_parameters`) and still passes; the scene tests print leaked-instance warnings at exit. The A7 note that `test_impact_burst_state.gd` once failed after a fresh import did not recur.

## Phase 1 — brief (2026-12-12)

- `CHANGE-BRIEF.md` from the kit copied to the root, replacing the A7 brief (in history at `a7`).
- Every "(verify)" checked against `b55976e`; findings in the brief's dated revision "2026-12-12 — reference check". Main points: the zombie already has an enum (`RISING, CHASE, WINDUP, RECOVER, DEAD`) but no notice stage; there is no single attack range (per-type `reach` 1.35 / 1.2 m) and the swing cycle is `windup + 0.9` s; only the ambush squad starts `IDLE`; F3 is free; the decision tick can delay a swing by up to 0.1 s, so the pins carry that one tolerance.
- A temporary probe (`godot/tests/_probe/probe_clear.gd`, not committed) found obstacle-free strips for distance tests: Control Room z = −12, x −9 … 9 (18 m), Assembly Hall z = 2, x 11 … 31 (20 m).
- Committed alone: `834cfd2` "A9 CHANGE-BRIEF (Claude)". Nothing was built before it.

## Phase 2 — CLAUDE.md (2026-12-12)

- CLAUDE.md retitled for A9: the technique, the check commands for `godot/`, `teach/starter/` and `teach/solution/`, the ownership line for tutorial prose / objectives / exercise designs, A9 authorship and A9 pending checks. Committed alone: `554bbe0`.

## Phase 3 — pins (2026-12-12)

- `godot/tests/test_pins_zombie.gd`: observable behaviour of wave-spawned zombies on the unmodified code (A chase starts when the 0.7 s rise ends; B first hit windup after coming within `reach`, from within `reach + 0.45`; C hit cadence with the player pressing in by real input (A key); D 4 / 2 hits kill, same-frame removal, no damage or chase after death, freed within 5.2 s). It never reads the zombie's enum, so it runs unchanged after the FSM.
- The only tolerance beyond frame slack is the brief's one decision interval (0.1 s) on swing onset and swing gap (brief revision 2026-12-12).
- Results before the FSM, 28 PASS each: 30 fps exit 0, 60 fps exit 0, 144 fps exit 0 (`docs/evidence/a9/pins_before/`). Measured today: rise ends and movement starts at 0.717 s; first hit 0.517 s (shambler) / 0.267 s (runner) after reach; gaps 1.433 s / 1.183 s (cycle + 2 physics frames); corpse freed at 4.92 s.
- Physics runs at 60 Hz at every `--fixed-fps` (delta 0.016667 s at 30, 60 and 144); only the process delta changes.
