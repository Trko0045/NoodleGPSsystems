fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'NoodleGPSSystems'
author 'EESFivePD'
description 'Street label HUD, nearest postal, GPS (minimap) toggle and speed limit signs in one resource'
version '0.1.0'

shared_scripts {
    'config.lua',
    'shared/guard.lua',
    'shared/postals.lua',
}

client_scripts {
    'client/core.lua',
    'client/menu.lua',
    'data/speedlimits.lua',
    'client/postal.lua',
    'client/speedlimit.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/*',
    'html/images/*.png',
    'data/postals/*.json',
}
