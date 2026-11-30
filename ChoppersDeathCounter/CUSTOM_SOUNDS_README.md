# Adding your own sounds to CDC 1.3.3

WoW addons cannot search folders while the game runs, so every sound has to be listed in a manifest.

## Steps

1. Close WoW.
2. Copy your files into `Interface\AddOns\ChoppersDeathCounter\Sounds\custom\`.
   Use MP3 (44.1 kHz recommended) or OGG. Use only files you are allowed to use.
3. Rebuild the manifest. In PowerShell, from the `ChoppersDeathCounter` folder:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\New-CustomSoundManifest.ps1
   ```

   Or edit `CustomSounds.lua` by hand:

   ```lua
   CDC.CustomSounds = {
       { name = "My Death Sound", file = "my_death_sound.mp3", category = "custom" },
   }
   ```

4. Start WoW. A `/reload` is not enough for newly added files.
5. Type `/cdc sounds`, choose the category, select the sound and press **Preview selected**.

The Custom and South Park categories are hidden until they contain a sound.

## Fields

| Field | Required | Meaning |
|---|---|---|
| `file` | yes | File name relative to `Sounds\custom\`. `.mp3` or `.ogg`. No `..`. |
| `name` | no | Name shown in the list (60 bytes shown). |
| `category` | no | `custom` (default), `warcraft`, `videogames`, `southpark`, `comedy`, `memes`, `screams`, `gameover`, `announcers`, `retro`, `horror`, `fantasy`, `military`, `animals`, `original`. |

South Park or game clips you have obtained yourself can be listed with `category = "southpark"` or `"videogames"`.

## If something goes wrong

- A listed file that is missing does not cause an error. Preview reports that it could not be played; a random mode moves on to another sound; a selected missing sound falls back to the default.
- An invalid entry is skipped. A syntax error in `CustomSounds.lua` disables only your custom list.
- Two files whose names differ only by extension or punctuation count as the same entry; rename one.
- The generator overwrites `CustomSounds.lua` and keeps the previous one as `CustomSounds.lua.bak`. It skips file names with unusual characters.
- **Updating the addon can overwrite `CustomSounds.lua`.** Back up that file and `Sounds\custom\` first.
- Do not redistribute an addon folder containing files you only have personal rights to.
