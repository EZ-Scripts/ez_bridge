fx_version 'cerulean'
games {'rdr3'}

rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

name 'ez_bridge'
author 'Rayaan Uddin'
license 'GPL-3.0-only' -- see LICENSE.md and NOTICE.md
version '2.28.0'
description 'Required by every ez script: the shared NUI look (fonts, images, sounds, ez.css, ez.js / window.EZ) and the native UI modules (native/, by Senexis, GPL v3). The framework bridge comes next.'

-- Every file other ez scripts load through nui://ez_bridge/ui/...
files {
    'ui/ez.css',
    'ui/ez.js',
    'ui/looks.css',
    'ui/looks.js',
    'ui/looks/*.png',
    'ui/walkthrough.css',
    'ui/walkthrough.js',
    'ui/tutorial.js',
    'ui/fonts/*.ttf',
    'ui/images/*.png',
    'ui/blips/*.png',
    'ui/sounds/*.mp3',
    'client/prompts.lua', -- loaded by other scripts (@ez_bridge/client/prompts.lua), not by ez_bridge itself
    'client/nativeprompts.lua', -- the same way: EzPrompts, the game's own prompts
}

-- Native UI modules by Senexis (GPL v3): credits and how to add one in native/README.md. Their game files are in
-- stream/<module>/. native.lua first, then each module.
client_scripts {
    'client/looks.lua', -- exports SetLook / GetLook: the player's theme on the ez windows (ui/looks.js)
    'native/native.lua',
    'native/hud_attribute_status_meters/client/client.lua',
    'native/hud_money/client/client.lua',
    'native/hud_quick_select/client/client.lua',
    'native/app_help_menu/shared/data.lua',
    'native/app_help_menu/client/client.lua',
}

server_scripts {
    'server/seen.lua', -- exports SeenHas / SeenSet: things to show an account only once
}
