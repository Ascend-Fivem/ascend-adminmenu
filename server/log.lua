---For a script that keeps a log, if there is one.
---@param category string
---@param title string
---@param colour string
---@param text string
---@param isImportant? boolean
return function(category, title, colour, text, isImportant)
    TriggerEvent('ascend-log:server:CreateLog', category, title, colour, text, isImportant == true)
end
