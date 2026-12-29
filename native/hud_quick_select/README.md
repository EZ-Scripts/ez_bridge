# Weapon wheel

> From [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis (GPL v3, see ../LICENSE.md). Changed for
> ez_bridge on 25 Dec 2026: only the wheel's frame and its rank bar. The script items for the wheel slots, the plain slot
> backgrounds and every command are left out.

The game draws Red Dead Online's panels beside the weapon wheel, empty in RedM. With this module:

- **Top left, rank bar:** hidden until a script fills it.
- **Top right, horse info and ability cards:** hidden while the game has nothing to show in them.

| Export | What it does |
| --- | --- |
| `exports.ez_bridge:WheelSetRankBar({ rankText = '12', header = 'Title', xpValue = 40, xpMax = 100 })` | Writes the values you give, the others stay. `xpMax = 0` hides the bar |

Other values: `xpMin`, `headerAlpha` (0 to 100), and `shieldCustom`, `shieldTxd`, `shieldTexture` for another picture as the
shield. `header` takes colours (`~COLOR_GOLD~text~s~`). ez_playtime fills the bar, so another script shouldn't.

`stream/hud_quick_select/screens_hud_quick_select_wheel_menu_host_p8zjaadij.ymt` is Senexis' file without the
`HudWheelScriptDesc` item, which needs his other wheel files.
