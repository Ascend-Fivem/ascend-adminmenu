require 'client.events'

local Admin = require 'client.admin'
local Developer = require 'client.developer'
local Menu = require 'client.menu'
local Players = require 'client.players'
local Server = require 'client.server'
local Spectate = require 'client.spectate'
local Vehicles = require 'client.vehicles'

---@param title string
---@param description string
---@param icon string
---@param onSelect function
local function page(title, description, icon, onSelect)
    return {
        title = Lang:t('menu.' .. title),
        description = Lang:t('desc.' .. description),
        icon = icon,
        arrow = true,
        onSelect = onSelect,
    }
end

---/admin: the server has checked the rank.
RegisterNetEvent('ascend-admin:client:openMenu', function(rights)
    Players.setRights(rights)

    local options = {
        page('admin_options', 'admin_options_desc', 'user-gear', Admin.open),
        page('player_management', 'player_management_desc', 'users', Players.open),
        page('server_management', 'server_management_desc', 'server', Server.open),
        page('vehicles', 'vehicles_desc', 'car', Vehicles.open),
        page('developer_options', 'developer_desc', 'code', Developer.open),
    }

    if GetResourceState('ascend-drugs') == 'started' then
        options[#options + 1] = page('dealer_list', 'dealer_desc', 'user-secret', Server.openDealers)
    end

    if Spectate.getTarget() then
        table.insert(options, 1, { title = Lang:t('info.spectate_stop'), icon = 'eye-slash', onSelect = Spectate.stop })
    end

    Menu.show({ id = 'main', title = Lang:t('menu.admin_menu'), options = options })
end)
