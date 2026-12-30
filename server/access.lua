local config = require 'config'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Access = {}

---Who had a right since they came: a rank that has just been taken away is no cheating.
---@type table<number, true?>
local trusted = {}

---@param source number
---@param action string a name of config.permissions
---@return boolean
function Access.has(source, action)
    local rank = config.permissions[action]
    if not rank then error(('no rank for %s in config.lua'):format(action)) end

    local isAllowed = Ascend.Functions.HasPermission(source, rank) or IsPlayerAceAllowed(source, 'command')
    if not isAllowed then return false end

    trusted[source] = true

    return true
end

---For what comes from the game of a player: the menu only asks for it once the server has opened it.
---@param source number
---@param action string
---@return boolean
function Access.check(source, action)
    if Access.has(source, action) then return true end

    if config.banCheaters and not trusted[source] then
        exports['ascend-base']:ExploitBan(source, ('ascend-adminmenu: %s'):format(action))
    end

    return false
end

---What a game asks for. The answer: did it work, a text for the player, anything else.
---@param name string
---@param action string a name of config.permissions
---@param handler fun(source: number, ...: any): any, string?, any
function Access.register(name, action, handler)
    lib.callback.register(('ascend-admin:%s'):format(name), function(source, ...)
        if not Access.check(source, action) then return false, Lang:t('error.no_access') end

        return handler(source, ...)
    end)
end

AddEventHandler('playerDropped', function()
    trusted[source] = nil
end)

return Access
