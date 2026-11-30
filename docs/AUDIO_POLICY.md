# Audio policy

`SOUND_MANIFEST.csv` is the record for every sound. The column **In public package** decides where a file may go.

| In public package | Git | Full local builds (dev, tester) | Public build |
|---|---|---|---|
| `yes` | tracked | **always included** | included |
| `no` | **ignored** (`.gitignore`), kept locally and restored automatically | **always included** | **excluded** |

**Mandatory:** full local builds never lose a sound because of its redistribution status. See `CLAUDE.md`.

- Private-only files live in `ChoppersDeathCounter/Sounds/private/` plus the three original DeathAnnouncer clips
  `Sounds/legacy_*.mp3`. They are registered only by `SoundDataPrivate.lua`.
- A public build replaces `SoundDataPrivate.lua` with an empty stub, drops private files and the tester notices,
  and ships a manifest containing only public rows. The default sound falls back from `legacy_death` to
  `rpg_death_01` when the original clip is absent.
- Never delete private audio. Never commit it. Never upload the full tester ZIP.
- New audio: add a manifest row (source URL, creator, licence, attribution, status, SHA-256) **before** the file
  is used. Unknown or unverifiable rights mean `no`.
- A tests failure in "public/private mix-up" blocks packaging.

## Known gaps

- `SOUND_CREDITS.md` is one file covering private and public audio. A public-only edition should be generated
  before the first public release.
- No clip has been listened to one by one.
