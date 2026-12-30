local ask = require 'client.ask'
local Body = require 'client.body'
local Copy = require 'client.copy'
local EntityView = require 'client.entity_view'
local Menu = require 'client.menu'
local Models = require 'client.models'
local Noclip = require 'client.noclip'
local Overlay = require 'client.overlay'

local Developer = {}

local INTERVAL = 100 -- milliseconds
local DISTANCES = { 5, 10, 15, 20, 25, 30, 40, 50, 75, 100 }

local isHudDev = false

-- The panels ----------------------------------------------------------------------------------------

---@type table<string, true?>
local panels = {}

---@param id string
---@param title string
---@param getLines fun(): OverlayLine[]? nil: nothing to show now
local function togglePanel(id, title, getLines)
    panels[id] = not panels[id] or nil
    if not panels[id] then return end

    CreateThread(function()
        while panels[id] do
            local lines = getLines()

            if lines then
                Overlay.showPanel(id, title, lines)
            else
                Overlay.hidePanel(id)
            end

            Wait(INTERVAL)
        end

        Overlay.hidePanel(id)
    end)
end

function Developer.toggleCoords()
    togglePanel('coords', Lang:t('info.ped_coords'), function()
        local entity = Body.getEntity()
        local coords = GetEntityCoords(entity)

        return {
            { Lang:t('info.coords'), ('%.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z) },
            { Lang:t('info.heading'), ('%.2f'):format(GetEntityHeading(entity)) },
        }
    end)
end

local function toggleVehicle()
    togglePanel('vehicle', Lang:t('info.vehicle_dev_data'), function()
        local vehicle = cache.vehicle
        if not vehicle or not DoesEntityExist(vehicle) then return end

        local model, speed = GetEntityModel(vehicle), GetEntitySpeed(vehicle)

        return {
            { Lang:t('info.ent_id'), tostring(vehicle) },
            { Lang:t('info.net_id'), tostring(ZexM.GetVehicleNetworkId(vehicle) or Lang:t('info.net_id_not_registered')) },
            { Lang:t('info.model') .. ':', Models.getName(model) },
            { Lang:t('info.hash') .. ':', ('%d'):format(model & 0xFFFFFFFF) },
            { Lang:t('info.plate'), GetVehicleNumberPlateText(vehicle) or '' },
            { Lang:t('info.eng_health'), ('%.2f'):format(GetVehicleEngineHealth(vehicle)) },
            { Lang:t('info.body_health'), ('%.2f'):format(GetVehicleBodyHealth(vehicle)) },
            { Lang:t('info.veh_speed_kph'), ('%.0f'):format(speed * 3.6) },
            { Lang:t('info.veh_speed_mph'), ('%.0f'):format(speed * 2.236936) },
        }
    end)
end

-- The pages -----------------------------------------------------------------------------------------

---@param key string
---@param kind EntityKind
local function entityToggle(key, kind)
    return Menu.toggle(Lang:t('menu.' .. key), Lang:t(('desc.%s_desc'):format(key)), EntityView.isShown(kind), function()
        EntityView.toggle(kind)
        Developer.openEntityView()
    end)
end

local function askDistance()
    local options = {}
    for i, metres in ipairs(DISTANCES) do options[i] = { value = tostring(metres), label = ('%d m'):format(metres) } end

    local answer = ask(Lang:t('menu.entity_view_distance'), {
        {
            type = 'select',
            label = Lang:t('menu.entity_view_distance'),
            options = options,
            default = ('%d'):format(EntityView.getDistance() // 1),
            required = true,
        },
    })

    local metres = answer and tonumber(answer[1])
    if metres then EntityView.setDistance(metres) end

    Developer.openEntityView()
end

function Developer.openEntityView()
    Menu.show({
        id = 'entity_view',
        title = Lang:t('menu.entity_view_options'),
        parent = 'developer',
        options = {
            {
                title = Lang:t('menu.entity_view_distance'),
                description = ('%d m'):format(EntityView.getDistance() // 1),
                icon = 'ruler-horizontal',
                onSelect = askDistance,
            },
            Menu.toggle(
                Lang:t('menu.entity_view_freeaim'),
                Lang:t('desc.entity_view_freeaim_desc'),
                EntityView.isAiming(),
                EntityView.toggleAim
            ),
            {
                title = Lang:t('menu.entity_view_freeaim_copy'),
                description = Lang:t('desc.entity_view_freeaim_copy_desc'),
                icon = 'copy',
                onSelect = EntityView.copyAimed,
            },
            entityToggle('entity_view_vehicles', 'vehicles'),
            entityToggle('entity_view_peds', 'peds'),
            entityToggle('entity_view_objects', 'objects'),
        },
    })
end

---@param name string
---@param kind string
local function copyOption(name, desc, kind)
    return {
        title = Lang:t('menu.' .. name),
        description = Lang:t('desc.' .. desc),
        icon = 'copy',
        onSelect = function() Copy.place(kind) end,
    }
end

function Developer.open()
    Menu.show({
        id = 'developer',
        title = Lang:t('menu.developer_options'),
        parent = 'main',
        options = {
            copyOption('copy_vector3', 'vector3_desc', 'coords3'),
            copyOption('copy_vector4', 'vector4_desc', 'coords4'),
            copyOption('copy_heading', 'copy_heading_desc', 'heading'),
            Menu.toggle(Lang:t('menu.display_coords'), Lang:t('desc.display_coords_desc'), panels.coords, function()
                Developer.toggleCoords()
                Developer.open()
            end),
            Menu.toggle(Lang:t('menu.vehicle_dev_mode'), Lang:t('desc.vehicle_dev_mode_desc'), panels.vehicle, function()
                toggleVehicle()
                Developer.open()
            end),
            Menu.toggle(Lang:t('menu.hud_dev_mode'), Lang:t('desc.hud_dev_mode_desc'), isHudDev, function()
                TriggerEvent('ascend-admin:client:ToggleDevmode')
                Developer.open()
            end),
            Menu.toggle(Lang:t('menu.noclip'), Lang:t('desc.noclip_desc'), Noclip.isOn(), Noclip.toggle),
            {
                title = Lang:t('menu.entity_view_options'),
                description = Lang:t('desc.entity_view_desc'),
                icon = 'magnifying-glass',
                arrow = true,
                onSelect = Developer.openEntityView,
            },
        },
    })
end

-- Also sent by /dev, a command of ascend-hud.
RegisterNetEvent('ascend-admin:client:ToggleDevmode', function()
    isHudDev = not isHudDev
end)

function Developer.stop()
    panels = {}
    EntityView.stop()
end

return Developer
