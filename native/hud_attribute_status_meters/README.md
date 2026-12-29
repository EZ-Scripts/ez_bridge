# Attribute Status Meters

> From [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis (GPL v3, see ../LICENSE.md). Changed for
> ez_bridge on 25 Dec 2026: the test commands and demo were removed, a stress icon (`rpg_core_stress.ytd`) was added, `custom0` to
> `custom3` got their own row above the stock cores (see docs/layout.md), and the exports are called
> `exports.ez_bridge:Meters<Name>`. The streamed files are in `stream/hud_attribute_status_meters/` of ez_bridge.

Attribute Status Meters is a RedM resource that lets developers control the attribute cores around the HUD radar
(health, stamina, Dead Eye, horse health, horse stamina, plus five custom cores), which are ordinarily not controllable
because they are coupled to the game's internal data layers. This is done by redirecting the core positions to
databinding containers and adding custom cores bound to databinding containers.

The cores sit on an arc above and to the right of the radar, or in one row with the compass or with no radar. Any core
can take any position on the track, and hidden cores leave no gap. With nothing written, the HUD looks and behaves
exactly as stock: the five stock cores in their stock positions, no custom cores.

## Data

You can control the cores through databindings. The container is `ScriptDatastoreRoot.HudAttributeStatusMeters`. The
exports in [docs/EXPORTS.md](docs/EXPORTS.md) write these bindings; `SetOrder` and `SetVisible` fill in `position` for
every core so that the visible cores sit next to each other.

### Stock cores

The stock cores keep all their stock data (`playerInfo.*`); only their position is added. Each has its own container:
`Health`, `Stamina`, `Deadeye`, `HorseStamina` or `HorseHealth`.

| Key | Type | Description |
| --- | --- | --- |
| `<core>.position` | int | Track position, a `POSITION`. Unset or unknown values keep the stock position. |

Stock positions: `Health` 0, `Stamina` 1, `Deadeye` 2, `HorseStamina` 3, `HorseHealth` 4. The game still fades a core
in and out as in stock (for example the horse cores while not mounted); a faded core keeps its position.

### Custom cores

Custom cores are `Custom<n>`, `<n>` 0 to 4. A custom core is hidden until its `position` is set.

| Key | Type | Description |
| --- | --- | --- |
| `Custom<n>.position` | int | Track position, a `POSITION`. Unset or unknown values hide the core. |
| `Custom<n>.coreTxd` | hash | Texture dictionary of the core icon, with frames `core_state_0` to `core_state_15` like the stock core dictionaries. |
| `Custom<n>.coreColor` | hash | Core icon colour, a colour name such as `COLOR_RED`. Default `COLOR_WHITE`. |
| `Custom<n>.ringColor` | hash | Ring fill colour, a colour name such as `COLOR_RED`. Default `COLOR_WHITE`. |
| `Custom<n>.normalizedValue` | float | Ring fill as a fraction of the whole circle, 0.0-1.0. |
| `Custom<n>.unlockedMaxAsState` | int | Ring track length in tenths of a circle, 1-10 (10 = full circle). |
| `Custom<n>.isMeterDepleted` | bool | Hides the whole ring (track and fill), as stock does for a depleted meter. |
| `Custom<n>.isMeterDecreasing` | bool | Damage flash on the ring, played when it turns `true`. |
| `Custom<n>.isMeterIncreasing` | bool | Regeneration flash on the ring, played when it turns `true`. |
| `Custom<n>.isCoreDecreasing` | bool | Damage flash on the core icon, played when it turns `true`. |
| `Custom<n>.isCoreIncreasing` | bool | Regeneration flash on the core icon, played when it turns `true`. |
| `Custom<n>.overpowered` | bool | Overpowered (gold) core and ring. |
| `Custom<n>.overpoweredState` | int | Overpower tier, an `OVERPOWER_STATE`. |
| `Custom<n>.overpowerAboutToExpire` | bool | Plays the overpower exit animation. |
| `Custom<n>.overpowerTookDamage` | bool | Overpower damage flash, played when it turns `true`. |
| `Custom<n>.Status.state` | int | Core icon frame, `core_state_<state>`, 0 (empty) to 15 (full). |

#### Item preview

| Key | Type | Description |
| --- | --- | --- |
| `Custom<n>.ItemPreview.active` | bool | Shows the item preview: pulsing core and ring preview. |
| `Custom<n>.ItemPreview.value` | float | Ring preview fill, 0.0-1.0. |
| `Custom<n>.ItemPreview.overpowered` | int | Ring preview colour: 0 = `COLOR_WHITE`, 1 = `COLOR_RPG_SPECIAL_1`; other values give white. |
| `Custom<n>.ItemPreview.Status.state` | int | Core icon frame shown in the preview, 0-15. |

## Enums

### POSITION

Track positions. Positions 0-4 are the stock core positions; 5-9 continue the arc down the right side of the radar,
or the row to the right.

| Name | Value | Meaning |
| --- | --- | --- |
| `HIDDEN` | -1 | Not on the track. |
| `FIRST` | 0 | First position: the stock health position. |
| `LAST` | 9 | Last position. |

### OVERPOWER_STATE

| Name | Value | Meaning |
| --- | --- | --- |
| `TIER_1` | 0 | Overpower tier 1, drawn in `COLOR_RPG_SPECIAL_1`. |
| `TIER_2` | 1 | Overpower tier 2, drawn in `COLOR_RPG_SPECIAL_2`. |
| `TIER_3` | 2 | Overpower tier 3, drawn in `COLOR_RPG_SPECIAL_3`. |

