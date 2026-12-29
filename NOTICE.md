# ez_bridge licence notice

ez_bridge - what the ez scripts share: NUI look, website API and native UI modules.
Copyright (C) 2026 Rayaan Uddin

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public
License, version 3, as published by the Free Software Foundation. It is distributed in the hope that it will be
useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR
PURPOSE. The full licence is in [LICENSE.md](LICENSE.md).

This licence is for the ez_bridge folder only. It doesn't cover any repository or server ez_bridge is kept in, or
the scripts that use it.

## Extra permission (GPL v3, section 7)

For the parts written by Rayaan Uddin (everything except the third-party parts below), you may also use ez_bridge
from other scripts, by loading its files (`nui://ez_bridge/ui/...`, `@ez_bridge/client/...`) or through its exports and events, without those
scripts having to be under the GPL. This is only about scripts that use ez_bridge as it is: changed versions of
ez_bridge itself stay under the GPL.

## Third-party parts

| Part | From | Terms |
| --- | --- | --- |
| `native/hud_attribute_status_meters/`, `stream/hud_attribute_status_meters/`, `native/hud_money/`, `stream/hud_money/`, `native/app_help_menu/`, `stream/app_help_menu/`, `native/hud_quick_select/`, `stream/hud_quick_select/`, `stream/hud_widgets/` | [RedM-Native-UI](https://github.com/Senexis/RedM-Native-UI) by Senexis | GPL v3. The extra permission above does not cover these |
| `ui/blips/` | [femga/rdr3_discoveries](https://github.com/femga/rdr3_discoveries) | Belong to their owners, not covered by this licence |
| `ui/fonts/`, `ui/images/`, `ui/sounds/` | Shared look of the ez scripts | Belong to their owners, not covered by this licence |
