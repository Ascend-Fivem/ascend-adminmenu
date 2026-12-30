-- What the server, and the commands, ask this game to do.

local Blips = require 'client.blipsnames'
local Body = require 'client.body'
local Copy = require 'client.copy'
local Developer = require 'client.developer'
local Menu = require 'client.menu'
local Noclip = require 'client.noclip'
local Spectate = require 'client.spectate'
local Vehicles = require 'client.vehicles'

local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local MODEL_TIMEOUT = 10000 -- milliseconds

-- Commands ------------------------------------------------------------------------------------------

RegisterNetEvent('ascend-admin:client:toggleBlips', function() Blips.toggle('blips') end)
RegisterNetEvent('ascend-admin:client:toggleNames', function() Blips.toggle('names') end)
RegisterNetEvent('ascend-admin:client:ToggleNoClip', function() Noclip.toggle() end)
RegisterNetEvent('ascend-admin:client:ToggleCoords', function() Developer.toggleCoords() end)
RegisterNetEvent('ascend-admin:client:SaveCar', function() Vehicles.claim() end)
RegisterNetEvent('ascend-admin:client:copyToClipboard', function(kind) Copy.place(kind) end)

-- An admin does something to this player ------------------------------------------------------------

RegisterNetEvent('ascend-admin:client:kill', function()
    Body.set('god', false)
    SetEntityInvincible(cache.ped, false)
    SetEntityHealth(cache.ped, 0)
end)

RegisterNetEvent('ascend-admin:client:freeze', function(isFrozen)
    Body.set('frozen', isFrozen)
    Ascend.Functions.Notify(Lang:t(isFrozen and 'info.frozen_by_staff' or 'info.unfrozen_by_staff'))
end)

RegisterNetEvent('ascend-admin:client:SetModel', function(name)
    local model = joaat(name)
    local stop = GetGameTimer() + MODEL_TIMEOUT

    RequestModel(model)
    while not HasModelLoaded(model) and GetGameTimer() < stop do Wait(50) end

    if not HasModelLoaded(model) then return Ascend.Functions.Notify(Lang:t('error.look_failed'), 'error') end

    SetPlayerModel(PlayerId(), model)
    SetModelAsNoLongerNeeded(model)
end)

-- The end -------------------------------------------------------------------------------------------

---Everything the menu has turned on. An admin who has frozen this player is another matter.
local function stop()
    Menu.close()
    Noclip.stop()
    Spectate.stop()
    Developer.stop()
    Blips.set('blips', false)
    Blips.set('names', false)
    Body.set('god', false)

    if not Body.has('invisible') then return end

    Body.set('invisible', false)
    lib.callback.await('ascend-admin:invisible', false, false)
end

RegisterNetEvent('ascend-admin:client:stop', stop)
RegisterNetEvent('Ascend:Client:OnPlayerUnload', stop)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    Menu.close()
    Blips.set('blips', false)
    Blips.set('names', false)
    Body.reset()
end)
