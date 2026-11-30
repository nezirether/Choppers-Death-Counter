# Roadmap

Order matters. Nothing below is started.

## Now: confirm build 5 in game
1. Install build 5 on the test PC (back up the live addon first), restart WoW fully.
2. `/cdc sounddiag` and `/cdc sounddiag toon_bonk_01`: record what is heard, the client build and the reply.
3. Die once with a selected sound, once with random mode. Preview from the library.
4. Check the nine game-client sound kit ids; replace or remove any that do not play.
5. With BigWigs / DBM / SharedMedia installed, check that their LibSharedMedia sounds appear under Source.

## Next: housekeeping (no behaviour change)
- Bring the home-PC dev tools into the repo: `cdc_pipeline.py`, `process_audio.py`, `Install-CDC.ps1`, `sources.json`.
- Generate a public-only `SOUND_CREDITS.md` for public packages.
- Fix the doc mismatch in `KWC_COMPATIBILITY.md` (examples say `apiVersion == 1`; runtime is 2).
- Listen-through pass of all clips; flag quiet, clipped or badly trimmed files in the manifest.

## Later
- UI redesign: **texture packet first**, approved visually before any Lua UI work. One unified window.
- Optional KWC integration through the existing dormant API. CDC stays standalone; KWC must not duplicate the
  audio engine.
- First public release (owner approval required).

## Not planned
- Monetization of any kind.
