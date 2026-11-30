# Baseline: CDC 1.3.3 build 5

Recorded 2026-11-30 when the repository was initialized. Git tag: `v1.3.3-build5`.

## Source of the baseline

| | |
|---|---|
| Package | `CDC-1.3.3-BUILD5-FULL-TESTER.zip` |
| ZIP SHA-256 | `92f3c8cd6a9947a74210bd4e98e7448a2e94dd9bd7700d093c2038875c5ddfd4` |
| Contents | 395 files, 26,112,129 bytes uncompressed, one top-level folder `ChoppersDeathCounter/` |
| Repo check | `tools/verify_against_zip.py`: 395 identical, 0 differ, 0 missing, 0 extra (before private audio was excluded from tracking) |

The repository was built from this ZIP because the authoritative local development folder on the home PC was not
reachable from the initialization session. The development tools referenced in `DEVELOPMENT_REPORT.md` that are
**not** inside the ZIP (`tools/cdc_pipeline.py`, `tools/process_audio.py`, `tools/Install-CDC.ps1`,
`tools/sources.json`, `SOUND_INVENTORY.md`, the rollback ZIP and `cache/github`) are therefore not yet in the
repository. See SESSION_HANDOFF.md, "Open items".

## Existing conditions (as of build 5)

| Item | Status |
|---|---|
| Audio files in the full tester build | **353** (279 redistributable + 74 private-only) |
| Game-client sound kit entries | 9, ids **unverified** on WoW: Forever |
| Default audio channel | **Master** (Build 2 fix; settings migrate from SFX once, SFX still selectable) |
| `/cdc sounddiag [id]` | Available: reports client build, sound functions, blocking settings; plays up to 4 tests |
| In-game audio playback | **Awaiting confirmation.** Not yet heard on WoW: Forever by the developer |
| Installed addon on the test PC | Was build 4 when build 5 was staged (per DEVELOPMENT_REPORT.md); build 5 not installed by this work |
| BigWigs / DBM / LibSharedMedia | Compatibility framework present, reached only through LibSharedMedia. **Untested** against real addons |
| Installed-addon audio | References for EllesmereUI (16) and BugSack (1) only |
| Third-party credits and manifest | `SOUND_CREDITS.md`, `SOUND_MANIFEST.csv` (362 rows: 353 files + 9 kit ids) |
| KWC integration | `ChoppersDeathCounterAPI` v2, **dormant**. KWC does not call it. Future and optional |
| Standalone | CDC has no dependencies and no optional dependencies |

## Automated verification at baseline

`python tests/run_tests.py --full` on the full tree: 8/8 passed. Covers TOC, version consistency, Lua 5.1 syntax
of all 15 files, manifest integrity and SHA-256 of all 353 audio files, public/private separation, a headless load
of the whole TOC with a stubbed WoW API (events fire, 361 sounds register, `/cdc` and API v2 exist), and the
playback call path (Master channel, path exists on disk). **These are automated checks, not in-game verification.**
