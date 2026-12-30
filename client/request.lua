local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

---Asks the server for something, and shows what it says about it.
---@param name string
---@param ... any
---@return any result false if it didn't work
---@return any extra
return function(name, ...)
    local result, text, extra = lib.callback.await(('ascend-admin:%s'):format(name), false, ...)

    if text then
        Ascend.Functions.Notify(text, result and 'success' or 'error')
    elseif not result then
        Ascend.Functions.Notify(Lang:t('error.failed'), 'error')
    end

    return result, extra
end
