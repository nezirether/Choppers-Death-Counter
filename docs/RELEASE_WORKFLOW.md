# Release workflow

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

## Steps

1. Work on a feature branch from `develop` and open a pull request targeting `develop`. Merge only with owner approval.
2. Bump the version in **all three places** in the same commit: `VERSION`, `## Version` in the TOC, and
   `S.BUILD` in `Sounds.lua`. The version test fails if they disagree.
3. `python tools/restore_private_audio.py` (if needed), then `python tests/run_tests.py` (full mode).
4. Package:
   - **Dev (full)**: `python tools/package.py dev` — complete library, local testing only.
   - **Closed tester (full)**: `python tools/package.py tester --build N` — complete library (353+ files);
     contains private audio; **never upload or attach to a GitHub release**.
   - **Public**: `python tools/package.py public` — redistributable audio only.
   Each package runs the regression tests on the staged copy first and refuses to overwrite an existing ZIP.
5. Live in-game check on WoW: Forever (`/cdc sounddiag`, a real death, the library preview). Record the result in
   `SESSION_HANDOFF.md`. Automated passes are never reported as in-game passes.
6. Merge `develop` into `main` and tag `vX.Y.Z-buildN` only after the in-game check.
7. Public distribution requires the owner's explicit approval.
