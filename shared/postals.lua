-- Postal lookup, shared by client and server.
-- Data is kept in flat arrays (no per-postal tables / vectors) so a nearest search allocates nothing.

if not NGS_OK then return end

Postals = {}

local xs, ys, codes, byCode = {}, {}, {}, {}
local count = 0

local DIRECTORY <const> = 'data/postals/'

-- Loads a postal map from data/postals/<fileName>. Returns true, or false + reason.
-- fileName comes from the config, but is still restricted to a plain *.json name (no paths).
function Postals.Load(fileName)
    if type(fileName) ~= 'string' or not fileName:match('^[%w_%-]+%.json$') then
        return false, 'Config.Postal.File must be a plain file name like "ocrp-postals.json"'
    end

    local raw = LoadResourceFile(GetCurrentResourceName(), DIRECTORY .. fileName)
    if not raw then
        return false, ('postal file not found: %s%s'):format(DIRECTORY, fileName)
    end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= 'table' then
        return false, ('postal file is not valid JSON: %s'):format(fileName)
    end

    xs, ys, codes, byCode, count = {}, {}, {}, {}, 0

    for _, entry in ipairs(decoded) do
        local x, y = tonumber(entry.x), tonumber(entry.y)
        local code = entry.code
        if type(code) == 'number' then code = tostring(code) end

        if x and y and type(code) == 'string' and code ~= '' then
            count = count + 1
            xs[count], ys[count], codes[count] = x + 0.0, y + 0.0, code
            byCode[code:upper()] = count
        end
    end

    if count == 0 then
        return false, ('postal file has no valid entries: %s'):format(fileName)
    end

    return true
end

function Postals.Count()
    return count
end

-- Nearest postal to x, y. Returns code, distance (or nothing if no data is loaded).
function Postals.Nearest(x, y)
    local bestIndex, bestDist = nil, math.huge

    for i = 1, count do
        local dx, dy = xs[i] - x, ys[i] - y
        local dist = dx * dx + dy * dy
        if dist < bestDist then
            bestIndex, bestDist = i, dist
        end
    end

    if not bestIndex then return end
    return codes[bestIndex], math.sqrt(bestDist)
end

-- Looks a postal up by code (case-insensitive). Returns code, x, y or nothing.
function Postals.Find(code)
    if type(code) ~= 'string' then return end

    local index = byCode[code:upper()]
    if not index then return end

    return codes[index], xs[index], ys[index]
end
