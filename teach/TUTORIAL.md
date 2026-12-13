# Zombie brains: a finite state machine in Godot 4

> **Drafted by Claude; reworded by the student.**
> The learning objectives, the exercise designs and the tutorial flow at the top of this file are the student's wording of Claude's drafts, copied verbatim. The longer sections below them (1–6) are still Claude's draft text. The projects, checks and measurements were built by Claude Code.

**For:** a Godot programmer who has written scripts and scenes (variables, functions, `_physics_process`, signals) but never written game AI.
**Time:** about an hour.
**You need:** Godot 4.7.2, and this folder (`teach/`). No art, no plugins.

## What you will be able to do

O1: Describe a zombie's behaviour as clear states (IDLE, ALERT, CHASE, ATTACK, DEAD) and switch between them using the distance to the player.

O2: Stop a zombie flickering between states by using two different distances: one to notice the player (8 m) and a larger one to lose interest (12 m). This is called hysteresis.

O3: Use the time spent in a state to delay a switch (ALERT lasts 0.5 s before CHASE) and to limit how often an action happens (one swing per second).

O4: Explain why the zombie decides every 0.1 s instead of every frame, and what that costs (almost nothing: about 0.0003 ms per zombie per frame).

Checked by: O1 `ex1_notice.gd`, O2 `ex2_hysteresis.gd`, O3 `ex3_timers.gd`; O4 has no automatic check (section 5).

## The exercises

Exercise 1, notice the player: the learner writes the switch from IDLE to ALERT when the player comes within 8 m. The check fails if a zombie 6 m away stays IDLE, and passes if it switches to ALERT within one decision tick.

Exercise 2, don't flicker: the learner makes the zombie keep chasing until the player is more than 12 m away. The check fails if the zombie changes state many times while the player moves between 7.5 m and 8.5 m, and passes if it changes at most twice.

Exercise 3, time in a state: the learner makes ALERT last 0.5 s before CHASE and limits swings to one per second. The check fails if the zombie swings more than about 5 times in 5 s, and passes with 4 or 5 swings.

## The tutorial, in short

Explain: a state machine means the zombie is always in exactly one state, and rules decide when it moves to another. A single distance threshold makes it flicker at the edge, so use two. Time in a state lets you add delays and cooldowns. Deciding on a 0.1 s timer is cheaper than deciding every frame.

Show: run the arena with F3 on, so the learner sees the state label and the 8 m ring. Compare the flicker with one threshold against the fix with two.

Try: the learner opens the starter, runs the check, reads the failure message, edits decide() in zombie_fsm.gd, and re-runs until it passes. They compare their result with the solution.

---

## 1. Explain: what is a state machine?

A zombie in a game does a few different *kinds* of thing: it stands about, it notices you, it chases you, it swings at you, it dies. Written as one long `if`/`else` in `_physics_process`, those kinds blur together and every new behaviour breaks an old one.

A **finite state machine (FSM)** names them. The zombie is always in exactly one **state**:

| State | What the zombie does |
|---|---|
| `IDLE` | stands still; has not noticed you |
| `ALERT` | has just noticed you; a short pause (this is where a growl or a head-turn would go) |
| `CHASE` | walks towards you |
| `ATTACK` | close enough to swing |
| `DEAD` | does nothing, ever again |

and a list of **transitions**: *from* a state, *when* a condition is true, go *to* another state.

| From | When | To |
|---|---|---|
| any | the zombie is not alive | `DEAD` |
| `IDLE` | distance ≤ `NOTICE_RANGE` (8 m) | `ALERT` |
| `ALERT` | distance > `LOSE_RANGE` (12 m) | `IDLE` |
| `ALERT` | otherwise, after `ALERT_TIME` (0.5 s) in `ALERT` | `CHASE` |
| `CHASE` | distance > `LOSE_RANGE` | `IDLE` |
| `CHASE` | otherwise, distance ≤ `ATTACK_RANGE` (1.5 m) | `ATTACK` |
| `ATTACK` | distance > `ATTACK_RANGE` | `CHASE` |

That table *is* the zombie's brain. In code it becomes one function:

```gdscript
static func decide(state: State, ctx: Dictionary) -> State:
    # look at `state` and the facts in `ctx`; return the state to be in now
```

`decide()` only reads. It does not move the zombie or play a sound. A separate script (`agent.gd`) calls it, switches state when the answer differs, and does the moving. Keeping "deciding" apart from "doing" is what makes an FSM easy to test: the checks in this tutorial watch which state the zombie is in, not how its legs move.

Godot has no FSM node for game logic. (`AnimationTree` has a state machine, but it blends animations; it does not decide anything.) You write the FSM yourself, and it is about forty lines.

### The decision tick

`agent.gd` does **not** call `decide()` every frame. It adds up physics time and decides once every `DECISION_INTERVAL` = **0.1 s**: at 60 physics ticks per second, that is every sixth tick. Movement still runs every tick, so the zombie walks smoothly; only the *choice* of what to do is made ten times a second.

```gdscript
func _physics_process(delta: float) -> void:
    time_in_state += delta
    since_attack += delta
    _acc += delta
    if _acc >= Fsm.DECISION_INTERVAL - Fsm.EPS:
        _acc -= Fsm.DECISION_INTERVAL
        _decide()
    # ...movement every tick...
```

Why `_physics_process` and not `_process`? Physics ticks come at a fixed rate (60 per second here) whatever the frame rate is, so a zombie decides at the same moments on a fast and a slow machine. In the full game the same FSM was tested at 30, 60 and 144 frames per second and made the same decisions on the same physics ticks.

Why not every tick? Because a human cannot react faster than about a tenth of a second either, and because deciding costs CPU (see section 5). Ten times a second is plenty for a zombie.

### Hysteresis: why two distances?

Suppose the zombie noticed you at 8 m and forgot you at more than 8 m. Stand at exactly 8 m and shuffle: 7.9, 8.1, 7.9, 8.1… The zombie would switch `IDLE → ALERT → IDLE → ALERT` every decision. On screen its label strobes; in a full game it would twitch between standing and walking. That is **flicker**, and it is the single most common state-machine bug.

The fix is **hysteresis**: two thresholds. Notice at 8 m, forget only beyond 12 m. Between 8 and 12 m nothing changes, whichever state you are in. A thermostat does the same thing (heat on below 19 °C, off above 21 °C).

### Time in a state

Some transitions are about *time*, not distance. `ALERT` should last half a second before the chase starts, so the player sees the zombie notice them. The agent keeps `time_in_state` (seconds since the last state change, reset on every change); `decide()` compares it with `ALERT_TIME`.

Some *actions* need rate-limiting too. While in `ATTACK`, the zombie should not swing on every decision tick (that would be ten swings a second). The agent keeps `since_attack` (seconds since the last swing) and asks a second small function, `should_swing()`, on every decision tick. A swing is an **action**, not a state: the zombie stays in `ATTACK` between swings and swings again only when `since_attack` reaches `ATTACK_COOLDOWN` (1.0 s).

---

## 2. Show: watch the finished version

1. Open Godot 4.7.2, choose **Import**, and pick `teach/solution/project.godot`.
2. Press **F5**. `arena_open.tscn` runs: a green capsule (the zombie), a blue capsule (you), a grey ring around the zombie at 8 m, and a label over its head saying `IDLE`.
3. Walk in with **WASD**. When you cross the ring the label turns yellow (`ALERT`); half a second later it turns red (`CHASE`) and the zombie walks at you. Stand next to it: `ATTACK`.
4. Walk away. Between 8 and 12 m nothing changes. Past 12 m it turns grey again: `IDLE`.
5. Press **F4** to let the blue capsule wander on its own (a seeded random walk: the same every run). Press **F3** to hide and show the labels and ring.
6. Open `arena_wall.tscn` (FileSystem dock, double-click, then F6). There is a wall between the two. Walk up to the wall: the zombie still notices you at 8 m, through the wall, because the rule is about **distance, not sight**; and when it chases it walks straight into the wall, because `agent.gd` walks in a straight line. A real game adds a line-of-sight test and pathfinding (the full game, DERELICT, uses Godot's `NavigationAgent3D` for the walking; the FSM only decides *whether* to walk). That is your extension at the end.

Now read `teach/solution/scripts/zombie_fsm.gd`. Every line of `decide()` is one row of the table in section 1.

### The same FSM in a real game

The game this tutorial comes from, DERELICT (in `godot/` at the root of this repository), uses the same five states in `godot/game3d/zombie_fsm.gd`. Two differences are worth noticing, because they are the kind of thing you only find by testing:

- **Wave zombies never lose interest.** The game spawns waves 9 to 26 m from the player. With the 12 m "lose interest" rule they would stand there `IDLE`. So only the *sentry* zombies (an ambush squad that waits behind a door) use `LOSE_RANGE`; wave zombies get no limit. The rule became a value passed in the context (`lose_range`), not a constant.
- **The attack is the game's own swing** (wind up, strike, recover), so its cooldown is the game's swing time, not 1.0 s.

Run the game, press **F3**, and every zombie shows its state.

---

## 3. Try: the exercises

Open `teach/starter/project.godot` in Godot. The only file you edit is **`scripts/zombie_fsm.gd`**. As given, `decide()` runs but always returns the state it was given, so the zombie never changes state and every check fails. Do the exercises **in order, in that one file**: Exercises 2 and 3 first wake the zombie with your Exercise 1 code.

### How to run a check

From the repository root in a terminal (Git Bash on Windows):

```bash
GODOT_PROJECT=teach/starter bash scripts/run-test.sh ex1_notice.gd 60
```

Without the repository's script, the same thing directly:

```bash
godot --headless --fixed-fps 60 --path teach/starter --script res://tests/ex1_notice.gd
```

A check prints `ok:` lines as it goes and ends with either `ALL CHECKS PASSED` (exit code 0) or **one** line starting `ASSERTION FAILED:` that says what the zombie did and what to look at (exit code 1). A failed check means *your transition is wrong*, not that the project is broken. If you ever see `SCRIPT ERROR` instead, that is a typo or a type error in your code: Godot prints the file and line.

### Exercise 1: notice the player (O1)

In `decide()`, under `State.IDLE`, return `State.ALERT` when the player is within `NOTICE_RANGE`.

Things to get right:
- *Within* 8 m includes exactly 8 m. The check stands the player at 10 m, then 8.01 m (must stay `IDLE`), then exactly 8.0 m (must become `ALERT` within one decision tick).
- `distance` is already a distance in metres. Do not square it.
- `decide()` should **return** the new state. (Writing `state = State.ALERT` instead happens to work here only because the stub ends with `return state`; in most code it would not.)

Run `ex1_notice.gd`. It runs twice: in the open arena and with the wall.

### Exercise 2: don't flicker (O2)

Under `State.ALERT` and `State.CHASE`, return `State.IDLE` when the player is beyond **`LOSE_RANGE`**.

Before you write it, try the wrong version on purpose: use `NOTICE_RANGE` for "lose interest" as well, run the starter's arena (F5), and pace back and forth across the ring with the labels on. Then run `ex2_hysteresis.gd`; it walks the player 7.5 ↔ 8.5 m four times and allows at most 2 state changes. Then fix it with `LOSE_RANGE`.

### Exercise 3: time in a state (O3)

1. Under `State.ALERT` (after the `LOSE_RANGE` test), return `State.CHASE` once `ctx.time_in_state` has reached `ALERT_TIME`.
2. Under `State.CHASE`, return `State.ATTACK` when `distance <= ATTACK_RANGE`; under `State.ATTACK`, return `State.CHASE` when `distance > ATTACK_RANGE`.
3. In `should_swing()`: as given it swings on every decision tick in `ATTACK`. Make it swing only when `ctx.since_attack` has reached `ATTACK_COOLDOWN`.

Timers add up 1/60 s steps, and thirty of those can come to 0.49999 s rather than 0.5. Compare with `>= ALERT_TIME - EPS` (the constant `EPS` is there for this) or you may wait one extra tick.

Run `ex3_timers.gd`: `ALERT` must last 0.5 s (± one tick), and over 5 s next to the player the zombie must swing 4 or 5 times, never less than 1.0 s apart.

When all three pass, compare your file with `teach/solution/scripts/zombie_fsm.gd`.

---

## 4. Debugging with the view on

The checks count; the debug view shows. A count can come out right while the label strobes between two colours for a tick at a time. When a check fails, run the arena (F5), press F3 if the labels are hidden, and reproduce what the check did: stand at the distance it names and watch the label. `teach/DEBUGGING.md` lists real failures met while building this tutorial and the exact messages the checks print for common wrong answers.

## 5. What does deciding cost? (O4)

A decision here is a handful of comparisons. In the full game it was measured (headless, 60 fps, 30 zombies, three fresh runs; `docs/evidence/a9/cost.md`):

- one decision, including gathering the facts and applying the answer: about **2 µs**;
- the bare `decide()` function: about **0.56 µs**;
- one decision every six physics ticks, so per zombie per frame: about **0.00033 ms**, against a budget of 0.02 ms.

For comparison, one whole chasing zombie (pathfinding, physics, movement and the FSM together) cost about 0.026 ms per frame. The decisions are about one percent of that. So why bother with a decision tick at all? Because the facts a real game decides on are rarely this cheap: a line-of-sight raycast, a path query or a "can anyone hear me" search costs far more than a comparison, and those are exactly the things that move into `decide()` as the AI grows. Deciding ten times a second instead of sixty divides that cost by six, and no player can tell the difference.

The price of the tick is **latency**: a zombie can notice you up to 0.1 s after you cross its ring. The checks allow exactly that ("within one decision tick").

## 6. Your turn

Pick one, in your copy of the solution:

1. **Sight, not distance.** In `arena_wall.tscn` the zombie notices you through the wall. Add a fact to the context in `agent.gd` (`ctx.can_see`, from a `PhysicsRayQueryParameters3D` ray from the zombie's head to the player's) and use it in the `IDLE` rule. (The `arena_wall` part of `ex1_notice.gd` will then fail by design: change that check to expect `IDLE` behind the wall.)
2. **Search.** Add a sixth state, `SEARCH`: when a chasing zombie loses you, it walks to where it last saw you for 3 s before going `IDLE`. Add a row to the table first, then the code.
3. **Measure your own tick.** Change `DECISION_INTERVAL` to 0.5 s and play. At what interval does the zombie start to feel slow?
