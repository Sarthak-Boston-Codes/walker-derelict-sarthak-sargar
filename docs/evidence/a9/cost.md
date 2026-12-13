# A9 cost: the zombie FSM decision layer

Measured by Claude Code on 2026-12-12 with `python -I tools/a9_cost.py` (script `godot/tests/cost_fsm.gd`). Headless (dummy renderer), `--fixed-fps 60`, debug view off, every case in its own fresh process, three repeats, cases run one at a time. Frame CPU is the A6 method: wall time between consecutive frames, read first in each frame, 60 warm-up frames then 300 timed frames. Raw logs: `docs/evidence/a9/cost_logs/`.

**Budget (brief):** at most 0.02 ms of CPU for the FSM decision layer per zombie per frame, at 30 zombies, 60 fps.

## Frame CPU (ms), mean of 300 frames, per repeat

| Case | r1 | r2 | r3 | mean of repeats | sd within r1 |
|---|---|---|---|---|---|
| empty | 0.0051 | 0.0034 | 0.0034 | 0.0040 | 0.0297 |
| game0 | 0.2575 | 0.1884 | 0.1857 | 0.2105 | 0.0631 |
| game30_idle | 0.8004 | 0.6525 | 0.6403 | 0.6977 | 0.2027 |
| game30_chase | 0.9221 | 1.1228 | 0.8876 | 0.9775 | 0.1082 |

- Control: the empty scene is 0.0040 ms, the game without zombies 0.2105 ms, so the script measures the game, not itself.
- 30 idle sentries (deciding, not moving): +0.4872 ms over the game without zombies, +0.01624 ms per zombie. Decisions per frame measured: 5.00 for 30 zombies (expected 30 / 6 = 5.00).
- 30 chasing zombies (navigation, movement, swings and the FSM together): +0.7670 ms, +0.02557 ms per zombie. States at the end: {"ATTACK": 5, "CHASE": 25}; {"ATTACK": 2, "CHASE": 28}; {"ATTACK": 2, "CHASE": 28}.
- These frame differences are upper bounds on the decision layer and include run-to-run drift (compare the three repeats of one case).

## The decision layer alone

| Repeat | `_decide()` on a real zombie (µs per call, 60 000 calls) | `ZombieFsm.decide()` alone (µs per call) | zombies still IDLE |
|---|---|---|---|
| r1 | 2.035 | 0.563 | True |
| r2 | 1.953 | 0.556 | True |
| r3 | 1.974 | 0.570 | True |

Per zombie per frame at 60 fps: one decision every 6 physics ticks, so 1.987 µs / 6 = **0.00033 ms** on average. Even if every zombie decided on every frame it would be 0.00204 ms (the worst repeat). At 30 zombies: 0.0099 ms per frame on average.

**Verdict: WITHIN budget** (0.00033 ms per zombie per frame against 0.02 ms). The measured path is IDLE (context gather, `decide()`, `_apply()` with no change); a transition adds an entry action (a swing start plays a sound and two tweens), which happens a few times per zombie per encounter, not every tick.

Limits: headless timings on the student's laptop with other applications open; the dummy renderer; `Time.get_ticks_usec()` resolution is 1 µs, so the per-call figures come from 60 000-call totals.
