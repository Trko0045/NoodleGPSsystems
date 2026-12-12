-- Main loop: the ONLY thread of this resource.
-- Every tick it reads the player state once, then updates the street label, nearest postal,
-- minimap and speed limit sign. NUI messages are only sent when a value actually changed.

if not NGS_OK then return end

SL = SL or {}

local Ui <const> = SL.Ui
local on <const> = SL.on
local streets <const> = Config.Streets
local floor <const> = math.floor

local TICK <const> = floor(SL.Number(Config.TickRate, 500, 100, 5000))

local streetsEnabled <const> = streets.Enabled == true
local postalEnabled <const> = SL.Postal.IsAvailable() -- false when disabled or the postal file failed to load
local manageRadar <const> = Config.Gps.Enabled == true

-------------------------------------------------------------------------------
-- Static values
-------------------------------------------------------------------------------
local function Rgb(color, fallback)
    if type(color) ~= 'table' then color = fallback end
    return ('rgb(%d,%d,%d)'):format(
        floor(SL.Number(color.r, fallback.r, 0, 255)),
        floor(SL.Number(color.g, fallback.g, 0, 255)),
        floor(SL.Number(color.b, fallback.b, 0, 255)))
end

local VEHICLE_COLOR <const> = Rgb(streets.VehicleColor, { r = 240, g = 200, b = 80 })
local FOOT_COLOR <const> = Rgb(streets.OnFootColor, { r = 150, g = 155, b = 165 })

-- GTA heading: 0 = north and it grows counter-clockwise (90 = west, 270 = east).
local COMPASS <const> = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' }

local function Compass(heading)
    local bearing = (360.0 - heading) % 360.0
    return COMPASS[floor((bearing + 22.5) / 45.0) % 8 + 1]
end

-------------------------------------------------------------------------------
-- NUI handshake: the page tells us when it is loaded, then we send it the config.
-- (Also covers a NUI reload while the resource keeps running.)
-------------------------------------------------------------------------------
local lastLabel, lastPostal, uiVisible

local function ResetCaches()
    lastLabel = { show = false }
    lastPostal = { show = false }
    uiVisible = true
end

ResetCaches()

local function SendConfig()
    local labelPos = streets.Position or {}
    local postalPos = Config.Postal.Position or {}

    local theme = Config.Theme or {}

    Ui.Send('config', {
        theme = {
            accent = theme.Accent,
            panel = theme.Panel,
            opacity = SL.Number(theme.Opacity, 0.78, 0, 1),
            radius = SL.Number(theme.Radius, 10, 0, 30),
            scale = SL.Number(theme.Scale, 1.0, 0.5, 2),
        },
        label = {
            x = SL.Number(labelPos.x, 17.55, 0, 100),
            y = SL.Number(labelPos.y, 4.4, 0, 100),
        },
        postal = {
            x = SL.Number(postalPos.x, 17.55, 0, 100),
            y = SL.Number(postalPos.y, 0.6, 0, 100),
            name = tostring(Config.Text.postalLabel or ''),
        },
        speed = SL.Speed.UiConfig(),
    })
end

RegisterNUICallback('ready', function(_, cb)
    cb('ok')
    ResetCaches()
    SL.Speed.Reset()
    SendConfig()
    Ui.ready = true
end)

-------------------------------------------------------------------------------
-- Updates
-------------------------------------------------------------------------------
local function UpdateVisibility()
    local visible = not (IsPauseMenuActive() or IsHudHidden())
    if visible ~= uiVisible then
        uiVisible = visible
        Ui.Send('visible', { value = visible })
    end
end

local function UpdateLabel(ped, coords, inVehicle)
    local cache = lastLabel

    if not (streetsEnabled and (inVehicle or on.streets)) then
        if cache.show then
            cache.show = false
            Ui.Send('label', { show = false })
        end
        return
    end

    local x, y, z = coords.x, coords.y, coords.z
    local streetHash, crossingHash = GetStreetNameAtCoord(x, y, z)
    local street = GetStreetNameFromHashKey(streetHash)
    local crossing = GetStreetNameFromHashKey(crossingHash)
    local zone = GetLabelText(GetNameOfZone(x, y, z))
    if crossing ~= '' then zone = crossing .. ', ' .. zone end

    local direction = Compass(GetEntityHeading(ped))
    local color = inVehicle and VEHICLE_COLOR or FOOT_COLOR

    if cache.show and cache.direction == direction and cache.street == street
        and cache.zone == zone and cache.color == color then
        return
    end

    cache.show, cache.direction, cache.street, cache.zone, cache.color = true, direction, street, zone, color
    Ui.Send('label', { show = true, direction = direction, street = street, zone = zone, color = color })
end

local searchX, searchY = 0.0, 0.0 -- position of the last nearest-postal search

local function UpdatePostal(coords, inVehicle)
    if not postalEnabled then return end

    SL.Postal.CheckRoute(coords.x, coords.y)

    local cache = lastPostal

    if not (inVehicle or on.postal) then
        if cache.show then
            cache.show = false
            Ui.Send('postal', { show = false })
        end
        return
    end

    -- Standing still (less than 1 m since the last search): nothing can have changed, skip the scan.
    local dx, dy = coords.x - searchX, coords.y - searchY
    if cache.show and dx * dx + dy * dy < 1.0 and cache.muted == (not inVehicle) then return end
    searchX, searchY = coords.x, coords.y

    local code, distance = Postals.Nearest(coords.x, coords.y)
    if not code then return end

    distance = floor(distance + 0.5)
    local muted = not inVehicle

    if cache.show and cache.code == code and cache.distance == distance and cache.muted == muted then
        return
    end

    cache.show, cache.code, cache.distance, cache.muted = true, code, distance, muted
    Ui.Send('postal', { show = true, code = code, distance = distance, muted = muted })
end

-------------------------------------------------------------------------------
-- Loop
-------------------------------------------------------------------------------
CreateThread(function()
    while not Ui.ready do Wait(100) end

    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local inVehicle = veh ~= 0
        local coords = GetEntityCoords(ped)

        UpdateVisibility()

        -- Minimap: always on in a vehicle, on foot only when the player switched GPS on.
        if manageRadar then
            DisplayRadar(inVehicle or on.gps)
        end

        UpdateLabel(ped, coords, inVehicle)
        UpdatePostal(coords, inVehicle)
        SL.Speed.Update(ped, veh)

        Wait(TICK)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    SL.Postal.Clear()
    if manageRadar then DisplayRadar(true) end
end)
