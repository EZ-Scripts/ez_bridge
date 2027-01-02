# Money

> From [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis (GPL v3, see ../LICENSE.md). Changed for
> ez_bridge on 25 Dec 2026: commands replaced by exports, the pop-up at the top right removed, a counter of our own added
> at the bottom right, and only the three HUD files streamed (no pause menu, minigame, role, reward or lobby screens).

The game's own cash and gold counter, at the bottom right of the screen. Order: cash, gold, ID. The digits roll
when a value changes. Without gold, the cash moves up to the ID.
The game's counter has no minus. Below $0 it shows the amount owed, and a minus (`TXT_EzMinus`) goes in front, placed by the
number of digits (`cashDigits`). Red digits aren't possible: the game can't recolour its counter, and as a mask over a red box it
lets the whole box through.

| Export | What it does |
| --- | --- |
| `exports.ez_bridge:MoneySet({ cash = 12.5, gold = 3 })` | Writes the values you give. Returns whether one changed |
| `exports.ez_bridge:MoneySetId('ID 12')` | Text to the right of the money, light grey with a gap so it doesn't read as another amount (`TXT_EzId` in the .ymt). Empty = none |
| `exports.ez_bridge:MoneySetPlace(right, bottom, size)` | Distance of the row from the bottom right corner of the safe area (972 units high) and its size (1.0 = the game's own). ez_hud sets it from its config |
| `exports.ez_bridge:MoneySetVisible('hud', bool)` | Shows or hides the counter. Hidden until a script shows it |
| `exports.ez_bridge:MoneySetVisible('gold' or 'tokens', bool)` | Shows or hides gold or role tokens on it. Cash can't be hidden on its own |

Display only: it never reads or changes a player's real money. ez_hud feeds it, so other scripts don't need to call
anything. The data is in `ScriptDatastoreRoot.HudMoney` (`cashBalance`, `goldBalance` in cents, `roleTokenBalance`,
`goldVisible`, `roleTokenVisible`, `hudVisible`, `idText`, `cashDigits`,
`minusText`, and for our gold `goldCash`, `goldWidth`, `goldLeft`).

The game's own counter always puts gold left of the cash. So the first counter has its gold off, and `CANVAS_EzGold` holds a
second one with 0 cash, of which a mask (`RECT_EzGoldMask`) only shows the gold. Both roll like the game does. The script
works out how much room the gold needs from its number of digits (`goldWidth` in `client/client.lua`).

## Where it is

`PAN_EzMoney` at the end of `stream/hud_money/screens_hud_mp_mp_hud_generic_root_ifafaaagu.ymt`: the money, then the ID text,
right aligned. That screen isn't tied to the radar or the ammo. Good to know when changing it:

- It only covers the game's safe area (the player's own setting) and cuts off everything outside.
- Its units are real pixels, so `VB_EzMoneyScreen` scales our part to 972 units for the height of the safe area.
- `MoneySetPlace` moves and scales the row while the game runs, through the dictionaries in `PAN_EzMoneySize`.

Tried and dropped: the money and ammo widget (disappears with a gun out) and the radar cores widget (moves with the radar).

The game's own counter at the top right is switched off in the two `widgets_hud_money...` files (`MONEY_SCALER` hidden, its
visibility and money animation behaviours removed). The game opened it by itself and it pushed the ammo down.
