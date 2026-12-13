extends RefCounted
## A9: the zombie's decision layer, a finite state machine (CHANGE-BRIEF.md,
## "The rules"). Pure: `decide()` reads a context and returns the next state;
## it never writes anything. `zombie.gd` calls it once per decision tick
## (DECISION_INTERVAL, accumulated in `_physics_process`) and is the only
## writer of the zombie's `state`.
##
## Context keys read by decide():
##   alive          the zombie has hp left
##   player_alive   the player is alive (a dead player freezes decisions)
##   distance       horizontal distance to the player, metres
##   lose_range     beyond this the zombie loses interest: LOSE_RANGE for a
##                  sentry, INF for a wave zombie (waves hunt the player
##                  across the map, as before A9; brief revision, Phase 5)
##   time_in_state  seconds since the zombie entered its current state
##   attack_range   the zombie type's reach (game value, brief revision)
##   can_swing      not staggered by a hit
##   swing_done     the current swing (wind-up, strike, recover) has ended,
##                  i.e. the attack cooldown has elapsed

enum State { IDLE, ALERT, CHASE, ATTACK, DEAD }

const NAMES: Array[String] = ["IDLE", "ALERT", "CHASE", "ATTACK", "DEAD"]
const DECISION_INTERVAL := 0.1
const NOTICE_RANGE := 8.0
const LOSE_RANGE := 12.0
const ALERT_TIME := 0.5
## Float slack for timers accumulated from physics deltas (30 x 1/60 may
## sum to 0.49999 s).
const EPS := 0.001


static func decide(state: State, ctx: Dictionary) -> State:
	if not ctx.alive or state == State.DEAD:
		return State.DEAD
	if not ctx.player_alive:
		return state
	var d: float = ctx.distance
	match state:
		State.IDLE:
			if d <= NOTICE_RANGE:
				return State.ALERT
		State.ALERT:
			if d > ctx.lose_range:
				return State.IDLE
			if ctx.time_in_state >= ALERT_TIME - EPS:
				return State.CHASE
		State.CHASE:
			if d > ctx.lose_range:
				return State.IDLE
			if d <= ctx.attack_range and ctx.can_swing:
				return State.ATTACK
		State.ATTACK:
			if not ctx.swing_done:
				return State.ATTACK # a swing commits until its cooldown ends
			if d <= ctx.attack_range and ctx.can_swing:
				return State.ATTACK # a new swing
			return State.CHASE
	return state


static func name_of(state: int) -> String:
	return NAMES[state] if state >= 0 and state < NAMES.size() else "?"
