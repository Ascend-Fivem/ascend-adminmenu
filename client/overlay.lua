-- The page over the game: panels in a corner, and texts on the things of the world. It takes no click.

local Overlay = {}

---@alias OverlayLine { [1]: string, [2]: string } a label and its value

---@param id string
---@param title string
---@param lines OverlayLine[]
---@param help? string
function Overlay.showPanel(id, title, lines, help)
    SendNUIMessage({ action = 'panel', id = id, title = title, lines = lines, help = help })
end

---@param id string
function Overlay.hidePanel(id)
    SendNUIMessage({ action = 'hidePanel', id = id })
end

---@param labels { x: number, y: number, title: string, text: string }[] x and y from 0 to 1
function Overlay.setLabels(labels)
    SendNUIMessage({ action = 'labels', labels = labels })
end

---@param isShown boolean the point in the middle of the screen
function Overlay.showCrosshair(isShown)
    SendNUIMessage({ action = 'crosshair', isShown = isShown })
end

return Overlay
