# Teaching report: zombie FSM tutorial (A9)

> **Drafted by Claude; reworded by the student.**
> The learning objectives and exercise designs below are the student's wording of Claude's drafts (`CHANGE-BRIEF.md`), copied verbatim. The rest of this report is Claude's draft text; the projects, checks and measurements were built by Claude Code. The tryout has not happened.

## Technique and learner

- **Technique:** a finite state machine for enemy decisions (`IDLE`, `ALERT`, `CHASE`, `ATTACK`, `DEAD`) on a fixed 0.1 s decision tick driven from `_physics_process`, with hysteresis and timers. Built into the game (`godot/game3d/zombie_fsm.gd`) and taught in two standalone projects (`teach/starter`, `teach/solution`).
- **Learner:** a Godot programmer who knows scripts, scenes, `_physics_process` and signals, and has never written game AI.

## Learning objectives

O1: Describe a zombie's behaviour as clear states (IDLE, ALERT, CHASE, ATTACK, DEAD) and switch between them using the distance to the player.

O2: Stop a zombie flickering between states by using two different distances: one to notice the player (8 m) and a larger one to lose interest (12 m). This is called hysteresis.

O3: Use the time spent in a state to delay a switch (ALERT lasts 0.5 s before CHASE) and to limit how often an action happens (one swing per second).

O4: Explain why the zombie decides every 0.1 s instead of every frame, and what that costs (almost nothing: about 0.0003 ms per zombie per frame).

## Exercise designs

Exercise 1, notice the player: the learner writes the switch from IDLE to ALERT when the player comes within 8 m. The check fails if a zombie 6 m away stays IDLE, and passes if it switches to ALERT within one decision tick.

Exercise 2, don't flicker: the learner makes the zombie keep chasing until the player is more than 12 m away. The check fails if the zombie changes state many times while the player moves between 7.5 m and 8.5 m, and passes if it changes at most twice.

Exercise 3, time in a state: the learner makes ALERT last 0.5 s before CHASE and limits swings to one per second. The check fails if the zombie swings more than about 5 times in 5 s, and passes with 4 or 5 swings.

## Objectives mapped to checks

| Objective | Exercise | Check | Starter (60 fps) | Solution (60 fps) |
|---|---|---|---|---|
| O1 | 1 | `ex1_notice.gd` | exit 1, ASSERTION FAILED (no `IDLE → ALERT`) | exit 0 |
| O2 | 2 | `ex2_hysteresis.gd` | exit 1, ASSERTION FAILED (needs Exercise 1) | exit 0 |
| O3 | 3 | `ex3_timers.gd` | exit 1, ASSERTION FAILED (needs Exercise 1) | exit 0 |
| O4 | — | not headless-checkable: `TUTORIAL.md` section 5, `docs/evidence/a9/cost.md`, and the tryout | — | — |

Logs: `docs/evidence/a9/teach/`. Every starter failure is an assertion message; no `SCRIPT ERROR` appears in any starter run.

Do the checks catch the wrong answers they were written for? Five deliberate wrong answers were run (`docs/evidence/a9/teach/mutations/MUTATIONS.md`):

| Wrong answer | Check's message |
|---|---|
| `<` instead of `<=` | "…noticed only at 6.0 m … compare with <=, not <." |
| squared distance against the range | the brief's Exercise 1 message ("IDLE → ALERT never happened … 6.0 m … 30 ticks") |
| one threshold for notice and lose | "The zombie changed state 9 times while the player moved between 7.5 m and 8.5 m…" |
| no cooldown in `should_swing()` | "The zombie swung 50 times in 5 s…" |
| `state = State.ALERT` instead of `return State.ALERT` | **passes** (see challenge 4 below) |

## Predicted learner challenges, and what actually happened

The "actual" column can only be filled by a tryout with a real learner. **Pending: no tryout performed yet; effectiveness is PREDICTED, not measured.**

| # | Predicted (brief) | What the build showed (not a learner) | Actual (tryout) |
|---|---|---|---|
| 1 | `<` instead of `<=`, or a squared distance against an unsquared range | Both produce a specific message (table above). | pending |
| 2 | Not seeing flicker until watching the debug view | The debug view is on by default in the arenas for this reason; Exercise 2 tells the learner to make the flicker on purpose first. | pending |
| 3 | Timer in `_process`, or not resetting `time_in_state` | In this design the learner cannot make either mistake: `agent.gd` owns the timer and the reset. The tutorial explains why the tick is in `_physics_process`. The float-sum trap (30 × 1/60 s = 0.49999 s) is real and is why `EPS` exists. | pending |
| 4 | Returning a new state but never assigning it | **Cannot happen as predicted**: `agent.gd` does the assigning. The nearby mistake, assigning to the `state` parameter instead of returning, passes because the stub ends with `return state`. | pending |
| 5 | Reading a failure as "the project is broken" | Every check prints one `ASSERTION FAILED:` line saying what the zombie did and what to look at, and the tutorial says a failed check means the transition is wrong. Ex2 and ex3 say "Do Exercise 1 first" when Exercise 1 is missing. | pending |

## Predicted implementation failures (brief), and what happened

| # | Predicted | Result |
|---|---|---|
| 1 | Two authorities over movement | Not seen. The structure test asserts one `state` writer, one caller of the chase velocity (gated on `CHASE`), one `velocity` assignment. |
| 2 | Decisions depend on the frame rate | Not seen: rule tests pass at 30, 60 and 144 fps. Physics runs at 60 Hz at every `--fixed-fps`. |
| 3 | Wave behaviour changes | **Happened.** Wave zombies gave up beyond 12 m (found by the cost run, not by the pins); fixed with a per-zombie `lose_range` and a new pin. A smaller change also showed: an earlier test that times a zombie's first strike became flaky until the first decision was moved to the tick after the spawn animation. Swing onset and gaps are now up to one decision tick later than before (allowed by the brief). |
| 4 | A debug label outlives its zombie | Not seen: the label and ring are children of the zombie; the test frees a zombie and checks both are gone. |
| 5 | Nondeterminism | **Partly.** The FSM trace is identical across seeded runs; the movement layer (physics, navigation avoidance) is not bit-for-bit repeatable, so positions are reported, not asserted. Also a test-harness bug (counting process frames instead of physics ticks). |
| 6 | A check passes on the starter | Not seen: all three fail on an assertion. But one wrong answer passes (challenge 4). |

Details and exact messages: `teach/DEBUGGING.md`, `A9-LOG.md`.

## Cost (O4 evidence)

`docs/evidence/a9/cost.md`: one decision about 2 µs; 0.00033 ms per zombie per frame at 60 fps (budget 0.02 ms); a whole chasing zombie about 0.026 ms per frame.

## Tryout

**Pending: no tryout performed yet; effectiveness is PREDICTED, not measured.**

To be filled in by the student after a real learner (matching the learner profile) works through `TUTORIAL.md` with the starter: who (no names needed), how long each exercise took, which messages they hit, where they got stuck, and whether they could answer O4 ("what is a decision tick, why not every frame, what does it cost") in their own words.

## Limits

- The teaching agent walks in a straight line; pathfinding is out of scope (shown, not taught, via `arena_wall.tscn`).
- The rule is distance, not sight (the "Your turn" extension).
- Headless checks see states and counts, not what the learner sees on screen; the debug view's look is the student's check.
