# Wrong-answer runs (Claude Code, Phase 6)

Each is a copy of `teach/solution` (in Claude Code's scratch directory, not committed) with one edit to `scripts/zombie_fsm.gd`, run with `GODOT_PROJECT=<copy> bash scripts/run-test.sh <check>.gd 60`. The edits for m2, m4 and m5 are in `mutate.py`; m1 and m3 were single-line replacements made the same way.

| Run | Edit | Check | Result |
|---|---|---|---|
| m1_less_than | `distance <= NOTICE_RANGE` → `distance < NOTICE_RANGE` | ex1 | exit 1, "compare with <=, not <" |
| m2_one_threshold | ALERT and CHASE lose interest at `distance > NOTICE_RANGE` | ex2 | exit 1, "changed state 9 times while the player moved between 7.5 m and 8.5 m" |
| m3_no_cooldown | `should_swing()` returns `state == State.ATTACK` | ex3 | exit 1, "swung 50 times in 5 s" |
| m4_assign_not_return | `state = State.ALERT` instead of `return State.ALERT` | ex1 | **exit 0**: the stub ends with `return state`, so assigning the parameter returns the new state. Predicted learner challenge 4 cannot happen with this starter as written. |
| m5_squared | `distance * distance <= NOTICE_RANGE` | ex1 | exit 1, the brief's Exercise 1 message ("IDLE → ALERT never happened … 6.0 m … 30 ticks") |

A first attempt at m2, m4 and m5 did not apply the edit (an escaping mistake in a shell helper) and the unmodified copies passed; those runs were discarded and redone with `mutate.py`.
