# CDC 1.3.3 development report (2026-11-29)

Baseline: `CDC-1.3.2-ORIGINAL-SOUNDS-PRIVATE-TEST.zip`. Not published. **Live audio acceptance is required before release.**

## Build 5 (staged only; installed addon is still build 4)

**Playback is still unconfirmed.** The saved settings contain no `lastDiag` or `lastPlay`: they were last written
at 14:27, before build 4 was installed, and WoW was not running when checked. Build 5 stays out of the game folder
until `/cdc sounddiag` has been run and heard.

What was added: provider framework and API version 2 (`AUDIO_FRAMEWORK.md`), source filter in the library,
installed-addon audio references (16 EllesmereUI sounds incl. Wilhelm, 1 BugSack), LibSharedMedia/BigWigs/DBM entries
through LibSharedMedia (untested against real addons), `tools\cdc_pipeline.py`, `tools\Install-CDC.ps1`, rollback ZIP.

Sources actually used: GitHub archives of DBM-SoundEventsPack, DeadlyBossMods and BigWigs (cached under `cache\github`);
the 6,076 BigWigs_Voice and 451 DBM-VEM files were downloaded, inventoried (`SOURCE_CANDIDATES.csv`) and not staged: text-to-speech
or boss callouts with no licence for bundling and no use as death sounds. Everything staged from DBM is **private only**
(the packs' own licences do not cover the third-party game audio inside). Sources that could not be used are in `tools\sources.json`.
Not reachable by an authorized CLI route: SharedMedia and WeakAura sound packs, LTSounds, Bloom Media, Yukero, JCS, Wipe & Win
Lines (CurseForge file API needs a key; no GitHub releases found), Kenney, Freesound, Pixabay, sfxjar, BigSoundBank, Mixkit, Myinstants.
No clip was listened to.

## Build 2: live playback bug

First live report: "That sound could not be played."

| Checked on the test PC | Finding |
|---|---|
| `Config.wtf` | `Sound_EnableSFX "0"` (Sound Effects off), Master volume 1 |
| Saved CDC settings | `annChannel = "SFX"` (old default) |
| Installed files | All package entries present and identical to the ZIP |
| Paths | Match the files on disk |
| Game process | Started 13:16, before the 1.3.3 files were installed, and not restarted |
| Original DeathAnnouncer | Plays MP3 on `"Master"` |

Primary cause: a silenced channel. Possible second cause: the running client may not see files added after it started
(not verified on Forever). MP3 is kept; no evidence points to the encoding, and WAV was not tested.
The fix is **not** confirmed until sounds are heard.

The installed folder also holds leftovers from earlier versions (180 old generated voice clips, `VoicePacks.lua`,
`README-1.3.0.txt`). Build 2 does not load them. Delete the addon folder before installing for a clean copy.

## Sound library

| | Private test | Public candidate |
|---|---:|---:|
| Audio files | 200 | 166 |
| of which new in 1.3.3 | 197 | 166 |
| of which original DeathAnnouncer | 3 | 0 |
| In-client WoW sounds (no files) | 9 | 9 |
| Selectable entries | 209 | 175 |

220 source recordings were downloaded (112 Kaino.dev, 94 SoundBible.com, 14 Internet Archive). Splitting multi-take
recordings gave more clips; one identical download and the extra variants and takes were left out to keep the
library at 200 files. `SOUND_INVENTORY.md` lists every omission and the count per category.

- South Park and Custom have no sounds and are hidden (build 3). No licensed South Park audio was found.
- Announcers & Voices has only 4 clips and no professional announcer set. The Kenney packs could not be fetched.
- Video Games holds generic game-style effects. No audio from any named game was downloaded.
- Warcraft holds only the nine in-client sounds, whose ids are unverified in WoW: Forever.
- Kaino.dev sounds are published by that library as CC0; how they were made is not stated. None are voice lines.
- No clip was listened to. Takes split from the Internet Archive recordings (including "Wilhelm Session Take")
  were cut by silence detection and may include studio slates or the wrong take. Use `AUDITION.html`.

## Licences

Public candidate: only clips labelled CC0, Public Domain or CC BY 3.0 by their source. CC BY credits ship in
`SOUND_CREDITS.md`; **the CurseForge description should link to or repeat them**. Labels from SoundBible.com are
user-submitted and were not independently verified.

Private only: 3 originals (unverified), 17 personal-use-only, 11 Sampling Plus, 3 non-commercial. "Personal use only"
may not permit passing the private ZIP to other testers.

## KWC compatibility framework results

| Requirement | Result |
|---|---|
| Versioned API | `ChoppersDeathCounterAPI`, `apiVersion = 1` |
| KWC detection | On demand, read only: absent / disabled / not loaded / incompatible / available |
| Open unified settings | `OpenSettings("counter" / "announcer" / "library")`, active |
| Death event interface | Prepared, dormant (`RegisterListener` returns `false, "dormant"`) |
| Duplicate audio prevention | Claim and query calls prepared, dormant. Ordering limitation documented |
| Independent SavedVariables | CDC still uses only `ChoppersDeathCounterDB` |
| Missing or incompatible companion | No errors in offline tests |
| Dependencies, network traffic, KWC/KWCC changes | None |

Offline tests cover the dormant behaviour, and activate the framework only inside the test. Nothing was tested with a
real KWC installation. See `KWC_COMPATIBILITY.md`.

## Live acceptance checklist

0. Close WoW, replace the addon folder, start WoW. Run `/cdc sounddiag` and note which tests are audible.
1. Load with only CDC enabled; confirm no Lua errors and the old death total.
2. `/cdc sounds`: check layout, search, scrolling, favorites, preview on SFX and Master.
3. Preview each Warcraft entry; remove any that are silent.
4. Die once: one sound, one count. Release and resurrect: no repeat.
5. Check a group member death, a battleground, a dungeon and a raid with their toggles.
6. Check counter animations at 10, 50 and 100 (`/cdc set 9`, then `/cdc add`).
7. Add one custom file with the generator and restart.
8. Run once with KWC enabled; confirm both behave as before.
9. Repeat steps 1 to 4 with the public candidate.
