# PROMPTS — DERELICT A9 tutorial film

Written by Claude Code.

- **No image, video or music generation was used.** Every card is drawn by `make_film.py`; every clip is a scripted capture of the game or the teaching projects (`captures/routes/`).
- **Narration:** local Kokoro-82M (kokoro-onnx), voice `am_onyx`, through `brutalist.art/runtime/scripts/generate_audio_kokoro.py`, from each beat's `narration_text`; then `pad_narration.py` (−2 dB, silence tails). Neutral narrator; no presenter persona; no instructor name, handle or credit.
- **The prompts that produced this film:** see `BUILD-PROMPT.md`. `A9-RUNBOOK.md` and `CHANGE-BRIEF.md` were written by Claude.
- No Claude response is shown in the film.
