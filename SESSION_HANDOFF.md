# Session handoff (Claude / Codex)

Newest entry first. Every session adds an entry: what changed, what was verified **and how**, what is open.
Keep "automated" and "in game" separate.

---

## 2026-11-30 — Repository initialization (Claude)

**Scope:** establish the repository at 1.3.3 build 5. No feature, runtime or UI changes.

### Done
- Repository built from `CDC-1.3.3-BUILD5-FULL-TESTER.zip` (SHA-256 `92f3c8cd…5ddfd4`). All 395 files verified
  identical to the ZIP before tracking rules were applied. `ChoppersDeathCounter/` is unchanged.
- Tracked: runtime Lua, TOC, textures, shipped docs, 279 redistributable audio files, project docs, tests, tools.
- Ignored (not deleted): 74 private-only audio files (`Sounds/private/`, `Sounds/legacy_*.mp3`), custom sounds,
  SavedVariables, ZIPs, caches, credentials, temp files.
- Branches `main` and `develop` at the same commit; local tag `v1.3.3-build5`.
- Tests: `tests/run_tests.py` (8 checks). Packaging: `tools/package.py` (dev / tester / public).

### Verified
- **Automated:** 8/8 on the full tree (`--full`, 353 files), 8/8 on the tracked-only tree, 8/8 inside each staged
  package. Dev, tester and public packages built successfully in the initialization workspace (not kept).
  Rebuilt tester package matched the original ZIP content.
- **In game:** nothing. Audio playback on WoW: Forever is still **unconfirmed**.

### Not done / open items
- The home-PC CDC dev folder, the installed addon and any backups were **not inspected**: folder access on the
  PC was not granted in this session. The repository is based on the tester ZIP only. Next session on the home
  PC should run `python tools/verify_against_zip.py <tester zip> --addon <dev folder>` and import any newer
  source or tools.
- Dev tools not in the ZIP, therefore not in the repo: `tools/cdc_pipeline.py`, `tools/process_audio.py`,
  `tools/Install-CDC.ps1`, `tools/sources.json`, `SOUND_INVENTORY.md`, `SOURCE_CANDIDATES.csv` (keep ignored), rollback ZIP.
- `KWC_COMPATIBILITY.md` examples check `apiVersion == 1`; runtime exposes 2. Doc fix pending (runtime doc, not
  changed during initialization).
- Public `SOUND_CREDITS.md` edition still to be generated.
- A fresh clone has no private audio: those 74 sounds register but will not play until the files are copied in
  from the local dev folder or tester ZIP.
- GitHub Desktop registration: to be done on the PC (File → Add local repository, or clone).

### Next step
Install build 5 on the test PC and run the in-game audio check in ROADMAP.md "Now". Record results here.
