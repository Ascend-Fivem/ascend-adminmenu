-- The pages of the server: the weather, the time and the dealers.

local config = require 'config'
local ask = require 'client.ask'
local Menu = require 'client.menu'
local request = require 'client.request'

local Server = {}

local function openWeather()
    local options = {}

    for i, weather in ipairs(config.weathers) do
        options[i] = {
            title = Lang:t('weather.' .. weather.key),
            description = Lang:t(('weather.%s_desc'):format(weather.key)),
            icon = weather.icon,
            onSelect = function()
                request('setWeather', weather.key)
                openWeather()
            end,
        }
    end

    Menu.show({ id = 'weather', title = Lang:t('menu.weather_conditions'), parent = 'server', options = options })
end

local function askTime()
    local answer = ask(Lang:t('menu.server_time'), {
        { type = 'number', label = Lang:t('info.hour'), min = 0, max = 23, default = GetClockHours(), required = true },
        { type = 'number', label = Lang:t('info.minute'), min = 0, max = 59, default = 0, required = true },
    })

    if answer then
        request('setTime', math.floor(tonumber(answer[1]) or 0), math.floor(tonumber(answer[2]) or 0))
    end

    Server.open()
end

function Server.open()
    Menu.show({
        id = 'server',
        title = Lang:t('menu.manage_server'),
        parent = 'main',
        options = {
            {
                title = Lang:t('menu.weather_options'),
                description = Lang:t('desc.weather_desc'),
                icon = 'cloud-sun',
                arrow = true,
                onSelect = openWeather,
            },
            { title = Lang:t('menu.server_time'), icon = 'clock', onSelect = askTime },
        },
    })
end

-- The dealers of ascend-drugs -----------------------------------------------------------------------

---@param dealer { name: string }
local function openDealer(dealer)
    ---@param command string
    local function call(command)
        return function() TriggerServerEvent('Ascend:CallCommand', command, { dealer.name }) end
    end

    Menu.show({
        id = 'dealer',
        title = Lang:t('menu.edit_dealer') .. dealer.name,
        parent = 'dealers',
        options = {
            { title = Lang:t('info.go_to'), icon = 'person-walking-arrow-right', onSelect = call('dealergoto') },
            { title = Lang:t('info.remove'), icon = 'trash', onSelect = call('deletedealer') },
        },
    })
end

function Server.openDealers()
    local options = {}

    for _, dealer in pairs(request('getDealers') or {}) do
        options[#options + 1] = {
            title = dealer.name,
            icon = 'user-secret',
            arrow = true,
            onSelect = function() openDealer(dealer) end,
        }
    end

    Menu.show({ id = 'dealers', title = Lang:t('menu.dealer_list'), parent = 'main', options = options })
end

return Server
