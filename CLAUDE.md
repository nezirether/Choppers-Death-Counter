# CLAUDE.md — working on CDC

Read `SESSION_HANDOFF.md` first, then `CONTRIBUTING.md`.

## MANDATORY: complete sound library in every full local build
- Every full local CDC build (dev and closed tester) includes ALL alerts, sounds, songs, voice packs,
  announcements and sound effects. The 353 audio files of 1.3.3 build 5 are the **minimum**
  (`tests/audio_baseline.csv`). The baseline is **cumulative and append-only**: every sound added later
  joins it (`python tools/protect_audio.py`, also run by full builds) and is protected from then on.
  The library may grow; it must never shrink.
- Redistribution status never removes or reduces the local library. It only decides what goes into a
  **public** build. Public permissions and full local packaging are separate concerns.
- Private audio is kept locally and restored automatically for full builds
  (`tools/restore_private_audio.py`; source from `--private-from`, `CDC_FULL_AUDIO_SOURCE` or `local.cdc.json`).
- A GitHub clone is never the development baseline. Restore the full library before working or testing.
- `tests/run_tests.py` defaults to full mode and fails on any missing or removed baseline sound.
  `package.py dev|tester` stops if any audio is missing after restore.
- Applies to all future CDC work and to any KWC integration.

## Facts
- Addon folder: `ChoppersDeathCounter/` (installs as `Interface\AddOns\ChoppersDeathCounter`). Lua 5.1, `Interface: 16001`.
- Load order is the TOC. Module table is the addon namespace (`local _, CDC = ...`). Only global export:
  `ChoppersDeathCounterAPI` (+ slash command and settings frame).
- Version lives in `VERSION`, the TOC `## Version` and `Sounds.lua` `S.BUILD`. Change all three together.
- Audio: `SOUND_MANIFEST.csv` decides public vs private. Private files are git-ignored but must never be deleted.
- Root `SOUND_MANIFEST.csv` / `SOUND_CREDITS.md` must stay byte-identical to the copies in `ChoppersDeathCounter/`.

## Commands
- Restore full audio: `python tools/restore_private_audio.py --from <full tester ZIP or folder>`.
- Tests: `python tests/run_tests.py` (full mode, default) or `--tracked-only` for a bare clone. Needs `pip install lupa`.
- Packages: `python tools/package.py dev|tester|public [--private-from PATH] [--build N]` (dev/tester = full).
- Compare with a ZIP: `python tools/verify_against_zip.py <zip> [--addon PATH] [--tracked-only]`.

## Rules
- Never modify the live installed addon in the WoW folder. Build a package; the owner installs it.
- Do not claim in-game results from automated tests. In-game audio is **unconfirmed** as of build 5.
- No new features or UI changes unless the session's task says so. UI work: texture packet first.
- KWC integration is optional and future. CDC stays standalone; do not duplicate the audio engine in KWC.
- Routine implementation, tests and dev ZIPs need no approval. Ask before: destructive SavedVariables migrations,
  deleting files, pushing to `main`, merging, tagging releases, publishing anything, uploading tester ZIPs.
- Claude and Codex share `SESSION_HANDOFF.md`. One editor per task.
- No monetization.
