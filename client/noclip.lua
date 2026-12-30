-- Flying where the camera looks, on foot or at the wheel: W A S D, Space to go up, Ctrl to go down, Shift to go faster.

local config = require 'config'
local Body = require 'client.body'
local request = require 'client.request'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Noclip = {}

local FORWARD, BACK, LEFT, RIGHT, UP, DOWN, FAST = 32, 33, 34, 35, 22, 36, 21
local MOVED = 5.0 -- metres. More than that in one frame: somebody has moved this player

local isFlying = false

---The server is being told about the last change.
local isChanging = false

---@param control number
---@return number
local function pressed(control)
    return IsControlPressed(0, control) and 1 or 0
end

---@param at vector3
---@param seconds number
---@return vector3
local function getNext(at, seconds)
    local ahead = pressed(FORWARD) - pressed(BACK)
    local side = pressed(RIGHT) - pressed(LEFT)
    local up = pressed(UP) - pressed(DOWN)
    local rotation = GetFinalRenderedCamRot(2)
    local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
    local step = seconds * (pressed(FAST) == 1 and config.noclip.fastSpeed or config.noclip.speed)

    return vec3(
        at.x + (math.cos(yaw) * side - math.sin(yaw) * math.cos(pitch) * ahead) * step,
        at.y + (math.sin(yaw) * side + math.cos(yaw) * math.cos(pitch) * ahead) * step,
        at.z + (math.sin(pitch) * ahead + up) * step
    )
end

---@param entity number
---@param at vector3
local function land(entity, at)
    local isFound, ground = GetGroundZFor_3dCoord(at.x, at.y, at.z, false)
    if not isFound or at.z - ground < 2.0 then return end

    SetEntityCoordsNoOffset(entity, at.x, at.y, ground + 1.0, false, false, false)
end

local function fly()
    local entity, at
    local last = GetGameTimer()

    while isFlying do
        local now, current = GetGameTimer(), Body.getEntity()
        local coords = GetEntityCoords(current)

        if current ~= entity or #(coords - at) > MOVED then entity, at = current, coords end

        if not IsNuiFocused() then
            at = getNext(at, (now - last) / 1000)
            SetEntityHeading(entity, GetFinalRenderedCamRot(2).z)
        end

        last = now
        SetEntityCoordsNoOffset(entity, at.x, at.y, at.z, false, false, false)

        Wait(0)
    end

    if DoesEntityExist(entity) then land(entity, at) end

    Body.set('noclip', false)
end

---@return boolean
function Noclip.isOn()
    return isFlying
end

function Noclip.stop()
    if not isFlying or isChanging then return end
    isChanging = true
    isFlying = false

    Ascend.Functions.Notify(Lang:t('success.noclip_disabled'))

    -- The character is on the ground before the others see it.
    while Body.has('noclip') do Wait(0) end

    lib.callback.await('ascend-admin:noclip', false, false)
    isChanging = false
end

function Noclip.start()
    if isFlying or isChanging or Body.has('spectate') then return end
    isChanging = true

    if request('noclip', true) then
        Body.set('noclip', true)
        isFlying = true
        CreateThread(fly)
        Ascend.Functions.Notify(Lang:t('success.noclip_enabled'), 'success')
    end

    isChanging = false
end

function Noclip.toggle()
    if isFlying then return Noclip.stop() end

    Noclip.start()
end

return Noclip
