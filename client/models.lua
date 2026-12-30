local Models = {}

local vehicles = exports['ascend-base']:GetShared('Vehicles')

---@type table<number, table>
local byHash = {}

for _, vehicle in pairs(vehicles) do byHash[joaat(vehicle.model) & 0xFFFFFFFF] = vehicle end

---@return table<string, table>
function Models.getVehicles()
    return vehicles
end

---@param hash number
---@return table? vehicle its entry in the vehicle list of ascend-base
function Models.findVehicle(hash)
    return byHash[hash & 0xFFFFFFFF]
end

---@param vehicle table
---@return string
function Models.getLabel(vehicle)
    return vehicle.brand and vehicle.brand ~= '' and ('%s %s'):format(vehicle.brand, vehicle.name) or vehicle.name
end

---@param hash number
---@return string name the hash if the name is not known
function Models.getName(hash)
    local vehicle = Models.findVehicle(hash)

    return vehicle and vehicle.model or ('0x%08X'):format(hash & 0xFFFFFFFF)
end

return Models
