# Debugging a state machine: real failures

> **DRAFT written by Claude. The student is to rewrite the explanations in his own words.**
> Every failure below really happened while Claude Code built this tutorial and the game's FSM (A9, 2026-12-12), or was produced on purpose by running a check against a deliberately wrong answer. The error text is copied from the logs; none is invented. Logs: `docs/evidence/a9/`.

## Part 1: what the checks say about common wrong answers

Each of these was produced by copying `teach/solution`, making one wrong edit to `scripts/zombie_fsm.gd`, and running the check (`docs/evidence/a9/teach/mutations/`).

### "compare with <=, not <"

```
ASSERTION FAILED: The zombie stayed IDLE with the player exactly 8.0 m away (NOTICE_RANGE) and noticed only at 6.0 m. 'Within NOTICE_RANGE' includes 8.0 m itself: compare with <=, not <.
```
**Wrong answer:** `if distance < NOTICE_RANGE:`. **Fix:** `<=`. The check puts the player at exactly 8.0 m on purpose.

### "IDLE → ALERT never happened"

```
ASSERTION FAILED: IDLE → ALERT never happened: the player stood 6.0 m away for 30 ticks and the zombie stayed IDLE. Check how `decide()` compares `distance` with `NOTICE_RANGE`, and whether it returns a new state or just the current one.
```
Produced by two different wrong answers: the untouched starter (no transition at all), and `if distance * distance <= NOTICE_RANGE:` (a squared distance against an unsquared range: 36 is not ≤ 8, so the zombie notices only inside 2.83 m). `distance` is already in metres; compare it directly.

### "changed state 9 times"

```
ASSERTION FAILED: The zombie changed state 9 times while the player moved between 7.5 m and 8.5 m. A single threshold flickers; give 'lose interest' a larger distance than 'notice'.
```
**Wrong answer:** `ALERT` and `CHASE` go back to `IDLE` when `distance > NOTICE_RANGE`. Every crossing of 8 m flips the state. **Fix:** lose interest only beyond `LOSE_RANGE` (12 m). Run the arena with the labels on and pace across the ring to *see* it.

### "swung 50 times in 5 s"

```
ASSERTION FAILED: The zombie swung 50 times in 5 s. Swings should be at least ATTACK_COOLDOWN (1.0 s) apart: compare `since_attack` with ATTACK_COOLDOWN in `should_swing()` before swinging.
```
**Wrong answer:** `should_swing()` left as `return state == State.ATTACK`: a swing on every decision tick, ten a second. **Fix:** also require `ctx.since_attack >= ATTACK_COOLDOWN - EPS`.

### A wrong-looking answer that passes

`state = State.ALERT` (assigning) instead of `return State.ALERT` passed `ex1_notice.gd`. That is not a bug in the check: GDScript lets a function assign to its own parameter, and the starter's `decide()` ends with `return state`, so the new value is returned. It is still clearer to `return` the new state.

## Part 2: failures building the real thing

These came from the game's FSM (`godot/game3d/zombie_fsm.gd`) and its tests. They are about testing AI, which is where most of the time went.

### 1. A test that cannot hit what it aims at

```
FAIL R6 shot with real input, the zombie becomes DEAD (ATTACK, hp 4)
FAIL R6 a dead zombie does not swing or hurt (2 swings, 2 hits)
```
The rule test shoots the zombie with real mouse input. It aimed once, but the zombie kept moving (knocked back by its own swings, then chasing again), and every shot missed: hp still 4. **Fix:** move the cursor onto the zombie on every physics tick while the fire button is held. Then 11 shots were fired and it died. **Lesson:** when an AI test fails, check the test's own aim and timing before the AI.

### 2. Godot refuses a Variant

```
SCRIPT ERROR: Parse Error: The variable type is being inferred from a Variant value, so it will be typed as Variant. (Warning treated as error.)
   at: GDScript::reload (res://tests/test_ai_debug_view.gd:116)
```
Line 116 was `var wl := weakref(_label(chaser))`. `weakref()` returns a `Variant`, and `:=` cannot infer a type from it; Godot 4 reports that as an error by default (the project settings here do not change it). The same message came from `var torus := _ring(sentry).mesh as TorusMesh if _ring(sentry) else null` (a conditional expression is a `Variant`). **Fix:** give the type: `var wl: WeakRef = weakref(...)`, `var torus: TorusMesh = ...`. This is a `SCRIPT ERROR`, not an `ASSERTION FAILED`: the code never ran.

### 3. Two "identical" runs one tick apart

```
FAIL two seeded runs give identical traces (2062 rows)
  first difference at row 753:
    252 runner IDLE (30.541, 0.0, 13.069)
    251 shambler CHASE (12.871, 0.0, 0.723)
```
The determinism test runs one scenario twice after the same `seed()` and compares every zombie's state on every physics tick. A diagnostic print showed the random numbers were identical; what differed was the setup: "physics frames during setup 9" in one run, "10" in the other. The test waited ten *process* frames, and those do not always contain ten *physics* ticks. **Fix:** wait on physics ticks (`Engine.get_physics_frames()`). **Lesson:** decisions run on physics ticks, so count physics ticks.

### 4. A rule that was right for one zombie and wrong for another

The cost measurement spawned 30 *wave* zombies around the player and printed what states they ended in:

```
"states": {"ATTACK": 3, "CHASE": 9, "IDLE": 18}
```
Eighteen wave zombies were standing idle. The `CHASE → IDLE` rule (beyond 12 m) was meant for sentries, but the game spawns waves 9 to 26 m away, and before the FSM they hunted the player from anywhere. The tests had not caught it because every test zombie started within 10 m. A new test (a zombie 19 m away must keep closing in) passed on the old code and failed on the new:

```
PASS E shambler spawned 19.0 m away keeps closing in (18.8 m after the rise -> 13.1 m 3 s later)   (before the FSM)
FAIL E shambler spawned 19.0 m away keeps closing in (19.0 m after the rise -> 19.0 m 3 s later)   (with the FSM)
```
**Fix:** the lose distance became a fact in the context (`lose_range`): 12 m for sentries, unlimited for wave zombies. **Lesson:** a test only protects the distances it tries.

### 5. An old test turned flaky

After that fix, an animation test from an earlier assignment failed once and passed on a rerun:

```
FAIL the player died mid-reload through real zombie contact
```
That test spawns a zombie next to a reloading player and needs the strike (0.7 s rise + 0.5 s wind-up) inside the 1.25 s reload. The FSM's first decision came 0 to 0.1 s after the rise, depending on when the zombie spawned, so some strikes landed just too late. **Fix:** decide on the first physics tick after the rise (when the old code first checked), then every 0.1 s. Five reruns passed. **Lesson:** a decision tick adds up to one tick of latency; anything timed tightly against the AI will feel it.

### 6. Physics is not bit-for-bit repeatable

With the fixes in, the determinism test failed four runs out of four:

```
first difference at row 2454:
    380 shambler CHASE (6.822001, 0.001, 2.095)
    380 shambler CHASE (6.823, 0.001, 2.095)
```
Same state, positions a millimetre apart (a rounding flip), growing to 0.10 to 0.32 m by the end. The movement layer (Jolt physics and navigation avoidance) does not repeat exactly between two games in one process; a 0.25 m tolerance still failed once in three (`largest difference 0.3203 m`). **Fix:** assert what the FSM owns, the state of every zombie on every tick (identical in every run), and only report positions. **Lesson:** decide what a test is about, and assert exactly that.

### 7. A check that "passed" because nothing changed

While producing the wrong answers for Part 1, three copies printed `ALL CHECKS PASSED`. The edit had not been applied (a shell escaping mistake), and the script that made the edit had said so: `AssertionError: ('\\t\\tState.ALERT:...', 0)`. **Fix:** apply edits with a script that asserts each one happened, then rerun. **Lesson:** when a check passes unexpectedly, make sure the code you think ran is the code that ran.
