# A9-LOG.md — Assignment 9 (teach one game-AI technique: a zombie FSM)

Work log written by Claude Code while executing `A9-RUNBOOK.md` (written by Claude). Approvals are "Approved by Claude, pre-authorised in A9-RUNBOOK.md". Nothing here records a check the student has not done.

**NEEDS ME:** (only what the student must do; item 1 done for the objectives, exercises and flow; item 4 done)
1. Rewrite the explanations in `teach/TUTORIAL.md`, `teach/DEBUGGING.md` and `teach/REPORT.md`, the learning objectives and the exercise designs in your own words (they are drafts by Claude).
2. Run a tryout with a real learner and record it in `teach/REPORT.md` (now "pending").
3. Your own checks: play the game and meet the ambush squad (sentries) with F3 on; open both teaching projects; do your own fresh-clone walkthrough.
4. After the film is built (Phase 10): upload it to OneDrive and send the link; Phase 11 then adds it, tags `a9` and pushes.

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

## Phase 4 — the FSM (2026-12-12)

- `godot/game3d/zombie_fsm.gd` (new): `enum State { IDLE, ALERT, CHASE, ATTACK, DEAD }`, the brief's constants, and a static, pure `decide(state, ctx)` holding the rules table.
- `godot/game3d/zombie.gd`: the old per-frame `_tick_state()` and its `RISING / WINDUP / RECOVER` states are removed. A decision timer (`_decide_acc`, 0.1 s) is accumulated in `_physics_process`; `_decide()` gathers the context and `_apply()` is the only writer of `state` (entry actions: start a swing, the pre-A9 death). The swing (wind-up, strike, recover 0.9 s) and the chase are the pre-A9 code, now `Swing` phases inside `ATTACK` and the `CHASE` mover. New signals `state_changed` and `swung`; the zombie also joins group `zombie_ai` (kept after death) for the debug view. A killing hit runs one immediate decision (brief revision). Idle zombies no longer turn to face the player (they have not noticed).
- `godot/game3d/waves.gd`: `spawn_zombie(kind, pos, sentry := false)`; `ambush()` spawns sentries; `decision_phase` spreads each zombie's decision tick over six physics ticks.
- `godot/game3d/ai_debug_view.gd` (new) and one attach line in `game.gd`; `project.godot` gains `toggle_ai_debug` (physical F3). Off by default.
- New tests, all exit 0: `test_zombie_fsm_rules.gd` at 30 / 60 / 144 (24 PASS each), `test_zombie_fsm_structure.gd` (23), `test_ai_debug_view.gd` (12), `test_zombie_fsm_determinism.gd` (4).
- Pins after the change: 30 / 60 / 144 exit 0. Measured change, inside the brief's one-tick tolerance: first hit after reach 0.517 → 0.583 s (shambler), 0.267 → 0.317 s (runner); swing gap 1.433 → 1.500 s (shambler), 1.183 → 1.200 s (runner).
- Every earlier suite re-run: 21 of 21 exit 0 with the same PASS counts as the baseline (`docs/evidence/a9/phase4/suite_exit_codes.txt`). `git diff --stat godot/shaders/` prints nothing; the A6 effects, drivers, `hud.gd` and `hud_anim.gd` are untouched.
- Determinism: the game uses the global RNG; `seed()` before the game gives identical traces (3596 zombie-frames, 11 transitions, states IDLE / ALERT / CHASE / ATTACK). The brief's "seeded `RandomNumberGenerator` instances" are used in the teaching projects; in the game the existing global-RNG calls were left as they are (moving them to instances would change the wave director and the zombie's movement code beyond what the FSM needs), recorded as a limitation.
- Real failures met and fixed on the way (copied into `teach/DEBUGGING.md`): the R6 kill missed because the cursor was aimed once at a moving zombie; two `Parse Error: The variable type is being inferred from a Variant value` errors; the determinism trace drifted one physics tick because the setup waited on process frames.

### Phase 4 follow-up, found by the Phase 5 cost run (2026-12-12)

- **Wave zombies gave up beyond 12 m.** The cost run's chase case ended with `{"ATTACK": 3, "CHASE": 9, "IDLE": 18}` for 30 wave zombies: the `CHASE → IDLE` rule applied to wave zombies, which spawn 9–26 m away. The pins had not caught it (they spawn at ≤ 10 m). New pin E (a zombie 19 m away keeps closing in): PASS on the pre-FSM code (`6aa09d8`, files restored temporarily), FAIL on `7b4b4e2` (`19.0 m after the rise -> 19.0 m 3 s later`); logs in `docs/evidence/a9/phase4/pin_E_*`. Fix: `lose_range` in the decision context, `LOSE_RANGE` for sentries, `INF` for wave zombies. Brief revision "wave zombies never lose the player". Approved by Claude, pre-authorised in A9-RUNBOOK.md.
- **An A7 test became flaky.** In the next full run `test_hud_anim_state.gd` printed `FAIL the player died mid-reload through real zombie contact` once. Its zombie is spawned next to a reloading player and must strike within the 1.25 s reload (rise 0.7 + wind-up 0.5 s); the phased first decision could add up to 0.1 s. Fix: the first decision is on the first tick after the rise (as the pre-A9 code checked), then the phased tick. 5 of 5 reruns pass, dying on attempt 1 as in A7's evidence. Brief revision "the first decision".
- **Determinism, revised.** With those changes the determinism test failed 4 of 4: same states, positions differing by about 1 mm from physics frame ~350 (a 1 mm rounding flip), growing to 0.10–0.32 m. The movement layer (Jolt, `NavigationAgent3D` avoidance) is not bit-for-bit repeatable between two games in one process. A 0.25 m tolerance failed 1 run in 3. The test now asserts the FSM trace exactly (state of every zombie on every physics frame, transition count) and reports positions. 3 of 3 runs pass.
- `test_impact_burst_state.gd` (A6) failed its two-hit section once, on the first run after a fresh import, then passed 3 of 3: the pre-existing flake A7-LOG Phase 0 recorded (its zombies have physics off, so the FSM does not run in them). Recorded, not fixed.
- Final regression on the fixed code: 30 runs, 30 exit 0 (`docs/evidence/a9/phase4/suite_exit_codes.txt`); earlier suites' PASS counts equal the baseline; pins 29 PASS lines at 30 / 60 / 144 (A–E). Measured vs before A9: first hit after reach 0.600 s (was 0.517) shambler, 0.317 s (was 0.267) runner; swing gaps 1.500 s (1.433) and 1.200 s (1.183), all inside the one-decision-tick tolerance.

## Phase 5 — cost (2026-12-12)

- `godot/tests/cost_fsm.gd` (one case per process) and `tools/a9_cost.py` (runner: 5 cases × 3 repeats, each a fresh headless process, `--fixed-fps 60`, one at a time). A6 method: frame-to-frame wall time, 60 warm-up + 300 timed frames, empty-scene control, debug view off (asserted).
- Result (`docs/evidence/a9/cost.md`): the decision layer alone, `_decide()` on a real zombie, 1.95–2.04 µs per call over 60 000 calls; one decision per 6 physics ticks gives **0.00033 ms per zombie per frame**, 0.0099 ms for 30 zombies, against the budget of 0.02 ms per zombie. Within budget. Frame-level upper bounds: 30 idle sentries +0.016 ms per zombie (whole zombie, physics included), 30 chasing zombies +0.026 ms per zombie (navigation, movement, swings, FSM). Decisions per frame measured: 5.00 for 30 zombies (expected 5).
- The first cost run (before the Phase 4 fixes) is what exposed the wave-zombie bug above; the numbers in `cost.md` are from the rerun on the fixed code. The first run's frame figures drifted 3× between repeats (machine load); the rerun's repeats agree within about 30 %.

## Phase 6 — teaching projects (2026-12-12)

- `teach/solution/` and `teach/starter/`: standalone Godot 4.7.2 projects, greybox only (capsules, boxes, a torus ring; no game assets). Each has `project.godot` (WASD, F3 `toggle_ai_debug`, F4 `toggle_wander`), `arena_open.tscn`, `arena_wall.tscn` (an 8 m wall between zombie and player), `scripts/zombie_fsm.gd` (the learner's file), `scripts/agent.gd` (decision timer in `_physics_process`, straight-line movement, swing counter), `scripts/debug_view.gd`, `scripts/test_player.gd` (WASD, seeded `RandomNumberGenerator` wander, scripted `place_at` / `walk_to` for checks), and `tests/check_base.gd`, `ex1_notice.gd`, `ex2_hysteresis.gd`, `ex3_timers.gd`.
- Choice (runbook: "choose and document"): **one starter, exercises done in order in the same file**; the ex2 and ex3 checks need Exercise 1 and say so. Other design choices in the brief revision "exercise design as built".
- `diff -rq teach/starter teach/solution` (caches excluded): only `scripts/zombie_fsm.gd` and the project name in `project.godot` differ. The starter's `decide()` has no transitions and returns the current state; its `should_swing()` is the naive "every tick in ATTACK".
- Runs, each at 60 fps via `GODOT_PROJECT=teach/<x> bash scripts/run-test.sh <check>.gd 60` (logs `docs/evidence/a9/teach/`):

| Check | starter | solution |
|---|---|---|
| ex1_notice.gd | exit 1, `ASSERTION FAILED: IDLE → ALERT never happened: the player stood 6.0 m away for 30 ticks and the zombie stayed IDLE. …` | exit 0, ALL CHECKS PASSED (both arenas; ALERT 1 tick after 8.0 m) |
| ex2_hysteresis.gd | exit 1, `ASSERTION FAILED: IDLE → ALERT never happened with the player 7.5 m away, … Do Exercise 1 first` | exit 0 (1 change while pacing 7.5 ↔ 8.5 m; IDLE 4 ticks after 12 m) |
| ex3_timers.gd | exit 1, `ASSERTION FAILED: IDLE → ALERT never happened with the player 7.0 m away, … Do Exercise 1 first` | exit 0 (ALERT 0.50 s; 5 swings in 5 s, gaps 1.00 s) |

  No starter run printed a SCRIPT ERROR or a warning: every failure is an assertion.
- Wrong answers (`docs/evidence/a9/teach/mutations/MUTATIONS.md`): `<` gets the `<=` hint; one threshold gets "changed state 9 times …" (the brief's own example count); no cooldown gets "swung 50 times in 5 s"; a squared distance gets the brief's Exercise 1 message. Assigning `state = State.ALERT` instead of returning it **passes**, because the stub ends with `return state`: predicted learner challenge 4 cannot happen with this starter. Recorded in `teach/REPORT.md`.
- A real failure on the way: my first shell helper for the wrong-answer copies did not apply three of the edits, and those unmodified copies "passed"; caught by reading the output, redone with `mutate.py`.

## Phase 7 — teaching documents (2026-12-12)

- `teach/TUTORIAL.md` (Explain → Show → Try: states and transitions, the decision tick, hysteresis, timers, the game's version, how to run checks, three exercises, cost, "Your turn"), `teach/DEBUGGING.md` (only real failures from Phases 4–6 with their exact text, plus the messages the checks print for five deliberate wrong answers), `teach/REPORT.md` (O1–O4 mapped to checks, predicted vs actual challenges, tryout pending), `teach/README.md` (opening the projects, running the checks, licence, authorship).
- The three prose documents carry the header "DRAFT written by Claude. The student is to rewrite the explanations in his own words." The tryout reads "pending: no tryout performed yet; effectiveness is PREDICTED, not measured".
- Committed separately from code.

## Phase 8 — fresh-clone walkthrough (Claude Code, 2026-12-12)

- `git clone --branch a9-ai --single-branch` of the worktree into `C:\Users\sarth\Game Development\a9-fresh-clone` at `e94c0d0`.
- Imports: `teach/starter` exit 0, `teach/solution` exit 0. `godot` (the game): **the first headless import crashed** (`Segmentation fault`, exit 139, no message before it); the second import exited 0. Recorded, not investigated further (the A7 log also notes trouble on first runs after a fresh import).
- Runs in the clone (`docs/evidence/a9/fresh_clone/exit_codes.txt`): every game suite (21 earlier runs, pins at 30 / 60 / 144, rules at 30 / 60 / 144, structure, debug view, determinism): **30 of 30 exit 0**. Teaching checks: starter ex1 / ex2 / ex3 exit 1, each on an `ASSERTION FAILED:` line; solution ex1 / ex2 / ex3 exit 0.
- **The student's own fresh-clone walkthrough: pending: not yet performed by the student.** Also pending: the playtest of the sentries in the game, the debug view in play (F3), and the tryout with a learner.

## Phase 9 — source submission point (Claude Code, 2026-12-12)

- `SUBMISSION.md` rewritten with the A9 fields (the A7 version is in history at `a7`): repository, tag `a9-source` with the note that a commit cannot contain its own hash, technique, learner, objectives, materials, check results, tryout "pending", film URL and SHA-256 "pending", sources and AI contribution, known limitations. `README.md` gains an A9 section and the A9 commands; `SOURCES.md` an A9 section.
- This commit is tagged `refs/tags/a9-source` (a new tag; no existing tag touched), and `refs/heads/a9-ai` and `refs/tags/a9-source` are pushed to `origin`. `derelict-a9-source.zip` is built with `git archive -o ..\derelict-a9-source.zip refs/tags/a9-source`.

## Phase 10 — film (Claude Code, 2026-12-12, from 21:05)

The student's instruction for this phase: "Continue to Phase 10. Target 5–6 minutes. Use the memory-safe encode settings from the first attempt (-preset medium, 1 encoder thread, 2 GB watchdog). Do the 1080p review cut first, and skip the 4K final unless it fits before 11:15 pm."

- **Form.** Folder `youtube/derelict-a9-tutorial/`. Walker order kept (opening, verdict, Explain, Show, Try, Your Turn, outro), drawn as Pillow cards and framed captures like the A8 pitch; the Remotion walker scenes were not used (they were A7's memory problem, and the budget was about two hours). The A7 walker film's presenter persona ("Liam, in for Bear") and brand label (`@NikBearBrown`) are instructor persona and credit, which the runbook forbids, so neither appears; the narrator is neutral. 17 beats, 995 words, Kokoro `am_onyx`.
- **Captures** (windowed Movie Maker, 1920 × 1080, `--fixed-fps 30`, one at a time): `wander`, `wall`, `pace_fixed` (teach/solution), `pace_flicker` (a copy of teach/solution with the one-threshold edit m2), `game` (the game at `cd089f6`: two sentries placed by script, F3 / A / mouse aim / fire as real input). Read by Claude Code from frames:
  - `game`: IDLE labels and rings after F3, then CHASE, then ATTACK, shots fired. The shots did not kill the zombie before the script ended (the capture shows a reload); the narration does not claim a kill.
  - `wall`: IDLE with the ring, then CHASE through the wall; the zombie stops against the wall.
  - `pace_*`: the first frame sampling (every 2 s) and a coarse colour count showed no change at all; a full-resolution frame showed ALERT then CHASE, so the counter was wrong, not the clip. Counted again on a crop around the label, per frame: one-threshold copy **10 label changes**, solution **1** (it wakes and stays awake).
- Before capturing, the arena camera was moved closer (origin (0, 24, 18) → (0, 15, 12.5)) and the label enlarged (pixel_size 0.01 → 0.014) in both teaching projects; cosmetic, identical in starter and solution.
- **Narration:** raw 294.6 s (4:55); `pad_narration.py` adds a 1.2 s tail to every beat, 0.8 s lead on B01 and −2 dB (B04 and B09 peaked at 0.0 dB raw): **315.8 s (5:16)**.
- **Review cut** (`derelict-a9-tutorial-slate.mp4`, 1080p, 316.1 s, 17 of 17 slots). Gate V, first run: 0 BLOCKER, **10 MAJOR**, all `low-contrast`: B06, B08, B09, B10 (full-frame dark game / grey arena footage) and B13 (red message text, separation 0.30). Fixes: text-region contrast declarations on the four footage beats (as A8 did), and B13's message text brighter and larger. Second run: **0 BLOCKER, 0 MAJOR** (34 frames; `gates/review/REPORT.md`).
- **4K master: not built.** Started 21:50 with 6.3 GB free, settings `--low-mem-tight --preset-medium --threads-1` (final encode `-preset medium`, CRF 16, decoder and encoder 1 thread, rc-lookahead 10), with `watchdog.ps1` (stops ffmpeg below 2 GB free) alongside. The per-beat 4K clips were encoded through B09 of 17; the whole-film encode had not started. Both the build and the watchdog were then **stopped by Claude Code's own low-memory protection** (it reaps background jobs when the system runs critically low). The watchdog's own lowest reading was 2,889 MB at 21:51, so the watchdog did not trip; the low point fell between its 3 s samples or below what it saw. No master file exists. At 22:13: no ffmpeg or python left running, 6.8 GB free. Not restarted: the student decides (the student's instruction was to skip the 4K unless it fits before 23:15).
- After the arena camera / label change the six teaching checks were re-run: starter 3 × exit 1 on the same assertions, solution 3 × exit 0 (`docs/evidence/a9/teach/`).
- Committed: the film sources (`make_sheet.py`, `pad_narration.py`, `make_film.py`, `captures/routes/*.gd`, `beat_sheet.json`, `media/*.png`, the paperwork, `gates/review/REPORT.md`, `run_compile_win.py`, `watchdog.ps1`); no mp4, mp3, avi or wav.
- **Review cut (not committed, ignored):** `C:\Users\sarth\Game Development\walker-a9\youtube\derelict-a9-tutorial\derelict-a9-tutorial-slate.mp4`.

## Phase 11, part 1 — the student's wording (Claude Code, 2026-12-12)

- The student supplied reworded learning objectives (O1–O4), exercise designs and a short tutorial flow, based on Claude's drafts. Copied verbatim, unedited, into `teach/TUTORIAL.md` ("What you will be able to do", "The exercises", "The tutorial, in short") and `teach/REPORT.md` ("Learning objectives", "Exercise designs"), and the objectives into `SUBMISSION.md`.
- Labels changed to "Drafted by Claude; reworded by the student." on TUTORIAL.md and REPORT.md, with a note that their longer sections are still Claude's draft text. `teach/DEBUGGING.md` was not reworded and keeps its DRAFT label. Authorship lines updated in `SUBMISSION.md`, `README.md`, `SOURCES.md` and `teach/README.md`. The code, tests and film are not attributed to the student.
- The tryout, the playtest, the debug view in play and the student's fresh-clone walkthrough stay pending.

## Phase 11 — finish (Claude Code, 2026-12-12)

- The student chose the 1080p review cut as the final film (no 4K) and uploaded it to OneDrive. Link and SHA-256 `fd1859f3a26539dcb544b1f75f9abe3bf0cb2c6a4aaffb8aaa733e4c20180345` (`derelict-a9-tutorial-slate.mp4`, 1920 × 1080, 30 fps, h264 + aac, 316.1 s, 17,621,662 bytes) recorded in `SUBMISSION.md` and `README.md`, both stating it is the 1080p cut.
- `SUBMISSION.md` authorship shortened to one line at the student's request, keeping the student's rewording and the pending items.
- This commit is tagged `refs/tags/a9` (new; `a2-redo`, `a3`, `a5`, `a6`, `a7`, `a8`, `a9-source` untouched). Push of `refs/heads/a9-ai` and `refs/tags/a9`: see the report (it needs the student's sign-in).
- Still the student's: the tryout with a learner, the playtest, the debug view in play, the student's own fresh-clone walkthrough.
