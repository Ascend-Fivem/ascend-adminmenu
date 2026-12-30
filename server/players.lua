local Access = require 'server.access'
local Ghost = require 'server.ghost'
local Vehicles = require 'server.vehicles'
local log = require 'server.log'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions', 'ZexM', 'Config' })

local FOREVER <const> = 2147483647 -- the last second an expire can hold
local MAX_REASON = 200

local RANKS = { user = true, mod = true, admin = true, god = true }

---@type table<number, true?>
local frozen = {}

---@param id any
---@return boolean
local function isPlaying(id)
    return math.type(id) == 'integer' and Ascend.Functions.GetPlayer(id) ~= nil
end

---@param id number
---@return string
local function getCharacterName(id)
    local info = Ascend.Functions.GetPlayer(id).PlayerData.charinfo

    return ('%s %s'):format(info.firstname or '', info.lastname or '')
end

---An action on a player.
---@param action string its name, and its right in config.permissions
---@param isForOthers boolean false: an admin can do it to themselves too
---@param handler fun(source: number, target: number, ...: any): boolean, string?, any
local function onPlayer(action, isForOthers, handler)
    Access.register(action, action, function(source, target, ...)
        if not isPlaying(target) then return false, Lang:t('error.not_online') end
        if isForOthers and target == source then return false, Lang:t('error.yourself') end

        return handler(source, target, ...)
    end)
end

---@param reason any
---@return string? reason nil if it is no text, or an empty one
local function cleanReason(reason)
    if type(reason) ~= 'string' then return end

    reason = reason:gsub('^%s+', ''):gsub('%s+$', ''):sub(1, MAX_REASON)

    return reason ~= '' and reason or nil
end

-- The list ------------------------------------------------------------------------------------------

Access.register('getPlayers', 'menu', function(source)
    local players = {}

    for id, player in pairs(Ascend.Functions.GetQBPlayers()) do
        players[#players + 1] = {
            id = id,
            name = GetPlayerName(id),
            character = getCharacterName(id),
            citizenid = player.PlayerData.citizenid,
            isFrozen = frozen[id] == true,
            isSelf = id == source,
        }
    end

    table.sort(players, function(a, b) return a.id < b.id end)

    return players
end)

---Where everybody is, for the blips and the names: the game of a player only knows who is close.
---@param source number
local function getPositions(source)
    local positions = {}
    local occupants = Vehicles.getOccupants()

    for id in pairs(Ascend.Functions.GetQBPlayers()) do
        local ped = GetPlayerPed(id)

        if id ~= source and ped and ped ~= 0 then
            local coords = GetEntityCoords(ped)

            positions[#positions + 1] = {
                id = id,
                name = getCharacterName(id),
                x = coords.x,
                y = coords.y,
                z = coords.z,
                isDead = GetEntityHealth(ped) <= 0,
                isDriving = occupants[id] ~= nil,
            }
        end
    end

    return positions
end

Access.register('getPositions', 'menu', getPositions)

lib.callback.register('ascend-admin:canUse', function(source, what)
    if what ~= 'blips' and what ~= 'names' then return false end
    if not Access.check(source, what) then return false, Lang:t('error.no_access') end

    return true
end)

-- Moving players ------------------------------------------------------------------------------------

---@param source number
---@param target number the player they go to
local function sendTo(source, target)
    local bucket = GetPlayerRoutingBucket(target)
    if GetPlayerRoutingBucket(source) ~= bucket then Ascend.Functions.SetPlayerBucket(source, bucket) end

    local coords = GetEntityCoords(GetPlayerPed(target))

    Ascend.ZexM.AllowTeleport(source, coords)
    TriggerClientEvent('Ascend:Command:TeleportToCoords', source, coords.x, coords.y, coords.z)
end

onPlayer('goto', true, function(source, target)
    sendTo(source, target)

    return true
end)

onPlayer('bring', true, function(source, target)
    sendTo(target, source)

    return true
end)

onPlayer('intovehicle', true, function(source, target)
    local netId = Vehicles.getOccupants()[target]
    if not netId then return false, Lang:t('error.not_driving') end

    sendTo(source, target)

    return true, nil, netId
end)

-- Their state ---------------------------------------------------------------------------------------

onPlayer('kill', false, function(source, target)
    TriggerClientEvent('ascend-admin:client:kill', target)
    log('adminmenu', 'Player Killed', 'red', ('%s killed %s'):format(GetPlayerName(source), GetPlayerName(target)))

    return true, Lang:t('success.killed')
end)

onPlayer('revive', false, function(_, target)
    Ascend.Functions.RevivePlayer(target)

    return true, Lang:t('success.revived')
end)

onPlayer('freeze', false, function(_, target)
    local isFrozen = not frozen[target]
    frozen[target] = isFrozen or nil

    TriggerClientEvent('ascend-admin:client:freeze', target, isFrozen)

    return true, Lang:t(isFrozen and 'success.frozen' or 'success.unfrozen')
end)

onPlayer('inventory', true, function(source, target)
    exports.ox_inventory:forceOpenInventory(source, 'player', target)

    return true
end)

onPlayer('clothing', false, function(_, target)
    local isOpen = GetResourceState('zex_character') == 'started' and exports.zex_character:OpenShop(target, 'clothes')
    if not isOpen then return false, Lang:t('error.no_shop') end

    return true, Lang:t('success.clothes_opened')
end)

-- Out of the server ---------------------------------------------------------------------------------

---@param text string
---@return string
local function withDiscord(text)
    local discord = Ascend.Config.Server.Discord
    if not discord or discord == '' then return text end

    return ('%s\n\n%s%s'):format(text, Lang:t('info.check_discord'), discord)
end

onPlayer('kick', true, function(source, target, reason)
    reason = cleanReason(reason)
    if not reason then return false, Lang:t('error.missing_reason') end

    local name = GetPlayerName(target)

    log('bans', 'Player Kicked', 'red', ('%s was kicked by %s for %s'):format(name, GetPlayerName(source), reason), true)
    DropPlayer(target, withDiscord(('%s:\n%s'):format(Lang:t('info.kicked_server'), reason)))

    return true, Lang:t('success.kicked') .. name
end)

onPlayer('ban', true, function(source, target, reason, seconds)
    reason = cleanReason(reason)

    if not reason or math.type(seconds) ~= 'integer' or seconds < 0 then
        return false, Lang:t('error.invalid_reason_length_ban')
    end

    local name, admin = GetPlayerName(target), GetPlayerName(source)
    local expire = seconds == 0 and FOREVER or math.min(os.time() + seconds, FOREVER)

    MySQL.insert.await('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
        name,
        Ascend.Functions.GetIdentifier(target, 'license'),
        Ascend.Functions.GetIdentifier(target, 'discord') or '',
        Ascend.Functions.GetIdentifier(target, 'ip') or '',
        reason,
        expire,
        admin,
    })

    TriggerClientEvent('chat:addMessage', -1, {
        color = { 255, 0, 0 },
        multiline = true,
        args = { Lang:t('info.announcement'), name .. Lang:t('info.ban_announcement') .. reason },
    })

    log('bans', 'Player Banned', 'red', ('%s was banned by %s for %s'):format(name, admin, reason), true)

    local text = ('%s\n%s'):format(Lang:t('info.banned'), reason)

    if expire < FOREVER then
        text = text .. Lang:t('info.ban_expires') .. os.date('%d/%m/%Y %H:%M', expire)
    end

    DropPlayer(target, withDiscord(text))

    return true, Lang:t('success.banned') .. name
end)

-- Ranks ---------------------------------------------------------------------------------------------

---@param target number
---@return string rank
local function getRank(target)
    for _, rank in ipairs({ 'god', 'admin', 'mod' }) do
        if Ascend.Functions.HasPermission(target, rank) then return rank end
    end

    return 'user'
end

---The rank lasts until they leave. The ranks of server.cfg are kept, whatever is chosen here.
onPlayer('permissions', false, function(_, target, rank)
    if not RANKS[rank] then return false, Lang:t('error.changed_perm_failed') end

    Ascend.Functions.RemovePermission(target)
    if rank ~= 'user' then Ascend.Functions.AddPermission(target, rank) end

    if getRank(target) ~= rank then return false, Lang:t('error.fixed_rank') end

    if not Access.has(target, 'menu') then TriggerClientEvent('ascend-admin:client:stop', target) end

    Ascend.Functions.Notify(target, Lang:t('info.rank_level') .. Lang:t('info.rank_' .. rank))

    return true, Lang:t('success.changed_perm')
end)

-- Flying, invisible, spectating ---------------------------------------------------------------------

---Turning it off is always possible, also for somebody who has just lost their rank.
---@param mode 'noclip' | 'invisible'
local function registerGhost(mode)
    lib.callback.register(('ascend-admin:%s'):format(mode), function(source, isOn)
        if isOn ~= true then
            Ghost.set(source, mode, false)
            return true
        end

        if not Access.check(source, mode) then return false, Lang:t('error.no_access') end

        Ghost.set(source, mode, true)

        return true
    end)
end

registerGhost('noclip')
registerGhost('invisible')

---@type table<number, { target: number, bucket: number }?>
local watching = {}

---Their game brings them back to where they were, then says it with stopSpectating.
onPlayer('spectate', true, function(source, target)
    local before = watching[source]
    local watch = { target = target, bucket = before and before.bucket or GetPlayerRoutingBucket(source) }

    watching[source] = watch
    Ghost.set(source, 'spectate', true)

    CreateThread(function()
        while watching[source] == watch do
            if not isPlaying(target) then
                TriggerClientEvent('ascend-admin:client:watch', source)
                return Ascend.Functions.Notify(source, Lang:t('error.spectate_ended'), 'error')
            end

            local bucket = GetPlayerRoutingBucket(target)
            if GetPlayerRoutingBucket(source) ~= bucket then Ascend.Functions.SetPlayerBucket(source, bucket) end

            local coords = GetEntityCoords(GetPlayerPed(target))
            TriggerClientEvent('ascend-admin:client:watch', source, target, { x = coords.x, y = coords.y, z = coords.z })

            Wait(500)
        end
    end)

    return true, Lang:t('info.spectating') .. getCharacterName(target)
end)

lib.callback.register('ascend-admin:stopSpectating', function(source)
    local watch = watching[source]
    if not watch then return true end

    watching[source] = nil

    if GetPlayerRoutingBucket(source) ~= watch.bucket then Ascend.Functions.SetPlayerBucket(source, watch.bucket) end

    Ghost.set(source, 'spectate', false)

    return true
end)

AddEventHandler('playerDropped', function()
    frozen[source] = nil
    watching[source] = nil
end)

-- Weapons --------------------------------------------------------------------------------------------

Access.register('giveWeapon', 'weapons', function(source, name)
    local item = type(name) == 'string' and exports.ox_inventory:Items(name)
    if not item or not item.weapon then return false, Lang:t('error.failed') end

    if not exports.ox_inventory:AddItem(source, item.name, 1) then return false, Lang:t('error.failed') end

    return true, Lang:t('success.spawn_weapon') .. item.label
end)
