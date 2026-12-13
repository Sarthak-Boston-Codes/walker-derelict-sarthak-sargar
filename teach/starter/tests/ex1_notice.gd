extends "res://tests/check_base.gd"
## Exercise 1 (objective O1): notice the player.
## IDLE -> ALERT when distance <= NOTICE_RANGE (8 m), and not before.
##
##   GODOT_PROJECT=teach/starter bash scripts/run-test.sh ex1_notice.gd 60
##
## In both arenas (open, and with a wall in between: the rule is about
## distance, not sight): IDLE with the player at 10 m for 1 s and at 8.01 m
## for 1 s; ALERT within one decision tick of the player standing exactly
## 8.0 m away. Written by Claude Code.


func run_check() -> void:
	for path in ["res://arena_open.tscn", "res://arena_wall.tscn"]:
		await load_arena(path)
		print("-- %s --" % path.get_file())
		if not await _notice():
			return


func _notice() -> bool:
	if not expect(zombie.state == Fsm.State.IDLE, "The zombie starts %s; it should start IDLE." % name_of(zombie.state)):
		return false
	for d in [10.0, 8.01]:
		await put_player(d)
		var f := phys
		await wait_s(1.0)
		var ch := changes_since(f)
		if not expect(ch.is_empty(), "The zombie left IDLE (to %s) with the player standing %.2f m away. NOTICE_RANGE is 8.0 m: it should notice only at 8.0 m or closer." % [name_of(ch[0].to) if not ch.is_empty() else "", d]):
			return false
		note("IDLE for 1 s with the player at %.2f m" % d)
	await put_player(8.0)
	var f8 := phys
	print("  player now %.4f m away (NOTICE_RANGE %.1f m)" % [dist(), Fsm.NOTICE_RANGE])
	await ticks(tick + 1)
	var ch8 := changes_since(f8)
	if ch8.is_empty():
		# Not at exactly 8.0 m. Does it notice closer in?
		await put_player(6.0)
		var f6 := phys
		await ticks(30 * tick)
		var ch6 := changes_since(f6)
		if not ch6.is_empty():
			expect(false, "The zombie stayed IDLE with the player exactly 8.0 m away (NOTICE_RANGE) and noticed only at 6.0 m. 'Within NOTICE_RANGE' includes 8.0 m itself: compare with <=, not <.")
			return false
		expect(false, "IDLE → ALERT never happened: the player stood 6.0 m away for 30 ticks and the zombie stayed IDLE. Check how `decide()` compares `distance` with `NOTICE_RANGE`, and whether it returns a new state or just the current one.")
		return false
	var t: Dictionary = ch8[0]
	if not expect(t.to == Fsm.State.ALERT, "IDLE went straight to %s. The first step after noticing is ALERT (the chase comes later, in Exercise 3)." % name_of(t.to)):
		return false
	var lag: int = t.frame - f8
	if not expect(lag <= tick + 1, "ALERT came %d physics ticks after the player reached 8.0 m; it should come within one decision tick (%d ticks)." % [lag, tick]):
		return false
	note("IDLE → ALERT %d tick(s) after the player reached 8.0 m (at most %d)" % [lag, tick])
	return true
