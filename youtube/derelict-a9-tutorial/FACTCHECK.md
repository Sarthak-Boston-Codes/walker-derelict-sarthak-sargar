# FACTCHECK — DERELICT A9 tutorial film

Written by Claude Code. Every number said or shown, with its source.

| Beat | Claim | Source |
|---|---|---|
| B02 | rules tested through real input at 30 / 60 / 144 fps; every earlier test still passes | `docs/evidence/a9/phase4/` (rules logs at 30/60/144; `suite_exit_codes.txt` 30/30 exit 0); A9-LOG.md Phase 4 follow-up |
| B02, B12 | starter fails 3 of 3 checks on an assertion; solution passes 3 of 3 | `docs/evidence/a9/teach/*.log`; fresh clone `docs/evidence/a9/fresh_clone/exit_codes.txt` |
| B02, B16 | no learner has tried it; tutorial prose is a draft | `teach/REPORT.md` (Tryout: pending); `teach/TUTORIAL.md` header |
| B03 | notice 8 m, alert 0.5 s, lose 12 m | `godot/game3d/zombie_fsm.gd`, `teach/solution/scripts/zombie_fsm.gd` |
| B04 | decide every 0.1 s = every sixth tick at 60 Hz; same decisions at 30/60/144 | `teach/solution/scripts/agent.gd`; A9-LOG.md Phase 3 (physics 60 Hz at every --fixed-fps); rules logs |
| B06 | one threshold: 10 label changes; two thresholds: 1 change | per-frame label-colour count of `captures/pace_flicker.avi` and `pace_fixed.avi` (A9-LOG.md Phase 10) |
| B11 | `{"ATTACK": 3, "CHASE": 9, "IDLE": 18}`; waves spawn 9–26 m; pin E pass/fail; 5 of 5 reruns | A9-LOG.md Phase 4 follow-up; `waves.gd` MIN/MAX_SPAWN_DIST; `docs/evidence/a9/phase4/pin_E_*` |
| B13 | "changed state 9 times", "swung 50 times in 5 s", the `<=` message | `docs/evidence/a9/teach/mutations/*.log` (read by `make_film.py` at build time) |
| B14 | ≈2 µs per `_decide()`, ≈0.56 µs bare, 0.00033 ms per zombie per frame, budget 0.02 ms, ≈0.026 ms whole chasing zombie | `docs/evidence/a9/cost.md` |
