extends "res://tests/check_base.gd"
## Exercise 2 (objective O2): don't flicker.
## An awake (ALERT or CHASE) zombie goes back to IDLE only beyond
## LOSE_RANGE (12 m), not as soon as the player steps past NOTICE_RANGE.
## Needs Exercise 1 (the zombie has to wake up first).
##
##   GODOT_PROJECT=teach/starter bash scripts/run-test.sh ex2_hysteresis.gd 60
##
## Wake the zombie at 7.5 m; walk the player 7.5 <-> 8.5 m four times (at
## most 2 state changes); stand at 10 m for 2 s (no IDLE); walk out to 13 m
## (IDLE within one decision tick of passing 12 m). Written by Claude Code.


func run_check() -> void:
	await load_arena("res://arena_open.tscn")
	await put_player(10.0)
	await wait_s(1.0)
	if not expect(zombie.state == Fsm.State.IDLE, "The zombie is %s with the player 10.0 m away; it should still be IDLE (Exercise 1: NOTICE_RANGE is 8 m)." % name_of(zombie.state)):
		return
	await walk_player(7.5)
	await wait_s(0.2)
	if not expect(zombie.state != Fsm.State.IDLE, "IDLE → ALERT never happened with the player 7.5 m away, so there is nothing to keep awake yet. Do Exercise 1 first (run ex1_notice.gd)."):
		return
	note("awake (%s) at 7.5 m" % name_of(zombie.state))

	# Pace back and forth across NOTICE_RANGE.
	var f := phys
	for i in 4:
		await walk_player(8.5, 2.0)
		await walk_player(7.5, 2.0)
	var ch := changes_since(f)
	if not expect(ch.size() <= 2, "The zombie changed state %d times while the player moved between 7.5 m and 8.5 m. A single threshold flickers; give 'lose interest' a larger distance than 'notice'." % ch.size()):
		return
	note("%d state change(s) while the player paced 7.5 ↔ 8.5 m (at most 2)" % ch.size())

	# Stand between the two thresholds.
	await walk_player(10.0)
	f = phys
	await wait_s(2.0)
	for t in changes_since(f):
		if not expect(t.to != Fsm.State.IDLE, "The zombie went back to IDLE with the player %.1f m away. An awake zombie should keep its interest until the player is beyond LOSE_RANGE (12 m)." % t.d):
			return
	if not expect(zombie.state != Fsm.State.IDLE, "The zombie is IDLE with the player 10.0 m away; between 8 m and 12 m nothing should change."):
		return
	note("still %s after 2 s at 10 m" % name_of(zombie.state))

	# Walk out past LOSE_RANGE.
	f = phys
	var crossed := -1
	player.speed = 4.0
	player.walk_to(zombie.global_position + Vector3(0, 0, 13.0))
	var n := 0
	while n < roundi(3.0 / pdt):
		await ticks(1)
		n += 1
		if crossed < 0 and dist() > Fsm.LOSE_RANGE:
			crossed = phys
		if zombie.state == Fsm.State.IDLE:
			break
	var idle := changes_since(f).filter(func(t: Dictionary) -> bool: return t.to == Fsm.State.IDLE)
	if not expect(not idle.is_empty(), "The player stood 13.0 m away and the zombie stayed %s. Beyond LOSE_RANGE (12 m) an ALERT or CHASE zombie should go back to IDLE." % name_of(zombie.state)):
		return
	var t: Dictionary = idle[0]
	if not expect(t.d > Fsm.LOSE_RANGE, "The zombie went back to IDLE at %.2f m, before the player passed LOSE_RANGE (12 m)." % t.d):
		return
	var lag: int = t.frame - crossed
	if not expect(lag <= tick + 1, "IDLE came %d physics ticks after the player passed 12 m; it should come within one decision tick (%d ticks)." % [lag, tick]):
		return
	note("back to IDLE %d tick(s) after the player passed 12 m (at %.2f m)" % [lag, t.d])
