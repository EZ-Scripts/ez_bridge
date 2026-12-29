# Attribute Status Meters: track positions

Reference for the track positions of the widget in `stream/`. Back to [README](../README.md).

**ez_bridge change (25 Dec 2026):** `custom0` to `custom3` are in a row of their own above the stock cores: an even curve (48
apart) on the stock cores' own circle (centre 106, 203, radius 169) made 46 bigger, starting in the gap between health and
stamina (-21.5 degrees). They count their positions separately, 0 to 3:

| Position | Arc left | Arc top | Row left | Row top |
| --- | --- | --- | --- | --- |
| 0 | 7 | -17 | 86 | 15 |
| 1 | 54 | -30 | 131 | 15 |
| 2 | 102 | -31 | 176 | 15 |
| 3 | 149 | -23 | 221 | 15 |

With the compass or no radar (2.15.0) there is no upper row: every core is in one line, so nothing covers the compass. Position
0 to 3 is then slot 2 to 5 of the line, 6 to 9 is slot 6 to 9 as in stock. `layoutLine()` in `client/client.lua` works it out.

In the .ymt that is, for `GRD_Custom0Slot` to `GRD_Custom3Slot` (keep all four the same): `ChildParams.left` = arc left;
`ChildParams.top` = -31 for radar mode 1 and 2 (normal, expanded), 15 for 0 and 3 (no radar, compass); and in
`PAN_Custom<n>Offset` `height` = arc top + 31, `width` = row left - arc left. Width and height can't be negative.
`custom4` is still on the stock track.

**Other layouts, kept but not streamed from there.** Stop the server, copy the .ymt over the one in
`stream/hud_attribute_status_meters/`, start the server and restart RedM.

- `directly_above/`: the same row, each core straight above a stock one. Nothing else to change.
- `original/`: one line, as it came from Senexis. Also set `UPPER_CORES = 0` in `client/client.lua` and, for ez_hud,
  `HideDeadeye = true` in its config.

Coordinates are the top-left corner of a 40x40 slot on the widget canvas. Positions 0-4 are the stock slot positions;
5-9 continue on a circle centred at (106, 177) through the stock horse health slot centre (196, 60), 19.25 degrees
per position. In a row (compass or no radar, `RadarMode` 0 or 3) the slots sit 45 apart from the stock health x,
top 15, as the stock slots do.

| Position | Arc left | Arc top | Row left | Row top | Stock core here by default |
| --- | --- | --- | --- | --- | --- |
| 0 | -4 | 40 | -4 | 15 | health |
| 1 | 41 | 22 | 41 | 15 | stamina |
| 2 | 86 | 14 | 86 | 15 | Dead Eye |
| 3 | 131 | 22 | 131 | 15 | horse stamina |
| 4 | 176 | 40 | 176 | 15 | horse health |
| 5 | 210 | 76 | 221 | 15 | |
| 6 | 229 | 121 | 266 | 15 | |
| 7 | 233 | 171 | 311 | 15 | |
| 8 | 220 | 218 | 356 | 15 | |
| 9 | 193 | 259 | 401 | 15 | |
