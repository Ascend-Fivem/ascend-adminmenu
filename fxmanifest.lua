fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
game 'gta6'

name 'ascend-adminmenu'
author 'Sanyo'
description 'Provides a menu for server and player management, for ascend-base on ZexM'
version '2.0.0'

ui_page 'html/index.html'

shared_scripts {
    '@ox_lib/init.lua',
    '@ascend-base/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
}

client_script 'client/client.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/server.lua',
}

files {
    'config.lua',
    'client/*.lua',
    'html/index.html',
    'html/index.js',
    'html/style.css',
}

dependencies {
    'oxmysql',
    'ox_lib',
    'ox_inventory',
    'ascend-base',
}
