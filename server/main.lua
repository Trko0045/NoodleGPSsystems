-- Server side is only the postal lookup export (same as nearest-postal's getPostalServer).
-- Nothing here trusts client input: no events or callbacks are registered.

if not NGS_OK then return end

if Config.Postal.Enabled then
    local ok, reason = Postals.Load(Config.Postal.File)
    if not ok then
        print(('^1[NoodleGPSSystems]^7 %s'):format(reason))
    end
end

-- exports.NoodleGPSSystems:getPostalServer(vector3(x, y, z)) -> { code = '1234', dist = 12.3 } | nil
exports('getPostalServer', function(coords)
    local kind = type(coords)
    if kind ~= 'vector3' and kind ~= 'vector2' and kind ~= 'vector4' and kind ~= 'table' then return end

    local x, y = tonumber(coords.x or coords[1]), tonumber(coords.y or coords[2])
    if not x or not y then return end

    local code, dist = Postals.Nearest(x, y)
    if not code then return end

    return { code = code, dist = dist }
end)
