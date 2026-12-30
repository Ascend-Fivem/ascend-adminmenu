-- What the menu does to the character of this player, and to the vehicle they drive. Several modes can be on together: the
-- body is back to normal when the last one that needs an effect ends.

local Body = {}

local INTERVAL = 250 -- milliseconds. Another character, another vehicle: the effects are put on it

---@alias BodyMode 'noclip' | 'spectate' | 'invisible' | 'god' | 'frozen'
---@alias BodyEffect 'hidden' | 'ghost' | 'held' | 'invincible'

---@type table<BodyMode, table<BodyEffect | 'vehicle', true>> vehicle: the one they drive too
local MODES = {
    noclip = { hidden = true, ghost = true, held = true, invincible = true, vehicle = true },
    spectate = { hidden = true, ghost = true, held = true, invincible = true },
    invisible = { hidden = true },
    god = { invincible = true },
    frozen = { held = true, vehicle = true },
}

---@type table<BodyEffect, fun(entity: number, isOn: boolean)>
local EFFECTS = {
    hidden = function(entity, isOn) SetEntityVisible(entity, not isOn, false) end,
    ghost = function(entity, isOn) SetEntityCollision(entity, not isOn, not isOn) end,
    held = function(entity, isOn) FreezeEntityPosition(entity, isOn) end,
    invincible = function(entity, isOn) SetEntityInvincible(entity, isOn) end,
}

---@type table<BodyMode, true?>
local modes = {}

---@type table<number, table<BodyEffect, true>?>
local applied = {}

local isWatching = false

---@param isVehicle boolean
---@return table<BodyEffect, true?>
local function getWanted(isVehicle)
    local wanted = {}

    for mode in pairs(modes) do
        local effects = MODES[mode]

        for effect in pairs(EFFECTS) do
            if effects[effect] and (effects.vehicle or not isVehicle) then wanted[effect] = true end
        end
    end

    return wanted
end

---@param entity number
---@param wanted table<BodyEffect, true?>
local function apply(entity, wanted)
    local before = applied[entity] or {}

    for effect, set in pairs(EFFECTS) do
        if wanted[effect] then
            set(entity, true)
        elseif before[effect] then
            set(entity, false)
        end
    end

    applied[entity] = next(wanted) and wanted or nil
end

---The vehicle this player drives, or their character.
---@return number
function Body.getEntity()
    return cache.vehicle and cache.seat == -1 and cache.vehicle or cache.ped
end

function Body.refresh()
    local ped, vehicle = cache.ped, Body.getEntity()
    if vehicle == ped then vehicle = nil end

    for entity in pairs(applied) do
        if entity ~= ped and entity ~= vehicle then
            if DoesEntityExist(entity) then apply(entity, {}) end
            applied[entity] = nil
        end
    end

    local wanted = getWanted(false)

    -- Somebody who is dying has to die, and who sits in a vehicle is held by it.
    if GetEntityHealth(ped) <= 1 then wanted.invincible = nil end
    if cache.vehicle then wanted.held, wanted.ghost = nil, nil end

    apply(ped, wanted)

    if vehicle then apply(vehicle, getWanted(true)) end
end

local function watch()
    if isWatching then return end
    isWatching = true

    CreateThread(function()
        while next(modes) do
            Wait(INTERVAL)
            Body.refresh()
        end

        isWatching = false
    end)
end

---@param mode BodyMode
---@return boolean
function Body.has(mode)
    return modes[mode] == true
end

---@param mode BodyMode
---@param isOn boolean
function Body.set(mode, isOn)
    modes[mode] = isOn or nil
    Body.refresh()

    if isOn then watch() end
end

function Body.reset()
    modes = {}
    Body.refresh()
end

return Body
