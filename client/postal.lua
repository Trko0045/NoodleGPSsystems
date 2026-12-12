-- Postal: loads the postal map and handles the /postal route + blip.
-- The nearest-postal lookup itself runs from the main loop (client/main.lua).

if not NGS_OK then return end

SL = SL or {}
SL.Postal = {}

local cfg <const> = Config.Postal
local text <const> = Config.Text

local available = false
local route -- { blip = handle, x = number, y = number }

local deleteDistanceSq <const> = SL.Number(cfg.Blip.DeleteDistance, 100.0, 1.0) ^ 2

if cfg.Enabled == true then
    local ok, reason = Postals.Load(cfg.File)
    if ok then
        available = true
    else
        print(('^1[NoodleGPSSystems]^7 postal disabled: %s'):format(reason))
    end
end

function SL.Postal.IsAvailable()
    return available
end

function SL.Postal.Clear()
    if route then
        RemoveBlip(route.blip)
        route = nil
    end
end

-- Called from the main loop; removes the route once the player is close enough.
function SL.Postal.CheckRoute(x, y)
    if not route then return end

    local dx, dy = x - route.x, y - route.y
    if dx * dx + dy * dy < deleteDistanceSq then
        SL.Postal.Clear()
        SL.Notify(text.routeReached)
    end
end

if available and type(cfg.RouteCommand) == 'string' and cfg.RouteCommand:match('^[%w_%-]+$') then
    RegisterCommand(cfg.RouteCommand, function(_, args)
        local input = args[1]

        -- /postal with no argument clears the current route
        if not input then
            if route then
                SL.Postal.Clear()
                SL.Notify(text.routeDeleted)
            end
            return
        end

        -- Postal codes are short; refuse anything else before it is even looked up.
        local code, x, y
        if #input <= 16 then
            code, x, y = Postals.Find(input)
        end

        if not code then
            SL.Notify(text.routeNotFound)
            return
        end

        SL.Postal.Clear()

        local blip = AddBlipForCoord(x, y, 0.0)
        route = { blip = blip, x = x, y = y }

        SetBlipRoute(blip, true)
        SetBlipSprite(blip, SL.Number(cfg.Blip.Sprite, 8, 0))
        SetBlipColour(blip, SL.Number(cfg.Blip.Color, 3, 0))
        SetBlipRouteColour(blip, SL.Number(cfg.Blip.Color, 3, 0))
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName((text.postalBlip or '%s'):format(code))
        EndTextCommandSetBlipName(blip)

        SL.Notify((text.routeDrawing or '%s'):format(code))
    end, false)
end

-- exports.NoodleGPSSystems:getPostal() -> '1234' | nil   (computed on demand, costs nothing when unused)
exports('getPostal', function()
    if not available then return end

    local coords = GetEntityCoords(PlayerPedId())
    return (Postals.Nearest(coords.x, coords.y))
end)
