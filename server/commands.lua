local config = require 'config'
local Access = require 'server.access'
local Vehicles = require 'server.vehicles'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions', 'Commands', 'Config' })

---A command that turns something on or off in the game of who typed it.
---@param name string
---@param help string
---@param event string
---@param ... any for the event
local function addClientCommand(name, help, event, ...)
    local args = { ... }

    Ascend.Commands.Add(name, Lang:t(help), {}, false, function(source)
        TriggerClientEvent(event, source, table.unpack(args))
    end, 'admin')
end

addClientCommand('blips', 'commands.blips_for_player', 'ascend-admin:client:toggleBlips')
addClientCommand('names', 'commands.player_name_overhead', 'ascend-admin:client:toggleNames')
addClientCommand('noclip', 'commands.toogle_noclip', 'ascend-admin:client:ToggleNoClip')
addClientCommand('admincar', 'commands.save_vehicle_garage', 'ascend-admin:client:SaveCar')
-- /coords is a command of ascend-base.
addClientCommand('showcoords', 'commands.coords_dev_command', 'ascend-admin:client:ToggleCoords')
addClientCommand('vector2', 'commands.copy_vector2', 'ascend-admin:client:copyToClipboard', 'coords2')
addClientCommand('vector3', 'commands.copy_vector3', 'ascend-admin:client:copyToClipboard', 'coords3')
addClientCommand('vector4', 'commands.copy_vector4', 'ascend-admin:client:copyToClipboard', 'coords4')
addClientCommand('heading', 'commands.copy_heading', 'ascend-admin:client:copyToClipboard', 'heading')

Ascend.Commands.Add('admin', Lang:t('commands.open_admin'), {}, false, function(source)
    if not Access.has(source, 'menu') then return Ascend.Functions.Notify(source, Lang:t('error.no_access'), 'error') end

    TriggerClientEvent('ascend-admin:client:openMenu', source, { canRank = Access.has(source, 'permissions') })
end, 'admin')

Ascend.Commands.Add('fix', Lang:t('commands.fix_vehicle'), {}, false, function(source)
    local isFixed, text = Vehicles.fix(Vehicles.getOccupants()[source])

    Ascend.Functions.Notify(source, text, isFixed and 'success' or 'error')
end, 'admin')

---@param reason string
local function kickEverybody(reason)
    for _, id in ipairs(GetPlayers()) do DropPlayer(id, reason) end
end

Ascend.Commands.Add('kickall', Lang:t('commands.kick_all'), {}, false, function(source, args)
    if source == 0 then return kickEverybody(Lang:t('info.server_restart') .. Ascend.Config.Server.Discord) end
    if not Access.has(source, 'kickall') then return Ascend.Functions.Notify(source, Lang:t('error.no_access'), 'error') end

    local reason = table.concat(args, ' ')
    if reason == '' then return Ascend.Functions.Notify(source, Lang:t('info.no_reason_specified'), 'error') end

    kickEverybody(reason)
end, 'god')

Ascend.Commands.Add('setammo', Lang:t('commands.ammo_amount_set'), {
    { name = 'amount', help = 'Amount of bullets, for example: 20' },
}, true, function(source, args)
    local amount = math.tointeger(tonumber(args[1]))
    if not amount or amount < 1 then return Ascend.Functions.Notify(source, Lang:t('error.failed'), 'error') end

    local weapon = exports.ox_inventory:GetCurrentWeapon(source)
    if not weapon then return Ascend.Functions.Notify(source, Lang:t('error.no_weapon'), 'error') end

    local item = exports.ox_inventory:Items(weapon.name)
    if not item.ammoname then return Ascend.Functions.Notify(source, Lang:t('error.no_ammo'), 'error') end

    amount = math.min(amount, config.maxAmmo)

    if not exports.ox_inventory:AddItem(source, item.ammoname, amount) then
        return Ascend.Functions.Notify(source, Lang:t('error.failed'), 'error')
    end

    Ascend.Functions.Notify(source, Lang:t('info.ammoforthe', { value = amount, weapon = item.label }), 'success')
end, 'admin')

---@param word string
---@return string? model
---@return string? suggestions names close to it
local function findCharacter(word)
    local suggestions = {}

    for _, kind in ipairs({ 'character', 'animal' }) do
        local model, near = ZexM.FindName(kind, word)
        if model then return model end

        for i, name in ipairs(near or {}) do
            if i <= 3 then suggestions[#suggestions + 1] = name end
        end
    end

    return nil, #suggestions > 0 and table.concat(suggestions, ', ') or nil
end

Ascend.Commands.Add('setmodel', Lang:t('commands.change_ped_model'), {
    { name = 'model', help = 'Name of the model' },
    { name = 'id', help = 'Id of the Player (empty for yourself)' },
}, false, function(source, args)
    local word = args[1]
    if not word then return Ascend.Functions.Notify(source, Lang:t('error.failed_set_model'), 'error') end

    local target = args[2] and tonumber(args[2]) or not args[2] and source
    if not target or not Ascend.Functions.GetPlayer(target) then
        return Ascend.Functions.Notify(source, Lang:t('error.not_online'), 'error')
    end

    local model, suggestions = findCharacter(word)
    if model then return TriggerClientEvent('ascend-admin:client:SetModel', target, model) end

    local text = Lang:t('error.no_look') .. word
    if suggestions then text = text .. Lang:t('info.suggestions') .. suggestions end

    Ascend.Functions.Notify(source, text, 'error', 8000)
end, 'admin')
