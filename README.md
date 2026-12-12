# Loot Shimmer (`ae_ls.kpf`)

**Author:** Aftonstjarna

Makes uncollected loot in *Thief: The Dark Project Remastered* emit a 3D magical shimmer sound that drops off naturally with distance, is audible only to the player, and stops as soon as the loot is collected.

## Features

- **3D positional distance dropoff:** Plays a mono 44.1 kHz shimmer loop anchored to nearby uncollected loot using the engine's native 3D spatialization, room acoustics, and distance attenuation.
- **Player-only audio:** Triggers direct positional audio without emitting AI sound stimuli, so guards and other creatures never react to the shimmer.
- **Immediate collection cutoff:** Halts the loop as soon as a piece of loot is picked up or destroyed, and supports loot stored inside chests, footlockers, or carried on NPC belts.
- **Save-safe & mission-wide:** Works across all base missions, *Thief Gold* missions, Fan Missions, and existing savegames without modifying mission files.
- **Optional MCM settings:** Toggle the cue, set the audible range (`25`–`85 ft`), cap simultaneous voices (`1`–`8`), choose whether chest/belt loot emits sound, and optionally mute shimmer until the mission's Expert loot target is reached under **Extras → Mod Config → Loot Shimmer**.

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder (`$GAME_DIR`)
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Extract `ae_ls-<version>.zip` directly into `$GAME_DIR/` so
   `mods/ae_ls.kpf` goes into `$GAME_DIR/mods/`.
3. Launch the game, open **Extras** → **Mods**, enable **Loot Shimmer**, and
   click **Apply**.
   *(Alternatively, add `kpf:/mods/ae_ls` to `mod_path` in `cam_user.cfg`.)*

No `local/` folder setup or `-local` launch option is needed.

## Configuration (Optional)

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, all options appear automatically under **Extras** → **Mod Config** →
**Loot Shimmer**.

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
| `ls_enabled <0\|1>` | `1` | Enable player-only positional shimmer audio on nearby uncollected loot. |
| `ls_range <float>` | `55` | Maximum distance in feet at which uncollected loot starts shimmering (clamped `15`–`90`). |
| `ls_max_voices <int>` | `4` | Maximum number of closest loot sources playing simultaneously (clamped `1`–`8`). |
| `ls_include_contained <0\|1>` | `1` | Also emit shimmer audio from containers and NPCs holding uncollected loot. |
| `ls_mute_until_expert_loot <0\|1>` | `0` | Mute loot shimmer until the mission's Expert loot target has been reached (applies on all difficulties; unmuted in missions with no loot target). |

## Credits

- **Shimmer sound effect:** `liecio` (Pixabay, asset #190030).

## Changelog

### v1.0.0
- Initial stable release: adds a player-only 3D positional shimmer sound to nearby uncollected loot (including chest, footlocker, and NPC belt loot) with native distance attenuation and room acoustics, immediate cutoff upon collection, and optional MCM / `cam_user.cfg` settings (`ls_enabled`, `ls_range`, `ls_max_voices`, `ls_include_contained`, `ls_mute_until_expert_loot`).

## AI Notice

This mod and its documentation were created with AI assistance; the maintainer reviews and playtests all output.
