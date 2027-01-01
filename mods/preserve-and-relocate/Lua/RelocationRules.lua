-- Pure decision logic, deliberately independent of the Civ V runtime.
-- The future game adapter must use plot:GetResourceType(actingTeamID).
-- It must never pass information about an unrevealed resource into this module.
local Rules = {}

local actions = {
    IMPROVEMENT_ACADEMY = { kind = "pack", improvement = "IMPROVEMENT_ACADEMY" },
    IMPROVEMENT_CUSTOMS_HOUSE = { kind = "pack", improvement = "IMPROVEMENT_CUSTOMS_HOUSE" },
    IMPROVEMENT_MANUFACTORY = { kind = "pack", improvement = "IMPROVEMENT_MANUFACTORY" },
    IMPROVEMENT_HOLY_SITE = { kind = "salvage", currency = "faith", standardAmount = 500 },
    IMPROVEMENT_CITADEL = { kind = "salvage", currency = "gold", standardAmount = 100 },
}

-- resourceKind is derived ONLY from the revealed resource of the acting team.
-- nil means no resource visible to that team.
function Rules.actionFor(state)
    if not state.human or not state.worker or not state.owned then
        return nil
    end
    if state.resourceKind ~= "strategic" and state.resourceKind ~= "antiquity" then
        return nil
    end
    local action = actions[state.improvement]
    if not action then
        return nil
    end
    local result = {}
    for key, value in pairs(action) do
        result[key] = value
    end
    return result
end

-- The engine adapter must separately verify native deployment legality,
-- ownership, workable radius and path safety. distance is a nonnegative
-- path cost (not straight-line distance). A missing distance is unreachable.
function Rules.targetPriority(tile)
    if not tile.owned or not tile.workable or not tile.legal or not tile.safe then
        return nil
    end
    if type(tile.distance) ~= "number" or tile.distance < 0
        or tile.distance == math.huge or tile.distance ~= tile.distance then
        return nil
    end
    if not tile.improved then
        return 1
    end
    if not tile.protectedImprovement and tile.resourceKind ~= "strategic"
        and tile.resourceKind ~= "luxury" then
        return 2
    end
    return nil
end

function Rules.selectTarget(tiles)
    local best, bestPriority
    for _, tile in ipairs(tiles) do
        local priority = Rules.targetPriority(tile)
        if priority and (not best or priority < bestPriority
            or (priority == bestPriority and tile.distance < best.distance)) then
            best, bestPriority = tile, priority
        end
    end
    return best
end

PR_RelocationRules = Rules
return Rules
