-- Settings menu: a small NUI panel where the player switches each feature on/off.
-- Costs nothing while closed: no thread, NUI focus is only taken while it is open.

if not NGS_OK then return end

SL = SL or {}
SL.Menu = {}

local settings <const> = Config.Menu or {}
if settings.Enabled ~= true then return end

local isOpen = false

local function BuildItems()
    local labels = Config.Text.menuLabels or {}
    local items = {}

    for _, name in ipairs(SL.Order) do
        if SL.Sections[name].Enabled == true then
            items[#items + 1] = {
                id = name,
                label = tostring(labels[name] or name),
                value = SL.on[name] == true,
            }
        end
    end

    return items
end

local function Push()
    SL.Ui.Send('menu', {
        open = true,
        title = tostring(Config.Text.menuTitle or ''),
        hint = tostring(Config.Text.menuHint or ''),
        items = BuildItems(),
    })
end

-- Returns true when the menu was opened (or already open).
function SL.Menu.Open()
    if isOpen then return true end
    if not SL.Ui.ready or IsPauseMenuActive() then return false end

    isOpen = true
    SetNuiFocus(true, true)
    Push()
    return true
end

function SL.Menu.Close()
    if not isOpen then return end

    isOpen = false
    SetNuiFocus(false, false)
    SL.Ui.Send('menu', { open = false })
end

-- NUI callbacks: everything the page sends is validated here.
RegisterNUICallback('menuToggle', function(data, cb)
    cb('ok')
    if not isOpen or type(data) ~= 'table' then return end
    if type(data.id) ~= 'string' or type(data.value) ~= 'boolean' then return end

    SL.Set(data.id, data.value, true)
    Push() -- always answer with the real state, so the page never shows a wrong switch
end)

RegisterNUICallback('menuClose', function(_, cb)
    cb('ok')
    SL.Menu.Close()
end)

if type(settings.Command) == 'string' and settings.Command:match('^[%w_%-]+$') then
    RegisterCommand(settings.Command, function()
        if isOpen then SL.Menu.Close() else SL.Menu.Open() end
    end, false)

    if type(settings.Key) == 'string' and settings.Key ~= '' then
        RegisterKeyMapping(settings.Command, 'NoodleGPS settings', 'keyboard', settings.Key)
    end

    TriggerEvent('chat:addSuggestion', '/' .. settings.Command, 'Open the GPS settings menu')
    AddEventHandler('onClientResourceStart', function(resourceName)
        if resourceName == 'chat' then
            TriggerEvent('chat:addSuggestion', '/' .. settings.Command, 'Open the GPS settings menu')
        end
    end)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() and isOpen then
        SetNuiFocus(false, false)
    end
end)
