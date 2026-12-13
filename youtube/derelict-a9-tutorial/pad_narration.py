"""Pad each Kokoro narration file with silence (Claude Code, A9 film).

A 1.2 s tail on every beat (a breath between beats, and room for the
captures to finish) and a 0.8 s lead on B01. Rewrites mp3/beat-Bxx.mp3 from
the untouched Kokoro output kept as mp3/raw/, then writes the measured
durations back into beat_sheet.json. Also prints a peak/pace table.
Idempotent: always pads from mp3/raw/.
"""
import json, shutil, subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
MP3 = HERE / "mp3"
RAW = MP3 / "raw"
RAW.mkdir(exist_ok=True)
TAIL, LEAD = 1.2, 0.8


def dur(p):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(p)],
                                capture_output=True, text=True).stdout)


def peak(p):
    r = subprocess.run(["ffmpeg", "-i", str(p), "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    for line in r.splitlines():
        if "max_volume" in line:
            return line.split("max_volume:")[1].strip()
    return "?"


sheet = json.loads((HERE / "beat_sheet.json").read_text(encoding="utf-8"))
total = 0.0
for b in sheet["beats"]:
    bid = b["beat_id"]
    out = MP3 / f"beat-{bid}.mp3"
    raw = RAW / f"beat-{bid}.mp3"
    if not raw.exists():
        shutil.copy(out, raw)
    lead_ms = int(LEAD * 1000) if bid == "B01" else 0
    af = "volume=-2dB," + (f"adelay={lead_ms}:all=1," if lead_ms else "") + f"apad=pad_dur={TAIL}"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", af, "-ar", "24000", "-ac", "1",
                    "-c:a", "libmp3lame", "-b:a", "192k", str(out)], check=True)
    d = dur(out)
    b["actual_duration_s"] = round(d, 3)
    b["audio_file"] = f"mp3/beat-{bid}.mp3"
    b.pop("render_duration_s", None)
    words = len(b["narration_text"].split())
    total += d
    print(f"{bid}  raw {dur(raw):6.2f}s  padded {d:6.2f}s  {words / dur(raw) * 60:5.0f} wpm  peak raw {peak(raw)}, out {peak(out)}")
(HERE / "beat_sheet.json").write_text(json.dumps(sheet, indent=1, ensure_ascii=False), encoding="utf-8")
print(f"total {total:.1f} s = {int(total // 60)}:{int(total % 60):02d}")
