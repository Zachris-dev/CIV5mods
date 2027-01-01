-- No replacement UI, archaeology popup or game DLL. Native archaeology still
-- resolves every artifact, landmark, culture reward and diplomatic consequence.
include("LADigState")
local State=LA_DigState
local data=Modding.OpenSaveData()
local saveKey="Zachris.LA.Digs.v1"
local records=State.decode(data:GetValue(saveKey))
local digBuild=GameInfoTypes.BUILD_ARCHAEOLOGY_DIG
local digImprovement=GameInfoTypes.IMPROVEMENT_ARCHAEOLOGICAL_DIG
local archaeologist=GameInfoTypes.UNIT_ARCHAEOLOGIST
local artifact=GameInfoTypes.RESOURCE_ARTIFACTS
local hiddenArtifact=GameInfoTypes.RESOURCE_HIDDEN_ARTIFACTS
local dirty=false

local function save()
    if dirty then
        data:SetValue(saveKey,State.encode(records))
        dirty=false
    end
end

local function read(plot,team)
    local resource=plot:GetResourceType(team)
    local imp=plot:GetImprovementType()
    return {site=resource>=0 and (resource==artifact or resource==hiddenArtifact),
        city=plot:IsCity(),improvement=imp,dig=imp==digImprovement,
        progress=plot:GetBuildProgress(digBuild),pillaged=plot:IsImprovementPillaged(),
        duration=plot:GetImprovementDuration(),upgrade=plot:GetUpgradeProgress()}
end

local function replace(index,record)
    records[index]=record
    dirty=true
end

local function restore(plot,r)
    if plot:IsCity() or not GameInfo.Improvements[r.improvement] then return false end
    -- Never overwrite anything real. Preserving via SetImprovementType lets the
    -- engine update improvement counts, yields and resource connections.
    if plot:GetImprovementType()>=0 then return false end
    plot:SetImprovementType(r.improvement,plot:GetOwner())
    plot:SetImprovementDuration(r.duration)
    plot:SetUpgradeProgress(r.upgrade)
    if r.pillaged then plot:SetImprovementPillaged(true) end
    return plot:GetImprovementType()==r.improvement
end

local function act(index,plot,r,action,stage,current)
    if action=="forget" then
        replace(index,nil)
    elseif action=="pending" then
        if r.stage~="pending" then r.stage="pending"; dirty=true end
    elseif action=="refresh" then
        if r.stage~=stage or r.pillaged~=current.pillaged or r.duration~=current.duration
            or r.upgrade~=current.upgrade then
            r.stage=stage; r.pillaged=current.pillaged
            r.duration=current.duration; r.upgrade=current.upgrade; dirty=true
        end
    elseif action=="restore-active" then
        if restore(plot,r) then r.stage="active"; dirty=true end
    elseif action=="restore-forget" then
        if restore(plot,r) then replace(index,nil) end
    end
end

local function reconcile()
    for index,r in pairs(records) do
        local plot=Map.GetPlotByIndex(index)
        if not plot then replace(index,nil) else
            local current=read(plot,r.team)
            local action,stage=State.observe(r,current)
            act(index,plot,r,action,stage,current)
        end
    end
    save()
end

local function snapshot(playerID,unitID)
    local p=Players[playerID]
    if not p or not p:IsAlive() then return end
    local u=p:GetUnitByID(unitID)
    if not u or u:IsDead() or u:IsDelayedDeath() or u:GetUnitType()~=archaeologist then return end
    local plot=u:GetPlot()
    if not plot then return end
    local idx=plot:GetPlotIndex()
    local current=read(plot,p:GetTeam())
    local old=records[idx]
    if old then
        -- A CanStartMission query may be a preview rather than actual activity.
        -- Retain an original already removed by a started dig or a pending choice.
        local oldState=read(plot,old.team)
        local decision,stage=State.observe(old,oldState)
        if decision=="restore-active" or decision=="keep" or decision=="pending" then return end
        if decision=="refresh" then
            act(idx,plot,old,decision,stage,oldState); save(); return
        end
        -- Do not restore an unrelated change here. Reconciliation handles
        -- a pending human outcome outside the core's native command stack.
        if old.stage=="pending" then return end
        replace(idx,nil)
    end
    local r=State.snapshot(current,p:GetTeam())
    if r then replace(idx,r) end
    save()
end

-- This vanilla hook is called before the actual mission can start. It receives
-- only the mission kind, not the build ID; archaeologists normally only dig.
-- It is deliberately non-vetoing and never writes to the tile.
GameEvents.CanStartMission.Add(function(playerID,unitID,mission)
    if mission==MissionTypes.MISSION_BUILD then snapshot(playerID,unitID) end
    return true
end)

-- Capture the improvement when an AI or human archaeologist arrives, including
-- AI paths that do not ask the mission hook until the last possible moment.
GameEvents.UnitSetXY.Add(function(playerID,unitID,x,y)
    snapshot(playerID,unitID)
end)

local function scan(playerID)
    local p=Players[playerID]
    if p and p:IsAlive() then
        for u in p:Units() do
            if u:GetUnitType()==archaeologist then snapshot(playerID,u:GetID()) end
        end
    end
end

GameEvents.BuildFinished.Add(function(playerID,x,y,improvement)
    local plot=Map.GetPlot(x,y)
    if not plot then return end
    local idx=plot:GetPlotIndex()
    local r=records[idx]
    if not r then return end
    local current=read(plot,r.team)
    if improvement==digImprovement then
        -- AI's choice has already executed; human's marker is still present.
        local action=State.completed(r,current)
        act(idx,plot,r,action,nil,current)
    elseif current.improvement~=r.improvement and not current.dig and r.stage~="pending" then
        replace(idx,nil)
    end
    save()
end)

-- If Preserve and Relocate intentionally dismantles an improvement on a site,
-- the old snapshot must not later resurrect it.
LuaEvents.PR_ImprovementRemoved.Add(function(x,y)
    local plot=Map.GetPlot(x,y)
    if plot and records[plot:GetPlotIndex()] then
        replace(plot:GetPlotIndex(),nil); save()
    end
end)

GameEvents.PlayerDoTurn.Add(function(playerID)
    reconcile()
    scan(playerID)
end)
Events.ActivePlayerTurnStart.Add(function()
    reconcile()
    scan(Game.GetActivePlayer())
end)

-- Native human archaeology choice has no stock Lua choice hook. Observe the
-- handful of tracked plots after the engine has finished its command; the
-- resource and original rewards are never recreated by this module.
local elapsed=0
ContextPtr:SetUpdate(function(dt)
    elapsed=elapsed+(tonumber(dt) or 0.1)
    if elapsed>=0.1 then
        elapsed=0
        if next(records) then reconcile() end
    end
end)
reconcile()
scan(Game.GetActivePlayer())
print("Less Destructive Archaeology loaded")
