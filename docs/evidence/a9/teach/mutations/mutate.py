import sys, pathlib
M = pathlib.Path(sys.argv[1])
muts = {
 "m2_one_threshold": [("\t\tState.ALERT:\n\t\t\t# Exercise 2: lose interest only well beyond the notice range.\n\t\t\tif distance > LOSE_RANGE:",
                       "\t\tState.ALERT:\n\t\t\t# Exercise 2: lose interest only well beyond the notice range.\n\t\t\tif distance > NOTICE_RANGE:"),
                      ("\t\t\tif distance > LOSE_RANGE: # Exercise 2", "\t\t\tif distance > NOTICE_RANGE: # Exercise 2")],
 "m4_assign_not_return": [("\t\t\tif distance <= NOTICE_RANGE:\n\t\t\t\treturn State.ALERT", "\t\t\tif distance <= NOTICE_RANGE:\n\t\t\t\tstate = State.ALERT")],
 "m5_squared": [("\t\t\tif distance <= NOTICE_RANGE:\n\t\t\t\treturn State.ALERT", "\t\t\tif distance * distance <= NOTICE_RANGE:\n\t\t\t\treturn State.ALERT")],
}
for d, reps in muts.items():
    p = M / d / "scripts" / "zombie_fsm.gd"
    s = p.read_text(encoding="utf-8").replace("\r\n", "\n")
    for a, b in reps:
        assert s.count(a) == 1, (d, a)
        s = s.replace(a, b)
    p.write_text(s, encoding="utf-8", newline="\n")
    print("mutated", d)
