-- The pages of the vehicles.

local ask = require 'client.ask'
local Menu = require 'client.menu'
local Models = require 'client.models'
local request = require 'client.request'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Vehicles = {}

---@param model string
local function spawn(model)
    TriggerServerEvent('Ascend:CallCommand', 'car', { model })
end

---@param key string
---@return string
local function capitalise(key)
    return (key:gsub('^%l', string.upper))
end

---@return number? netId
local function getNetId()
    if not cache.vehicle then return Ascend.Functions.Notify(Lang:t('error.no_vehicle'), 'error') end

    return ZexM.GetVehicleNetworkId(cache.vehicle)
end

function Vehicles.fix()
    local netId = getNetId()
    if netId then request('fixVehicle', netId) end
end

---The server doesn't know what a vehicle is: this game tells it the model.
function Vehicles.claim()
    local netId = getNetId()
    if not netId then return end

    local info = Models.findVehicle(GetEntityModel(cache.vehicle))
    if not info then return Ascend.Functions.Notify(Lang:t('error.unknown_vehicle'), 'error') end

    request('claimVehicle', netId, info.model)
end

-- Choosing one --------------------------------------------------------------------------------------

---@return { name: string, vehicles: table[] }[] categories both in the order of the alphabet
local function getCategories()
    local byName, categories = {}, {}

    for _, vehicle in pairs(Models.getVehicles()) do
        local name = vehicle.category
        local category = byName[name]

        if not category then
            category = { name = name, vehicles = {} }
            byName[name] = category
            categories[#categories + 1] = category
        end

        category.vehicles[#category.vehicles + 1] = vehicle
    end

    for _, category in ipairs(categories) do
        table.sort(category.vehicles, function(a, b) return Models.getLabel(a) < Models.getLabel(b) end)
    end

    table.sort(categories, function(a, b) return a.name < b.name end)

    return categories
end

---@param category { name: string, vehicles: table[] }
local function openCategory(category)
    local options = {}

    for i, vehicle in ipairs(category.vehicles) do
        options[i] = {
            title = Models.getLabel(vehicle),
            description = vehicle.model,
            icon = 'car',
            onSelect = function() spawn(vehicle.model) end,
        }
    end

    Menu.show({ id = 'category', title = capitalise(category.name), parent = 'categories', options = options })
end

---@param categories { name: string, vehicles: table[] }[]
local function search(categories)
    local options = {}

    for _, category in ipairs(categories) do
        for _, vehicle in ipairs(category.vehicles) do
            options[#options + 1] = {
                value = vehicle.model,
                label = ('%s (%s)'):format(Models.getLabel(vehicle), vehicle.model),
            }
        end
    end

    table.sort(options, function(a, b) return a.label < b.label end)

    local answer = ask(Lang:t('menu.spawn_vehicle'), {
        { type = 'select', label = Lang:t('menu.vehicle_models'), options = options, searchable = true, required = true },
    })

    if answer then spawn(answer[1]) end
end

local function openCategories()
    local categories = getCategories()

    local options = {
        {
            title = Lang:t('info.search'),
            description = Lang:t('info.search_desc'),
            icon = 'magnifying-glass',
            onSelect = function() search(categories) end,
        },
    }

    for _, category in ipairs(categories) do
        options[#options + 1] = {
            title = capitalise(category.name),
            description = ('%d'):format(#category.vehicles),
            icon = 'car',
            arrow = true,
            onSelect = function() openCategory(category) end,
        }
    end

    Menu.show({ id = 'categories', title = Lang:t('menu.vehicle_categories'), parent = 'vehicles', options = options })
end

function Vehicles.open()
    Menu.show({
        id = 'vehicles',
        title = Lang:t('menu.vehicle_options'),
        parent = 'main',
        options = {
            Menu.option('spawn_vehicle', 'car', openCategories, true),
            Menu.option('fix_vehicle', 'wrench', Vehicles.fix),
            {
                title = Lang:t('menu.buy'),
                description = Lang:t('desc.buy_desc'),
                icon = 'warehouse',
                onSelect = Vehicles.claim,
            },
            Menu.option('remove_vehicle', 'trash', function() TriggerServerEvent('Ascend:CallCommand', 'dv', {}) end),
        },
    })
end

return Vehicles
