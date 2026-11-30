# CLAUDE.md — working on CDC

Read `SESSION_HANDOFF.md` first, then `CONTRIBUTING.md`.

## Facts
- Addon folder: `ChoppersDeathCounter/` (installs as `Interface\AddOns\ChoppersDeathCounter`). Lua 5.1, `Interface: 16001`.
- Load order is the TOC. Module table is the addon namespace (`local _, CDC = ...`). Only global export:
  `ChoppersDeathCounterAPI` (+ slash command and settings frame).
- Version lives in `VERSION`, the TOC `## Version` and `Sounds.lua` `S.BUILD`. Change all three together.
- Audio: `SOUND_MANIFEST.csv` decides public vs private. Private files are git-ignored but must never be deleted.
- Root `SOUND_MANIFEST.csv` / `SOUND_CREDITS.md` must stay byte-identical to the copies in `ChoppersDeathCounter/`.

## Commands
- Tests: `python tests/run_tests.py` (add `--full` on a tree with all 353 audio files). Needs `pip install lupa`.
- Packages: `python tools/package.py dev|tester|public [--source PATH] [--build N]`.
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
