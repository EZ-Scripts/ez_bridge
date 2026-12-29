# Help Menu

> From [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis (GPL v3, see ../LICENSE.md). Changed for
> ez_bridge on 25 Dec 2026: the commands and demo removed, exports called `exports.ez_bridge:Help<Name>`, and
> `HelpOpen()` added, which opens the pages without the pause menu. For that, `stream/app_help_menu/` also has the
> files of Senexis' `app_pause_menu`, with the entry point `SCRIPT_HELP` added to its flow. While the pages are open
> the local event `ez_bridge:helpOpen` (bool) tells scripts that block the pause menu to leave it alone.

Help Menu is a RedM resource that lets developers control the pause menu's Help pages, which are ordinarily not
controllable because they are coupled to the game's internal data layers. This is done by redirecting the UI bindings
to databinding containers.

The pages show in the pause menu under Help. The first page is the tile page; a tile opens either a sub category page
of cards or an articles page, and the game's help launcher can open an articles page directly. The help tree the
exports take is described in [docs/DATA.md](docs/DATA.md), the exports in [docs/EXPORTS.md](docs/EXPORTS.md) and how
the pages are built in [docs/NOTES.md](docs/NOTES.md).

## Data

You can control Help Menu through databindings. The container is `ScriptDatastoreRoot.AppHelpMenu`.

Text fields come in pairs: `<name>` is a label key, `<name>Raw` is literal text. Write one of the two.

### Tooltip

| Key | Type | Description |
| --- | --- | --- |
| `Tooltip.locked` | bool | The focused item is locked: a lock icon shows before the tooltip. |
| `Tooltip.label` | string | Tooltip text (label key). |
| `Tooltip.labelRaw` | string | Tooltip text (literal text). |

### Index page

| Key | Type | Description |
| --- | --- | --- |
| `Index.title` | string | Header of the tile page (label key). With neither `title` nor `titleRaw` written, the UI shows `PM_SCR_HELP` ("HELP"). |
| `Index.titleRaw` | string | Header of the tile page (literal text). |
| `Index.pageCount` | int | Number of tile pages. |
| `Index.pageIndex` | int | Tile page shown, 0-based. Two-way: the tab control writes it. |
| `Index.paged` | bool | Shows the Q/E filter and the page pips. |
| `Index.pageText` | string | Page counter next to the Q/E icons, e.g. `1 of 2`. |
| `Index.Pages` | list | The tile page on screen: one item whose key picks its layout (see below). |

#### Prompts

Prompts on this page:

| Input | Default label | Event | Link |
| --- | --- | --- | --- |
| `Back` | `IB_BACK` | `HELP_BACK` | `back` |

Keys per input:

| Key | Type | Description |
| --- | --- | --- |
| `Index.Prompts.<Input>.label` | string / hash | Prompt text (label key or hash). |
| `Index.Prompts.<Input>.labelRaw` | string | Prompt text (literal text); wins over `label` when not empty. |
| `Index.Prompts.<Input>.visible` | bool | Show the prompt. |
| `Index.Prompts.<Input>.enabled` | bool | The prompt can be pressed. |
| `Index.Prompts.<Input>.link` | string | Flow link followed on press. Empty: none. |
| `Index.Prompts.<Input>.event` | string | Sent as `ITEM_SELECTED` with this hash on press (empty: hash `0`). |

#### Tile page (`Index.Pages[0]`)

The item key picks one of eight static layouts. Each of the three digits is a column: `1` is one large tile, `2` a
top and a bottom small tile.

| Item key | Slots |
| --- | --- |
| `LAYOUT_111` | 3 |
| `LAYOUT_112` | 4 |
| `LAYOUT_121` | 4 |
| `LAYOUT_122` | 5 |
| `LAYOUT_211` | 4 |
| `LAYOUT_212` | 5 |
| `LAYOUT_221` | 5 |
| `LAYOUT_222` | 6 |

The item holds one container per slot, `Tile<n>`, numbered from 0 in reading order (column by column, top to
bottom). Each small slot also has `Span<n>`: the same slot over the column's full height, used instead of `Tile<n>`
when the other slot of the column is empty (see [docs/NOTES.md](docs/NOTES.md)). Below, `<tile>` is `Tile<n>` or
`Span<n>`. Write every slot, empty ones too.

| Key | Type | Description |
| --- | --- | --- |
| `<tile>.id` | string | Tile id; its hash is the `ITEM_FOCUSED` parameter. |
| `<tile>.label` | string | Tile text (label key). |
| `<tile>.labelRaw` | string | Tile text (literal text). |
| `<tile>.textureTxd` | string | Texture dictionary of the tile image. |
| `<tile>.textureName` | string | Texture name of the tile image. |
| `<tile>.empty` | bool | The slot has no tile: the UI hides and disables it. |
| `<tile>.isLocked` | bool | The tile shows the lock look. Select is gated by `Prompts.Accept.enabled`. |

Prompts on each tile:

| Input | Default label | Event | Link |
| --- | --- | --- | --- |
| `Accept` | `IB_SELECT` | tile id | `to_subcategories` or `to_articles` |

Keys per input:

| Key | Type | Description |
| --- | --- | --- |
| `<tile>.Prompts.<Input>.label` | string / hash | Prompt text (label key or hash). |
| `<tile>.Prompts.<Input>.labelRaw` | string | Prompt text (literal text); wins over `label` when not empty. |
| `<tile>.Prompts.<Input>.visible` | bool | Show the prompt. |
| `<tile>.Prompts.<Input>.enabled` | bool | The prompt can be pressed. |
| `<tile>.Prompts.<Input>.link` | string | Flow link followed on press. Empty: none. |
| `<tile>.Prompts.<Input>.event` | string | Sent as `ITEM_SELECTED` with this hash on press (empty: hash `0`). |

### Sub category page

| Key | Type | Description |
| --- | --- | --- |
| `Subcategories.title` | string | Header of the sub category page (label key). With neither `title` nor `titleRaw` written, the UI shows `PM_SCR_HELP` ("HELP"). |
| `Subcategories.titleRaw` | string | Header of the sub category page (literal text). |
| `Subcategories.Items` | list | Cards of the sub category page. Alias `itemEntry`. |

#### Prompts

Prompts on this page:

| Input | Default label | Event | Link |
| --- | --- | --- | --- |
| `Back` | `IB_BACK` | `HELP_BACK` | `back` |

Keys per input:

| Key | Type | Description |
| --- | --- | --- |
| `Subcategories.Prompts.<Input>.label` | string / hash | Prompt text (label key or hash). |
| `Subcategories.Prompts.<Input>.labelRaw` | string | Prompt text (literal text); wins over `label` when not empty. |
| `Subcategories.Prompts.<Input>.visible` | bool | Show the prompt. |
| `Subcategories.Prompts.<Input>.enabled` | bool | The prompt can be pressed. |
| `Subcategories.Prompts.<Input>.link` | string | Flow link followed on press. Empty: none. |
| `Subcategories.Prompts.<Input>.event` | string | Sent as `ITEM_SELECTED` with this hash on press (empty: hash `0`). |

#### Card (`Subcategories.Items[n]`)

| Key | Type | Description |
| --- | --- | --- |
| `id` | string | Card id; its hash is the `ITEM_FOCUSED` parameter. |
| `label` | string | Card text (label key). |
| `labelRaw` | string | Card text (literal text). |
| `description` | string | Card description (label key). |
| `descriptionRaw` | string | Card description (literal text). |
| `textureTxd` | string | Texture dictionary of the card image. |
| `textureName` | string | Texture name of the card image. |
| `spacer` | bool | Hides the card. |
| `isLocked` | bool | The card shows the lock look. |

Prompts on each card:

| Input | Default label | Event | Link |
| --- | --- | --- | --- |
| `Accept` | `IB_SELECT` | card id | `to_articles` |

Keys per input:

| Key | Type | Description |
| --- | --- | --- |
| `Prompts.<Input>.label` | string / hash | Prompt text (label key or hash). |
| `Prompts.<Input>.labelRaw` | string | Prompt text (literal text); wins over `label` when not empty. |
| `Prompts.<Input>.visible` | bool | Show the prompt. |
| `Prompts.<Input>.enabled` | bool | The prompt can be pressed. |
| `Prompts.<Input>.link` | string | Flow link followed on press. Empty: none. |
| `Prompts.<Input>.event` | string | Sent as `ITEM_SELECTED` with this hash on press (empty: hash `0`). |

### Articles page

`<column>` is the article column: `0`, `1` or `2`.

| Key | Type | Description |
| --- | --- | --- |
| `Articles.title` | string | Header of the articles page (label key). With neither `title` nor `titleRaw` written, the UI shows `PM_SCR_HELP` ("HELP"). |
| `Articles.titleRaw` | string | Header of the articles page (literal text). |
| `Articles.Column<column>` | list | Articles of one column. Alias `articleEntry` (text only) or `articleEntryWithImage` (an image above the text). |

#### Prompts

Prompts on this page (the scroll hint is stock and not bound):

| Input | Default label | Event | Link |
| --- | --- | --- | --- |
| `Back` | `IB_BACK` | `HELP_BACK` | `back` |

Keys per input:

| Key | Type | Description |
| --- | --- | --- |
| `Articles.Prompts.<Input>.label` | string / hash | Prompt text (label key or hash). |
| `Articles.Prompts.<Input>.labelRaw` | string | Prompt text (literal text); wins over `label` when not empty. |
| `Articles.Prompts.<Input>.visible` | bool | Show the prompt. |
| `Articles.Prompts.<Input>.enabled` | bool | The prompt can be pressed. |
| `Articles.Prompts.<Input>.link` | string | Flow link followed on press. Empty: none. |
| `Articles.Prompts.<Input>.event` | string | Sent as `ITEM_SELECTED` with this hash on press (empty: hash `0`). |

#### Article (`Articles.Column<column>[n]`)

| Key | Type | Description |
| --- | --- | --- |
| `hasLabel` | bool | Show the heading line. |
| `label` | string | Article heading (label key). |
| `labelRaw` | string | Article heading (literal text). |
| `description` | string | Article text (label key). |
| `descriptionRaw` | string | Article text (literal text). |
| `textureTxd` | string | Texture dictionary of the image (`articleEntryWithImage` only). |
| `textureName` | string | Texture name of the image (`articleEntryWithImage` only). |

## UI events

The streamed UI sends these events on the `SCRIPT_HELP` channel.

| Event | Parameter | Description |
| --- | --- | --- |
| `NEW_PAGE` | `HELP_INDEX` | The tile page opened or regained focus. |
| `NEW_PAGE` | `HELP_SUBCATEGORIES` | The sub category page opened or regained focus. |
| `NEW_PAGE` | `HELP_ARTICLES` | The articles page opened or regained focus. |
| `NEW_PAGE` | `HELP_ARTICLES_DIRECT` | An articles page opened from the game's help launcher, with no tile. |
| `ITEM_FOCUSED` | Hash of the tile's or card's `id` | A tile or card got focus (no event is sent when it loses focus). |
| `ITEM_SELECTED` | Hash of the prompt's `event` | A prompt was pressed: a tile's or card's `Accept`, or a page's `Back`. |
| `TAB_PAGE_DECREMENT` | `HELP_INDEX_PAGE` | The tile page moved to the previous tab (Q); `Index.pageIndex` holds the new tab. |
| `TAB_PAGE_INCREMENT` | `HELP_INDEX_PAGE` | The tile page moved to the next tab (E); `Index.pageIndex` holds the new tab. |
