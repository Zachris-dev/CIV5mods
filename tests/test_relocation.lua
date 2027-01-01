local Rules = dofile("mods/preserve-and-relocate/Lua/RelocationRules.lua")
local count = 0
local function equal(actual, expected, message)
    count = count + 1
    assert(actual == expected, message .. ": expected " .. tostring(expected) ..
        ", got " .. tostring(actual))
end

local function state(overrides)
    local result = {human = true, worker = true, owned = true,
        resourceKind = "strategic", improvement = "IMPROVEMENT_ACADEMY"}
    for k, v in pairs(overrides or {}) do result[k] = v end
    return result
end

for _, improvement in ipairs({"IMPROVEMENT_ACADEMY", "IMPROVEMENT_CUSTOMS_HOUSE",
                              "IMPROVEMENT_MANUFACTORY"}) do
    for _, resource in ipairs({"strategic", "antiquity"}) do
        local action = Rules.actionFor(state({improvement = improvement, resourceKind = resource}))
        equal(action.kind, "pack", "pack kind")
        equal(action.improvement, improvement, "pack type")
    end
end
local hidden = state()
hidden.resourceKind = nil
equal(Rules.actionFor(hidden), nil, "unrevealed resource does not reveal action")
for _, resource in ipairs({"luxury", "bonus", "unknown"}) do
    equal(Rules.actionFor(state({resourceKind = resource})), nil, "nonqualifying resource")
end
for _, field in ipairs({"human", "worker", "owned"}) do
    equal(Rules.actionFor(state({[field] = false})), nil, "must have " .. field)
end
equal(Rules.actionFor(state({improvement = "IMPROVEMENT_LANDMARK"})), nil, "no landmark relocation")
equal(Rules.actionFor(state({improvement = "IMPROVEMENT_FARM"})), nil, "no farm packing")
local holy = Rules.actionFor(state({improvement = "IMPROVEMENT_HOLY_SITE"}))
equal(holy.kind, "salvage", "holy site is salvaged")
equal(holy.currency, "faith", "holy site reward type")
equal(holy.standardAmount, 500, "holy site reward")
local citadel = Rules.actionFor(state({improvement = "IMPROVEMENT_CITADEL"}))
equal(citadel.kind, "salvage", "citadel is salvaged")
equal(citadel.currency, "gold", "citadel reward type")
equal(citadel.standardAmount, 100, "citadel reward")
local action = Rules.actionFor(state())
action.kind = "modified"
equal(Rules.actionFor(state()).kind, "pack", "callers cannot mutate rule table")

local function tile(overrides)
    local result = {owned = true, workable = true, legal = true, safe = true,
        distance = 4, improved = false}
    for key, value in pairs(overrides or {}) do result[key] = value end
    return result
end
local bare = tile()
local improved = tile({improved = true, distance = 1})
equal(Rules.targetPriority(bare), 1, "unimproved priority")
equal(Rules.targetPriority(improved), 2, "improved priority")
equal(Rules.selectTarget({improved, bare}), bare, "prefer unimproved even farther")
local closer = tile({distance = 2})
equal(Rules.selectTarget({bare, closer, improved}), closer, "nearest within priority")
equal(Rules.selectTarget({improved}), improved, "fallback to improved")
for _, field in ipairs({"owned", "workable", "legal", "safe"}) do
    equal(Rules.targetPriority(tile({[field] = false})), nil, "reject invalid " .. field)
end
local unreachable = tile()
unreachable.distance = nil
equal(Rules.targetPriority(unreachable), nil, "unreachable")
equal(Rules.targetPriority(tile({distance = -1})), nil, "negative route cost")
equal(Rules.targetPriority(tile({distance = math.huge})), nil, "infinite route cost")
for _, resource in ipairs({"strategic", "luxury"}) do
    equal(Rules.targetPriority(tile({improved = true, resourceKind = resource})), nil,
        "do not replace " .. resource .. " improvement")
end
equal(Rules.targetPriority(tile({improved = true, protectedImprovement = true})),
    nil, "no great improvement or landmark overwrite")
equal(Rules.selectTarget({unreachable, improved}), improved, "reachable fallback")
equal(Rules.selectTarget({unreachable}), nil, "no valid target")
equal(Rules.selectTarget({}), nil, "empty candidates")
print("Relocation rules: " .. count .. " assertions passed")
