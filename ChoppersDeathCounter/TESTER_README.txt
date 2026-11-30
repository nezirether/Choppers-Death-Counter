CHOPPER'S DEATH COUNTER 1.3.3 BUILD 5 - FULL PRIVATE TESTER BUILD
CLOSED TESTING ONLY. Do not repost, upload or share beyond the testers you were given this file by.
This build contains audio whose redistribution rights are unverified or limited to personal use
(see SOUND_MANIFEST.csv, column "In public package", and SOUND_CREDITS.md). It also contains the three
original DeathAnnouncer clips.

INSTALL
1. Close World of Warcraft completely.
2. Delete any older ChoppersDeathCounter folder (settings are stored separately and are kept).
3. Extract this ZIP so this file exists:
   World of Warcraft\_forever_\Interface\AddOns\ChoppersDeathCounter\ChoppersDeathCounter.toc
4. Start WoW. Restart fully after installing; /reload does not pick up new sound files.

COMMANDS
/cdc                  settings (Death Counter tab)
/cdc announcer        Death Announcer tab
/cdc sounds           Sound Library
/cdc sounddiag        sound report plus up to 4 test sounds, 6 seconds apart
/cdc sounddiag <id>   same for one sound id (for example toon_bonk_01)
/cdc voice            preview the announcer
/cdc test             fire animation test
/cdc name <name>, show, hide, lock, unlock, add, undo, set <number>, reset, help

LIBRARY
< > arrows pick a category; search by name; click a sound and press Preview; tick the box for favorites.
"Source" filters by provider (CDC Library, Game Client, Installed Addons, BigWigs/DBM/SharedMedia when registered).
"On death play": selected, random in category, random all, random favorites, silent. Channel defaults to Master.

KNOWN ISSUES
- Audio playback is not yet confirmed on WoW: Forever by the developer. Please report whether you hear sounds.
- No clip was listened to one by one; some may be quiet, clipped or oddly trimmed.
- The nine Warcraft entries use unverified in-game sound ids.
- BigWigs, DBM and SharedMedia sounds appear only if those addons register them with LibSharedMedia (untested).
- Installed-addon sounds exist only for EllesmereUI and BugSack.

FEEDBACK
Send: client version, what you did, expected vs actual, Lua error text (BugSack), the /cdc sounddiag chat output,
which sounds you could or could not hear, and any too loud, quiet or cut off.
