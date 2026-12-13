extends RefCounted
## The zombie's brain: a finite state machine. THIS IS THE FILE YOU EDIT.
##
## Once per decision tick (every DECISION_INTERVAL seconds of physics time)
## agent.gd builds a small "context" Dictionary and calls decide() with the
## zombie's current state. decide() answers with the state the zombie should
## be in now. It only reads; agent.gd does the switching, the moving and
## the swinging.
##
## The context (all read-only):
##   alive          bool   the zombie has health left
##   distance       float  metres to the player, flat on the floor
##   time_in_state  float  seconds since the zombie entered `state`
##   since_attack   float  seconds since its last swing (large at the start)
##
## Exercises (in order, in this one file; run each check after each one):
##   1  IDLE -> ALERT when the player is within NOTICE_RANGE.   ex1_notice.gd
##   2  back to IDLE only beyond LOSE_RANGE (hysteresis).       ex2_hysteresis.gd
##   3  ALERT -> CHASE after ALERT_TIME; CHASE <-> ATTACK by
##      ATTACK_RANGE; swing at most once per ATTACK_COOLDOWN.   ex3_timers.gd
##
## STARTER version (teach/starter). decide() runs but never changes the
## state, so every check fails until you write the transitions.
## Written by Claude Code.

enum State { IDLE, ALERT, CHASE, ATTACK, DEAD }

const NAMES: Array[String] = ["IDLE", "ALERT", "CHASE", "ATTACK", "DEAD"]

const DECISION_INTERVAL := 0.1 # seconds between decisions
const NOTICE_RANGE := 8.0      # metres: an IDLE zombie notices the player
const LOSE_RANGE := 12.0       # metres: an awake zombie loses interest
const ALERT_TIME := 0.5        # seconds spent ALERT before chasing
const ATTACK_RANGE := 1.5      # metres: close enough to swing
const ATTACK_COOLDOWN := 1.0   # seconds: at least this long between swings
## Timers add up 1/60 s steps, so 30 of them can come to 0.49999 s.
const EPS := 0.001


## Which state should the zombie be in now?
static func decide(state: State, ctx: Dictionary) -> State:
	var distance: float = ctx.distance
	match state:
		State.IDLE:
			# Exercise 1: when should an IDLE zombie notice the player?
			pass
		State.ALERT:
			# Exercise 2: when should an ALERT zombie lose interest?
			# Exercise 3: when should it stop being alarmed and give chase?
			pass
		State.CHASE:
			# Exercise 2: when should a chasing zombie give up?
			# Exercise 3: when is it close enough to attack?
			pass
		State.ATTACK:
			# Exercise 3: when should it go back to chasing?
			pass
	return state


## Exercise 3: should the zombie swing on this decision tick? Called by
## agent.gd right after decide(), with the new state. As written, it swings
## on every tick it is in ATTACK.
static func should_swing(state: State, ctx: Dictionary) -> bool:
	return state == State.ATTACK


static func name_of(state: int) -> String:
	return NAMES[state] if state >= 0 and state < NAMES.size() else "?"
