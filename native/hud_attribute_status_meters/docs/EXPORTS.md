# Attribute Status Meters: exports

Call the exports as `exports.ez_bridge:Meters<Name>(...)`. Back to [README](../README.md).

`core` is one of `health`, `stamina`, `deadeye`, `horse_stamina`, `horse_health` (stock) or `custom0` to `custom4`
(custom). An unknown name, or a stock core passed to a custom-only export, raises an error.

## Track

| Export | Arguments | Effect |
| --- | --- | --- |
| `MetersSetOrder(cores)` | list of core names | Puts these cores first on the track, in this order; the others follow in their current order. |
| `MetersGetOrder()` | | Returns the full order, front first. |
| `MetersSetVisible(core, visible)` | bool | Shows or hides a core. Stock cores start visible, custom cores hidden. |

Each visible core takes the next free position in the order, so hidden cores leave no gap. Positions run out after
ten cores; visible cores past that are hidden. The default order is the stock order followed by `custom0` to
`custom4`, which gives the stock layout.

## Custom cores

| Export | Arguments | Effect |
| --- | --- | --- |
| `MetersSetCoreTexture(core, txd)` | dictionary name or hash | Core icon dictionary (frames `core_state_0..15`). A name is also requested for streaming. |
| `MetersSetCore(core, percent)` | 0-100 | Core icon fill, mapped to frame 0-15. |
| `MetersSetCoreState(core, state)` | 0-15 | Core icon frame. |
| `MetersSetMeter(core, percent)` | 0-100 | Ring fill, as a percentage of the ring track. |
| `MetersSetRingLength(core, tenths)` | 1-10 | How much of the circle the ring track covers. |
| `MetersSetCoreColor(core, color)` | colour name or hash | Core icon colour, e.g. `'COLOR_RED'`. |
| `MetersSetRingColor(core, color)` | colour name or hash | Ring fill colour. |

`MetersSetCore`, `MetersSetCoreState` and `MetersSetMeter` play the stock damage or regeneration flash when the value drops or rises.

Example:

```lua
local bridge = exports.ez_bridge
bridge:MetersSetCoreTexture('custom0', 'my_core_thirst')
bridge:MetersSetMeter('custom0', 40)
bridge:MetersSetCoreColor('custom0', 'COLOR_BLUELIGHT')
bridge:MetersSetVisible('custom0', true)
bridge:MetersSetOrder({ 'health', 'stamina', 'custom0', 'deadeye' })
bridge:MetersSetVisible('deadeye', false)
```
