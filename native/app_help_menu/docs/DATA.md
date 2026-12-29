# Help tree data shape

The help tree is a Lua table, `HelpData` (see `shared/data.lua` for the game's MP tree). `SetHelp` takes the same
shape.

```lua
HelpData = {
    title | titleRaw,                   -- header of the tile page
    tooltip | tooltipRaw,               -- tooltip while no tile is focused
    tiles = { page, ... },              -- the tile page
}
```

## Pages (tiles and cards)

```lua
page = {
    id = 'UNIQUE_ID',                                    -- required, unique over the whole tree
    label | labelRaw, description | descriptionRaw,      -- tile / card text (tiles show only the label)
    tooltip | tooltipRaw,                                -- tile / card tooltip (default: the label)
    txd, texture,                                        -- tile / card image
    title | titleRaw,                                    -- header of the page it opens (default: the label)
    articles = { { article, ... }, { ... }, { ... } },   -- opens an articles page (3 columns), or
    subcategories = { page, ... },                       -- opens a sub category page (tiles only)
    visible = false,                                     -- hide it
    locked = true,                                       -- lock icon before the title (tiles and cards) and the
                                                         -- tooltip; cards also get the photo lock look;
                                                         -- the select prompt is disabled (tiles and cards)
    lockTooltip | lockTooltipRaw,                        -- tooltip while locked (default: the normal tooltip)
    prompts = { accept = { label | labelRaw, visible, enabled, link, event } },  -- override the select prompt
    -- tiles only:
    breakBefore = 'column' | 'page',                     -- start a new column / page with this tile
    size = 'large',                                      -- a large tile (540 x 648): takes a whole column
}
```

- `prompts.accept` overrides the keys of the tile's or card's `Prompts.Accept` (README, Data); unset keys keep the
  defaults.
- A locked tile keeps its picture; give it another `texture` to show a locked look.
- `subcategories` is only read for tiles; cards do not have sub categories.

## Spacers

```lua
{ spacer = true [, breakBefore = ...] [, size = 'large'] }   -- a tile entry that only takes up its place (no id);
                                                              -- a large spacer leaves a whole column empty
```

## Articles

```lua
article = { label | labelRaw, description | descriptionRaw, txd, texture }   -- every field optional
```

An article without a heading (`label`/`labelRaw`) hides the heading line. Give `txd` and `texture` to show an image
above the heading.

## Text

- Every text field takes either a label key (`label`, `description`, ...) or literal text (`labelRaw`,
  `descriptionRaw`, ...). Give one of the two. If both are given, the raw text wins.
- Colour tags work in every text, keys and raw alike: `'~COLOR_RED~red~s~ normal'`. A colour runs until the next
  `~s~`.
- Page titles are the exception: the game's title widget shows markup as plain text, so the tags are stripped from
  raw titles. A page without a title uses its label, which may still contain colour tags.

## Layout

- `tiles` are packed into pages of three columns; a column holds up to two small tiles (top, then bottom) or one
  large tile (`size = 'large'`), filled left to right. A large tile after a lone top tile starts a new column (the
  slot under the top tile stays empty).
- Each tile page is shown with one of eight static layouts (per column: one large tile or two small ones), picked
  from how the page was packed. See [NOTES.md](NOTES.md).
- More than three columns go on further tile pages. Q/E (LB/RB) switch pages; the filter at the top right and the
  pips in the footer only appear when there is more than one page.
- `breakBefore = 'column'` starts a new column with that tile, `breakBefore = 'page'` starts a new tile page.
- A `spacer` takes up its slot and shows nothing.
- A column with no tile at all (a large spacer, or two small spacers) is a gap that focus does not jump over: the
  arrows / d-pad stop at it. Keep columns with tiles next to each other.
