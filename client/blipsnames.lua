-- The players on the map, and their names above their heads. The server says where they are, once a second.

local config = require 'config'
local request = require 'client.request'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Players = {}

local INTERVAL = 1000 -- milliseconds
local DEFAULT_NAMES_DISTANCE = 50.0 -- metres: the names ZexM shows without this menu

local isOn = { blips = false, names = false }
local isRunning = false

---@type table<number, { blip: number, sprite?: string }?>
local blips = {}

---@type table<number, true?>
local named = {}

-- On the map ----------------------------------------------------------------------------------------

---@param id number
local function removeBlip(id)
    RemoveBlip(blips[id].blip)
    blips[id] = nil
end

---@param player table
local function updateBlip(player)
    local mine = blips[player.id]

    if not mine then
        mine = { blip = BlipAddForCoords('blip_style_center', player.x, player.y, player.z) }
        blips[player.id] = mine

        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(('[%d] %s'):format(player.id, player.name))
        EndTextCommandSetBlipName(mine.blip)
    end

    local sprite = player.isDead and 'blip_player_dead' or player.isDriving and 'blip_car' or 'blip_player'

    if mine.sprite ~= sprite then
        mine.sprite = sprite
        SetBlipSprite(mine.blip, sprite)
    end

    SetBlipCoords(mine.blip, player.x, player.y, player.z)
end

-- Above their heads ---------------------------------------------------------------------------------

---@param id number
local function removeName(id)
    ZexM.SetNameTag(id, nil)
    named[id] = nil
end

---@param player table
local function updateName(player)
    if named[player.id] then return end

    ZexM.SetNameTag(player.id, ('[%d] %s'):format(player.id, player.name))
    named[player.id] = true
end

-- Both ----------------------------------------------------------------------------------------------

---@param shown table<number, any>
---@param remove fun(id: number)
---@param here? table<number, true> nil: nobody
local function clean(shown, remove, here)
    for id in pairs(shown) do
        if not here or not here[id] then remove(id) end
    end
end

local function run()
    if isRunning then return end
    isRunning = true

    while isOn.blips or isOn.names do
        local players = lib.callback.await('ascend-admin:getPositions', false)

        if not players then
            isOn.blips, isOn.names = false, false
            players = {}
        end

        local here = {}

        for _, player in ipairs(players) do
            here[player.id] = true

            if isOn.blips then updateBlip(player) end
            if isOn.names then updateName(player) end
        end

        clean(blips, removeBlip, isOn.blips and here or nil)
        clean(named, removeName, isOn.names and here or nil)

        Wait(INTERVAL)
    end

    isRunning = false
end

---@param what 'blips' | 'names'
---@return boolean
function Players.isOn(what)
    return isOn[what]
end

---@param what 'blips' | 'names'
---@param on boolean
function Players.set(what, on)
    if isOn[what] == on then return end
    isOn[what] = on

    if what == 'names' and on then
        ZexM.SetNameTags({ distance = config.names.distance, max = config.names.max })
    elseif what == 'names' then
        clean(named, removeName)
        ZexM.SetNameTags(GetConvar('6m_mp_noms', '1') ~= '0' and { distance = DEFAULT_NAMES_DISTANCE } or false)
    elseif not on then
        clean(blips, removeBlip)
    end

    if on then CreateThread(run) end
end

---@param what 'blips' | 'names'
function Players.toggle(what)
    local on = not isOn[what]
    if on and not request('canUse', what) then return end

    Players.set(what, on)

    Ascend.Functions.Notify(
        Lang:t(on and ('success.%s_activated'):format(what) or ('error.%s_deactivated'):format(what)),
        on and 'success' or 'error'
    )
end

return Players
