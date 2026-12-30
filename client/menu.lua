-- The pages of the menu, with the context menus of ox_lib.

local Menu = {}

local PREFIX = 'ascend-admin:'
local ON, OFF = '#40c057', '#868e96'

---@class MenuPage
---@field id string
---@field title string
---@field parent? string the id of the page before
---@field options table[]

---@param page MenuPage
function Menu.show(page)
    if #page.options == 0 then
        page.options[1] = { title = Lang:t('info.obj_unknown'), disabled = true }
    end

    lib.registerContext({
        id = PREFIX .. page.id,
        title = page.title,
        menu = page.parent and PREFIX .. page.parent or nil,
        options = page.options,
    })

    lib.showContext(PREFIX .. page.id)
end

---@param name string the name of its texts: menu.<name> and desc.<name>_desc
---@param icon string
---@param onSelect function
---@param isPage? boolean it opens another page
function Menu.option(name, icon, onSelect, isPage)
    return {
        title = Lang:t('menu.' .. name),
        description = Lang:t(('desc.%s_desc'):format(name)),
        icon = icon,
        arrow = isPage,
        onSelect = onSelect,
    }
end

---@param title string
---@param description string?
---@param isOn boolean
---@param onSelect function
function Menu.toggle(title, description, isOn, onSelect)
    return {
        title = title,
        description = description,
        icon = isOn and 'toggle-on' or 'toggle-off',
        iconColor = isOn and ON or OFF,
        onSelect = onSelect,
    }
end

function Menu.close()
    local open = lib.getOpenContextMenu()
    if open and open:sub(1, #PREFIX) == PREFIX then lib.hideContext() end
end

return Menu
