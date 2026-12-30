local config = require 'config'
local Access = require 'server.access'

Access.register('setWeather', 'weather', function(_, key)
    for _, weather in ipairs(config.weathers) do
        if weather.key == key then
            if ZexM.SetWorldWeather(weather.name, config.weatherChange) == false then
                return false, Lang:t('error.failed')
            end

            return true, Lang:t('weather.weather_changed', { value = Lang:t('weather.' .. key) })
        end
    end

    return false, Lang:t('error.failed')
end)

Access.register('setTime', 'time', function(_, hour, minute)
    local isTime = math.type(hour) == 'integer' and math.type(minute) == 'integer'
        and hour >= 0 and hour <= 23 and minute >= 0 and minute <= 59

    if not isTime or ZexM.SetWorldTime(hour, minute) == false then return false, Lang:t('error.failed') end

    return true, Lang:t('time.changed_to', { value = ('%02d:%02d'):format(hour, minute) })
end)

---For ascend-drugs, when it is there.
Access.register('getDealers', 'menu', function()
    if GetResourceState('ascend-drugs') ~= 'started' then return {} end

    return exports['ascend-drugs']:GetDealers()
end)
