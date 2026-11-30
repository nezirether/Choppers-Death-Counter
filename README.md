# Chopper's Death Counter and Announcer (CDC)

A customizable death counter, death announcer and sound framework for World of Warcraft Forever.

CDC is a standalone addon. It needs no other addon and is fully usable on its own. It is free and will not be monetized.

| | |
|---|---|
| Current baseline | **1.3.3 build 5** (closed tester build, not published) — see [`docs/BASELINE.md`](docs/BASELINE.md) |
| Client | WoW: Forever, `## Interface: 16001` |
| Saved variables | `ChoppersDeathCounterDB` (per character) |
| Repository | private: `nezirether/Choppers-Death-Counter` (`main` = stable baseline, `develop` = integration) |

> **Mandatory rule:** every full local build keeps the complete sound library (353 files minimum).
> A GitHub clone lacks private audio and is never the dev baseline; restore it first. See `CLAUDE.md`.

> **Verification status.** Automated checks pass. **In-game audio playback is still awaiting confirmation**
> on WoW: Forever. Nothing in this repository should be read as live-verified unless a SESSION_HANDOFF entry
> says it was tested in game.

## Layout

```
ChoppersDeathCounter/        the addon exactly as it installs into Interface\AddOns\ (do not restructure:
  ChoppersDeathCounter.toc   TOC load order and Interface\AddOns\ChoppersDeathCounter\Sounds\... paths depend on it)
  *.lua                      runtime modules (Core, Sounds, SoundData, Announcer, Compat, Settings, ...)
  Sounds/<category>/         approved audio (tracked)
  Sounds/private/            private-only audio (NOT tracked, kept locally)
  Sounds/custom/             users' own sounds (NOT tracked)
  Textures/                  UI texture packet (.tga)
  tools/                     in-addon user tool (custom sound manifest generator)
  *.md / *.csv / *.txt       shipped docs: credits, manifest, audio framework, KWC compatibility
docs/                        project documentation (baseline, audio policy, workflow)
tests/                       automated regression tests (Lua 5.1 via lupa, headless WoW API stub)
tools/                       packaging and verification scripts
SOUND_MANIFEST.csv           every sound: source, licence, redistribution status, SHA-256 (kept identical to the runtime copy)
SOUND_CREDITS.md             attribution (kept identical to the runtime copy)
VERSION                      single source of truth for the version ("1.3.3 build 5")
```

There are no embedded third-party Lua libraries. LibSharedMedia, BigWigs and DBM are used only if the player
has them installed (see `ChoppersDeathCounter/AUDIO_FRAMEWORK.md`).

## Quick start (development)

```powershell
py -m pip install -r tests\requirements.txt
py tools\restore_private_audio.py --from "<full tester ZIP or folder>"   # once per checkout: full library
.\tests\run_tests.ps1                 # full mode: fails if any of the 353+ sounds is missing
.\tools\package.ps1 dev               # FULL dev ZIP into .\dist (restores audio automatically)
.\tools\package.ps1 tester -Build 6   # FULL closed tester ZIP
.\tools\package.ps1 public            # public ZIP: redistributable audio only
```

To try a change in game, build a dev or tester package and install it into a **separate** test client or after
backing up the live addon. Restart WoW fully after installing; `/reload` does not pick up new sound files.

## Commands

`/cdc` settings · `/cdc announcer` · `/cdc sounds` · `/cdc sounddiag [id]` · `/cdc voice` · `/cdc test` ·
`/cdc name|show|hide|lock|unlock|add|undo|set|reset|help`

## Audio and licences

- 353 audio files in the full tester build: 279 redistributable (tracked here), 74 private-only (not tracked).
- 9 further entries are game-client sounds played by sound kit id (no files).
- Public builds include only rows with `In public package = yes` in `SOUND_MANIFEST.csv`.
- See [`docs/AUDIO_POLICY.md`](docs/AUDIO_POLICY.md) and [`SOUND_CREDITS.md`](SOUND_CREDITS.md).

## Related

- Keepers War Command (KWC): optional future integration only. CDC exposes a dormant, versioned API
  (`ChoppersDeathCounterAPI`, version 2). See `ChoppersDeathCounter/KWC_COMPATIBILITY.md`.
- Contributor rules: [`CONTRIBUTING.md`](CONTRIBUTING.md) · AI session notes: [`CLAUDE.md`](CLAUDE.md), [`SESSION_HANDOFF.md`](SESSION_HANDOFF.md)
