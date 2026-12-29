# Help Menu: notes

## Layout

```
fxmanifest.lua
shared/data.lua        the game's MP help tree (HelpData), the default
client/client.lua      page builder, databinding, UI event handling, exports
client/demo.lua        demo tiles built through the exports (optional, see Notes)
docs/DATA.md           data shape reference (fields, text, layout)
docs/EXPORTS.md        exports, event and usage example
docs/NOTES.md          this file
stream/                streamed UI screens and widgets (.ymt) used by the help pages
```

## Flow

Every help page sends a UI event on channel `SCRIPT_HELP` with type `NEW_PAGE` when it opens, and again whenever it
regains focus (for example, coming back from an articles page):

| Parameter | Page | Filled from |
| --- | --- | --- |
| `HELP_INDEX` | tile page | the tree's tiles |
| `HELP_SUBCATEGORIES` | sub category cards | the selected tile's `subcategories` |
| `HELP_ARTICLES` | articles page | the selected tile's or card's `articles` |
| `HELP_ARTICLES_DIRECT` | articles opened from the game's help launcher, no tile | the direct page (`SetDirectPage`) |

Every tile and card sends a `SCRIPT_HELP` event with the hash of its id when it is focused and selected. The script
uses these to know which item the next `NEW_PAGE` is for. The page shown is taken from the item the player selected,
not from the page an event seemed to come from, because the events can arrive in either order.

## Tile page

- **One created page, static layouts.** `Index.Pages` holds only the tile page on screen; its item key
  (`LAYOUT_111` ... `LAYOUT_222`) picks a static layout template (`help/script_layout_<shape>`, template id
  `help_layout_<shape>`): three columns, each `1` (one large tile, `help_index_tile_large`, 540 x 648) or `2` (a top and
  a bottom small tile, `help_index_tile`, 540 x 297). The tiles are static instances bound to `Tile<n>` (reading order,
  0-based) with a relative binding context, as on the stock catalog pages. No list mixes large and small tiles, so
  focus moves between fixed elements only. The layout is picked from how the page was packed (`size = 'large'`).
- **Navigation.** The layout grid's navigable has `NAV_FLAGS_BLOCK_SCREEN_SPACE_TRAVERSAL` and the stock MP progress
  page's row sizing (`1.0001*`, 54 px, `1*`): focus moves to the neighbouring grid cell. Arrows / d-pad stop at the page
  edges; Q/E (LB/RB) switch pages. Leaving a large tile, the engine goes back to the row it was entered from.
- **Empty slots.** Every slot is written; an empty one (a spacer, or no tile) has `empty = true`, which hides and
  disables its tile. A column with no tile at all is a gap that focus does not jump over.
- **Half-empty small columns.** A tile in one grid row is not reached from a large tile next to it when the row
  memory points at the empty row. So every small slot also has a `Span<n>` instance: the same slot over all three rows,
  top aligned (`help_index_tile`) or bottom aligned (`help_index_tile_bottom`). When exactly one tile of a small column
  is shown, the script writes it to `Span<n>` and leaves `Tile<n>` empty: it looks the same, but both rows lead to it,
  and its hit area is the tile only.
- **Generated files.** The tile, layout and index files are generated from the original stream files by a build
  script (not shipped); the layout grid is 1731 px wide.

## Data source

- `shared/data.lua` is the game's MP help tree, converted to Lua tables from the game's data
  (`datastore.rpf\help\mp`, index MP screen). Text fields are label keys; use the `*Raw` fields for literal text.
- The tree is copied on load and on every `SetHelp`; exports work on that copy, not on `HelpData`.

## Notes

- `client/demo.lua` adds a demo tile with three cards (raw text, game label keys, a locked card), a locked tile, a
  dimmed tile, column and page breaks, a large tile and lone top / bottom tiles next to it. Remove `client/demo.lua`
  from `client_scripts` in `fxmanifest.lua` to drop it.
- Tiles bind no description; `description` and `descriptionRaw` show on cards and articles only.
- Page titles go through the game's pause title widget, which shows markup as plain text; colour tags are stripped
  from raw page titles.
- The UI event buffer layout (`UI_SCRIPT_EVENT`: 32 bytes, type hash at 0x00, int parameter at 0x08, hash parameter at
  0x10, datastore entry at 0x18) is noted above the event decoding in `client/client.lua`.

## Tile packing

Visible tiles are packed into pages of three columns, left to right. A column holds up to two tiles (top, then
bottom), or one large tile (`size = 'large'`; it starts a new column if the current one already has a tile).
`breakBefore` starts a new column or page. A spacer takes up its slot (a large spacer a whole column) and shows
nothing. The result also fills `tilePageOf` (tile id to page), which the script uses to find a tile's page.

Each created page has a key that picks the static layout. It has a container per slot in reading order, `Tile<n>`
(0-based), and every slot is written, empty ones too. A small tile whose column-mate is empty goes to `Span<n>` instead
(see Half-empty small columns above).
