Config = {}

--[[
    NoodleGPSSystems - one resource for: street label HUD, nearest postal, minimap (GPS) on foot, speed limit signs.

    Every feature has:
      Enabled = the feature exists at all (false = no work, no commands, no UI)
      Default = the starting state for a player who has never changed it (players can toggle in-game;
                their choice is saved on their own PC when Config.SaveSettings is true)
      Command = chat command that toggles it (set to false to not register one)

    Switching a feature off turns it off everywhere (on foot and in a vehicle). The one exception is the
    minimap (gps): it only controls the minimap ON FOOT, in a vehicle the minimap is always shown.
]]

-- Console output (F8) for config / data problems. Keep false in production.
Config.Debug = false

-- Main loop interval in ms. Higher = cheaper, lower = snappier. (minimum 100)
Config.TickRate = 500

-- Remember each player's toggles between sessions (client KVP).
Config.SaveSettings = true

-- Master command: /noodlegps            -> shows the state of every feature
--                 /noodlegps gps        -> toggles it
--                 /noodlegps gps off    -> sets it (on / off)
-- Feature keys: streets, postal, gps, speedlimit
Config.MasterCommand = 'noodlegps'

-- Settings menu: every player can switch each feature on/off in game (saved per player).
-- Opens with /noodlegps (no arguments) or the command below. `Key` adds a rebindable key
-- (players can change it in Settings > Key Bindings > FiveM); leave it empty for no key.
Config.Menu = {
    Enabled = true,
    Command = 'gpssettings',
    Key = '',
}

-- Optional: replace the notification (receives one string that may contain ~g~ style colour codes).
-- Default is the native feed ticker. Examples:
-- Config.Notify = function(msg) exports.ox_lib:notify({ description = msg }) end
-- Config.Notify = function(msg) TriggerEvent('QBCore:Notify', msg, 'primary', 5000) end
Config.Notify = nil

-------------------------------------------------------------------------------
-- Street label (direction + street + area)
-------------------------------------------------------------------------------
-- Look of the street label and postal panels (Aeden UI style). The speed signs keep their real-world look.
Config.Theme = {
    Accent  = { r = 240, g = 200, b = 80 },  -- postal name / fallback accent (street label uses Streets colours)
    Panel   = { r = 18, g = 20, b = 26 },    -- panel background colour
    Opacity = 0.78,                          -- panel background opacity (0 - 1)
    Radius  = 10,                            -- corner radius in px
    Scale   = 1.0,                           -- size of the panels (0.5 - 2)
}

Config.Streets = {
    Enabled = true,
    Default = true,
    Command = 'gpsstreets',

    -- Position in % of the screen: x from the left, y from the bottom.
    Position = { x = 17.55, y = 4.4 },

    -- Street name colour in a vehicle / on foot.
    VehicleColor = { r = 240, g = 200, b = 80 },
    OnFootColor = { r = 150, g = 155, b = 165 },
}

-------------------------------------------------------------------------------
-- Nearest postal + /postal route
-------------------------------------------------------------------------------
Config.Postal = {
    Enabled = true,
    Default = true,
    Command = 'gpspostal',

    -- Command to route to a postal: /postal 1234   (no argument clears the route)
    RouteCommand = 'postal',

    -- File inside data/postals/ (new-postals.json, old-postals.json, ocrp-postals.json).
    -- Delete the files you do not use.
    File = 'ocrp-postals.json',

    -- Position in % of the screen: x from the left, y from the bottom.
    Position = { x = 17.55, y = 0.6 },

    -- Route blip (https://docs.fivem.net/docs/game-references/blips/)
    Blip = {
        Sprite = 8,
        Color = 3,
        DeleteDistance = 100.0, -- route is removed when you are this close (m)
    },
}

-------------------------------------------------------------------------------
-- Minimap (GPS) on foot. In a vehicle the minimap is always shown.
-------------------------------------------------------------------------------
Config.Gps = {
    Enabled = true,  -- false = this resource never touches the minimap
    Default = false, -- minimap hidden on foot until the player turns it on (vehicles always show it)
    Command = 'gps',
}

-------------------------------------------------------------------------------
-- Speed limit signs (NUI)
-------------------------------------------------------------------------------
Config.SpeedLimit = {
    Enabled = true,
    Default = true,
    Command = 'speedlimit',

    -- Sign styles, see the list at the bottom of this file.
    SignType = 'germany',
    AdvisoryType = 'eu-advisory', -- or false (no quotes) to disable advisory signs

    -- Only the driver sees the sign.
    DriverOnly = false,

    -- Show the sign only for a moment when the limit changes.
    DisplayOnlyOnChange = false,
    ChangeDisplayTime = 3000, -- ms

    -- Position (vh from the left / bottom edge) and size of the sign.
    Position = { left = 25, bottom = 3 },
    Scale = 0.3,

    -- Limits for areas. NOTE: not every road draws its limit from these (see data/speedlimits.lua).
    Limits = {
        Default = 60,
        DirtRoads = 80, -- most, but not all dirt roads
        PaletoBay = 60,
        SandyShores = 60,
        Freeway = 120,
    },

    -- No sign in these vehicle classes (13 cycles, 14 boats, 15 helicopters, 16 planes).
    BlacklistedClasses = { [13] = true, [14] = true, [15] = true, [16] = true },
}

-------------------------------------------------------------------------------
-- Texts. "%s" is replaced by the on/off text. Colour codes: https://docs.fivem.net/docs/game-references/text-formatting/
-------------------------------------------------------------------------------
Config.Text = {
    on = '~g~til',
    off = '~r~fra',

    streets = 'Vej navne %s',
    postal = 'Post nr %s',
    gps = 'Noodle Maps %s',
    speedlimit = 'Speedlimit %s',

    postalLabel = 'Nearest Postal', -- shown next to the postal code
    postalBlip = 'Postal Route %s', -- blip name in the map
    routeDrawing = 'Drawing a route to %s',
    routeDeleted = 'Route deleted',
    routeReached = "You've reached your postal destination!",
    routeNotFound = "That postal doesn't exist",

    menuTitle = 'GPS settings',
    menuHint = 'ESC to close',
    menuLabels = {
        streets = 'Street names',
        postal = 'Nearest postal',
        gps = 'Minimap on foot',
        speedlimit = 'Speed limit signs',
    },

    usage = 'Usage: /%s [streets|postal|gps|speedlimit] [on|off]',
}

--[[
List of possible signs.

Regular speed limit signs (SignType):
    us-standard, us-oregon, us-metric, canada-standard, canada-ontario,
    canada-yt-bc (Yukon and British Columbia), germany, japan, united-kingdom,
    amber (Sweden, Finland, Iceland etc.), australia

Advisory / recommended speed signs (AdvisoryType):
    us-advisory, eu-advisory, sweden-advisory, uk-advisory
]]
