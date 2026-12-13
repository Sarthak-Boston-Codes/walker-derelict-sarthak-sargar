"""Write beat_sheet.json for the A9 tutorial film (Claude Code). Narration is
neutral (no presenter persona, no instructor name). Run before Kokoro."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent

B = [
    ("B01", "walker opening", "STILL", "constructed on screen",
     "This is a tutorial on one game-AI technique: a finite state machine. It is built into the zombies of DERELICT, a top-down zombie shooter in Godot four point seven, and taught in two small Godot projects with checks you can run."),
    ("B02", "verdict", "STILL", "constructed on screen",
     "The verdict first. The state machine runs in the game, the rules are tested through real input at thirty, sixty and a hundred and forty four frames a second, and every earlier test still passes. The starter project fails all three exercise checks with a clear message, and the solution passes them. What is not done yet: no learner has tried the tutorial, so how well it teaches is predicted, not measured."),
    ("B03", "explain: states", "STILL", "constructed on screen",
     "Explain. A zombie does a few kinds of thing: it stands about, it notices you, it chases, it swings, it dies. A state machine names them. The zombie is always in exactly one state: idle, alert, chase, attack, or dead. Then a table of transitions: from this state, when this is true, go to that one. Idle becomes alert within eight metres. Alert becomes chase after half a second. Chase becomes attack in reach. That table is the whole brain, and in code it is one function, decide, that reads the facts and returns the next state. It never moves anything."),
    ("B04", "explain: decision tick", "STILL", "constructed on screen",
     "Decide does not run every frame. The zombie adds up physics time, and once every tenth of a second it decides. At sixty physics ticks a second that is every sixth tick. Movement still runs every tick, so the walk stays smooth; only the choice is made ten times a second. It lives in physics process, which runs at a fixed rate, so a fast machine and a slow one decide on the same ticks."),
    ("B05", "explain: hysteresis", "STILL", "constructed on screen",
     "The most common state machine bug is flicker. If a zombie notices you at eight metres and forgets you past eight metres, standing on the line flips it every tick. The fix is hysteresis: two thresholds. Notice at eight, forget only beyond twelve. Between them, nothing changes."),
    ("B06", "show: flicker", "VIDEO", "scripted capture",
     "Show. On the left, a copy with one threshold, the player pacing between seven and a half and eight and a half metres. The label flips between idle and alert, ten changes. On the right, the finished version: it notices once, then chases, and stays awake."),
    ("B07", "explain: time", "STILL", "constructed on screen",
     "Some rules are about time. The agent keeps time in state, reset on every change, and decide compares it with the alert time. Actions need limits too. A swing is an action, not a state: the zombie stays in attack, and a second small function, should swing, allows a swing only once a full second has passed since the last one."),
    ("B08", "show: arena", "VIDEO", "scripted capture",
     "Here is the teaching arena from the solution project. The player wanders on a seeded random walk, the same every run. Grey is idle, with the notice ring around it. Yellow is alert. Red is chase and attack. F three hides and shows the view."),
    ("B09", "show: wall", "VIDEO", "scripted capture",
     "The second arena puts a wall in between. The zombie still notices at eight metres, through the wall, because the rule is about distance, not sight. And it walks straight into the wall, because this teaching agent walks in a straight line. Both are limits on purpose, and fixing the first is your turn at the end."),
    ("B10", "show: game", "VIDEO", "scripted capture",
     "The same machine in the game. The ambush squad behind the security door are sentries. Press F three: grey labels and rings. Walk in with real input, and the zombie wakes, chases, and attacks. Every action here is real input; the script only placed the zombies."),
    ("B11", "show: what testing found", "STILL", "constructed on screen",
     "Testing found two things the brief did not predict. Wave zombies spawn nine to twenty six metres away, so the twelve metre give-up rule left eighteen of thirty standing idle. The pins had not caught it, because every test zombie started within ten metres. A new pin passed on the old code and failed on the new, and wave zombies now never lose the player. Second, the decision tick can delay a first swing by a tenth of a second, which made an older test flaky. The first decision now comes on the tick the zombie finishes rising."),
    ("B12", "try: run a check", "STILL", "recorded test output",
     "Try. Open the starter project. The only file you edit is the zombie state machine script, and as given, decide just returns the state it was handed. Run a check from the command line. On the starter, each check ends with one line, assertion failed, saying what the zombie did and what to look at. On the solution, all checks passed."),
    ("B13", "try: the exercises", "STILL", "recorded test output",
     "Three exercises, in one file, in order. One: idle to alert at eight metres or closer. The check stands the player at exactly eight, so less-than instead of less-or-equal gets its own message. Two: lose interest only beyond twelve; one threshold gets, the zombie changed state nine times. Three: the alert timer, attack in reach, and the cooldown; no cooldown gets, the zombie swung fifty times in five seconds."),
    ("B14", "cost", "STILL", "recorded test output",
     "What does deciding cost? Measured headless at sixty frames a second, three fresh runs: one decision takes about two microseconds. One every six ticks is about a third of a microsecond per zombie per frame, against a budget of twenty. The tick is still worth it, because real facts like line of sight cost far more than a comparison. The price is latency: up to a tenth of a second."),
    ("B15", "your turn", "STILL", "constructed on screen",
     "Your turn. Open the wall arena in the solution, and give the zombie sight: add a ray from its head to the player into the facts decide reads, and let idle become alert only when it can see you. Then change the wall check to expect idle behind the wall."),
    ("B16", "who made what", "STILL", "constructed on screen",
     "Who made what. Claude wrote the brief, the objectives and the exercise designs. Claude Code built the state machine, the tests, the teaching projects and this film. The tutorial text is a draft for the student to rewrite, and the tryout with a learner is still to come."),
    ("B17", "outro", "STILL", "constructed on screen",
     "DERELICT: zombie brains, a state machine in Godot."),
]

beats = [{"beat_id": bid, "question": q, "narration_text": txt, "voice": "am_onyx", "engine": "kokoro",
          "estimated_duration_s": round(len(txt.split()) / 2.5, 1),
          "shot": {"type": t, "source": "own", "motion": "hold" if t == "STILL" else "footage", "visual_label": lab}}
         for bid, q, t, lab, txt in B]
QC = {"contrast_reason": "Full-frame capture (a dark game level or a grey greybox arena) inside a framed panel; contrast is measured on the essential text regions instead of the whole frame.",
      "contrast_regions": [{"label": "title", "box": [0.05, 0.06, 0.6, 0.155]}, {"label": "capture label", "box": [0.05, 0.895, 0.95, 0.935]}]}
for b in beats:
    if b["beat_id"] in ("B06", "B08", "B09", "B10"):
        b["qc"] = QC
sheet = {"metadata": {
    "title": "DERELICT: Zombie Brains, a State Machine in Godot", "slug": "derelict-a9-tutorial",
    "kind": "tutorial", "engine": "kokoro", "voice": "am_onyx", "voice_kokoro": "am_onyx", "palette": "derelict-page",
    "aspect_ratio": "16:9", "fit": "crop", "captions": False, "game": "walker-derelict-sarthak-sargar",
    "game_code_revision": "cd089f6",
    "note": ("CSYE 7270 Assignment 9 tutorial film, built by Claude Code (A9-RUNBOOK.md Phase 10). Walker order "
             "(opening, verdict, Explain, Show, Try, Your Turn, outro) as still cards and framed captures; no Remotion, "
             "no presenter persona, no instructor name, handle or credit. Neutral narrator. Every visual is labelled.")},
    "beats": beats}
(HERE / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")
print(sum(len(b[4].split()) for b in B), "words")
