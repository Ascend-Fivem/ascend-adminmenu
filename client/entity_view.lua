-- What is around: a text on each vehicle, character and object, and everything about the one in the middle of the screen.

local config = require 'config'
local Copy = require 'client.copy'
local Models = require 'client.models'
local Overlay = require 'client.overlay'
local request = require 'client.request'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local EntityView = {}

local PANEL = 'entity'
local SEARCH = 500    -- milliseconds between two looks for what is around
local DRAW = 33       -- milliseconds between two places of the texts on the screen
local AIM = 150       -- milliseconds between two looks at the middle of the screen
local AIM_RANGE = 50.0

---@alias EntityKind 'peds' | 'vehicles' | 'objects'

---@type table<EntityKind, { pool: string, text: string }>
local KINDS = {
    peds = { pool = 'CPed', text = 'info.ped' },
    vehicles = { pool = 'CVehicle', text = 'info.vehicle' },
    objects = { pool = 'CObject', text = 'info.object' },
}

local TYPES = { player = 'peds', ped = 'peds', vehicle = 'vehicles', object = 'objects' }

---@type table<EntityKind, boolean?>
local shown = {}

local distance = config.entityView.distance
local isDrawing, isAiming = false, false

---What the camera aims at.
---@type { entity: number, kind: EntityKind, isPlayer: boolean, lines: OverlayLine[] }?
local aimed

---@type table<number, true?>
local frozen = {}

-- Reading an entity ---------------------------------------------------------------------------------

---@param entity number
---@param kind EntityKind
---@return number? netId nil if only this game has it
local function getNetId(entity, kind)
    local netId = kind == 'vehicles' and ZexM.GetVehicleNetworkId(entity) or kind ~= 'vehicles' and NetworkGetNetworkIdFromEntity(entity)

    return netId and netId ~= 0 and netId or nil
end

---@param value number?
---@return string
local function round(value)
    return ('%.2f'):format(value or 0.0)
end

---@param value vector3
---@return string
local function formatVector(value)
    return ('%.2f, %.2f, %.2f'):format(value.x, value.y, value.z)
end

---@param entity number
---@param kind EntityKind
---@return OverlayLine[]
local function describe(entity, kind)
    local model = GetEntityModel(entity)
    local coords = GetEntityCoords(entity)
    local netId = getNetId(entity, kind)

    local lines = {
        { Lang:t('info.type'), Lang:t(KINDS[kind].text) },
        { Lang:t('info.model') .. ':', Models.getName(model) },
        { Lang:t('info.model_hash'), ('%d'):format(model & 0xFFFFFFFF) },
        { Lang:t('info.ent_id'), tostring(entity) },
        { Lang:t('info.net_id'), netId and tostring(netId) or Lang:t('info.net_id_not_registered') },
        { Lang:t('info.dist_to_obj'), round(#(coords - GetEntityCoords(cache.ped))) },
        { Lang:t('info.obj_coords'), formatVector(coords) },
        { Lang:t('info.obj_heading'), round(GetEntityHeading(entity)) },
        { Lang:t('info.obj_rot'), formatVector(GetEntityRotation(entity, 2)) },
    }

    if kind == 'vehicles' then
        lines[#lines + 1] = { Lang:t('info.plate'), GetVehicleNumberPlateText(entity) or '' }
        lines[#lines + 1] = { Lang:t('info.eng_health'), round(GetVehicleEngineHealth(entity)) }
        lines[#lines + 1] = { Lang:t('info.body_health'), round(GetVehicleBodyHealth(entity)) }
        lines[#lines + 1] = { Lang:t('info.veh_speed_kph'), round(GetEntitySpeed(entity) * 3.6) }
    elseif kind == 'peds' then
        lines[#lines + 1] = { Lang:t('info.cur_health'), tostring(GetEntityHealth(entity)) }
        lines[#lines + 1] = { Lang:t('info.max_health'), tostring(GetEntityMaxHealth(entity)) }
        lines[#lines + 1] = { Lang:t('info.armour'), tostring(GetPedArmour(entity)) }
    end

    return lines
end

-- The texts in the world ----------------------------------------------------------------------------

---@return { entity: number, title: string, netId: number? }[] the closest first
local function findAround()
    local found = {}
    local here = GetEntityCoords(cache.ped)

    for kind, isShown in pairs(shown) do
        for _, entity in ipairs(isShown and GetGamePool(KINDS[kind].pool) or {}) do
            local far = entity ~= cache.ped and #(GetEntityCoords(entity) - here)

            if far and far <= distance then
                found[#found + 1] = {
                    entity = entity,
                    far = far,
                    title = ('%s %s'):format(Lang:t(KINDS[kind].text), Models.getName(GetEntityModel(entity))),
                    netId = getNetId(entity, kind),
                }
            end
        end
    end

    table.sort(found, function(a, b) return a.far < b.far end)

    for i = #found, config.entityView.max + 1, -1 do found[i] = nil end

    return found
end

---@param around { entity: number, title: string, netId: number? }[]
local function getLabels(around)
    local labels = {}
    local here = GetEntityCoords(cache.ped)

    for _, thing in ipairs(around) do
        if DoesEntityExist(thing.entity) then
            local coords = GetEntityCoords(thing.entity)
            local isOnScreen, x, y = GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z)

            if isOnScreen then
                labels[#labels + 1] = {
                    x = x,
                    y = y,
                    title = thing.title,
                    text = ('%s %s · %.1f m'):format(Lang:t('info.net_id'), thing.netId or '-', #(coords - here)),
                }
            end
        end
    end

    return labels
end

local function draw()
    if isDrawing then return end
    isDrawing = true

    local around, searchedAt = {}, nil

    while next(shown) do
        local now = GetGameTimer()

        if not searchedAt or now - searchedAt >= SEARCH then
            searchedAt = now
            around = findAround()
        end

        Overlay.setLabels(getLabels(around))
        Wait(DRAW)
    end

    Overlay.setLabels({})
    isDrawing = false
end

---@param kind EntityKind
---@return boolean
function EntityView.isShown(kind)
    return shown[kind] == true
end

---@param kind EntityKind
function EntityView.toggle(kind)
    shown[kind] = not shown[kind] or nil

    if shown[kind] then CreateThread(draw) end
end

---@return number metres
function EntityView.getDistance()
    return distance
end

---@param metres number
function EntityView.setDistance(metres)
    distance = metres + 0.0
    Ascend.Functions.Notify(Lang:t('info.entity_view_distance', { distance = metres }))
end

-- The middle of the screen --------------------------------------------------------------------------

local function look()
    local seen = ZexM.GetCameraTarget(AIM_RANGE)
    local kind = seen and TYPES[seen.type]

    if not kind or not seen.entity or seen.entity == 0 or seen.entity == cache.ped then
        aimed = nil
        return Overlay.showPanel(PANEL, Lang:t('info.entity_view_info'), { { Lang:t('info.nothing_seen'), '' } })
    end

    aimed = {
        entity = seen.entity,
        kind = kind,
        isPlayer = seen.type == 'player',
        lines = describe(seen.entity, kind),
    }

    Overlay.showPanel(PANEL, Lang:t('info.entity_view_info'), aimed.lines, Lang:t('info.key_help'))
end

local keys = {}

---@param name string
---@param key string
---@param text string
---@param onPressed fun(target: table)
local function addKey(name, key, text, onPressed)
    keys[#keys + 1] = lib.addKeybind({
        name = 'ascend_admin_' .. name,
        description = ('%s: %s'):format(Lang:t('menu.entity_view_freeaim'), Lang:t(text)),
        defaultKey = key,
        disabled = true,
        onPressed = function()
            if aimed and DoesEntityExist(aimed.entity) then onPressed(aimed) end
        end,
    })
end

addKey('delete', 'E', 'info.entity_freeaim_delete', function(target)
    if target.isPlayer then return Ascend.Functions.Notify(Lang:t('info.entity_del_error'), 'error') end

    local netId = getNetId(target.entity, target.kind)
    if netId then return request('deleteEntity', netId) end

    DeleteEntity(target.entity)

    local isGone = not DoesEntityExist(target.entity)
    Ascend.Functions.Notify(Lang:t(isGone and 'info.entity_del' or 'info.entity_del_error'), isGone and 'success' or 'error')
end)

addKey('freeze', 'G', 'info.entity_freeaim_freeze', function(target)
    if target.isPlayer then return end

    local isFrozen = not frozen[target.entity]
    frozen[target.entity] = isFrozen or nil

    FreezeEntityPosition(target.entity, isFrozen)
    Ascend.Functions.Notify(Lang:t(isFrozen and 'info.entity_frozen' or 'info.entity_unfrozen'), 'success')
end)

addKey('copy', 'H', 'info.entity_freeaim_coords', function(target)
    Copy.text(Copy.formatCoords(GetEntityCoords(target.entity)), Lang:t('info.coords_copied'))
end)

---@return boolean
function EntityView.isAiming()
    return isAiming
end

function EntityView.toggleAim()
    isAiming = not isAiming

    for _, key in ipairs(keys) do key:disable(not isAiming) end

    Overlay.showCrosshair(isAiming)

    if not isAiming then return end

    CreateThread(function()
        while isAiming do
            look()
            Wait(AIM)
        end

        Overlay.hidePanel(PANEL)
    end)
end

function EntityView.copyAimed()
    if not aimed then return Ascend.Functions.Notify(Lang:t('error.failed_entity_copy'), 'error') end

    local lines = {}
    for i, line in ipairs(aimed.lines) do lines[i] = ('%s %s'):format(line[1], line[2]) end

    Copy.text(table.concat(lines, '\n'), Lang:t('success.entity_copy'))
end

function EntityView.stop()
    shown = {}
    if isAiming then EntityView.toggleAim() end
end

return EntityView
