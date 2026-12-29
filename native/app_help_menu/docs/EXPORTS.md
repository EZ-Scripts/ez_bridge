# Help Menu: exports and event

The tree lives in `HelpData` (see [DATA.md](DATA.md) for the page shape). Other resources change it through the client
exports.

## Usage

```lua
local help = exports.ez_bridge

help:HelpAddPage({ id = 'MY_TILE', label = 'PM_SCR_MY_TILE', txd = 'pm_tiles_help', texture = 'HELP_HORSE',
               articles = { { { labelRaw = 'Heading', descriptionRaw = 'Text' } } } })
help:HelpAddPage({ id = 'MY_CARD', labelRaw = 'Card' }, 'MY_TILE')          -- a card under a tile
help:HelpAddArticle('MY_CARD', 1, { labelRaw = 'Note', descriptionRaw = '...' })
```

The page data format is described in [DATA.md](DATA.md).

## Exports (client)

| Export | Purpose |
| --- | --- |
| `HelpOpen()` | Open the pages on their own, Back returns to the game. Returns whether it could. |
| `HelpSetHelp(tree)` | Replace the whole tree. |
| `HelpGetHelp()` | Copy of the current tree. |
| `HelpResetHelp()` | Back to `HelpData` from `shared/data.lua`. |
| `HelpAddPage(page [, parentId [, position]])` | Add a tile (`parentId` nil) or a card under a tile. Default position: last. |
| `HelpSetPage(id, page)` | Replace a page. |
| `HelpUpdatePage(id, fields)` | Change some fields of a page (`id` cannot change). |
| `HelpRemovePage(id)` | Remove a page. |
| `HelpGetPage(id)` | Copy of one page. |
| `HelpGetPages()` | Sorted list of all page ids. |
| `HelpAddArticle(id, column, article [, position])` | Add an article to column 1-3 of a page. |
| `HelpSetDirectPage(id)` | Page shown for `HELP_ARTICLES_DIRECT` (articles opened from the game's help launcher). Default: the last articles page. |
| `HelpGetCurrent()` | `{ page = 'index' \| 'subcategories' \| 'articles', id = page id or nil }`. |
| `HelpRefresh()` | Rebuild the page shown now. |

Each change rebuilds the pages; a page on screen is updated at once.

## Event

`script_help_articles:newPage` (client, local), with `(kind, id)`. It fires before a page is filled, so a handler can
still change that page's data with the exports.
