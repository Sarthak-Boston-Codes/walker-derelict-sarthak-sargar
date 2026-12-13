extends "res://tests/check_base.gd"
## Exercise 3 (objective O3): time in a state.
## ALERT lasts ALERT_TIME (0.5 s) and then becomes CHASE; CHASE becomes
## ATTACK within ATTACK_RANGE (1.5 m) and ATTACK goes back to CHASE outside
## it; should_swing() swings at most once per ATTACK_COOLDOWN (1.0 s).
## Needs Exercise 1 (the zombie has to wake up first).
##
##   GODOT_PROJECT=teach/starter bash scripts/run-test.sh ex3_timers.gd 60
##
## Written by Claude Code.


func run_check() -> void:
	await load_arena("res://arena_open.tscn")
	await put_player(10.0)
	await wait_s(0.5)
	await walk_player(7.0)
	await wait_s(0.15)
	var woke := trans.filter(func(t: Dictionary) -> bool: return t.from == Fsm.State.IDLE)
	if not expect(not woke.is_empty() and woke[0].to == Fsm.State.ALERT, "IDLE → ALERT never happened with the player 7.0 m away, so there is no ALERT to time. Do Exercise 1 first (run ex1_notice.gd)."):
		return
	var f_alert: int = woke[0].frame

	# ALERT -> CHASE after ALERT_TIME.
	var n := 0
	while zombie.state == Fsm.State.ALERT and n < roundi(3.0 / pdt):
		await ticks(1)
		n += 1
	if not expect(zombie.state != Fsm.State.ALERT, "ALERT never ended: the zombie has been ALERT for over 3 s. After ALERT_TIME (0.5 s) in ALERT it should move to CHASE: compare `time_in_state` with ALERT_TIME."):
		return
	var t: Dictionary = trans[-1]
	if not expect(t.from == Fsm.State.ALERT and t.to == Fsm.State.CHASE, "ALERT went to %s; with the player 7.0 m away it should go to CHASE." % name_of(t.to)):
		return
	var lasted: float = (t.frame - f_alert) * pdt
	if not expect(lasted >= Fsm.ALERT_TIME - 0.001 and lasted <= Fsm.ALERT_TIME + tick * pdt + 0.001,
			"ALERT lasted %.2f s; it should last ALERT_TIME (%.1f s), give or take one decision tick (%.1f s). Compare `time_in_state` with ALERT_TIME, and check that you do not count the time somewhere else." % [lasted, Fsm.ALERT_TIME, Fsm.DECISION_INTERVAL]):
		return
	note("ALERT lasted %.2f s, then CHASE" % lasted)

	# CHASE -> ATTACK next to the player, then swings.
	await put_player(1.0)
	var f := phys
	n = 0
	while zombie.state != Fsm.State.ATTACK and n < 3 * tick:
		await ticks(1)
		n += 1
	if not expect(zombie.state == Fsm.State.ATTACK, "The player stood 1.0 m away (inside ATTACK_RANGE, 1.5 m) and the zombie stayed %s. From CHASE, go to ATTACK when distance <= ATTACK_RANGE." % name_of(zombie.state)):
		return
	var f_attack: int = trans[-1].frame
	note("CHASE → ATTACK at 1.0 m")
	await ticks(roundi(5.0 / pdt) - (phys - f_attack))
	var window := swings.filter(func(s: int) -> bool: return s >= f_attack and s < f_attack + roundi(5.0 / pdt))
	if not expect(window.size() <= 5, "The zombie swung %d times in 5 s. Swings should be at least ATTACK_COOLDOWN (1.0 s) apart: compare `since_attack` with ATTACK_COOLDOWN in `should_swing()` before swinging." % window.size()):
		return
	if not expect(window.size() >= 1, "The zombie stood in ATTACK for 5 s and never swung: `should_swing()` should return true in ATTACK once `since_attack` reaches ATTACK_COOLDOWN."):
		return
	var gaps: Array[float] = []
	for i in range(1, window.size()):
		gaps.append((window[i] - window[i - 1]) * pdt)
	for g in gaps:
		if not expect(g >= Fsm.ATTACK_COOLDOWN - 0.001, "Two swings came %.2f s apart; they should be at least ATTACK_COOLDOWN (%.1f s) apart. Compare `since_attack` with ATTACK_COOLDOWN in `should_swing()`." % [g, Fsm.ATTACK_COOLDOWN]):
			return
	if not expect(window.size() >= 4, "The zombie swung only %d times in 5 s at 1.0 m. With ATTACK_COOLDOWN 1.0 s it should swing 4 or 5 times: swing as soon as `since_attack` reaches ATTACK_COOLDOWN (>=), and swing on the first tick in ATTACK." % window.size()):
		return
	note("%d swings in 5 s, gaps %s s" % [window.size(), gaps.map(func(g: float) -> String: return "%.2f" % g)])

	# ATTACK -> CHASE when the player steps out of reach.
	await put_player(3.0)
	f = phys
	await ticks(tick + 1)
	if not expect(zombie.state == Fsm.State.CHASE, "The player stepped 3.0 m away and the zombie stayed %s. Leave ATTACK for CHASE when distance > ATTACK_RANGE (1.5 m)." % name_of(zombie.state)):
		return
	note("ATTACK → CHASE at 3.0 m")
