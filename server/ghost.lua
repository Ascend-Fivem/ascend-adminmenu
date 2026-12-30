-- Flying, spectating and being invisible need the server: it lets the player move as they want, and hides them from the games
-- of the others. Each one ends on its own, and the player is seen again with the last one.

local Ghost = {}

local SETTLE = 5 -- seconds to come back to the ground before the usual rules

---@alias GhostMode 'noclip' | 'spectate' | 'invisible'

---@type table<number, table<GhostMode, true?>?>
local modes = {}

---@param source number
---@param mode GhostMode
---@return boolean
function Ghost.has(source, mode)
    return modes[source] ~= nil and modes[source][mode] == true
end

---@param source number
---@param mode GhostMode
---@param isOn boolean
function Ghost.set(source, mode, isOn)
    if Ghost.has(source, mode) == isOn then return end

    local mine = modes[source] or {}
    mine[mode] = isOn or nil
    modes[source] = next(mine) and mine or nil

    if mode ~= 'invisible' then
        local isFlying = mine.noclip or mine.spectate
        ZexM.SetPlayerAuthority(source, 'all', isFlying and 0 or SETTLE)
    end

    ZexM.HidePlayer(source, next(mine) ~= nil)
end

AddEventHandler('playerDropped', function()
    modes[source] = nil
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    for source in pairs(modes) do
        ZexM.SetPlayerAuthority(source, 'all', SETTLE)
        ZexM.HidePlayer(source, false)
    end
end)

return Ghost
