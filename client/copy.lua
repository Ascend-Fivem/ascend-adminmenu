local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })

local Copy = {}

---The clipboard only takes a text after a click in a page: from a command, it is in the F8 console.
---@param text string
---@param done? string
function Copy.text(text, done)
    lib.setClipboard(text)
    print(text)

    Ascend.Functions.Notify(done or Lang:t('success.text_copied'), 'success')
end

---@param coords vector3
---@return string
function Copy.formatCoords(coords)
    return ('vector3(%.2f, %.2f, %.2f)'):format(coords.x, coords.y, coords.z)
end

---@param kind 'coords2' | 'coords3' | 'coords4' | 'heading'
function Copy.place(kind)
    local coords, heading = GetEntityCoords(cache.ped), GetEntityHeading(cache.ped)

    if kind == 'heading' then
        Copy.text(('%.2f'):format(heading), Lang:t('success.heading_copied'))
    elseif kind == 'coords2' then
        Copy.text(('vector2(%.2f, %.2f)'):format(coords.x, coords.y), Lang:t('success.coords_copied'))
    elseif kind == 'coords4' then
        Copy.text(('vector4(%.2f, %.2f, %.2f, %.2f)'):format(coords.x, coords.y, coords.z, heading), Lang:t('success.coords_copied'))
    else
        Copy.text(Copy.formatCoords(coords), Lang:t('success.coords_copied'))
    end
end

return Copy
