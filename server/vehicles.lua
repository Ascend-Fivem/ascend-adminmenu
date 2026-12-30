local Access = require 'server.access'

local Vehicles = {}

---@return table<number, number> netIds the vehicle each player is in
function Vehicles.getOccupants()
    local netIds = {}

    for _, vehicle in pairs(ZexM.GetNetworkVehicles() or {}) do
        for _, player in pairs(ZexM.GetVehicleOccupants(vehicle.id) or {}) do netIds[player] = vehicle.id end
    end

    return netIds
end

---@param netId number?
---@return boolean, string
function Vehicles.fix(netId)
    if math.type(netId) ~= 'integer' then return false, Lang:t('error.no_vehicle') end
    if not ZexM.RepairVehicle(netId) then return false, Lang:t('error.failed') end

    ZexM.SetVehicleEngineHealth(netId, 1.0)

    return true, Lang:t('success.vehicle_fixed')
end

Access.register('fixVehicle', 'vehicles', function(_, netId)
    return Vehicles.fix(netId)
end)

Access.register('claimVehicle', 'vehicles', function(source, netId, model)
    if GetResourceState('ascend-garage') ~= 'started' then return false, Lang:t('error.no_garage') end
    if type(model) ~= 'string' then return false, Lang:t('error.unknown_vehicle') end

    local isDone, plate, problem = pcall(function()
        return exports['ascend-garage']:ClaimVehicle(source, netId, model)
    end)

    if not isDone then
        -- The garage was started before it had this function.
        if tostring(plate):find('No such export', 1, true) then return false, Lang:t('error.old_garage') end

        error(plate, 0)
    end

    if not plate then return false, problem end

    return true, Lang:t('success.success_vehicle_owner')
end)

---What the camera of the developer mode aims at.
Access.register('deleteEntity', 'entities', function(_, netId)
    if math.type(netId) ~= 'integer' or not ZexM.DeleteNetworkEntity(netId) then
        return false, Lang:t('info.entity_del_error')
    end

    return true, Lang:t('info.entity_del')
end)

return Vehicles
