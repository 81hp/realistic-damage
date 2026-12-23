# Realistic Damage

Your bullets hit harder. By default the guns you fire do 3x the game's damage, so an unarmoured enemy drops after a few pistol hits instead of a whole magazine. Damage you take is not changed.

A VISE Luau script for GTA VI build 1.0.2.1. Version 1.0.0, by 81hp_.

## Features

- 3x bullet damage for the player's own guns (damage type 4, BULLET). The multiplier can be set from 0.1 to 10.
- Melee, explosions, fire and rubber bullets are left alone by default. You can add damage types in the settings.
- Only the player's outgoing damage is changed (`PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE` on the player's own ped). Other characters and the damage you take stay as they are.
- The game puts the value back to 1.0 on a new player ped (respawn, loading a save, switching between Jason and Lucia). The script checks once a second and sets it again.
- On a character switch the old character goes back to 1.0. When the script is turned off, removed or reloaded, the player goes back to 1.0.
- A broken or missing settings file never stops the script: it logs the problem and uses safe values.

## Requirements

- Windows 10 or 11, 64-bit.
- GTA VI, game build **1.0.2.1**.
- [VISE](https://github.com/letilav0/VISE) with its Luau plugin (`vise-luau.asi`, part of the normal VISE install). Used with VISE 0.8.0. The script only uses basic VISE Luau calls (`vise.native.call`, `vise.on_tick`, `vise.on_unload`, `require`), which are still in VISE 0.9.5, and the four natives it calls (`PLAYER::PLAYER_PED_ID`, `ENTITY::DOES_ENTITY_EXIST`, `PED::_GET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE`, `PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE`) are in VISE's 1.0.2.1 native list in 0.9.5 too. Its offline tests pass on both VISE 0.8.0 and 0.9.5; in game it was only used on 0.8.0.

## Installation

1. Install VISE first.
2. Open the ZIP. It has the same layout as the game folder:
   ```
   bin\scripts\realistic_damage.luau
   bin\scripts\lib\realistic_damage_config.luau
   ```
3. Copy the `bin` folder into the folder that holds your game's `bin` folder (the `bin` folder with VISE's `scripts` folder). If your VISE install has its `scripts` folder right next to the game .exe instead, copy the contents of `bin\scripts` into that `scripts` folder.
4. Start the game. `vise.log` should show `[realistic-damage] v1.0.0 loaded: on, 3.00x, damage types 4`.

## Updating or removing

- **Update:** replace `realistic_damage.luau`. Back up `lib\realistic_damage_config.luau` first if you changed it, because the ZIP has the default one.
- **Turn off:** set `enabled = false` in `lib\realistic_damage_config.luau`. VISE reloads the script within a second or two, no restart needed.
- **Remove:** delete `scripts\realistic_damage.luau` and `scripts\lib\realistic_damage_config.luau`. The mod doesn't change your save or any game file.

## How to use / settings

`bin\scripts\lib\realistic_damage_config.luau`. Save it while the game runs and VISE reloads the script.

| Setting | Default | Meaning |
|---|---|---|
| `enabled` | `true` | `false` = normal game damage (1.0x). |
| `multiplier` | `3.0` | How much harder your bullets hit. 1.0 = game damage. Allowed 0.1 to 10; values outside are clamped, a non-number means 1.0. |
| `damage_types` | `{ 4 }` | The game's damage type numbers that get the multiplier. 4 = BULLET. If 4 alone seems to change nothing for a weapon, try `{ 3, 4 }`. |

3.0 is a starting point, not a measured value. Enemies still too spongy: raise it. Dropping from one or two hits: lower it.

## Known limits

- Used in normal play on build 1.0.2.1 with VISE 0.8.0 (a build with two small local fixes; one of them retries a failed thread pause). Tested offline in VISE's mod test host (`tests/`) on VISE 0.8.0 and 0.9.5. Not tried in game on other VISE versions.
- While the script is on it sets your multiplier again every second. If a mission sets its own damage multiplier on the player, the script's value wins.
- It changes how hard your bullets hit whatever the game routes through this multiplier. It was only tried against people.
- Other game builds: the script asks VISE to call the natives by name. If they are missing or fail, it logs that once and does nothing else.

## Running the tests

The tests run the real script against a fake game in VISE's offline mod test host. You need a VISE build (`vise-mod-test.exe`, `vise-luau.asi`) and the VISE source tree:

```
VISE_DIR=/path/to/VISE VISE_MOD_TEST=/path/to/vise-mod-test.exe VISE_LUAU_ASI=/path/to/vise-luau.asi bash tests/run.sh /tmp/rd-test
python tools/package.py
```

## Source and license

Source: https://github.com/81hp/realistic-damage

MIT license, see `LICENSE`.

## Disclaimer

Not affiliated with or endorsed by Rockstar Games, Take-Two Interactive or VISE. For single player only. Use at your own risk and keep a backup of your saves.
