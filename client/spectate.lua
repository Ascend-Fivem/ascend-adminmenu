-- On another player, unseen and held; the camera turns as usual. The server says twice a second where they are: they can be
-- too far for this game to know them.

local Body = require 'client.body'

local Ascend = exports['ascend-base']:GetCoreObject({ 'ZexM' })

local Spectate = {}

local CLOSE = 60.0 -- metres. Closer than that to what the server says, the place this game sees is the right one

---@type { target: number, place: vector3 }?
local watched

---On the way back: the last places the server has sent don't count any more.
local isLeaving = false

---@return vector3
local function getPlace()
    local player = GetPlayerFromServerId(watched.target)
    local ped = player >= 0 and GetPlayerPed(player) or 0
    if ped == 0 or ped == cache.ped or not DoesEntityExist(ped) then return watched.place end

    local coords = GetEntityCoords(ped)

    return #(coords - watched.place) < CLOSE and coords or watched.place
end

local function leaveVehicle()
    if not cache.vehicle then return end

    local coords = GetEntityCoords(cache.ped)

    SetEntityCoords(cache.ped, coords.x + 2.5, coords.y, coords.z + 0.5, false, false, false, false)
    Wait(200)
end

local function follow()
    leaveVehicle()

    local home, heading = GetEntityCoords(cache.ped), GetEntityHeading(cache.ped)

    Body.set('spectate', true)

    while watched do
        local place = getPlace()

        SetEntityCoordsNoOffset(cache.ped, place.x, place.y, place.z + 0.3, false, false, false)
        Wait(0)
    end

    isLeaving = true

    Body.set('spectate', false)
    Ascend.ZexM.Teleport(home.x, home.y, home.z, heading)

    lib.callback.await('ascend-admin:stopSpectating', false)
    isLeaving = false
end

function Spectate.stop()
    if not watched then return end

    isLeaving = true
    watched = nil
end

RegisterNetEvent('ascend-admin:client:watch', function(target, place)
    if isLeaving then return end
    if not target then return Spectate.stop() end

    local isFirst = not watched
    watched = { target = target, place = vec3(place.x, place.y, place.z) }

    if isFirst then follow() end
end)

---@return number? target
function Spectate.getTarget()
    return watched and watched.target
end

---@return boolean
function Spectate.isLeaving()
    return isLeaving
end

return Spectate
