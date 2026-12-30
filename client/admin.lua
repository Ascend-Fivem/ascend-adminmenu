-- The page of the options an admin has for themselves.

local Blips = require 'client.blipsnames'
local Body = require 'client.body'
local Menu = require 'client.menu'
local Noclip = require 'client.noclip'
local request = require 'client.request'

local Admin = {}

local function toggleInvisible()
    local isOn = not Body.has('invisible')
    if request('invisible', isOn) then Body.set('invisible', isOn) end

    Admin.open()
end

local function openWeapons()
    local weapons = {}

    -- Without `spec` it is a weapon of GTA V, which this game doesn't have.
    for name, item in pairs(exports.ox_inventory:Items()) do
        if item.weapon and item.spec then weapons[#weapons + 1] = { name = name, label = item.label } end
    end

    table.sort(weapons, function(a, b) return a.label < b.label end)

    local options = {}

    for i, weapon in ipairs(weapons) do
        options[i] = {
            title = weapon.label,
            description = weapon.name,
            icon = 'gun',
            onSelect = function()
                request('giveWeapon', weapon.name)
                openWeapons()
            end,
        }
    end

    Menu.show({ id = 'weapons', title = Lang:t('menu.spawn_weapons'), parent = 'admin', options = options })
end

---@param what 'names' | 'blips'
local function playersToggle(what)
    return Menu.toggle(Lang:t('menu.' .. what), Lang:t(('desc.%s_desc'):format(what)), Blips.isOn(what), function()
        Blips.toggle(what)
        Admin.open()
    end)
end

function Admin.open()
    Menu.show({
        id = 'admin',
        title = Lang:t('menu.admin_options'),
        parent = 'main',
        options = {
            Menu.toggle(Lang:t('menu.noclip'), Lang:t('desc.noclip_desc'), Noclip.isOn(), Noclip.toggle),
            Menu.option('revive', 'heart-pulse', function() request('revive', cache.serverId) end),
            Menu.toggle(Lang:t('menu.invisible'), Lang:t('desc.invisible_desc'), Body.has('invisible'), toggleInvisible),
            Menu.toggle(Lang:t('menu.god'), Lang:t('desc.god_desc'), Body.has('god'), function()
                Body.set('god', not Body.has('god'))
                Admin.open()
            end),
            playersToggle('names'),
            playersToggle('blips'),
            Menu.option('spawn_weapons', 'gun', openWeapons, true),
        },
    })
end

return Admin
