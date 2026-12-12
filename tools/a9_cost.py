"""A9 cost runner (Claude Code). Runs godot/tests/cost_fsm.gd once per case
per repeat, each in a fresh headless process with --fixed-fps 60, one at a
time, and writes docs/evidence/a9/cost.md plus the raw logs.

    python -I tools/a9_cost.py            # from the repository root
"""
import json
import os
import pathlib
import statistics
import subprocess
import datetime

ROOT = pathlib.Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", r"C:\Users\sarth\GotDot\Godot_v4.7.2-stable_win64.exe")
OUT = ROOT / "docs" / "evidence" / "a9"
CASES = ["empty", "game0", "game30_idle", "game30_chase", "decide"]
REPEATS = 3
BUDGET_MS = 0.02
N = 30


def run(case: str, rep: int) -> dict:
    cmd = [GODOT, "--headless", "--fixed-fps", "60", "--path", str(ROOT / "godot"),
           "--script", "res://tests/cost_fsm.gd", "--", f"--case={case}"]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    log = p.stdout + p.stderr
    (OUT / "cost_logs").mkdir(parents=True, exist_ok=True)
    (OUT / "cost_logs" / f"{case}_r{rep}.log").write_text(log, encoding="utf-8")
    if "SCRIPT ERROR" in log:
        raise SystemExit(f"{case} r{rep}: SCRIPT ERROR\n{log[-2000:]}")
    for line in log.splitlines():
        if line.startswith("RESULT "):
            return json.loads(line[7:])
    raise SystemExit(f"{case} r{rep}: no RESULT line\n{log[-2000:]}")


def main() -> None:
    res = {c: [] for c in CASES}
    for rep in range(1, REPEATS + 1):
        for c in CASES:
            r = run(c, rep)
            res[c].append(r)
            print(c, rep, json.dumps(r))

    def fm(c):
        return [r["frame"]["mean"] for r in res[c]]

    lines = []
    lines.append("# A9 cost: the zombie FSM decision layer")
    lines.append("")
    lines.append(f"Measured by Claude Code on {datetime.date.today().isoformat()} with `python -I tools/a9_cost.py` "
                 "(script `godot/tests/cost_fsm.gd`). Headless (dummy renderer), `--fixed-fps 60`, debug view off, "
                 "every case in its own fresh process, three repeats, cases run one at a time. "
                 "Frame CPU is the A6 method: wall time between consecutive frames, read first in each frame, "
                 "60 warm-up frames then 300 timed frames. Raw logs: `docs/evidence/a9/cost_logs/`.")
    lines.append("")
    lines.append("**Budget (brief):** at most 0.02 ms of CPU for the FSM decision layer per zombie per frame, at 30 zombies, 60 fps.")
    lines.append("")
    lines.append("## Frame CPU (ms), mean of 300 frames, per repeat")
    lines.append("")
    lines.append("| Case | r1 | r2 | r3 | mean of repeats | sd within r1 |")
    lines.append("|---|---|---|---|---|---|")
    for c in CASES[:-1]:
        v = fm(c)
        lines.append(f"| {c} | " + " | ".join(f"{x:.4f}" for x in v) + f" | {statistics.mean(v):.4f} | {res[c][0]['frame']['sd']:.4f} |")
    lines.append("")
    e, g0, gi, gc = (statistics.mean(fm(c)) for c in ["empty", "game0", "game30_idle", "game30_chase"])
    dpf = statistics.mean(r["decisions_per_frame"] for r in res["game30_idle"])
    lines.append(f"- Control: the empty scene is {e:.4f} ms, the game without zombies {g0:.4f} ms, so the script measures the game, not itself.")
    lines.append(f"- 30 idle sentries (deciding, not moving): {gi - g0:+.4f} ms over the game without zombies, "
                 f"{(gi - g0) / N:+.5f} ms per zombie. Decisions per frame measured: {dpf:.2f} for 30 zombies "
                 f"(expected 30 / 6 = 5.00).")
    lines.append(f"- 30 chasing zombies (navigation, movement, swings and the FSM together): {gc - g0:+.4f} ms, "
                 f"{(gc - g0) / N:+.5f} ms per zombie. States at the end: "
                 + "; ".join(json.dumps(r.get("states", {})) for r in res["game30_chase"]) + ".")
    lines.append("- These frame differences are upper bounds on the decision layer and include run-to-run drift "
                 "(compare the three repeats of one case).")
    lines.append("")
    lines.append("## The decision layer alone")
    lines.append("")
    us = [r["us_per_decide_call"] for r in res["decide"]]
    pure = [r["us_per_pure_decide"] for r in res["decide"]]
    lines.append("| Repeat | `_decide()` on a real zombie (µs per call, 60 000 calls) | `ZombieFsm.decide()` alone (µs per call) | zombies still IDLE |")
    lines.append("|---|---|---|---|")
    for i, r in enumerate(res["decide"], 1):
        lines.append(f"| r{i} | {r['us_per_decide_call']:.3f} | {r['us_per_pure_decide']:.3f} | {r['still_idle']} |")
    per_frame_ms = statistics.mean(us) / 6.0 / 1000.0
    worst_ms = max(us) / 1000.0
    lines.append("")
    lines.append(f"Per zombie per frame at 60 fps: one decision every 6 physics ticks, so {statistics.mean(us):.3f} µs / 6 = "
                 f"**{per_frame_ms:.5f} ms** on average. Even if every zombie decided on every frame it would be {worst_ms:.5f} ms "
                 f"(the worst repeat). At 30 zombies: {per_frame_ms * N:.4f} ms per frame on average.")
    verdict = "WITHIN" if per_frame_ms <= BUDGET_MS else "OVER"
    lines.append("")
    lines.append(f"**Verdict: {verdict} budget** ({per_frame_ms:.5f} ms per zombie per frame against 0.02 ms). "
                 "The measured path is IDLE (context gather, `decide()`, `_apply()` with no change); a transition adds an "
                 "entry action (a swing start plays a sound and two tweens), which happens a few times per zombie per "
                 "encounter, not every tick.")
    lines.append("")
    lines.append("Limits: headless timings on the student's laptop with other applications open; the dummy renderer; "
                 "`Time.get_ticks_usec()` resolution is 1 µs, so the per-call figures come from 60 000-call totals.")
    (OUT / "cost.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
