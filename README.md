# Loot Sparkle (`ae_ls.kpf`)

**Author:** Aftonstjarna

Makes uncollected loot in *Thief: The Dark Project Remastered* emit a 3D magical sparkle sound that drops off naturally with distance, is audible only to the player, and stops as soon as the loot is collected.

## Features

- **3D positional distance dropoff:** Plays a mono 44.1 kHz sparkle loop anchored to nearby uncollected loot using the engine's native 3D spatialization, room acoustics, and distance attenuation.
- **Player-only audio:** Triggers direct positional audio without emitting AI sound stimuli, so guards and other creatures never react to the sparkle.
- **Immediate collection cutoff:** Halts the loop as soon as a piece of loot is picked up or destroyed, and supports loot stored inside chests, footlockers, or carried on NPC belts.
- **Save-safe & mission-wide:** Works across all base missions, *Thief Gold* missions, Fan Missions, and existing savegames without modifying mission files.
- **Optional MCM settings:** Toggle the cue, set the audible range (`25`–`85 ft`), cap simultaneous voices (`1`–`8`), choose whether chest/belt loot emits sound, and optionally mute sparkles until the mission's Expert loot target is reached under **Extras → Mod Config → Loot Sparkle**.

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder (`$GAME_DIR`)
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Extract `ae_ls-<version>.zip` directly into `$GAME_DIR/` so
   `mods/ae_ls.kpf` goes into `$GAME_DIR/mods/`.
3. Launch the game, open **Extras** → **Mods**, enable **Loot Sparkle**, and
   click **Apply**.
   *(Alternatively, add `kpf:/mods/ae_ls` to `mod_path` in `cam_user.cfg`.)*

No `local/` folder setup or `-local` launch option is needed.

## Configuration (Optional)

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, all options appear automatically under **Extras** → **Mod Config** →
**Loot Sparkle**.

You can also set options manually in `cam_user.cfg` inside your Saved Games config
folder:

- **Windows:**
  ```text
  %USERPROFILE%\Saved Games\Nightdive Studios\Thief Remastered\
  ```
- **Linux / SteamOS (Proton):**
  ```text
  ~/.local/share/Steam/steamapps/compatdata/4200960/pfx/drive_c/users/steamuser/Saved Games/Nightdive Studios/Thief Remastered/
  ```

### Settings (`cam_user.cfg`)

| Setting | Default | Description |
|---|---|---|
| `ls_enabled <0\|1>` | `1` | Enable player-only positional sparkle audio on nearby uncollected loot. |
| `ls_range <float>` | `55` | Maximum distance in feet at which uncollected loot starts sparkling (clamped `15`–`90`). |
| `ls_max_voices <int>` | `4` | Maximum number of closest loot sources playing simultaneously (clamped `1`–`8`). |
| `ls_include_contained <0\|1>` | `1` | Also emit sparkle audio from containers and NPCs holding uncollected loot. |
| `ls_mute_until_expert_loot <0\|1>` | `0` | Mute loot sparkles until the mission's Expert loot target has been reached (applies on all difficulties; unmuted in missions with no loot target). |

## Credits

- **Magic Sparkle sound effect:** `liecio` (`liecio-magic-sparkle-190030`).

## Changelog

### v1.0.0-beta.1
- Initial beta release (pending playtesting): added player-only positional sparkle audio (`ae_lootsp.wav`) for nearby uncollected loot with native 3D distance attenuation, immediate cutoff on collection, container/NPC emitter support, and MCM configuration (`ls_enabled`, `ls_range`, `ls_max_voices`, `ls_include_contained`, `ls_mute_until_expert_loot`).

## AI Notice

This mod and its documentation were created with AI assistance; the maintainer reviews and playtests all output.
