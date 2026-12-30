---A dialog of ox_lib whose first question needs an answer. Closed without one, ZexM gives an empty table, not nil.
---@param title string
---@param rows table[]
---@return table? answers
return function(title, rows)
    local answers = lib.inputDialog(title, rows)

    return answers and answers[1] ~= nil and answers or nil
end
