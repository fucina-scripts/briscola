fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'briscola'
author 'Fucina'
description 'Tavolo di briscola per FiveM (standalone)'
version '0.1.0'

shared_scripts {
    'config.lua',
    'locales/it.lua',
    'locales/en.lua',
    'shared/locale.lua',
}

server_scripts {
    'server/game.lua',
    'server/bot.lua',
    'server/main.lua',
}

client_script 'client/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
}
