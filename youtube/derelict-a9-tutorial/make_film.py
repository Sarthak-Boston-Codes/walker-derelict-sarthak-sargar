"""Build every visual for the A9 tutorial film (Claude Code).

  python make_film.py        (paths relative to this file; run after pad_narration.py)

Writes media/B01..B17 as .png (cards) or .mp4 (framed captures) at 3840x2160.
Walker order: opening, verdict, Explain, Show, Try, Your Turn, outro, drawn as
cards (no Remotion, no presenter persona, no instructor name, handle or
credit). Every beat carries its label: "constructed on screen", "scripted
capture" or "recorded test output". Captures play at capture speed; if the
narration is longer, the last frame is held and marked HOLD.
Text stays inside the title-safe area (x 192-3648, y 108-2052).
"""
import json, math, subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
MEDIA = HERE / "media"; MEDIA.mkdir(exist_ok=True)
WORK = HERE / "clips" / "_work"; WORK.mkdir(parents=True, exist_ok=True)
CAP = HERE / "captures"
FPS = 30
W, H = 3840, 2160
L, R = 230, W - 230
TOP = 150
LABEL_Y = 1945
PAGE = (22, 24, 27)
INK = (236, 232, 222)
MUTED = (150, 148, 140)
AMBER = (242, 182, 48)
RED = (226, 78, 64)
GREEN = (104, 196, 120)
GREY = (184, 184, 184)
YELLOW = (255, 220, 26)
PANEL = (40, 43, 48)
CODEBG = (14, 15, 17)
FONTS = Path(r"C:\Users\sarth\brutalist.art\runtime\fonts")
_serif = next(FONTS.rglob("EBGaramond-Regular.ttf"))
F = lambda s: ImageFont.truetype(str(_serif), s)
S = lambda s: ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", s)
SB = lambda s: ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", s)
M = lambda s: ImageFont.truetype("C:/Windows/Fonts/consola.ttf", s)
STATE_COL = {"IDLE": GREY, "ALERT": YELLOW, "CHASE": RED, "ATTACK": RED, "DEAD": (110, 110, 110)}


def card(title=None, section=None):
    img = Image.new("RGB", (W, H), PAGE)
    d = ImageDraw.Draw(img)
    if section:
        d.text((L, TOP - 10), section.upper(), font=SB(54), fill=AMBER)
    if title:
        d.text((L, TOP + (70 if section else 0)), title, font=F(120), fill=INK)
    return img, d


def label(d, text, right="DERELICT · A9 · zombie FSM"):
    d.text((L, LABEL_Y), text, font=S(46), fill=MUTED)
    if right:
        d.text((R - d.textlength(right, font=S(46)), LABEL_Y), right, font=S(46), fill=MUTED)


def wrap(d, text, font, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=font) <= width:
            cur = t
        else:
            lines.append(cur); cur = w
    if cur:
        lines.append(cur)
    return lines


def para(d, xy, text, font, width, fill=INK, gap=1.3):
    x, y = xy
    for line in wrap(d, text, font, width):
        d.text((x, y), line, font=font, fill=fill)
        y += int(font.size * gap)
    return y


def bullets(d, xy, items, size=72, width=3300, fill=INK, gap=34):
    x, y = xy
    for it in items:
        d.text((x, y), "•", font=S(size), fill=AMBER)
        y = para(d, (x + 80, y), it, S(size), width - 80, fill) + gap
    return y


def code(d, x0, y0, x1, lines, size=58, hl=()):
    lh = int(size * 1.35)
    y1 = y0 + 60 + lh * len(lines)
    d.rounded_rectangle((x0, y0, x1, y1), radius=28, fill=CODEBG, outline=(70, 74, 80), width=4)
    y = y0 + 30
    for i, ln in enumerate(lines):
        if i in hl:
            d.rectangle((x0 + 12, y - 6, x1 - 12, y + lh - 10), fill=(52, 44, 20))
        d.text((x0 + 44, y), ln, font=M(size), fill=INK if not ln.lstrip().startswith("#") else MUTED)
        y += lh
    return y1


def pill(d, x, y, name, size=70):
    col = STATE_COL[name]
    w = d.textlength(name, font=SB(size)) + 80
    d.rounded_rectangle((x, y, x + w, y + size * 1.6), radius=int(size * 0.8), fill=PANEL, outline=col, width=8)
    d.text((x + 40, y + size * 0.2), name, font=SB(size), fill=col)
    return x + w


def save(img, bid):
    img.save(MEDIA / f"{bid}.png")
    print("card", bid)


def text_png(path, text, size=56, fg=PAGE, bg=AMBER):
    f = SB(size)
    tmp = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    w = int(tmp.textlength(text, font=f)) + 60
    im = Image.new("RGB", (w, int(size * 1.7)), bg)
    ImageDraw.Draw(im).text((30, int(size * 0.25)), text, font=f, fill=fg)
    im.save(path)
    return path


def dur(p):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                 "-of", "csv=p=0", str(p)], capture_output=True, text=True).stdout)


sheet = json.loads((HERE / "beat_sheet.json").read_text(encoding="utf-8"))
beat = {b["beat_id"]: b for b in sheet["beats"]}


def framed(bid, bg_png, layers):
    """layers: [(clip, (x, y, w, h))], played in parallel from t=0 at capture speed.
    Each holds its last frame (marked HOLD) if the narration is longer."""
    need = beat[bid]["actual_duration_s"]
    frames = math.ceil(need * FPS)
    hold_png = text_png(WORK / f"hold-{bid}.png", "HOLD: last frame held")
    ins = ["-loop", "1", "-framerate", str(FPS), "-i", str(bg_png)]
    for c, _ in layers:
        ins += ["-i", str(c)]
    ins += ["-loop", "1", "-framerate", str(FPS), "-i", str(hold_png)]
    n = len(layers)
    fc, prev = "", "[0:v]"
    for i, (c, (x, y, w, h)) in enumerate(layers):
        cf = round(dur(c) * FPS)
        fc += f"[{i + 1}:v]fps={FPS},scale={w}:{h},setsar=1,tpad=stop_mode=clone:stop={max(0, frames - cf) + 2}[c{i}];"
        fc += f"{prev}[c{i}]overlay={x}:{y}:shortest=0[v{i}];"
        prev = f"[v{i}]"
        if frames > cf:
            fc += f"{prev}[{n + 1}:v]overlay={x + w - 40}-w:{y + 40}:enable='gte(n\\,{cf})'[h{i}];"
            prev = f"[h{i}]"
    fc += f"{prev}null[out]"
    subprocess.run(["ffmpeg", "-v", "error", "-y"] + ins + ["-filter_complex", fc, "-map", "[out]",
                    "-frames:v", str(frames), "-r", str(FPS), "-c:v", "libx264", "-preset", "medium",
                    "-crf", "14", "-pix_fmt", "yuv420p", str(MEDIA / f"{bid}.mp4")], check=True)
    print(f"video {bid}: {frames} frames; captures " + ", ".join(f"{dur(c):.2f}s" for c, _ in layers) + f"; narration {need:.2f}s")


# ── B01 walker opening ───────────────────────────────────────────────────────
img, d = card()
d.text((L, 330), "DERELICT", font=SB(240), fill=AMBER)
d.text((L + 8, 640), "Zombie brains: a state machine in Godot", font=F(130), fill=INK)
d.rounded_rectangle((L, 960, R, 1500), radius=40, fill=PANEL, outline=(80, 84, 90), width=6)
d.text((L + 70, 1010), "THE ASK", font=SB(52), fill=MUTED)
para(d, (L + 70, 1100), "Teach one game-AI technique to a Godot programmer who has never written game AI: "
     "build it into the game, then teach it with a tutorial, a starter project and checks.", S(76), R - L - 140)
x = L
for s in ["IDLE", "ALERT", "CHASE", "ATTACK", "DEAD"]:
    x = pill(d, x, 1620, s, 64) + 40
label(d, "constructed on screen", "Godot 4.7.2 · Forward+ · CSYE 7270 Assignment 9")
save(img, "B01")

# ── B02 verdict ──────────────────────────────────────────────────────────────
img, d = card("Verdict", "the result first")
d.rounded_rectangle((L, 470, 1920, 1820), radius=36, fill=PANEL, outline=GREEN, width=8)
d.text((L + 60, 520), "DONE AND TESTED", font=SB(70), fill=GREEN)
bullets(d, (L + 60, 650), [
    "FSM runs in the game; sentries start IDLE, waves start CHASE",
    "Rules R1–R6 through real input at 30 / 60 / 144 fps",
    "Pins of old behaviour and every earlier suite: pass",
    "Starter: 3 of 3 checks fail on an assertion. Solution: 3 of 3 pass",
    "Cost 0.00033 ms / zombie / frame (budget 0.02)"], size=60, width=1560, gap=26)
d.rounded_rectangle((2020, 470, R, 1820), radius=36, fill=PANEL, outline=AMBER, width=8)
d.text((2080, 520), "NOT DONE YET", font=SB(70), fill=AMBER)
bullets(d, (2080, 650), [
    "No learner has tried it: effectiveness is PREDICTED, not measured",
    "Tutorial prose is a draft for the student to rewrite",
    "The student's own playtest and walkthrough: pending"], size=60, width=1460, gap=26)
label(d, "constructed on screen · from A9-LOG.md and docs/evidence/a9/")
save(img, "B02")

# ── B03 explain: states and the table ───────────────────────────────────────
img, d = card("States and transitions", "explain")
x = L
for s in ["IDLE", "ALERT", "CHASE", "ATTACK", "DEAD"]:
    x = pill(d, x, 450, s, 60) + 36
rows = [("any", "not alive", "DEAD"), ("IDLE", "distance ≤ 8 m", "ALERT"), ("ALERT", "distance > 12 m", "IDLE"),
        ("ALERT", "else after 0.5 s", "CHASE"), ("CHASE", "distance > 12 m", "IDLE"),
        ("CHASE", "else distance ≤ reach", "ATTACK"), ("ATTACK", "out of reach", "CHASE")]
y = 700
d.text((L, y), "FROM", font=SB(52), fill=MUTED); d.text((L + 520, y), "WHEN", font=SB(52), fill=MUTED); d.text((L + 1500, y), "TO", font=SB(52), fill=MUTED)
y += 90
for a, w_, b in rows:
    d.text((L, y), a, font=SB(62), fill=STATE_COL.get(a, INK)); d.text((L + 520, y), w_, font=S(62), fill=INK)
    d.text((L + 1500, y), b, font=SB(62), fill=STATE_COL.get(b, INK)); y += 135
code(d, 2200, 780, R, ["static func decide(state, ctx):",
                       "    # read the facts,",
                       "    # return the next state.",
                       "    # never moves anything",
                       "    match state:",
                       "        State.IDLE:",
                       "            if ctx.distance <= NOTICE_RANGE:",
                       "                return State.ALERT",
                       "        ...",
                       "    return state"], size=48, hl=(6, 7))
label(d, "constructed on screen · rules from CHANGE-BRIEF.md; code from teach/solution/scripts/zombie_fsm.gd")
save(img, "B03")

# ── B04 decision tick ───────────────────────────────────────────────────────
img, d = card("The decision tick", "explain")
code(d, L, 470, 2250, ["func _physics_process(delta):",
                       "    time_in_state += delta",
                       "    since_attack += delta",
                       "    _acc += delta",
                       "    if _acc >= DECISION_INTERVAL - EPS:   # 0.1 s",
                       "        _acc -= DECISION_INTERVAL",
                       "        _decide()",
                       "    # ...movement on every tick..."], size=58, hl=(4, 5, 6))
yy = 1350
for i in range(18):
    x0 = L + i * 110
    on = i % 6 == 5
    d.rectangle((x0, yy, x0 + 90, yy + 140), fill=AMBER if on else PANEL, outline=(80, 84, 90), width=4)
d.text((L, yy + 180), "60 physics ticks per second: decide on every sixth (amber), move on every one", font=S(60), fill=INK)
bullets(d, (2400, 520), ["Fixed rate: the same decisions at 30, 60 and 144 fps",
                         "Ten choices a second is faster than a player can see",
                         "Cost: one sixth of the work",
                         "Price: up to 0.1 s of latency"], size=62, width=1200)
label(d, "constructed on screen · code from teach/solution/scripts/agent.gd")
save(img, "B04")

# ── B05 hysteresis ──────────────────────────────────────────────────────────
img, d = card("Hysteresis: two thresholds", "explain")
def ruler(y, lose, title, col):
    d.text((L, y - 120), title, font=SB(64), fill=col)
    x0, x1 = L, R - 100
    sx = lambda m: x0 + (x1 - x0) * m / 14.0
    d.line((x0, y, x1, y), fill=MUTED, width=6)
    for m in range(0, 15, 2):
        d.line((sx(m), y - 20, sx(m), y + 20), fill=MUTED, width=4)
        d.text((sx(m) - 20, y + 30), f"{m}", font=S(46), fill=MUTED)
    d.line((sx(8), y - 70, sx(8), y + 20), fill=YELLOW, width=10)
    d.text((sx(8) + 16, y - 80), "notice 8 m", font=S(48), fill=YELLOW)
    d.line((sx(lose), y - 70, sx(lose), y + 20), fill=GREY, width=10)
    d.text((sx(lose) + 16, y - 140 if lose == 8 else y - 80), f"forget {lose} m", font=S(48), fill=GREY)
    if lose > 8:
        d.rectangle((sx(8), y - 8, sx(lose), y + 8), fill=GREEN)
        d.text((sx(8.6), y + 90), "nothing changes here", font=SB(54), fill=GREEN)
ruler(800, 8, "One threshold: standing on the line flips the state every tick", RED)
ruler(1500, 12, "Two thresholds: notice at 8 m, forget only beyond 12 m", GREEN)
label(d, "constructed on screen")
save(img, "B05")

# ── B06 show: flicker vs fixed ──────────────────────────────────────────────
img, d = card("Flicker, then the fix", "show")
VW, VH = 1640, 922
lx, rx, vy = L, R - VW, 560
for x, t, c in [(lx, "One threshold: 10 label changes", RED), (rx, "Two thresholds: 1 change, stays awake", GREEN)]:
    d.text((x, vy - 110), t, font=SB(60), fill=c)
    d.rectangle((x - 6, vy - 6, x + VW + 6, vy + VH + 6), outline=MUTED, width=6)
label(d, "SCRIPTED CAPTURE · teach/solution arena_open (right) and a one-threshold copy (left); player paced 7.5 ↔ 8.5 m by script")
img.save(WORK / "bg-B06.png")
framed("B06", WORK / "bg-B06.png", [(CAP / "pace_flicker_raw.mp4", (lx, vy, VW, VH)), (CAP / "pace_fixed_raw.mp4", (rx, vy, VW, VH))])

# ── B07 time in a state ─────────────────────────────────────────────────────
img, d = card("Time in a state, and a rate-limited action", "explain")
code(d, L, 470, 1880, ["State.ALERT:",
                       "    if distance > LOSE_RANGE:",
                       "        return State.IDLE",
                       "    if ctx.time_in_state >= ALERT_TIME - EPS:",
                       "        return State.CHASE"], size=54, hl=(3, 4))
code(d, 1960, 470, R, ["static func should_swing(state, ctx):",
                       "    return state == State.ATTACK \\",
                       "        and ctx.since_attack >= \\",
                       "            ATTACK_COOLDOWN - EPS"], size=54, hl=(2, 3))
bullets(d, (L, 1150), ["time_in_state: seconds since the last change, reset by the agent on every change",
                       "A swing is an action, not a state: stay in ATTACK, swing once per 1.0 s",
                       "EPS: thirty steps of 1/60 s can add up to 0.49999 s"], size=64, width=3300)
label(d, "constructed on screen · code from teach/solution/scripts/zombie_fsm.gd")
save(img, "B07")

# ── B08 / B09 / B10 show: single captures ───────────────────────────────────
VX, VY, VW2, VH2 = 512, 330, 2816, 1584
for bid, title, lab, clip in [
    ("B08", "The teaching arena", "SCRIPTED CAPTURE · teach/solution arena_open.tscn · seeded wander (F4 pressed as real input) · debug view on", "wander_raw.mp4"),
    ("B09", "A wall in between: distance, not sight", "SCRIPTED CAPTURE · teach/solution arena_wall.tscn · player walked behind the wall by script", "wall_raw.mp4"),
    ("B10", "The same machine in DERELICT", "SCRIPTED CAPTURE · the game (cd089f6) · sentries placed by script; F3, A, mouse aim and fire are real input", "game_raw.mp4")]:
    img, d = card(title)
    d.rectangle((VX - 8, VY - 8, VX + VW2 + 8, VY + VH2 + 8), outline=MUTED, width=8)
    label(d, lab, None)
    img.save(WORK / f"bg-{bid}.png")
    framed(bid, WORK / f"bg-{bid}.png", [(CAP / clip, (VX, VY, VW2, VH2))])

# ── B11 what testing found ──────────────────────────────────────────────────
img, d = card("What testing found", "show")
d.rounded_rectangle((L, 460, 1920, 1820), radius=36, fill=PANEL, outline=RED, width=8)
d.text((L + 60, 510), "1  Wave zombies gave up", font=SB(66), fill=RED)
y = para(d, (L + 60, 640), "Cost run, 30 wave zombies, end states:", S(56), 1580)
d.text((L + 60, y + 10), '{"ATTACK": 3, "CHASE": 9, "IDLE": 18}', font=M(52), fill=AMBER)
para(d, (L + 60, y + 120), "Waves spawn 9–26 m away; the 12 m rule left them idle. New pin E: PASS on the old code, "
     "FAIL on the new. Fix: lose_range is a fact in the context, unlimited for waves.", S(56), 1580)
d.rounded_rectangle((2020, 460, R, 1820), radius=36, fill=PANEL, outline=AMBER, width=8)
d.text((2080, 510), "2  An older test turned flaky", font=SB(66), fill=AMBER)
d.text((2080, 640), "FAIL the player died mid-reload", font=M(46), fill=AMBER)
d.text((2080, 700), "through real zombie contact", font=M(46), fill=AMBER)
para(d, (2080, 800), "The first decision could come up to 0.1 s after the zombie rose, so a strike landed after the "
     "1.25 s reload. Fix: decide on the first tick after the rise. 5 of 5 reruns pass.", S(56), 1500)
label(d, "constructed on screen · quotes from A9-LOG.md and docs/evidence/a9/phase4/")
save(img, "B11")

# ── B12 try: run a check ────────────────────────────────────────────────────
img, d = card("Try: run a check", "try")
code(d, L, 450, R, ["$ GODOT_PROJECT=teach/starter bash scripts/run-test.sh ex1_notice.gd 60"], size=56)
log = (REPO / "docs/evidence/a9/teach/starter_ex1_notice_60fps.log").read_text(encoding="utf-8", errors="replace")
fail = next(l for l in log.splitlines() if l.startswith("ASSERTION FAILED"))
d.text((L, 700), "starter  ·  exit 1", font=SB(60), fill=RED)
d.rounded_rectangle((L, 800, R, 1180), radius=28, fill=CODEBG, outline=RED, width=5)
para(d, (L + 44, 830), fail, M(50), R - L - 100, fill=INK, gap=1.35)
code(d, L, 1260, R, ["$ GODOT_PROJECT=teach/solution bash scripts/run-test.sh ex1_notice.gd 60"], size=56)
sol = (REPO / "docs/evidence/a9/teach/solution_ex1_notice_60fps.log").read_text(encoding="utf-8", errors="replace")
oks = [l.strip() for l in sol.splitlines() if l.strip().startswith("ok:")][-2:] + ["ALL CHECKS PASSED"]
d.text((L, 1510), "solution  ·  exit 0", font=SB(60), fill=GREEN)
yy = 1610
for l in oks:
    d.text((L + 44, yy), l, font=M(50), fill=GREEN if l.startswith("ALL") else INK); yy += 70
label(d, "RECORDED TEST OUTPUT · docs/evidence/a9/teach/*_ex1_notice_60fps.log")
save(img, "B12")

# ── B13 try: exercises ──────────────────────────────────────────────────────
img, d = card("Three exercises, one file, in order", "try")
mut = REPO / "docs/evidence/a9/teach/mutations"
def first_fail(name):
    t = (mut / name).read_text(encoding="utf-8", errors="replace")
    return next(l for l in t.splitlines() if l.startswith("ASSERTION FAILED"))[len("ASSERTION FAILED: "):]
rowsx = [("1  Notice (O1)", "IDLE → ALERT at ≤ 8 m", "wrong: <", first_fail("m1_less_than_ex1_notice_60fps.log")),
         ("2  Don't flicker (O2)", "lose interest only beyond 12 m", "wrong: one threshold", first_fail("m2_one_threshold_ex2_hysteresis_60fps.log")),
         ("3  Time in a state (O3)", "ALERT 0.5 s; ATTACK in reach; 1 swing / s", "wrong: no cooldown", first_fail("m3_no_cooldown_ex3_timers_60fps.log"))]
y = 450
for head, task, wrong, msg in rowsx:
    d.text((L, y), head, font=SB(64), fill=AMBER); d.text((L + 1050, y + 8), task, font=S(58), fill=INK)
    d.text((L + 60, y + 105), wrong + " →", font=S(50), fill=MUTED)
    y = para(d, (L + 600, y + 105), msg, M(48), R - L - 620, fill=(255, 150, 135), gap=1.3) + 70
label(d, "RECORDED TEST OUTPUT · wrong answers run on copies of the solution (docs/evidence/a9/teach/mutations/)")
save(img, "B13")

# ── B14 cost ────────────────────────────────────────────────────────────────
img, d = card("What deciding costs (O4)", "explain")
vals = [("one _decide() call", "≈ 2 µs", INK), ("bare decide()", "≈ 0.56 µs", INK),
        ("per zombie per frame (1 in 6 ticks)", "0.00033 ms", GREEN), ("budget per zombie per frame", "0.02 ms", AMBER),
        ("a whole chasing zombie", "≈ 0.026 ms", MUTED)]
y = 520
for k, v, c in vals:
    d.text((L, y), k, font=S(70), fill=INK); d.text((2500, y), v, font=SB(80), fill=c); y += 190
para(d, (L, y + 40), "Headless, --fixed-fps 60, 30 zombies, three fresh processes, debug view off.", S(56), 3300, fill=MUTED)
label(d, "RECORDED TEST OUTPUT · docs/evidence/a9/cost.md")
save(img, "B14")

# ── B15 your turn ───────────────────────────────────────────────────────────
img, d = card("Your turn", "your turn")
d.rounded_rectangle((L, 470, R, 1250), radius=40, fill=PANEL, outline=AMBER, width=8)
para(d, (L + 80, 540), "In teach/solution, open arena_wall.tscn. Give the zombie sight: cast a ray from its head to the "
     "player, put the answer in the context as ctx.can_see, and let IDLE become ALERT only when it can see you.",
     S(78), R - L - 160)
bullets(d, (L, 1380), ["Then change the wall part of ex1_notice.gd to expect IDLE behind the wall",
                       "Or add a SEARCH state: go to where you last saw the player, for 3 s"], size=66)
label(d, "constructed on screen · teach/TUTORIAL.md section 6")
save(img, "B15")

# ── B16 who made what ───────────────────────────────────────────────────────
img, d = card("Who made what")
bullets(d, (L, 470), ["Claude: the brief, the rules, the learning objectives and the exercise designs",
                      "Claude Code: the FSM, the debug view, every test and pin, the cost script, the teaching projects and checks, the document drafts and this film",
                      "The tutorial prose is a DRAFT for the student to rewrite",
                      "Pending: the tryout with a learner, and the student's own playtest and fresh-clone walkthrough"], size=72)
label(d, "constructed on screen · from SOURCES.md and A9-LOG.md")
save(img, "B16")

# ── B17 outro ───────────────────────────────────────────────────────────────
img, d = card()
d.text((L, 700), "DERELICT", font=SB(240), fill=AMBER)
d.text((L + 8, 1010), "Zombie brains: a state machine in Godot", font=F(130), fill=INK)
d.text((L + 8, 1260), "teach/TUTORIAL.md  ·  teach/starter  ·  teach/solution", font=M(64), fill=MUTED)
label(d, "constructed on screen", "branch a9-ai")
save(img, "B17")
