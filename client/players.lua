-- The pages of the players.

local config = require 'config'
local ask = require 'client.ask'
local Menu = require 'client.menu'
local Noclip = require 'client.noclip'
local Spectate = require 'client.spectate'
local request = require 'client.request'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Players = {}

local ENTER_TIMEOUT = 6000 -- milliseconds
local LAST_SEAT = 14

---The rank of this admin lets them change the ranks of the others.
local canRank = false

---@param rights { canRank: boolean }
function Players.setRights(rights)
    canRank = rights.canRank == true
end

-- Actions with a question first ---------------------------------------------------------------------

---@param player table
local function kick(player)
    local answer = ask(('%s: %s'):format(Lang:t('menu.kick'), player.character), {
        { type = 'input', label = Lang:t('info.reason_title'), required = true, max = 200 },
    })

    if answer then request('kick', player.id, answer[1]) end
end

---@param player table
local function ban(player)
    local lengths = {}

    for i, length in ipairs(config.banLengths) do
        lengths[i] = { value = tostring(length.seconds), label = Lang:t('time.' .. length.key) }
    end

    local answer = ask(('%s: %s'):format(Lang:t('menu.ban'), player.character), {
        { type = 'input', label = Lang:t('info.reason_title'), required = true, max = 200 },
        { type = 'select', label = Lang:t('time.ban_length'), options = lengths, default = lengths[1].value, required = true },
        { type = 'number', label = Lang:t('info.custom_hours'), min = 1, max = 87600 },
    })

    if not answer then return end

    local hours = tonumber(answer[3])
    local seconds = hours and math.floor(hours * 3600) or math.tointeger(tonumber(answer[2]))

    request('ban', player.id, answer[1], seconds)
end

---@param player table
local function setRank(player)
    local ranks = {}

    for i, rank in ipairs({ 'user', 'mod', 'admin', 'god' }) do
        ranks[i] = { value = rank, label = Lang:t('info.rank_' .. rank) }
    end

    local answer = ask(('%s: %s'):format(Lang:t('menu.permissions'), player.character), {
        {
            type = 'select',
            label = Lang:t('info.rank_ask'),
            description = Lang:t('info.rank_note'),
            options = ranks,
            required = true,
        },
    })

    if answer then request('permissions', player.id, answer[1]) end
end

-- Going to them -------------------------------------------------------------------------------------

---@param player table
local function spectate(player)
    if Spectate.isLeaving() then return end
    if Spectate.getTarget() == player.id then return Spectate.stop() end

    if Noclip.isOn() then Noclip.stop() end

    request('spectate', player.id)
end

---The vehicle is far at first: this game doesn't have it yet.
---@param netId number
---@return number? vehicle
local function waitForVehicle(netId)
    local stop = GetGameTimer() + ENTER_TIMEOUT

    while GetGameTimer() < stop do
        local vehicle = ZexM.GetVehicleFromNetworkId(netId)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then return vehicle end

        Wait(100)
    end
end

---@param vehicle number
---@return boolean isIn
local function sitIn(vehicle)
    for seat = 0, LAST_SEAT do
        if IsVehicleSeatFree(vehicle, seat) then
            SetPedIntoVehicle(cache.ped, vehicle, seat)
            Wait(300)

            if GetVehiclePedIsIn(cache.ped, false) == vehicle then return true end
        end
    end

    return false
end

---@param player table
local function enterVehicle(player)
    if Noclip.isOn() then Noclip.stop() end

    local isAllowed, netId = request('intovehicle', player.id)
    if not isAllowed then return end

    local vehicle = waitForVehicle(netId)
    if not vehicle then return Ascend.Functions.Notify(Lang:t('error.failed'), 'error') end
    if not sitIn(vehicle) then return Ascend.Functions.Notify(Lang:t('error.no_free_seats'), 'error') end

    Ascend.Functions.Notify(Lang:t('success.entered_vehicle'), 'success')
end

-- The pages -----------------------------------------------------------------------------------------

---@param title string
---@param icon string
---@param onSelect function
---@param description? string
local function option(title, icon, onSelect, description)
    return { title = title, description = description, icon = icon, onSelect = onSelect }
end

---@param player table
---@return table[]
local function getOptions(player)
    ---An action without a question: the page stays open.
    ---@param name string
    local function act(name)
        return function()
            request(name, player.id)
            Players.openPlayer(player)
        end
    end

    local options = {
        option(Lang:t('menu.revive'), 'heart-pulse', act('revive')),
        option(Lang:t('menu.kill'), 'skull', act('kill')),
        Menu.toggle(Lang:t('menu.freeze'), nil, player.isFrozen, function()
            if request('freeze', player.id) then player.isFrozen = not player.isFrozen end
            Players.openPlayer(player)
        end),
        option(Lang:t('menu.give_clothing_menu'), 'shirt', function() request('clothing', player.id) end),
    }

    if not player.isSelf then
        local others = {
            Menu.toggle(Lang:t('menu.spectate'), nil, Spectate.getTarget() == player.id, function() spectate(player) end),
            option(Lang:t('info.go_to'), 'person-walking-arrow-right', function() request('goto', player.id) end),
            option(Lang:t('menu.bring'), 'hand', act('bring')),
            option(Lang:t('menu.sit_in_vehicle'), 'car-side', function() enterVehicle(player) end),
            option(Lang:t('menu.open_inv'), 'box-open', function() request('inventory', player.id) end),
            option(Lang:t('menu.kick'), 'door-open', function() kick(player) end),
            option(Lang:t('menu.ban'), 'ban', function() ban(player) end),
        }

        for _, other in ipairs(others) do options[#options + 1] = other end
    end

    if canRank then
        options[#options + 1] = option(Lang:t('menu.permissions'), 'user-shield', function() setRank(player) end)
    end

    return options
end

---@param player table
function Players.openPlayer(player)
    Menu.show({
        id = 'player',
        title = ('[%d] %s'):format(player.id, player.character),
        parent = 'players',
        options = getOptions(player),
    })
end

function Players.open()
    local players = request('getPlayers')
    if not players then return end

    local options = {}

    for i, player in ipairs(players) do
        options[i] = {
            title = ('[%d] %s'):format(player.id, player.character),
            description = ('%s · %s'):format(player.name, player.citizenid),
            icon = player.isFrozen and 'snowflake' or 'user',
            arrow = true,
            onSelect = function() Players.openPlayer(player) end,
        }
    end

    Menu.show({ id = 'players', title = Lang:t('menu.online_players'), parent = 'main', options = options })
end

return Players
