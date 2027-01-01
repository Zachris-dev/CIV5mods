-- Pure state machine for the vanilla excavation lifecycle. A dig's old
-- improvement disappears at the start; AI may resolve the choice synchronously
-- before BuildFinished. The native dig marker remains while a human chooses.
local State = {}
function State.encode(records)
    local list={}
    for index,r in pairs(records) do
        list[#list+1]=string.format("%d,%d,%d,%d,%d,%d,%s;",
            index,r.team,r.improvement,r.pillaged and 1 or 0,r.duration,r.upgrade,r.stage)
    end
    table.sort(list)
    return table.concat(list)
end

function State.decode(value)
    local records={}
    for idx,team,imp,p,d,u,stage in (value or ""):gmatch(
        "(%d+),(%d+),(%d+),([01]),(%d+),(%d+),(%a+);") do
        if stage=="armed" or stage=="active" or stage=="pending" then
            records[tonumber(idx)]={team=tonumber(team),improvement=tonumber(imp),
                pillaged=p=="1",duration=tonumber(d),upgrade=tonumber(u),stage=stage}
        end
    end
    return records
end

function State.snapshot(current,team)
    if not current.site or current.city or current.improvement<0 or current.dig then return nil end
    return {team=team,improvement=current.improvement,pillaged=current.pillaged,
        duration=current.duration,upgrade=current.upgrade,
        stage=current.progress>0 and "active" or "armed"}
end

-- Returns an instruction and the next stage. Nothing is restored without
-- proof that native digging started or finished.
function State.observe(record,current)
    if current.city then return "forget" end
    if record.stage=="pending" then
        if current.dig then return "keep" end
        if current.improvement<0 then return "restore-forget" end
        return "forget" -- landmark or another actual improvement
    end
    if not current.site then
        if current.dig then return "pending" end
        return "forget" -- only BuildFinished proves a synchronous AI artifact
    end
    if current.improvement==record.improvement then
        return "refresh",current.progress>0 and "active" or "armed"
    end
    if record.stage=="armed" and current.improvement<0 and current.progress>0 then
        return "restore-active"
    end
    -- A later removal or replacement is not the first native dig clearing.
    -- Do not resurrect a deliberately removed improvement.
    return "forget"
end

function State.completed(record,current)
    if not record or current.city then return "forget" end
    if current.dig then return "pending" end
    if current.improvement<0 and not current.site then return "restore-forget" end
    return "forget" -- AI landmark; never overwrite it
end

LA_DigState=State
return State
