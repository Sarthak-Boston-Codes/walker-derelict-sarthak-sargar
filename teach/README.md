# teach/ — a zombie finite state machine, as a tutorial

Teaching materials for Assignment 9: one game-AI technique (a finite state machine for enemy decisions) taught to a Godot programmer who has never written game AI.

| Path | What it is |
|---|---|
| `TUTORIAL.md` | The tutorial: Explain → Show → Try, the three exercises, the cost of a decision tick, an extension. **Drafted by Claude; reworded by the student** (objectives, exercises, flow). |
| `DEBUGGING.md` | Real failures met while building it, with the exact messages. **Draft by Claude.** |
| `REPORT.md` | Objectives mapped to checks, predicted vs actual challenges, the tryout (pending). **Drafted by Claude; reworded by the student** (objectives, exercises). |
| `starter/` | The project the learner works in. `scripts/zombie_fsm.gd` has no transitions yet. |
| `solution/` | The same project with `zombie_fsm.gd` finished. |
| `LICENSE` | MIT, for everything in `teach/`. |

## Open a project

1. Install Godot **4.7.2** (standard build).
2. In the Project Manager choose **Import** and select `teach/starter/project.godot` (or `teach/solution/project.godot`). Each project stands alone: no add-ons, no assets from the game.
3. Press **F5** to run `arena_open.tscn`. Move with **WASD**; **F3** shows and hides the state labels and the notice ring; **F4** makes the player wander on a seeded random walk. `arena_wall.tscn` (run it with F6) puts a wall between the two.

The starter and the solution differ in one file, `scripts/zombie_fsm.gd`, and in the project name.

## Run the checks

From the repository root, in Git Bash (Windows) or any POSIX shell:

```bash
GODOT_PROJECT=teach/starter  bash scripts/run-test.sh ex1_notice.gd 60
GODOT_PROJECT=teach/starter  bash scripts/run-test.sh ex2_hysteresis.gd 60
GODOT_PROJECT=teach/starter  bash scripts/run-test.sh ex3_timers.gd 60
```

(`scripts/run-test.sh` looks for Godot at `GODOT`, defaulting to the author's install path; set `GODOT=/path/to/godot` if yours is elsewhere.) Or call Godot directly:

```bash
godot --headless --fixed-fps 60 --path teach/starter --script res://tests/ex1_notice.gd
```

On the starter every check ends with an `ASSERTION FAILED:` line and exit code 1; on the solution every check ends with `ALL CHECKS PASSED` and exit code 0. Do the exercises in order: Exercises 2 and 3 wake the zombie with your Exercise 1 code.

## Who made what

The learning objectives, exercise designs and tutorial flow in `TUTORIAL.md` and `REPORT.md` were drafted by Claude; reworded by the student. The rest of their prose, and `DEBUGGING.md`, are Claude's draft text. The projects, scripts, scenes and checks were written by Claude Code. The tryout with a learner and the student's own checks have not been done yet.
