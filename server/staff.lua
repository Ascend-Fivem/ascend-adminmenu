-- The messages between the players and the staff, and the warnings.

local log = require 'server.log'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions', 'Commands' })

local RED = { 255, 0, 0 }

---@param target number 0: the console of the server
---@param title string
---@param text string
local function say(target, title, text)
    if target == 0 then return print(('%s: %s'):format(title, text)) end

    TriggerClientEvent('chat:addMessage', target, { color = RED, multiline = true, args = { title, text } })
end

---To the staff who have not turned the messages off with /reporttoggle.
---@param title string
---@param text string
local function sayToStaff(title, text)
    for id in pairs(Ascend.Functions.GetQBPlayers()) do
        if Ascend.Functions.IsOptin(id) then say(id, title, text) end
    end
end

---@param args string[]
---@param first number
---@return string? text nil if there is none
local function join(args, first)
    local text = table.concat(args, ' ', first)

    return text ~= '' and text or nil
end

---@param source number 0: the console of the server
---@return string
local function getName(source)
    return source > 0 and GetPlayerName(source) or 'Console'
end

---@param source number
---@param id string?
---@return table? player
local function findPlayer(source, id)
    local player = tonumber(id) and Ascend.Functions.GetPlayer(tonumber(id))
    if player then return player end

    Ascend.Functions.Notify(source, Lang:t('error.not_online'), 'error')
end

-- Messages ------------------------------------------------------------------------------------------

-- /announce is a command of the chat.

Ascend.Commands.Add('report', Lang:t('commands.send_report'), { { name = 'message', help = 'Message' } }, true, function(source, args)
    local player = Ascend.Functions.GetPlayer(source)
    if not player then return end

    local name, text = GetPlayerName(source), join(args, 1)

    sayToStaff(('%s%s (%d)'):format(Lang:t('info.admin_report'), name, source), text)
    Ascend.Functions.Notify(source, Lang:t('success.report_sent'), 'success')

    log('report', 'Report', 'green', ('**%s** (CitizenID: %s | ID: %d) **Report:** %s'):format(name, player.PlayerData.citizenid, source, text))
end)

Ascend.Commands.Add('reportr', Lang:t('commands.reply_to_report'), {
    { name = 'id', help = 'Player' },
    { name = 'message', help = 'Message to respond with' },
}, true, function(source, args)
    local player = findPlayer(source, args[1])
    if not player then return end

    local id, text = player.PlayerData.source, join(args, 2)

    say(id, Lang:t('info.admin_response'), text)
    say(source, ('%s (%d)'):format(Lang:t('info.report_response'), id), text)
    Ascend.Functions.Notify(source, Lang:t('success.reply_sent'), 'success')

    log('report', 'Report Reply', 'red', ('**%s** replied on: **%s** (ID: %d) **Message:** %s'):format(getName(source), GetPlayerName(id), id, text))
end, 'admin')

Ascend.Commands.Add('staffchat', Lang:t('commands.staffchat_message'), { { name = 'message', help = 'Message' } }, true, function(source, args)
    sayToStaff(Lang:t('info.staffchat') .. getName(source), join(args, 1))
end, 'admin')

Ascend.Commands.Add('reporttoggle', Lang:t('commands.report_toggle'), {}, false, function(source)
    if not Ascend.Functions.GetPlayer(source) then return end

    Ascend.Functions.ToggleOptin(source)

    if Ascend.Functions.IsOptin(source) then
        Ascend.Functions.Notify(source, Lang:t('success.receive_reports'), 'success')
    else
        Ascend.Functions.Notify(source, Lang:t('error.no_receive_report'), 'error')
    end
end, 'admin')

-- Warnings ------------------------------------------------------------------------------------------

CreateThread(function()
    while not exports['ascend-base']:IsDatabaseReady() do Wait(500) end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `player_warns` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `senderIdentifier` varchar(50) DEFAULT NULL,
            `targetIdentifier` varchar(50) DEFAULT NULL,
            `reason` text DEFAULT NULL,
            `warnId` varchar(50) DEFAULT NULL,
            PRIMARY KEY (`id`)
        )
    ]])
end)

---@param player table
---@return { id: number, senderIdentifier: string, reason: string }[]
local function getWarnings(player)
    return MySQL.query.await('SELECT * FROM player_warns WHERE targetIdentifier = ? ORDER BY id', { player.PlayerData.license })
end

---@param license string
---@return string name also of somebody who isn't here
local function getNameOf(license)
    return MySQL.scalar.await('SELECT name FROM players WHERE license = ? LIMIT 1', { license }) or license
end

Ascend.Commands.Add('warn', Lang:t('commands.warn_a_player'), {
    { name = 'id', help = 'Player' },
    { name = 'reason', help = 'Mention a reason' },
}, true, function(source, args)
    local player = findPlayer(source, args[1])
    if not player then return end

    local id, reason = player.PlayerData.source, join(args, 2)

    MySQL.insert.await('INSERT INTO player_warns (senderIdentifier, targetIdentifier, reason, warnId) VALUES (?, ?, ?, ?)', {
        source > 0 and Ascend.Functions.GetIdentifier(source, 'license') or 'Console',
        player.PlayerData.license,
        reason,
        ('WARN-%d'):format(math.random(1111, 9999)),
    })

    say(id, 'SYSTEM', ('%s %s, %s: %s'):format(Lang:t('info.warning_chat_message'), getName(source), Lang:t('info.reason_title'), reason))
    say(source, 'SYSTEM', ('%s%s, %s: %s'):format(Lang:t('info.warning_staff_message'), GetPlayerName(id), Lang:t('info.reason_title'), reason))
end, 'admin')

Ascend.Commands.Add('checkwarns', Lang:t('commands.check_player_warning'), {
    { name = 'id', help = 'Player' },
    { name = 'warning', help = 'Number of the warning (1, 2, 3...), or nothing for all of them' },
}, false, function(source, args)
    local player = findPlayer(source, args[1])
    if not player then return end

    local name = GetPlayerName(player.PlayerData.source)
    local warnings = getWarnings(player)
    if #warnings == 0 then return say(source, 'SYSTEM', name .. Lang:t('info.no_warnings')) end

    local chosen = tonumber(args[2])
    say(source, 'SYSTEM', ('%s: %d%s'):format(name, #warnings, Lang:t('info.warnings')))

    for i, warning in ipairs(warnings) do
        if not chosen or chosen == i then
            say(source, 'SYSTEM', ('%d. %s,%s%s'):format(i, warning.reason, Lang:t('info.warned_by'), getNameOf(warning.senderIdentifier)))
        end
    end
end, 'admin')

Ascend.Commands.Add('delwarn', Lang:t('commands.delete_player_warning'), {
    { name = 'id', help = 'Player' },
    { name = 'warning', help = 'Number of the warning (1, 2, 3...)' },
}, true, function(source, args)
    local player = findPlayer(source, args[1])
    if not player then return end

    local warning = getWarnings(player)[tonumber(args[2])]
    if not warning then return Ascend.Functions.Notify(source, Lang:t('error.failed'), 'error') end

    MySQL.query.await('DELETE FROM player_warns WHERE id = ?', { warning.id })
    Ascend.Functions.Notify(source, Lang:t('success.warning_deleted') .. warning.reason, 'success')
end, 'admin')
