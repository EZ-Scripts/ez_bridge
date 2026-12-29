# Native UI modules

The game's own menus and HUD, filled by script. One folder per module here, its game files in `stream/<module>/`.

## Credits

The modules are from [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by **Senexis**, licensed under the
GNU General Public License v3.0 ([LICENSE.md](LICENSE.md)). That licence covers this folder and `stream/`. Each
module's `client.lua` says at the top what was changed and when.

## Modules

| Module | Exports | What it does | Used by |
| --- | --- | --- | --- |
| [hud_attribute_status_meters](hud_attribute_status_meters/README.md) | `exports.ez_bridge:Meters...` ([list](hud_attribute_status_meters/docs/EXPORTS.md)) | Orders and hides the radar cores, adds up to five custom ones | ez_hud: `custom0` hunger, `custom1` thirst, `custom2` voice, `custom3` stress |
| [hud_money](hud_money/README.md) | `exports.ez_bridge:Money...` | The game's cash and gold counter, bottom right, with rolling digits | ez_hud |
| [hud_quick_select](hud_quick_select/README.md) | `exports.ez_bridge:WheelSetRankBar` | The rank bar beside the weapon wheel, and hides the empty horse box | ez_playtime |
| [app_help_menu](app_help_menu/README.md) | `exports.ez_bridge:Help...` ([list](app_help_menu/docs/EXPORTS.md)) | The game's Help pages with your own tiles and articles | ez_help |

Only a game file, no script: `stream/hud_widgets/` (from Senexis' `hud_widgets`, unchanged) hides the empty Red Dead Online ability
cards above the ammo, which RedM draws as four white blocks.

`custom0` to `custom3` are in a row above the game's cores, `custom4` is on the game's own line and free. `rpg_core_stress.ytd` (brain) was drawn for ez_bridge, the other icons came with the module. `MetersSetOrder` sets the order for everyone, so a script that adds a core shows it
with `MetersSetVisible` and leaves the order to ez_hud.

## Adding a module

1. Copy its `client/`, `shared/` and `docs/` to `native/<module>/`, and its `stream/` files to `stream/<module>/`
   (the server only streams from the `stream` folder in the resource root).
2. Leave out `demo.lua` and remove the test commands, players could run them. Say so at the top of `client.lua`,
   with the date (the licence asks for it).
3. Under that note in `client.lua` add `local exports = NativeExports('<Prefix>')`, with a prefix no other module has.
   The rest of the file stays as it came, so updating is easy.
4. A resource name in its own code (`exports['app_x']`, `exports.app_x`) has to become `exports.ez_bridge` with the
   prefix. Files in `shared/` make globals: check that no other module uses the same names.
5. Add its scripts to `fxmanifest.lua` under `native/native.lua`, `shared/` before `client/`. If it lists a
   `dependency` on another module, add that one first.
6. Add it to the table above and raise the version in `fxmanifest.lua` and `ui/ez.js`.

Never run the original resource next to the module here. Stream changes need a server restart, and players have to
restart RedM.
