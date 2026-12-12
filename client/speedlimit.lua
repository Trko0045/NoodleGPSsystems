-- Speed limit signs.
-- Looks at the road node just ahead of the vehicle, works out the limit (and advisory sign) from
-- data/speedlimits.lua and only talks to the NUI when something actually changed.
-- Called once per tick from client/main.lua while in a vehicle; does nothing on foot.

if not NGS_OK then return end

SL = SL or {}
SL.Speed = {}

local cfg <const> = Config.SpeedLimit
local data <const> = SL.speedLimitData or {}
local on <const> = SL.on
local Ui <const> = SL.Ui

-- Sign styles that exist in html/style.css + html/images
local SIGNS <const> = {
    ['us-standard'] = true, ['us-oregon'] = true, ['us-metric'] = true,
    ['canada-standard'] = true, ['canada-ontario'] = true, ['canada-yt-bc'] = true,
    ['germany'] = true, ['japan'] = true, ['united-kingdom'] = true,
    ['amber'] = true, ['australia'] = true,
}
local ADVISORIES <const> = {
    ['us-advisory'] = true, ['eu-advisory'] = true,
    ['sweden-advisory'] = true, ['uk-advisory'] = true,
}

local signType = SIGNS[cfg.SignType] and cfg.SignType or 'germany'
local advisoryType = cfg.AdvisoryType and ADVISORIES[cfg.AdvisoryType] and cfg.AdvisoryType or false

if cfg.Enabled == true then
    if signType ~= cfg.SignType then
        SL.Debug(('unknown Config.SpeedLimit.SignType "%s", using "germany"'):format(tostring(cfg.SignType)))
    end
    if cfg.AdvisoryType and not advisoryType then
        SL.Debug(('unknown Config.SpeedLimit.AdvisoryType "%s", advisory signs disabled'):format(tostring(cfg.AdvisoryType)))
    end
end

local defaultLimit <const> = (data.default and data.default.limit) or SL.Number(cfg.Limits.Default, 60)
local driverOnly <const> = cfg.DriverOnly == true
local blacklist <const> = type(cfg.BlacklistedClasses) == 'table' and cfg.BlacklistedClasses or {}

-------------------------------------------------------------------------------
-- Data preparation (once, at load): turn node lists into sets and precompute radii
-------------------------------------------------------------------------------
local SIDES <const> = {
    west = function(x, _, point) return x < point end,
    east = function(x, _, point) return x > point end,
    north = function(_, y, point) return y > point end,
    south = function(_, y, point) return y < point end,
}

local function PrepareGroup(group)
    if group.nodes then
        for _, entry in pairs(group.nodes) do
            local set = {}
            for _, id in pairs(entry.nodes) do set[id] = true end
            entry.nodes = set
        end
    end

    if group.inside_radius then
        for _, entry in pairs(group.inside_radius) do
            entry.cx, entry.cy = entry.center.x, entry.center.y
            entry.radiusSq = entry.radius * entry.radius
        end
    end

    if group.side_of_point then
        for side, entry in pairs(group.side_of_point) do
            entry.test = SIDES[side]
            if not entry.test then
                SL.Debug(('speedlimits: unknown side_of_point key "%s"'):format(tostring(side)))
            end
        end
    end
end

if cfg.Enabled == true then
    for _, street in pairs(data) do
        if street.overwrite then PrepareGroup(street.overwrite) end
        if street.advisory then PrepareGroup(street.advisory) end
    end
end

-- Returns the first entry of `group` that applies to this node / position (nodes, then radius, then side).
local function Match(group, nodeId, x, y)
    local nodes = group.nodes
    if nodes then
        for _, entry in pairs(nodes) do
            if entry.nodes[nodeId] then return entry end
        end
    end

    local radii = group.inside_radius
    if radii then
        for _, entry in pairs(radii) do
            local dx, dy = x - entry.cx, y - entry.cy
            if dx * dx + dy * dy < entry.radiusSq then return entry end
        end
    end

    local sides = group.side_of_point
    if sides then
        for _, entry in pairs(sides) do
            if entry.test and entry.test(x, y, entry.point) then return entry end
        end
    end
end

-------------------------------------------------------------------------------
-- State
-------------------------------------------------------------------------------
local active = false
local street       -- street hash the sign is currently based on (nil = none yet)
local pendingNode  -- first node seen on a different street; the street only changes once a 2nd node confirms it
local lastNode
local shownLimit
local shownAdvisory

local function Reset()
    active = false
    street, pendingNode, lastNode, shownLimit, shownAdvisory = nil, nil, nil, nil, nil
end

-- Called when the NUI (re)loads: it starts hidden and empty, so forget what we sent.
function SL.Speed.Reset()
    Reset()
end

-- Static values the NUI needs once (sign style, position, behaviour).
function SL.Speed.UiConfig()
    local position = cfg.Position or {}
    return {
        sign = signType,
        advisory = advisoryType,
        onChange = cfg.DisplayOnlyOnChange == true,
        wait = SL.Number(cfg.ChangeDisplayTime, 3000, 500, 60000),
        left = SL.Number(position.left, 25, 0, 100),
        bottom = SL.Number(position.bottom, 3, 0, 100),
        scale = SL.Number(cfg.Scale, 0.3, 0.05, 3.0),
    }
end

local function SetLimit(limit)
    if limit == shownLimit then return end

    Ui.Send('limit', { value = limit, fade = shownLimit ~= nil })
    shownLimit = limit
end

local function SetAdvisory(entry)
    if not entry then
        if shownAdvisory then
            shownAdvisory = nil
            Ui.Send('advisory', { show = false })
        end
        return
    end

    if shownAdvisory and shownAdvisory.limit == entry.limit and shownAdvisory.label == entry.label then
        return
    end

    Ui.Send('advisory', {
        show = true,
        value = entry.limit,
        label = entry.label or '',
        fade = shownAdvisory ~= nil,
    })
    shownAdvisory = entry
end

-- Works out limit + advisory for the current street at this node and pushes changes to the NUI.
local function Resolve(nodeId, x, y)
    local entry = data[street]
    local limit = defaultLimit
    local advisory

    if entry then
        limit = entry.limit or defaultLimit

        if entry.overwrite then
            local override = Match(entry.overwrite, nodeId, x, y)
            if override then limit = override.limit or limit end
        end

        if advisoryType and entry.advisory then
            advisory = Match(entry.advisory, nodeId, x, y)
        end
    else
        SL.Debug(('speedlimits: no data for street "%s" (%s), using default'):format(
            GetStreetNameFromHashKey(street), tostring(street)))
    end

    SetLimit(limit)
    SetAdvisory(advisory)
end

local function Stop()
    Ui.Send('speed', { show = false })
    Reset()
end

-------------------------------------------------------------------------------
-- Per-tick update. `veh` is 0 on foot.
-------------------------------------------------------------------------------
function SL.Speed.Update(ped, veh)
    local wanted = cfg.Enabled == true and on.speedlimit and veh ~= 0
        and not blacklist[GetVehicleClass(veh)]
        and (not driverOnly or GetPedInVehicleSeat(veh, -1) == ped)

    if not wanted then
        if active then Stop() end
        return
    end

    local justStarted = not active
    active = true

    -- Road node a few metres ahead of the player (same lookup the original used)
    local ahead = GetOffsetFromEntityInWorldCoords(ped, 0.0, 5.0, 0.0)
    local nodeId = GetNthClosestVehicleNodeId(ahead.x, ahead.y, ahead.z, 0, 1, 7.0, 2.5)
    local node = GetVehicleNodePosition(nodeId)
    local newStreet = GetStreetNameAtCoord(node.x, node.y, node.z)

    if newStreet ~= street then
        if street == nil or (pendingNode ~= nil and pendingNode ~= nodeId) then
            street, pendingNode, lastNode = newStreet, nil, nodeId
            Resolve(nodeId, node.x, node.y)
        elseif pendingNode == nil then
            pendingNode = nodeId
        end
    else
        pendingNode = nil
        if nodeId ~= lastNode then
            lastNode = nodeId
            Resolve(nodeId, node.x, node.y)
        end
    end

    if justStarted then
        Ui.Send('speed', { show = true })
    end
end
