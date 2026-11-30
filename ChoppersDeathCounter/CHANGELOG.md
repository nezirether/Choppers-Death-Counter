# Chopper's Death Counter changelog

## 1.3.3 (test build, not published)

### Build 7
- Configure Personal, Party and Raid death sounds separately in the Sound Library.
- Choose Random, Sequential or Shuffle for automatic playback. Sequential follows library order.
- Use the In rotation checkbox, Include All or Exclude All to control automatic audio.
  Excluded sounds stay available for browsing and preview.
- Stop CDC sounds with Stop Sound or `/cdc stop` when the client provides a stoppable handle.

### Build 6
- Random playback retries the previous selection if alternatives fail. A failed start leaves the
  current sound playing. CDC refreshes its library when late SharedMedia providers register sounds.

### Build 5 (staged, not installed)
- Provider framework: catalog of CDC, custom, game-client, installed-addon and LibSharedMedia sounds (BigWigs, DBM and SharedMedia packs appear when they register with LibSharedMedia).
- Library: "Source" button filters by provider; random modes respect it.
- API version 2: catalog enumeration, preview and per-alert assignments (assignments dormant).
- The 200-sound ceiling is removed; all verified, non-duplicate downloads are integrated.
- New third-party clips (DBM defeat and victory sounds, Blizzard voice lines from DBM) are private-only.
- Reusable pipeline `tools\cdc_pipeline.py`.

### Build 4
- `/cdc sounddiag` also reports the client build and which sound functions exist.
- The last diagnostic report and the last playback reply are kept in the saved settings.

### Build 3
- The library offers only categories that contain sounds. South Park and Custom appear once you add a sound to them.

### Build 2: audio playback fix
- Cause found on the test PC: Sound Effects were turned off in the game, and CDC played on the SFX channel,
  so the client played nothing. The original DeathAnnouncer used the Master channel.
- Master is now the default. Saved settings move to Master once; SFX can be selected again.
- A game audio setting that silences the chosen channel is now named in chat.
- Only an explicit refusal or an error counts as failure. A client that returns nothing is not reported as failed
  and never starts a second sound.
- New `/cdc sounddiag [sound id]`.
- Restart WoW completely after installing or updating, so new sound files are picked up.

### Added
- Sound library with individually registered sounds in 15 categories (empty categories are hidden).
- Sound Library view inside the Death Announcer tab: category filter, search, scrolling list, preview, favorites.
- Playback modes: selected sound, random in category, random across all, random favorites, silent.
- Nine sounds played from the game client by sound kit id (Warcraft category).
- Custom sounds through `CustomSounds.lua`, with a PowerShell manifest generator.
- `/cdc sounds`.
- Dormant, versioned compatibility API for Keepers War Command (`ChoppersDeathCounterAPI`).

### Changed
- The voice pack arrows became playback mode arrows plus a "Choose sounds..." button.
- "Voice audio" is now "Death audio". The "Randomize lines" box was removed; it had no effect with one clip per pack.
- A preview no longer starts the 5 second throttle, so it cannot silence a real death.
- A missing selected sound falls back to the default sound; random modes move on to another sound.
- `VoicePacks.lua` was replaced by `Sounds.lua` and the sound manifests.

### Saved settings
- 1.3.2 choices migrate once: an original clip stays selected; "Random - all packs" becomes random within the
  Original category; Silent stays Silent. All other settings and the death total are untouched.

### Unchanged
- Death counting, battleground statistic handling, counter display, fire animations, milestones, visual announcements,
  announcement filters, audio channel choice and duplicate death protection.

### Public release candidate only
- The three original DeathAnnouncer clips are not included because their redistribution rights are unverified.
  The default sound there is "Fallen Hero". A saved original choice is kept and works again with the private build.
  After a 1.3.2 "Random" setting, the random category becomes Comedy.
