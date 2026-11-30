# CDC session handoff

Newest entry first. Every session adds an entry: what changed, what was verified **and how**, what is open.
Keep "automated" and "in game" separate.

---

## 2026-11-30 (5) — Build 7 playback customization (Codex)

- Started `dev/build-7` at the owner-pinned Build 6 commit `ba88675`. Build 6 and its
  open PR are preserved. Build 7 is stacked on `dev/build-6` for a focused review.
- Prepared `docs/BUILD7_TEXTURE_PACKET.md` before implementing controls. The existing
  unified settings window, client button templates and CDC textures are reused.
- Personal, Party and Raid each have enable, selection, pool, source and playback order
  settings. The existing channel and instance switches still apply to all triggers.
  The roster scan selects one trigger per GUID, with Personal taking precedence for the player.
- Sequential follows library order. Shuffle consumes each eligible entry once per cycle.
  Playback failures advance the rotation without stopping active audio. Random retains the
  Build 6 retry path and checks exclusions before the default fallback.
- Exclusions apply globally to automatic rotation and persist. Bulk settings also apply to
  providers discovered later. Search, selection and manual preview still use the full catalog.
- Stop Sound and `/cdc stop` use only handles returned for CDC playback and cancel queued
  diagnostic comparisons. A client without a stoppable handle cannot stop that clip.
- Automated full-tree verification passed 15/15, covering all 12 Build 6 checks and the new
  rotation, trigger and stop scenarios. Live WoW: Forever verification was not run.
- Local candidate `CDC-1.3.3-BUILD7-DEV-614cc58.zip` was built from `614cc58` with
  all 353 cumulative audio files. Staged checks passed, with Git hygiene checked in the
  checkout. ZIP verification matched all 395 addon files byte for byte. SHA-256
  `e89c11de08af044d7a16c37e18bf069550a27364f98cce6f4929a8fce766b8b0`.

---

## 2026-11-30 (4) — Build 6 development candidate (Codex)

- Started `dev/build-6` from `develop` at `3543ec3`. `AGENTS.md` establishes the permanent
  CDC rules and records ChatGPT/Codex as the sole development agent.
- Random modes can retry the last successful sound after trying alternatives, then try the
  default once if needed. A refused or errored start preserves the previous active handle.
  An unconfirmed start still ends retries.
- Installed-addon discovery ran on the existing refresh path. When LibSharedMedia first
  appears after startup, CDC now subscribes during refresh so later sound registrations are
  discovered even without another addon load.
- Audited the personal counter latch and the announcer's per-GUID latch. Lua 5.1 simulation
  confirmed one count and notice across repeated and deferred death events, spirit release
  and a world-entry reload, followed by a fresh count and notice after resurrection.
  The audit produced no duplicate in those sequences and required no death tracker change.
- Automated full-tree verification passed 12/12. Restored 74 private files from the Build 5
  tester ZIP, verified that ZIP's SHA-256 against `docs/BASELINE.md`, and verified all
  353 cumulative audio files against the manifest. Whole-TOC standalone load and API v2
  export passed in the stub harness.
- Packaged `CDC-1.3.3-BUILD6-DEV-ba88675.zip` from runtime commit `ba88675`. All 12 staged
  checks reported PASS (Git hygiene is checkout-only). ZIP verification matched all 395 addon
  files byte for byte. ZIP SHA-256:
  `ffde0dd667206efa817146ce9c90a67138438d3a6a36df71069eb253e39430fb`.
- Live WoW: Forever verification was not run. Audible playback, real death event timing,
  external providers and live KWC integration remain unverified.
- GitHub reports the repository is public. The owner authorized opening the development PR
  there. Keep the full library ZIP local. No merge, release tag or release is authorized.

---

## 2026-11-30 (3) — MANDATORY full-library rule (Claude)

**Owner rule, permanent:** every full local CDC build (dev, closed tester) includes ALL alerts, sounds, songs,
voice packs, announcements and sound effects. 353 audio files is the minimum baseline; never reduce it because of
redistribution status. Private audio is kept locally and restored automatically for full builds. A GitHub clone is
never the reduced dev baseline. Public permissions stay separate from full local packaging. Applies to future
KWC integration. Full text: `CLAUDE.md`, `docs/RELEASE_WORKFLOW.md`.

### Done
- `tools/restore_private_audio.py`: copies missing audio from a full ZIP or folder, SHA-256 checked, never overwrites
  or deletes. Source: `--from`, env `CDC_FULL_AUDIO_SOURCE`, or git-ignored `local.cdc.json`.
- `tools/package.py`: `dev` and `tester` are full builds; they auto-restore, then stop if any audio is missing.
- `tests/audio_baseline.csv` (353 files) + new check "Audio baseline": fails if a baseline sound leaves the manifest,
  stops being registered, or (full mode) is missing on disk. Full mode is now the test default; `--tracked-only`
  for a bare clone. Audio count check is now a minimum (>= 353), so the library may grow.
- Verified (automated): full tree 9/9; bare clone fails 7/9 as intended; bare clone `--tracked-only` 9/9;
  `package.py dev` without a source stops (74 missing); with the Build 5 ZIP it restores 74 files, 9/9, builds;
  public build 9/9. No addon file changed.

- Baseline made **cumulative** (owner rule): `tools/protect_audio.py` appends every new manifest sound to
  `tests/audio_baseline.csv` (append-only); full builds run it automatically. Tests fail on any unprotected new
  sound, on removal of any protected sound, and if the protected list or disk count drops below max(353, baseline).
  Simulated: adding sound #354 then deleting it after protection fails the tests.

### Next
- On the PC: write `local.cdc.json` with `{"full_audio_source": "<path to CDC-1.3.3-BUILD5-FULL-TESTER.zip>"}`
  and run `py tools\restore_private_audio.py` in the new checkout.

---

## 2026-11-30 (2) — GitHub connection (Claude)

**Scope:** connect to GitHub, licence audit, KWC doc fix. No addon rebuild, no functional change.

### Done
- Remote `origin` = https://github.com/nezirether/Choppers-Death-Counter (private). `main` and `develop` pushed;
  remote hashes verified equal to local (`78a029d`).
- **Licence audit of the 279 tracked audio files (before push):** all are `redistributable` in the manifest:
  217 CC0 1.0 (186 kaino.dev, 31 archive.org), 50 CC BY 3.0 (SoundBible.com, all 50 credited in
  SOUND_CREDITS.md), 12 Public Domain (SoundBible.com). Every row has a source URL and creator. The source sites'
  licence statements were spot-checked once per site (kaino.dev CC0, archive.org SSE_Library_VOICES CC0,
  SoundBible Attribution 3.0) and match. Individual pages were not all re-checked.
- `ChoppersDeathCounter/KWC_COMPATIBILITY.md`: consumer checks corrected to `apiVersion == 2` (doc only;
  `KWC.integrationVersion == 1` is KWC's own contract and is unchanged).
- Regression tests: 8/8 on the full 353-file tree and 8/8 on a tracked-only clone (automated only).

### Not done / open items
- Tag `v1.3.3-build5` exists locally (annotated, on `78a029d`) but **is not on GitHub**: this cloud session's git
  proxy refuses tag pushes (HTTP 403). Create/push it from the PC (GitHub Desktop: History, right-click commit
  `78a029d`, Create Tag `v1.3.3-build5`, then Push).
- D:\ChoppersDeathCounter, GitHub Desktop registration, recovery of `cdc_pipeline.py`, `process_audio.py`,
  `Install-CDC.ps1`, `sources.json`, and copying the 74 private sounds into the new folder: **not done**. D:\ could
  not be granted to this cloud session. The full 353-sound environment is preserved in
  CDC-1.3.3-BUILD5-FULL-TESTER.zip and the existing local folders, untouched.
- In-game audio: still unconfirmed.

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
