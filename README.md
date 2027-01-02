# ez_bridge

The shared NUI look for the ez scripts: one copy of the fonts, panel images, sounds, `ez.css` and `ez.js`
instead of one per script.

ez_bridge was called ez_ui until 2.0.0 (13 Dec 2026). Every ez script depends on it, so it is the home for
everything the ez scripts share:

1. **NUI look** (`ui/`, this file): fonts, images, sounds, `ez.css`, `ez.js`. Done.
2. **Framework bridge** (planned): wraps jo.framework for VORP, RSG Core and RedEM:RP and adds what it lacks.
3. **Native UI modules** (`native/`, `stream/`): the game's own HUD and menus filled by script, one folder per
   module. First one: the radar cores, `exports.ez_bridge:Meters...` (25 Dec 2026, 2.3.0), used by ez_hud. Second: the money counter, `exports.ez_bridge:Money...` (2.5.0), also ez_hud. Third: the Help pages, `exports.ez_bridge:Help...` (2.12.0), used by ez_help. How to
   use them and add more: `native/README.md`.

4. **Prompt signal** (`client/prompts.lua`, 2.11.0): for scripts that use jo_libs' web prompts (`prompt-nui`). Add
   `'@ez_bridge/client/prompts.lua'` as the first client script. It sends the local event `ez_bridge:promptShown`
   (resource, shown) when a bottom right prompt shows or goes, which ez_hud uses to hide its money and ID. No ez script needs it since 2.13.0. Does nothing without jo_libs.

5. **Game prompts** (`client/nativeprompts.lua`, 2.13.0): `EzPrompts`, the game's own prompts (title above, keys below, like
   ez_stores) in place of jo_libs' web prompts. Add `'@ez_bridge/client/nativeprompts.lua'` as the first client script and leave
   `prompt-nui` out of `jo_libs { }`. How to use it is at the top of the file. Used by ez_actionjobs, ez_bountyhunting, ez_camps,
   ez_gangs, ez_oilwells and ez_race.

6. **Walkthrough** (`ui/walkthrough.js`, `ui/walkthrough.css`, 2.16.0): tips that dim the screen except for the part they are
   about, with Next, Back and Skip. Works without ez.css / ez.js. Used by ez_hud.

   ```js
   EzWalkthrough.start({
       steps: [{ title, html, box: () => ({ left, top, width, height }) }], // box in px, or null: card in the middle
       onFinish: () => {}, // Skip or the last tip
       onClose: () => {}, // Escape
       isReplay: false, // true = the Skip button says Close
   });
   EzWalkthrough.stop(); // off the screen, calls nothing. EzWalkthrough.isActive()
   ```

   The script gives and takes the NUI focus itself.

   **Hands-on steps** (2.26.0, for tutorials; `EzWalkthrough.hasTasks` is true when it's there). The part in the frame can be
   clicked and typed in, everything else can't. `ez_consumables/html/tutorial.js` is the example. Extra fields of a step, all
   optional:

   ```js
   {
       task: { // the step waits for this
           html: "Press <b>+ New</b>",
           done: () => boolean, // looked at about 8 times a second, keep it light
           auto: () => {}, // the "Do it for me" button. Without it the button says "Skip this"
           next: true, // moves on by itself once it's done
           wait: true, // auto needs a moment (an answer from a server)
       },
       free: true, // no task, but the part can be tried out
       more: () => rect, // opened by the part, such as a suggestion list: also in the frame
       side: "left", // card beside the part ("left" / "right") when there is room
       enter: () => {}, // each time the step is shown, e.g. to scroll to the part
       noBack: true, // no Back button, when the step before can't be shown again
   }
   ```

   Extra options of `start`: `confirmLeave` (Skip and Escape ask first), `leaveLabel`, `lastLabel`. `onFinish(isSkipped)` tells
   Skip from the last step. `EzWalkthrough.pause(true / false)` takes it off the screen for a moment (a preview in game).
   The script itself has to make sure nothing done in a tutorial reaches the server.

   **Tutorials** (`ui/tutorial.js`, 2.27.0, `EzTutorial`): what the tutorials in admin panels share. `create()` runs the
   Tutorial button, the window to pick a lesson, and starting and ending one. `at(find, step)` makes a step about a part of the
   panel, `fill(el, value)` sets a field like typing would. Needs ez.css, ez.js and the walkthrough. Used by ez_consumables,
   ez_itemcreator, ez_crafting and ez_stores (`html/tutorial.js`). Since 2.28.0 parts in a list inside a scrolling editor work too.

7. **Shown once** (`server/seen.lua`, 2.16.0), server exports: `exports.ez_bridge:SeenHas(source, name)` and
   `:SeenSet(source, name)`. One number per account and name, in ez_bridge's KVP storage (the server's `db` folder).

## Licence and credits

ez_bridge is under the GNU GPL v3.0 ([LICENSE.md](LICENSE.md)), Copyright (C) 2026 Rayaan Uddin. [NOTICE.md](NOTICE.md) has the
extra permission for scripts that use it, and what belongs to others.

- Native UI modules: [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis, GNU GPL v3.0
  (`native/LICENSE.md`).

ez_bridge is open source; the ez scripts that use it are escrowed.

## Using it in a script

`fxmanifest.lua`:

```lua
dependencies { 'ez_bridge', ... }
```

`html/index.html` (the shared files first, the script's own after):

```html
<link rel="stylesheet" href="nui://ez_bridge/ui/ez.css">
<link rel="stylesheet" href="style.css">
...
<script src="nui://ez_bridge/ui/ez.js"></script>
<script src="app.js"></script>
```

For a browser preview opened straight from disk, ez_banking shows how to fall back to `../../ez_bridge/ui/`.

### Pages loaded by jo_libs (jo.nui.load)

jo_libs only gives its frames `GetParentResourceName` after the page has loaded, so the loader in those pages
decides in game / browser preview by the page's address instead:

```js
window.EZ_UI = (typeof GetParentResourceName === "function" || location.protocol === "nui:" ||
    location.hostname.indexOf("cfx-nui-") === 0) ? "nui://ez_bridge/ui/" : "../../ez_bridge/ui/";
```

In such a page `EZ.IN_GAME` / `EZ.RESOURCE` / `EZ.post` aren't reliable (they're read when ez.js loads); `EZ.sound`,
`EZ.BASE` and the rest are fine.

### Scripts with their own look (assets only)

A script whose css is its own variant of the ez look (ez_pvp, ez_weapons, ez_reports) doesn't load ez.css at
all, so nothing about how it looks changes. It only takes the shared files from ez_bridge: its style.css points
at `nui://ez_bridge/ui/fonts/...` and `nui://ez_bridge/ui/images/...`, and it loads ez.js for `EZ.sound`.

## ez.css

The ez panel look: window, header, tabs, box, btn, input, field, picker, toggle, thumb, pager, list-row,
modal, toast, banner, chip, seg, plus `.hidden`, `.muted`, `.dim`, `.ok`, `.bad`, `.gold`.
Colours are `:root` variables (`--text --muted --dim --red --ok --bad --gold --line --frame`); a script
with its own look (ez_exchange) overrides them in its own css.

Fonts: `Crock`, `Hapna` (400/500/700), `HapnaSlab`.

## ez.js (`window.EZ`)

| | |
|---|---|
| `EZ.post(name, data, { mock, error })` | POST to the script's NUI callback; always resolves, `{ ok:false, error }` when the game doesn't answer. `mock(name, data)` answers in a browser preview |
| `EZ.onMessage({ open, close, ... })` | routes `SendNUIMessage({ action = "...", data = ... })` |
| `EZ.esc(text)` | safe for innerHTML |
| `EZ.toast(text, bad, ms)` | bottom toast; makes its own `.toasts` box if the page has none |
| `EZ.sound(name, volume)` | `button`, `menu_open`, `menu_close`, `selected`, `coins`; or a path of the script's own |
| `await EZ.confirm({ title, text, ok, cancel, danger })` | yes/no modal, Enter = yes, Escape = no |
| `EZ.picker(input, { options, onPick, max, fill })` | type-to-filter suggestion list (use instead of select/datalist) |
| `EZ.keepNumeric(input, decimals)` | digits only while typing |
| `EZ.onEscape(fn)` | Escape closes a picker, then a confirm, then calls fn |
| `EZ.IN_GAME`, `EZ.RESOURCE`, `EZ.$(id)` | |
| `EZ.BASE` | where ez_bridge's files are (`nui://ez_bridge/ui/` in game), e.g. `` `${EZ.BASE}blips/${name}.png` `` |

## Rules

- **Only add.** Every ez script that uses ez_bridge breaks if a class, variable or helper is renamed, removed or
  changes what it does. A new behaviour gets a new name or a new option.
- Bump `version` in fxmanifest.lua and `EZ.version` together.
- If a font stops showing in game, F8 prints `[ez_bridge] Crock font did not load in <script>`.
- Loading fonts from another resource (nui://ez_bridge/ui/fonts/...) was tested in game on 6 Dec 2026 with ez_banking and works.

## Blips

`blips/` holds the blip icon previews (from femga/rdr3_discoveries) that stores, society and crafting offer in
their blip pickers. Add a PNG there to offer a new icon.

## Moved over so far

- ez_banking
- ez_adminmenu
- ez_animation (only sounds and the panel look; script.js / emotemenu.js keep their own post, toast and esc)
- ez_playtime (keeps its own post: callers rely on it returning null when the game doesn't answer)
- ez_presents
- ez_stores, ez_society, ez_crafting: their own style.css only keeps what differs from ez.css. A few rules
  that match ez.css stay in style.css on purpose, so the cascade order doesn't change. Small alignments:
  stores' h3 is 1.9vh (was 2vh) and its h2 uses ez's line height.
- ez_consumables, ez_itemcreator, ez_itemspawner: on ez.css (they were where ez.css came from, so almost
  nothing was left in their style.css). itemspawner's title now ends in "..." past 62vh like the others.
- ez_pvp, ez_weapons, ez_reports: assets only (see above).
- ez_dailyrewards, ez_polls, ez_hotels, ez_phonograph, ez_scene, ez_badges, ez_accessories, ez_farming: assets only.
  Their own extra files (dailyrewards' day cards, polls' newspaper fonts and paper, badge pictures, key icons,
  PatrickHand) stay in the script.
- ez_actionjobs, ez_bountyhunting, ez_buildings, ez_eventworld, ez_gangs: assets only. Their pages run inside jo_libs'
  NUI (jo.nui.load), see below.
- ez_garages, ez_lifestyle, ez_hunting, ez_idcard: assets only. idcard's signature / catalogue fonts and garages' and
  lifestyle's money icons stay in the script.
- Not moved: ez_exchange and ez_marketplace (own look, older Crock font), and dailyrewards' own copies of the page
  arrows in its ui/ folder.
- ez_marketplace: not moved (its own look). Its Crock font is an older version (RDR Lino 1.0, also in
  ez_exchange) with different letter widths, so swapping it would change how its text looks.

A script's own css that needs a shared image points at `nui://ez_bridge/ui/images/<name>.png` (these don't show in a browser preview).
