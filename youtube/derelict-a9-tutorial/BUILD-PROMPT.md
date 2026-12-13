# BUILD-PROMPT — how the A9 tutorial film is rebuilt

Written by Claude Code. Folder: `youtube/derelict-a9-tutorial/`. Run from the repository root in Git Bash with `PYTHONUTF8=1`. Needs Godot 4.7.2, ffmpeg, Python with Pillow and kokoro-onnx, and brutalist.art at `C:\Users\sarth\brutalist.art`.

**The prompt.** Built by Claude Code from two instructions by the student: "Extract C:\Users\sarth\Downloads\a9-kit.zip to C:\Users\sarth\Game Development\a9-kit, read A9-RUNBOOK.md in it, and execute it fully and autonomously", then "Continue to Phase 10. Target 5–6 minutes. Use the memory-safe encode settings from the first attempt (-preset medium, 1 encoder thread, 2 GB watchdog). Do the 1080p review cut first, and skip the 4K final unless it fits before 11:15 pm." `A9-RUNBOOK.md` and `CHANGE-BRIEF.md` were written by Claude.

**Form.** The runbook asks for the walker order (opening and verdict, Explain, Show, Try, Your Turn, outro). It is kept, drawn as Pillow cards and framed captures, the way the A8 pitch was built; the Remotion walker scenes were not used (in A7 they were the memory problem on this 16 GB machine, and the time budget was about two hours). No presenter persona, no instructor name, handle or credit: the A7 film's greeting persona and brand label were dropped. The narrator is neutral.

## Commands

1. **Captures** (windowed Movie Maker, one at a time; mp4/avi not committed):
   ```
   G=/c/Users/sarth/GotDot/Godot_v4.7.2-stable_win64.exe; F=$PWD/youtube/derelict-a9-tutorial/captures
   MODE=wander $G --path teach/solution --resolution 1920x1080 --fixed-fps 30 --write-movie $F/wander.avi --script $F/routes/teach_capture.gd
   MODE=wall   $G --path teach/solution --resolution 1920x1080 --fixed-fps 30 --write-movie $F/wall.avi   --script $F/routes/teach_capture.gd
   MODE=pace   $G --path teach/solution --resolution 1920x1080 --fixed-fps 30 --write-movie $F/pace_fixed.avi --script $F/routes/teach_capture.gd
   MODE=pace   $G --path <copy of teach/solution with ALERT/CHASE losing interest at NOTICE_RANGE> ... --write-movie $F/pace_flicker.avi ...
   $G --path godot --resolution 1920x1080 --fixed-fps 30 --write-movie $F/game.avi --script $F/routes/game_capture.gd
   for c in game wall pace_flicker pace_fixed wander; do ffmpeg -i $F/$c.avi -c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p $F/${c}_raw.mp4; done
   ```
   The one-threshold copy is `teach/solution` with the m2 edit in `docs/evidence/a9/teach/mutations/mutate.py`, plus the current arena scenes and debug view.
2. **Sheet:** `python -I youtube/derelict-a9-tutorial/make_sheet.py`.
3. **Narration:** `python /c/Users/sarth/brutalist.art/runtime/scripts/generate_audio_kokoro.py youtube/derelict-a9-tutorial` (voice `am_onyx`), then `python -I youtube/derelict-a9-tutorial/pad_narration.py` (−2 dB, 1.2 s tail per beat, 0.8 s lead on B01; prints pace and peaks).
4. **Cards and framed clips:** `python -I youtube/derelict-a9-tutorial/make_film.py`.
5. **Review cut:** `python youtube/derelict-a9-tutorial/run_compile_win.py youtube/derelict-a9-tutorial --review --fps 30 --height 1080`, then the frame gate: `python /c/Users/sarth/brutalist.art/runtime/qc/final_frame_check.py youtube/derelict-a9-tutorial --mp4 youtube/derelict-a9-tutorial/derelict-a9-tutorial-slate.mp4`.
6. **4K master** (alone on the machine, at least 4 GB free, with the watchdog `powershell -File pitch/watchdog.ps1` running alongside, which stops ffmpeg below 2 GB free):
   ```
   python youtube/derelict-a9-tutorial/run_compile_win.py youtube/derelict-a9-tutorial --height 2160 --fps 30 --out youtube/derelict-a9-tutorial/exports --low-mem-tight --preset-medium --threads-1
   ```
   These are the A8 memory-safe settings: final encode `-preset medium`, CRF 16, decoder and encoder `-threads 1`, `rc-lookahead=10`.

Never commit mp4, mp3, avi or wav.
