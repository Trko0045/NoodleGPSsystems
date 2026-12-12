-- Core: shared namespace, per-player settings (toggles), notifications, commands and exports.
-- Every other client file talks to this one through the global `SL` table.

if not NGS_OK then return end

SL = SL or {}

local SECTIONS <const> = {
    streets = Config.Streets,
    postal = Config.Postal,
    gps = Config.Gps,
    speedlimit = Config.SpeedLimit,
}
local ORDER <const> = { 'streets', 'postal', 'gps', 'speedlimit' } -- stable order for listings
local KVP_KEY <const> = 'settings'

-- Effective state per feature: enabled in the config AND switched on by the player.
-- Read this table directly in hot code (SL.on.postal) instead of calling a function.
SL.on = {}
SL.Sections, SL.Order = SECTIONS, ORDER -- read-only for other files (client/menu.lua)

-- Thin wrapper so every NUI message is built the same way.
SL.Ui = { ready = false }

function SL.Ui.Send(kind, data)
    data.type = kind
    SendNUIMessage(data)
end

function SL.Debug(message)
    if Config.Debug then
        print(('^3[NoodleGPSSystems]^7 %s'):format(message))
    end
end

-- Config helpers (the config is edited by hand, so never trust its types blindly)
function SL.Number(value, fallback, min, max)
    value = tonumber(value) or fallback
    if min and value < min then value = min end
    if max and value > max then value = max end
    return value
end

local function IsCommandName(value)
    return type(value) == 'string' and value:match('^[%w_%-]+$') ~= nil
end

-------------------------------------------------------------------------------
-- Notifications
-------------------------------------------------------------------------------
function SL.Notify(message)
    if type(message) ~= 'string' or message == '' then return end

    if type(Config.Notify) == 'function' then
        Config.Notify(message)
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(message)
    EndTextCommandThefeedPostTicker(false, false)
end

-------------------------------------------------------------------------------
-- Settings
-------------------------------------------------------------------------------
local state = {}

local function Save()
    if Config.SaveSettings then
        SetResourceKvp(KVP_KEY, json.encode(state))
    end
end

local function Load()
    local saved

    if Config.SaveSettings then
        local raw = GetResourceKvpString(KVP_KEY)
        if raw and raw ~= '' then
            local ok, decoded = pcall(json.decode, raw)
            if ok and type(decoded) == 'table' then saved = decoded end
        end
    end

    for _, name in ipairs(ORDER) do
        local section = SECTIONS[name]
        local value = saved and saved[name]

        -- Only accept real booleans from storage; anything else falls back to the config default.
        if type(value) ~= 'boolean' then value = section.Default == true end

        state[name] = value
        SL.on[name] = section.Enabled == true and value
    end
end

-- Sets a feature on/off. Returns false for unknown / disabled features or non-boolean values.
function SL.Set(name, value, save)
    local section = SECTIONS[name]
    if not section or section.Enabled ~= true or type(value) ~= 'boolean' then
        return false
    end

    state[name] = value
    SL.on[name] = value

    if save then Save() end
    return true
end

local function StateText(value)
    return value and Config.Text.on or Config.Text.off
end

-- value == nil toggles
local function Apply(name, value)
    if value == nil then value = not state[name] end

    if SL.Set(name, value, true) then
        SL.Notify((Config.Text[name] or '%s'):format(StateText(value)))
    end
end

local function ParseSwitch(word)
    word = word:lower()
    if word == 'on' or word == '1' or word == 'true' then return true end
    if word == 'off' or word == '0' or word == 'false' then return false end
end

-------------------------------------------------------------------------------
-- Commands
-------------------------------------------------------------------------------
-- One command per feature (/gpsstreets, /gpspostal, /gps, /speedlimit)
for _, name in ipairs(ORDER) do
    local section = SECTIONS[name]
    if section.Enabled == true and IsCommandName(section.Command) then
        RegisterCommand(section.Command, function()
            Apply(name)
        end, false)
    end
end

-- Master command: /noodlegps [feature] [on|off]
if IsCommandName(Config.MasterCommand) then
    RegisterCommand(Config.MasterCommand, function(_, args)
        if not args[1] then
            if SL.Menu and SL.Menu.Open() then return end

            local parts = {}
            for _, name in ipairs(ORDER) do
                if SECTIONS[name].Enabled == true then
                    parts[#parts + 1] = ('%s %s'):format(name, StateText(state[name]))
                end
            end
            SL.Notify(table.concat(parts, ' ~s~| '))
            return
        end

        local name = args[1]:lower()
        local section = SECTIONS[name]
        local value

        if args[2] then
            value = ParseSwitch(args[2])
            if value == nil then section = nil end
        end

        if not section or section.Enabled ~= true then
            SL.Notify((Config.Text.usage or '%s'):format(Config.MasterCommand))
            return
        end

        Apply(name, value)
    end, false)
end

-- Chat suggestions (re-sent when the chat resource (re)starts, so load order does not matter)
local function AddSuggestions()
    if IsCommandName(Config.MasterCommand) then
        TriggerEvent('chat:addSuggestion', '/' .. Config.MasterCommand, 'Show or change the HUD settings', {
            { name = 'feature', help = 'streets | postal | gps | speedlimit' },
            { name = 'on|off', help = 'optional - toggles when left out' },
        })
    end

    for _, name in ipairs(ORDER) do
        local section = SECTIONS[name]
        if section.Enabled == true and IsCommandName(section.Command) then
            TriggerEvent('chat:addSuggestion', '/' .. section.Command, ('Toggle: %s'):format(name))
        end
    end

    if Config.Postal.Enabled and IsCommandName(Config.Postal.RouteCommand) then
        TriggerEvent('chat:addSuggestion', '/' .. Config.Postal.RouteCommand, 'Set the GPS to a postal code', {
            { name = 'postal', help = 'Postal code (leave empty to clear the route)' },
        })
    end
end

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName == 'chat' or resourceName == GetCurrentResourceName() then
        AddSuggestions()
    end
end)

-------------------------------------------------------------------------------
-- Exports (other resources). Input is validated; they never trust the caller.
-------------------------------------------------------------------------------
-- exports.NoodleGPSSystems:GetFeature('gps') -> boolean
exports('GetFeature', function(name)
    return type(name) == 'string' and SL.on[name] == true
end)

-- exports.NoodleGPSSystems:SetFeature('speedlimit', false [, save]) -> boolean (true = applied)
-- Not saved to the player's settings unless `save` is true.
exports('SetFeature', function(name, value, save)
    if type(name) ~= 'string' then return false end
    return SL.Set(name, value, save == true)
end)

Load()
