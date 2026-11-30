# CDC and Keepers War Command: compatibility framework (API version 2)

Version 2 adds a sound catalog, preview and per-alert assignments; see `AUDIO_FRAMEWORK.md`. Version 1 behaviour is unchanged. For KWC to offer every CDC sound on a per-alert basis later, it would call `EnumerateSounds`, store the chosen id with `SetAssignment("<alert key>", id)` and call `PlayAssignment`. Assignments and playback on behalf of KWC remain dormant, and duplicate death audio is still prevented only by the claim mechanism below.

Status: **prepared, dormant.** Nothing in this release changes how CDC or KWC behave when both are installed.
KWC and KWCC were not modified. KWC does not call this API yet.

## Principles

- CDC and KWC are independent. Neither has a `Dependencies` or `OptionalDeps` entry for the other.
- CDC sends no addon messages and has no death synchronization.
- CDC reads at most `KWC.integrationVersion`. It never writes KWC tables or SavedVariables.
- No audio moves from CDC into KWC. CDC never suppresses a KWC alert.
- KWCC remains the only officer companion. `integrationVersion` stays KWC's contract; this API has its own version.

| KWC owns | CDC owns |
|---|---|
| Tactical death records, World PvP and enemy intelligence, guild synchronization, guild operations | Personal counter, entertainment announcements, death animations, custom sounds, local group announcements, sound library and previews |

## Global

`ChoppersDeathCounterAPI` (CDC's only exported table, besides its slash command and named settings frame).
A consumer must check that it exists and that `apiVersion == 2`, and call it with `pcall`.

| Call | Active now | Result |
|---|---|---|
| `GetInfo()` | yes | `{apiVersion, version, ready, coordinationActive}` |
| `OpenSettings(page)` | yes | Opens the unified window. `page`: `"counter"` (default), `"announcer"`, `"library"`. `false` before login completes or on failure |
| `RegisterListener(owner, fn)` | dormant | `false, "dormant"` |
| `UnregisterListener(owner)` | yes | Removes a listener |
| `ClaimDeathAudio(owner, guid)` | dormant | `false, "dormant"` |
| `WantsDeathAudio()` | dormant | `false` |

## Detection

KWC side (proposed):

```lua
local api = ChoppersDeathCounterAPI
if type(api) == "table" and api.apiVersion == 2 then
    local ok, opened = pcall(api.OpenSettings, "announcer")
end
```

CDC side: `CDC.Compat:KWCStatus()` returns `absent`, `disabled`, `not_loaded`, `incompatible` or `available`.
It is on demand and read only; nothing calls it automatically in 1.3.3.
`available` means the `KeepersWarCommand` addon is loaded and `KWC.integrationVersion == 1`.

## Death event (dormant)

`fn(event, data)` with `event == "DEATH_ANNOUNCED"`, raised when CDC's own announcer reports a death:
`data = {guid, name, isSelf, audioPlayed, time}`. Local only. Secret values are never passed on.
It follows the player's CDC announcement filters, so it is **not** a tactical death record and KWC must not use it as one.
Each listener is isolated with `pcall`.

## Avoiding double death audio (dormant)

Today KWC plays sound kit 8959 for its own World PvP death alert, which concerns guild members; CDC plays for
the player and their group. A guild member in the group can therefore trigger both. Two options, to be chosen at activation:

1. **KWC first:** KWC calls `ClaimDeathAudio("kwc", guid)` before CDC observes the death. CDC keeps its visual notice and stays quiet for that GUID for 5 seconds.
2. **CDC first or either order (recommended):** KWC asks `WantsDeathAudio()` and, with the user's consent through a KWC setting, skips only its own sound.

Limitation: CDC detects deaths by polling every 0.25 s plus events. A claim made after CDC already played has no effect,
so option 1 depends on ordering. KWC's alerts also carry names rather than GUIDs on some paths; matching must be settled on the KWC side.

## To activate later (needs approval)

1. Decide the audio option and add a user setting.
2. Set `ACTIVE = true` in `Compat.lua`.
3. Add the guarded calls in KWC, with tests for each of: CDC absent, disabled, older, newer API.
4. Test in game with both addons.
5. Raise `API_VERSION` only for an incompatible change.
