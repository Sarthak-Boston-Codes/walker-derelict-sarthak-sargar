# CHANGE-BRIEF.md — Assignment 9: teach one game-AI technique (a finite state machine for zombies)

Game: DERELICT, a top-down 3D zombie shooter (Godot 4.7.2, Forward+). This file replaces the Assignment 7 brief, which stays in history at tag `a7`. Written by Claude. The learning objectives, exercise designs and tutorial prose in `teach/` are written by Claude as well, and the documents say so. Every approval is made in advance by Claude through `A9-RUNBOOK.md`. The student's own checks (the playtest, the debug view, the tryout, the fresh-clone walkthrough) are pending until the student records them. Committed before the first Claude Code build prompt. Dated revisions go at the bottom; the text above them stays as committed. References marked (verify) are checked by Claude Code in Phase 1 and corrected by a dated revision, never by editing this text.

## The technique
**A finite state machine (FSM) for the zombies' decisions.** Five explicit states (`IDLE`, `ALERT`, `CHASE`, `ATTACK`, `DEAD`) and a transition table evaluated on a fixed decision tick. It is worth teaching because it is the smallest technique that shows every idea game AI rests on: state, condition, transition, time in a state, and the flicker bug you get from a single threshold.

**Where it works in DERELICT:** the zombie's decision layer in `godot/game3d/zombie.gd` (verify), which today chases and attacks from the moment it spawns, with no explicit "noticed you" stage. The FSM replaces that implicit logic with the five states above. Movement stays on the existing `NavigationAgent3D` code and the existing attack stays as it is: the FSM decides which of them runs. Wave zombies start in `CHASE`, so their behaviour is unchanged and pinned. Sentry zombies (the ambush squad spawned when the security door opens, `game.gd` `AMBUSH_SIZE`, verify) start `IDLE` and wake by the rules below. Phase 2 decides which of these starts `IDLE` after the baseline shows what the earlier tests count; no earlier test result may change.

**Not built into Godot:** Godot has no FSM node. `AnimationTree`'s state machine is a different tool, for animation. The existing chase uses the built-in `NavigationAgent3D`, which is not the technique being taught.

## The learner
A Godot programmer who has written scripts and scenes but never written game AI. They know variables, functions, `_physics_process` and signals, and they do not know what a state machine, a decision tick or hysteresis is. They have not taken this course.

## Learning objectives
After the tutorial, the learner can:
1. **O1:** represent a character's behaviour as explicit states and make a transition on a distance condition. → Exercise 1, check `ex1_notice.gd`.
2. **O2:** stop a state machine flickering at a boundary by using two different thresholds (hysteresis). → Exercise 2, check `ex2_hysteresis.gd`.
3. **O3:** use time spent in a state to delay a transition and to rate-limit an action. → Exercise 3, check `ex3_timers.gd`.
4. **O4:** say what a decision tick is, why decisions need not run every frame, and what it costs. → Not headless-checkable; shown by the report, the tutorial's cost section and the tryout.

## The implementation specification
**The rules**, evaluated once per decision tick (`DECISION_INTERVAL` 0.1 s, accumulated in `_physics_process`, so every sixth tick at 60 fps). `distance` is the horizontal distance to the player:
| State | Leaves when | To |
|---|---|---|
| any | the zombie is not alive | `DEAD` |
| `IDLE` | `distance <= NOTICE_RANGE` (8.0 m) | `ALERT` |
| `ALERT` | `distance > LOSE_RANGE` (12.0 m); else after `ALERT_TIME` (0.5 s) in the state | `IDLE`; else `CHASE` |
| `CHASE` | `distance > LOSE_RANGE`; else `distance <= ATTACK_RANGE` (1.5 m) | `IDLE`; else `ATTACK` |
| `ATTACK` | after `ATTACK_COOLDOWN` (1.0 s): `distance <= ATTACK_RANGE` swings again, otherwise | `ATTACK` (a new swing); else `CHASE` |
`NOTICE_RANGE` < `LOSE_RANGE` is the hysteresis: a player standing between 8 m and 12 m never makes the zombie flicker. The game values `ATTACK_RANGE` and the swing itself come from the existing zombie code (verify); only the thresholds above are new.

**Observable rules (R1–R7):** R1 an `IDLE` zombie becomes `ALERT` within one decision tick of the player coming within 8 m, and not before. R2 it stays `IDLE` at 8.01 m and beyond. R3 `ALERT` lasts `ALERT_TIME` within one decision tick, then `CHASE`. R4 a player standing between 8 m and 12 m makes no state change (hysteresis); beyond 12 m the zombie returns to `IDLE`. R5 swings are at least `ATTACK_COOLDOWN` apart. R6 a dead zombie is `DEAD` and does nothing. R7 wave zombies start in `CHASE` and behave as before (the pins).
**The clock:** decisions run on a timer driven from `_physics_process`; movement stays on its existing tick.
**Debug view:** a billboard `Label3D` above each zombie shows its state name and colour (grey `IDLE`, yellow `ALERT`, red `CHASE`/`ATTACK`), plus a flat ring on the floor at `NOTICE_RANGE` for each `IDLE` zombie. A new input action `toggle_ai_debug`, bound to F3 (verify F3 is unused), shows and hides it. The view is off by default and off while timing.
**More than one scenario:** (1) the game's wave zombies (start `CHASE`), (2) sentry zombies (start `IDLE`, wake by distance), and in the teaching projects (3) `arena_open.tscn` and (4) `arena_wall.tscn`, where a wall sits between the zombie and the player.

**Boundaries:** player movement, collision, input mapping (apart from the one new debug action), the A7 game-state authority (`HudAnim`), the A5 shaders, the A6 effects and their drivers, the animations, and every earlier test and its expectation stay unchanged. The FSM reads game state and never writes the player's.

**Evidence split:**
| Rule | Checked by |
|---|---|
| R1–R6 | headless tests driving the real loop (`test_zombie_fsm_rules.gd`), seeded, `--fixed-fps` pinned, player moved by `Input.parse_input_event`, never calling the decision function directly |
| R7 | the pins, committed before the change and re-run after |
| FSM is the only writer of the state | structure test |
| Debug view shows the state the tests assert | the student's eyes, plus a strip read by Claude |
| Cost | the cost script |

**Budget:** CPU time for the FSM decision layer at most 0.02 ms per zombie per frame at 30 zombies, at 60 fps, measured headless as in the A6 method (empty-scene baseline, 60 warm-up frames, 300 timed frames, three repeats in fresh processes, all `--fixed-fps 60`, debug view off).

## The exercise plan
Both `teach/starter/` and `teach/solution/` open on their own. They hold `scripts/zombie_fsm.gd` (the file the learner edits), `scripts/agent.gd` (movement and the swing counter), `scripts/debug_view.gd`, two arena scenes and a seeded test player, with greybox shapes only. In the starter, `zombie_fsm.gd`'s `decide()` parses and runs but returns the current state, so each check fails on an assertion.
| Exercise | Starter provides | Learner writes | The check asserts | Message a typical wrong answer produces |
|---|---|---|---|---|
| 1 Notice the player (O1) | the enum, constants, `decide()` stub, the debug label | the `IDLE → ALERT` transition on `distance <= NOTICE_RANGE` | `IDLE` at 10 m for 1 s; `ALERT` within one decision tick of crossing 8 m | "IDLE → ALERT never happened: the player stood 6.0 m away for 30 ticks and the zombie stayed IDLE. Check how `decide()` compares `distance` with `NOTICE_RANGE`, and whether it returns a new state or just the current one." |
| 2 Don't flicker (O2) | Exercise 1 solved | `LOSE_RANGE` handling for `ALERT` and `CHASE` | no `IDLE` return while the player stays between 8 m and 12 m; at most 2 state changes while the player oscillates 7.5 ↔ 8.5 m; `IDLE` beyond 12 m | "The zombie changed state 9 times while the player moved between 7.5 m and 8.5 m. A single threshold flickers; give 'lose interest' a larger distance than 'notice'." |
| 3 Time in a state (O3) | Exercises 1 and 2 solved, `time_in_state` and `since_attack` in the context | `ALERT → CHASE` after `ALERT_TIME`; the attack cooldown | `ALERT` lasts 0.5 s ± one tick; swings at least 1.0 s apart over 5 s adjacent (4 or 5 swings) | "The zombie swung 33 times in 5 s. Swings should be at least ATTACK_COOLDOWN (1.0 s) apart: compare `since_attack` before returning ATTACK." |
Wrong-reason failures (a `SCRIPT ERROR`, a missing node) do not count; the runbook records both runs for every check.

## Predicted learner challenges (compared with the tryout in `teach/REPORT.md`)
1. Using `<` instead of `<=` (or comparing a squared distance with an unsquared range), so the zombie wakes one tick late or never.
2. Not seeing flicker until they watch the debug view, because a count can reach the right total while the label strobes.
3. Putting the timer in `_process` instead of `_physics_process`, or forgetting to reset `time_in_state` on entry, so `ALERT` lasts the wrong time.
4. Returning a new state from `decide()` but never assigning it, so the stub and a nearly right answer look alike.
5. Reading the check's failure message as "the project is broken" rather than "my transition is wrong".

## Predicted failures in the implementation, each with its check
1. **Two authorities over the zombie's movement** (the old chase and the FSM both move it). Check: structure test (one writer) and a state-order assertion.
2. **Decisions depend on the frame rate.** Check: the rule tests run at 30, 60 and 144 fps.
3. **Wave behaviour changes.** Check: the pins (R7) and the earlier suites at baseline.
4. **A debug label outlives its zombie.** Check: the test frees a zombie and asserts the label is gone.
5. **Nondeterminism** from unseeded randomness (weapon spread, spawn jitter). Check: seeded `RandomNumberGenerator` instances, fixed spawn positions and a repeat-run equality assertion.
6. **A check passes on the starter.** Check: the starter runs record a FAIL on an assertion for every check, and `git diff teach/starter/` shows no solution code.

## Brief answers
1. **Built into Godot?** The FSM is not. Godot has no state-machine node for game logic, and `AnimationTree`'s state machine animates; it does not decide. The tutorial still shows what the existing chase does underneath: `NavigationAgent3D` produces a path and a velocity, and the tutorial's `agent.gd` moves toward the player in a straight line by hand.
2. **Which clock, and the cost:** a 0.1 s decision timer, driven by `_physics_process`, so decisions run every sixth physics tick at 60 fps and cost nothing on the other five. At 30 zombies that is five decisions per tick on average, each a handful of comparisons.
3. **What makes it deterministic:** seeded `RandomNumberGenerator` instances for anything random, `--fixed-fps` pinned, fixed spawn positions, and the player moved by real input events through the loop. The decision logic itself has no randomness.
4. **Headless versus human:** O1–O3 are verifiable by a check (the transitions, the thresholds and the timers). O4, and whether the failure messages teach, can only be shown by a real learner.

## Revisions
(Dated entries below. The text above stays as committed.)

### 2026-12-12 — reference check (Claude Code, Phase 1)

Checked against `b55976e` (`refs/heads/a8-pitch`, the base of `a9-ai`; the game files are those of `a7`).

- **(verify) the decision layer, `godot/game3d/zombie.gd`:** correct file. The decision layer is `_tick_state()` (`zombie.gd:115-140`), called every physics frame from `_physics_process()` (`:85-99`). It is not wholly implicit: the zombie already has `enum State { RISING, CHASE, WINDUP, RECOVER, DEAD }` (`:27`), but no "noticed you" stage. Each zombie rises out of the floor for `RISE_TIME` 0.7 s (`:25`, `:119-123`) and then chases, so "chases from the moment it spawns" means from the end of the 0.7 s rise. Today `state` has three writers: `_tick_state()` (`:123`, `:126`, `:135`, `:140`), `hit()` (`:227-230`, a hit cancels a wind-up into a 0.3 s recover) and `_die()` (`:236`).
- **Movement today:** `_chase_velocity()` (`:143-170`): the `NavigationAgent3D` path, a straight line inside 3 m, and a 0.7 s sidestep when stuck. It runs only in `CHASE` (`:90`). Randomness uses the global RNG: `_walk_phase` (`:41`), repath jitter (`:164`), sidestep side (`:150`), ammo drop (`:245`), and in `waves.gd` the spawn jitter (`:75`) and runner choice (`:40`).
- **(verify) `ATTACK_RANGE` and the swing:** there is no single attack range. Each type has its own `reach`: 1.35 m shambler, 1.2 m runner (`zombie.gd:15-16`). A swing starts when the horizontal distance is under `reach` and the zombie is not staggered (`:125`); it winds up for `windup` (0.5 s shambler, 0.25 s runner), strikes if the player is within `reach + 0.45` (`:133`), then recovers for `ATTACK_COOLDOWN := 0.9` s (`:24`, `:136`). The game's swing cycle is therefore `windup + 0.9` = 1.4 s (shambler) or 1.15 s (runner). **Decision:** in the game, `ATTACK_RANGE` is the existing per-type `reach`, and the FSM's attack cooldown is the existing swing cycle (`windup + ATTACK_COOLDOWN`), which is at least 1.0 s, so R5 holds as written; the constant `ATTACK_COOLDOWN` keeps its existing name and meaning (the recover time). The 1.5 m and 1.0 s values in the rules table are used as written in the teaching projects (`teach/`), where there is no existing code to preserve.
- **(verify) `AMBUSH_SIZE`:** `game.gd:24` (`const AMBUSH_SIZE := 8`), used at `game.gd:150` (`waves.ambush("Control Room", AMBUSH_SIZE)` in `_on_door_opened()`), which spawns through `waves.gd:81-85`.
- **Which zombies start `IDLE` (the decision the text gives to "Phase 2"):** the baseline (A9-LOG.md Phase 0) counts zombies in one place, `game3d_smoke_test.gd:100`, which asserts `alive_count() >= zombies0 + AMBUSH_SIZE` after the door opens: a count, independent of the start state. Every other test spawns through `waves.spawn_zombie()` and expects a chaser. So **only the ambush squad (`waves.ambush()`) starts `IDLE`**; waves and every existing `spawn_zombie()` caller get `CHASE`. `spawn_zombie()` gains an optional `sentry := false` argument.
- **(verify) F3 is unused:** correct. `project.godot`'s input map has `move_up/down/left/right`, `aim`, `fire`, `toggle_music`, `toggle_sfx`, `reload`, `pause`, `flashlight`, `interact`; no F3 event, and no script reads `KEY_F3`. `toggle_ai_debug` is bound to physical F3 (`4194334`).
- **The decision tick versus today's per-frame checks:** today `CHASE → WINDUP` and the next swing after `RECOVER` are checked every physics frame. Under the brief's 0.1 s decision tick they wait for the next tick, so they can start up to one decision interval (0.1 s) later. "Behave as before (the pins)" is read with that tolerance: the Phase 3 pins measure today's behaviour and allow the onset of a swing, and the gap between swings, to be up to one decision interval later (plus two frames of measurement slack). Nothing else is given a tolerance.
- **Death is immediate:** existing tests check `not z.is_in_group("zombies")` on the same frame as the killing hit (`game3d_smoke_test.gd:182`, `:186`). So the killing hit runs one decision step at once, outside the timer; the "any: not alive → `DEAD`" rule makes the transition. The FSM step stays the only writer of `state`.
- **The rise:** the 0.7 s rise stays as a spawn animation, not a state. A wave zombie is `CHASE` from spawn; neither movement nor decision ticks run until the rise ends, as today (no zombie swings while rising).
- **Player dead:** today a zombie stands still once the player is dead (`:90`, `:125`). The FSM keeps that: while the player is not alive, decisions hold the current state (only the `DEAD` rule applies) and nothing moves.

### 2026-12-12 — wave zombies never lose the player (Claude Code, Phase 5; approved by Claude, pre-authorised in A9-RUNBOOK.md)

The rules table sends `ALERT` and `CHASE` to `IDLE` when `distance > LOSE_RANGE`. Applied to every zombie, that breaks R7: the wave director spawns zombies 9 to 26 m from the player (`waves.gd` `MIN_SPAWN_DIST` / `MAX_SPAWN_DIST`), and before A9 they hunted the player from any distance. The Phase 5 cost run showed it (18 of 30 wave zombies standing `IDLE` beyond 12 m), and the pins had not: they spawned at 10 m or less. A pin was added (`test_pins_zombie.gd` E: a zombie spawned 19 m away keeps closing in for 3 s); it passes on the pre-FSM code (`6aa09d8`) and failed on `7b4b4e2`. **Change:** the lose-interest distance is read from the decision context, `lose_range`: `LOSE_RANGE` (12 m) for a sentry, no limit for a wave zombie. The rule text is unchanged for sentries, which are the zombies R1–R4 are about; the teaching projects use `LOSE_RANGE` as written.

### 2026-12-12 — the first decision (Claude Code, Phase 5; approved by Claude, pre-authorised in A9-RUNBOOK.md)

A zombie takes its first decision on the first physics tick after its 0.7 s rise, then one every `DECISION_INTERVAL`, offset by its `decision_phase` (spawn order mod 6) so a pack spreads its decisions over six ticks. Reason: with the phase applied from the start, the first decision could come up to 0.1 s after the rise, and the A7 test `test_hud_anim_state.gd` ("the player died mid-reload through real zombie contact", which needs a zombie spawned next to the player to strike within the 1.25 s reload) failed once in a full run. The pre-A9 code checked for a swing on the first tick after the rise, so this restores that onset; no rule changes.

### 2026-12-12 — exercise design as built (Claude Code, Phase 6; approved by Claude, pre-authorised in A9-RUNBOOK.md)

- **One starter, worked in order.** The runbook allowed per-exercise starters or one starter with a note; one starter was chosen. The learner does Exercises 1, 2 and 3 in the same `zombie_fsm.gd`. The Exercise 2 and 3 checks first wake the zombie with the learner's Exercise 1 code and, if it does not wake, fail with "Do Exercise 1 first (run ex1_notice.gd)".
- **The swing is an action, not a state.** `zombie_fsm.gd` has a second small function, `should_swing(state, ctx)`, called after `decide()` on each decision tick; the agent counts a swing each time it returns true. The starter's version returns `state == State.ATTACK` (a swing every tick); Exercise 3 adds the cooldown there. This keeps O3's "rate-limit an action" checkable: with `decide()` alone, staying in `ATTACK` through the cooldown and swinging again could not be told apart. The Exercise 3 message therefore reads "…compare `since_attack` with ATTACK_COOLDOWN in `should_swing()` before swinging" instead of "…before returning ATTACK". Exercise 3 also asks for `CHASE → ATTACK` within `ATTACK_RANGE` and `ATTACK → CHASE` outside it, which the table's "Learner writes" column did not list and the swing needs.
- **Exercise 1 also asks for exactly 8.0 m.** The check holds the player at 10 m, then 8.01 m, then exactly 8.0 m, so `<` instead of `<=` (predicted challenge 1) gets its own message; it runs in both `arena_open.tscn` and `arena_wall.tscn` (the rule is distance, not sight).
- **The checks move a scripted test player** (`place_at`, `walk_to` in `test_player.gd`) and switch the zombie's movement off so only the player changes the distance. `Input.parse_input_event` is used by the game's rule tests, as the evidence table says; in the teaching projects WASD works for a learner at the keyboard, and F4 toggles a seeded wander.
- **The debug view is on by default in the arenas** (F3 toggles it), because the learner needs to see flicker (predicted challenge 2). In the game it stays off by default.
