# CDC closed tester guide

This is the repository copy of the tester instructions. The text that ships in each tester package is
`ChoppersDeathCounter/TESTER_README.txt`; keep both in step.

**Closed testing only.** Tester builds contain audio whose redistribution rights are unverified or limited to
personal use. Do not repost, upload or share them.

## Install
1. Close World of Warcraft completely.
2. Back up, then delete, any older `ChoppersDeathCounter` folder. Settings are stored separately and are kept.
3. Extract so this file exists: `World of Warcraft\_forever_\Interface\AddOns\ChoppersDeathCounter\ChoppersDeathCounter.toc`
4. Start WoW. Restart fully after installing; `/reload` does not pick up new sound files.

## What to test (build 5)
- `/cdc sounddiag` — do you hear the test sounds? Copy the chat output.
- `/cdc sounddiag toon_bonk_01` — one known sound.
- Die with "On death play" set to a selected sound, then to random.
- Library (`/cdc sounds`): preview several categories, the Source filter, favorites.
- If you run BigWigs, DBM or SharedMedia: do their sounds appear under Source?

## Known issues
- Audio playback is not yet confirmed on WoW: Forever.
- No clip was listened to one by one; some may be quiet, clipped or oddly trimmed.
- The nine Warcraft entries use unverified in-game sound ids.
- BigWigs/DBM/SharedMedia sounds appear only if those addons register with LibSharedMedia (untested).
- Installed-addon sounds exist only for EllesmereUI and BugSack.

## Report
Client version, what you did, expected vs actual, Lua error text (BugSack), the `/cdc sounddiag` output,
which sounds you could or could not hear, and any that were too loud, quiet or cut off.
