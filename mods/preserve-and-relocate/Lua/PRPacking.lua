-- Pure packing state machine. The adapter supplies the live unit, plot,
-- revealed eligibility, normal mine work and side effects.
local Packing = {}

function Packing.key(player, unit)
    return tostring(player) .. ":" .. tostring(unit)
end

function Packing.decode(value)
    local jobs = {}
    for p,u,x,y,improvement,work,last in (value or ""):gmatch(
        "(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(-?%d+);") do
        local job = {player=tonumber(p), unit=tonumber(u), x=tonumber(x), y=tonumber(y),
            improvement=tonumber(improvement), work=tonumber(work), last=tonumber(last)}
        jobs[Packing.key(job.player,job.unit)] = job
    end
    return jobs
end

function Packing.encode(jobs)
    local entries = {}
    for _,j in pairs(jobs) do
        entries[#entries+1] = string.format("%d,%d,%d,%d,%d,%d,%d;",
            j.player,j.unit,j.x,j.y,j.improvement,j.work,j.last)
    end
    table.sort(entries)
    return table.concat(entries)
end

function Packing.new(api, jobs)
    local self = {jobs=jobs or {}}
    function self:save() api.save(Packing.encode(self.jobs)) end
    function self:cancel(player,unit)
        local k=Packing.key(player,unit)
        if self.jobs[k] then self.jobs[k]=nil; self:save() end
    end
    function self:get(player,unit) return self.jobs[Packing.key(player,unit)] end

    function self:step(job)
        local state=api.state(job.player,job.unit)
        if not state or not state.action or state.x~=job.x or state.y~=job.y
            or state.improvement~=job.improvement then
            self:cancel(job.player,job.unit)
            return "cancelled"
        end
        local turn=api.turn()
        if job.last==turn or not state.canWork or state.rate<=0 then return "waiting" end
        job.last=turn
        job.work=job.work+state.rate
        api.finishMoves(state)
        if job.work>=state.required then
            -- Complete at most once; on failure leave the job in place to retry
            -- on the next turn. No reward or building removal before a spawn succeeds.
            if api.complete(state) then
                self:cancel(job.player,job.unit)
                return "completed"
            end
        end
        self:save()
        return "working"
    end

    function self:start(player,unit)
        if self:get(player,unit) then return "already working" end
        local state=api.state(player,unit)
        if not state or not state.action or not state.canWork or state.rate<=0 then return "invalid" end
        local job={player=player,unit=unit,x=state.x,y=state.y,
            improvement=state.improvement,work=0,last=-1}
        self.jobs[Packing.key(player,unit)] = job
        return self:step(job)
    end

    function self:turn(player)
        local list={}
        for _,job in pairs(self.jobs) do if job.player==player then list[#list+1]=job end end
        table.sort(list,function(a,b) return a.unit<b.unit end)
        for _,job in ipairs(list) do self:step(job) end
    end

    function self:prune()
        local changed=false
        for key,job in pairs(self.jobs) do
            local state=api.state(job.player,job.unit)
            if not state or not state.action or state.x~=job.x or state.y~=job.y
                or state.improvement~=job.improvement then
                self.jobs[key]=nil; changed=true
            end
        end
        if changed then self:save() end
    end
    return self
end

PR_Packing = Packing
return Packing
