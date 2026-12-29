# Attribute Status Meters: notes

Back to [README](../README.md). Positions are in [layout.md](layout.md); the exports are in [EXPORTS.md](EXPORTS.md).

## Setup

Client-side only, no configuration. The script creates `ScriptDatastoreRoot.HudAttributeStatusMeters` on start. The
widget in `stream/` (`widgets_hud_attribute_status_meters_9brwaadjp.ymt`) replaces the stock
`widgets/hud/attribute_status_meters`; stream changes need a game restart.

## The widget

`stream/widgets_hud_attribute_status_meters_9brwaadjp.ymt` is the stock widget (update_4 copy) with each core slot
wrapped for positioning, plus five custom core slots. Everything else is stock: the root panel, its behaviours and
style binding, the viewbox and canvas, and the three stock templates each stock slot instances with all their
bindings.

Each core's stock positioner (`PAN_<core>Positioner`) sits in a 2x2 grid (`GRD_<core>Slot`) on the canvas:

| Element | What it does |
| --- | --- |
| `GRD_<core>Slot` | Canvas child. `left` comes from `position` (arc x); `top` from the radar mode (14 on the arc, 15 in a row). |
| `PAN_<core>Offset` | Spacer in row 0, column 0. Width = row x minus arc x, height = arc y minus 14, both from `position`. |
| `PAN_<core>Positioner` | The stock slot, top-left in its cell. Row 1, column 0 on the arc; row 0, column 1 in a row (from the radar mode). |

A canvas child takes one binding per member, and the position depends on both the core's `position` and the radar
mode. The grid combines the two: on the arc the core sits below the spacer (its height adds the arc offset), in a row
it sits to the right of it (its width adds the row offset). Every converter has the core's stock value as its static
value and its default, so an unset `position` gives exactly the stock slot. A `position` of -1 moves the slot to
`left` -10000; custom slots start there. Visibility is never bound: an unresolved Visible binding hides an element.

The stock cores fade in and out through their own HUD visibility behaviours as in stock. The custom slots are the
stock core and meter templates written inline with their bindings pointed at `Custom<n>`: the core dictionary is bound
to `coreTxd` and the core and ring colours to `coreColor` and `ringColor` (hashes, static `COLOR_WHITE`).

Layout nodes over stock: 2 per slot (grid and spacer) for the five stock slots, plus 25 per custom slot (23 for the
inline core and meter, 2 for grid and spacer): 135 in all.

## Gap-free order

The UI cannot count how many visible cores come before a core, so the script computes each core's `position` from the
order and visibility it keeps (`layout()` in `client/client.lua`) and writes it. The UI maps a position to pixels.

## Stopping and restarting

The HUD keeps showing the last values of datastore entries that are removed, so on stop the script writes the stock
layout (stock cores at 0-4, custom cores hidden) and leaves the container. The HUD does not bind to a container that
is removed and built again at the same path while it is loaded, so on start the script reuses the containers left by
the last run and adds every entry again; the HUD follows the new entries, so a restarted resource works at once.

## Icons

Custom core dictionaries are not in the HUD's resource bundle, so `SetCoreTexture` requests them and the script
releases them on stop. The stock core dictionaries are preloaded by the HUD's resource bundle
(`ui_resources_bundles/hud_resources`, `rage__fwuiTextureDictionaryDependencyResource` items). A dictionary
dependency can only be listed in a UI flow's resource loader or in a resource bundle; the HUD has no flow and its
bundle can't be overridden by a stream file, so a script request is the way.

The demo dictionaries `stream/rpg_core_<name>.ytd` (thirst: glass, hunger: drumstick, armor: shield, voice: speaker,
crowd: people, taken from the game's own icons) have the 16 frames `core_state_0..15`, 128x128 each, like the stock
core dictionaries. Frame N is a white-on-transparent silhouette with the bottom N/15 white and the rest grey. The
crowd dictionary instead shows 1, 2 or 3 people in frames 1-3, an empty outline in frame 0 and three people in 4-15.

## Building the widget

The widget is generated from the stock widget XML and the custom slot by a script that is not part of this folder;
`stream/` holds the built output and is what runs. Changing the widget means rebuilding it from the game's stock UI
files.
