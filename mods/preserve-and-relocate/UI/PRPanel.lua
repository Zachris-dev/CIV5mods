-- Brave New World; standalone UI context. No replacement of UnitPanel or DLL.
include("RelocationRules")
include("PRPacking")
include("PRRoute")

local Rules, Packing, Route = PR_RelocationRules, PR_Packing, PR_Route
local data = Modding.OpenSaveData()
local saveKey = "Zachris.PR.Packing.v1"
local mine = GameInfoTypes.BUILD_MINE
local transports, packedFor = {}, {}
local function flag(value) return value==true or value==1 or value=="1" end
-- Read the final modded database rather than enumerating worker classes.
-- Check the capability, not CanBuild on the current (possibly unsuitable) tile.
local workerTypes = {}
for build in GameInfo.Unit_Builds{BuildType="BUILD_MINE"} do
    local row=GameInfo.Units[build.UnitType]
    if row and row.Domain=="DOMAIN_LAND" and (tonumber(row.Combat) or 0)==0
        and (tonumber(row.RangedCombat) or 0)==0 and (tonumber(row.WorkRate) or 0)>0 then
        workerTypes[row.ID]=row.Type
    end
end
local function workerDataPrefix(playerID)
    return "Zachris.PR.Worker.v1:"..playerID..":"
end
local function rememberWorker(transport,worker,playerID)
    local existing=transport:GetScriptData()
    -- This is a shared engine field. Never overwrite another mod's data.
    if existing==nil or existing=="" then
        transport:SetScriptData(workerDataPrefix(playerID)..workerTypes[worker:GetUnitType()])
    end
end
local types = {
    IMPROVEMENT_ACADEMY="UNIT_PR_PACKED_ACADEMY",
    IMPROVEMENT_CUSTOMS_HOUSE="UNIT_PR_PACKED_CUSTOMS",
    IMPROVEMENT_MANUFACTORY="UNIT_PR_PACKED_MANUFACTORY"
}
for improvement, unitType in pairs(types) do
    local imp, unitID = GameInfoTypes[improvement], GameInfoTypes[unitType]
    if imp and unitID then
        for row in GameInfo.Builds{Type=improvement:gsub("^IMPROVEMENT_", "BUILD_"),ImprovementType=improvement} do
            if flag(row.Kill) then
                transports[unitID]={improvement=imp,build=row.ID}
                packedFor[imp]=unitID
                break
            end
        end
    end
end

local function live(unit)
    return unit and not unit:IsDead() and not unit:IsDelayedDeath()
end

local function resourceKind(plot, team)
    -- NEVER use GetResourceType() without the acting team's ID here.
    local id = plot:GetResourceType(team)
    if id == nil or id < 0 then return nil end
    if id == GameInfoTypes.RESOURCE_ARTIFACTS or id == GameInfoTypes.RESOURCE_HIDDEN_ARTIFACTS then
        return "antiquity"
    end
    local usage = Game.GetResourceUsageType(id)
    if usage == 1 then return "strategic" end
    if usage == 2 then return "luxury" end
    return "bonus"
end

local function faithAmount()
    local speed=GameInfo.GameSpeeds[Game.GetGameSpeedType()]
    return math.floor(500 * (speed.FaithPercent or speed.GreatPeoplePercent or speed.BuildPercent or 100)/100)
end

local function workerType(player)
    local civ=GameInfo.Civilizations[player:GetCivilizationType()]
    if civ then
        for row in GameInfo.Civilization_UnitClassOverrides{CivilizationType=civ.Type,UnitClassType="UNITCLASS_WORKER"} do
            if row.UnitType and GameInfoTypes[row.UnitType] then return GameInfoTypes[row.UnitType] end
        end
    end
    return GameInfoTypes.UNIT_WORKER
end

local function deploymentWorkerType(player,transport)
    local data=transport:GetScriptData()
    local prefix=workerDataPrefix(player:GetID())
    if type(data)=="string" and data:sub(1,#prefix)==prefix then
        local stored=data:sub(#prefix+1)
        local id=GameInfoTypes[stored]
        if id and workerTypes[id]==stored then return id end
    end
    -- Native capture recreates the transport without script data. It (and
    -- legacy transports, missing types or foreign script data) uses the
    -- existing civilization-specific fallback, with original owner retained.
    return workerType(player)
end

local function spawn(player, unitType, x, y, originalOwner, allowDisplaced)
    if not unitType then return nil end
    local newUnit=player:InitUnit(unitType,x,y)
    if not live(newUnit) then return nil end
    -- initUnit normally allows the temporary stack. Do not remove the old unit
    -- if another mod changed placement and the new transport is displaced.
    if not allowDisplaced and (newUnit:GetX()~=x or newUnit:GetY()~=y) then
        newUnit:Kill(true,-1)
        return nil
    end
    newUnit:SetOriginalOwner(originalOwner)
    newUnit:FinishMoves()
    return newUnit
end

local api={}
function api.save(value) data:SetValue(saveKey,value) end
function api.turn() return Game.GetGameTurn() end
function api.state(playerID,unitID)
    local player=Players[playerID]
    if not player or not player:IsAlive() or not player:IsHuman() then return nil end
    local unit=player:GetUnitByID(unitID)
    if not live(unit) or not workerTypes[unit:GetUnitType()] or unit:IsEmbarked() then return nil end
    -- A normal worker mission/automation takes precedence over our custom job.
    if unit:IsAutomated() or unit:GetBuildType()>=0 then return nil end
    local plot=unit:GetPlot()
    if not plot or plot:IsCity() or plot:GetOwner()~=playerID then return nil end
    local imp=plot:GetImprovementType()
    local row=GameInfo.Improvements[imp]
    local action=Rules.actionFor{human=true,worker=true,owned=true,
        improvement=row and row.Type,resourceKind=resourceKind(plot,player:GetTeam())}
    if not action then return nil end
    if action.kind=="pack" and not packedFor[imp] then return nil end
    return {player=player,unit=unit,plot=plot,action=action,improvement=imp,
        x=plot:GetX(),y=plot:GetY(),rate=unit:WorkRate(false),canWork=unit:CanMove() and not unit:IsBusy(),
        required=math.max(1,plot:GetBuildTime(mine,playerID))}
end
function api.finishMoves(state) state.unit:FinishMoves() end
function api.complete(state)
    local p,u,plot=state.player,state.unit,state.plot
    local newUnit
    if state.action.kind=="pack" then
        newUnit=spawn(p,packedFor[state.improvement],state.x,state.y,u:GetOriginalOwner())
        if not newUnit then return false end
    end
    -- Revalidate after unit creation, which can run other mods' callbacks.
    local valid=api.state(p:GetID(),u:GetID())
    if not valid or valid.improvement~=state.improvement or valid.x~=state.x or valid.y~=state.y then
        if newUnit then newUnit:Kill(true,-1) end
        return false
    end
    if newUnit then rememberWorker(newUnit,valid.unit,p:GetID()) end
    plot:SetImprovementType(-1,p:GetID())
    if plot:GetImprovementType()~=-1 then
        if newUnit then newUnit:Kill(true,-1) end
        return false
    end
    -- Clear any obsolete preservation snapshot belonging to the other mod.
    LuaEvents.PR_ImprovementRemoved(state.x,state.y)
    if state.action.kind=="pack" then
        u:Kill(true,-1)
    elseif state.action.currency=="faith" then
        p:ChangeFaith(faithAmount())
    else
        p:ChangeGold(state.action.standardAmount)
    end
    return true
end
local packing=Packing.new(api,Packing.decode(data:GetValue(saveKey)))

-- The native Great Person build is a kill-build. Its BuildFinished callback
-- runs before the building unit is consumed. Return exactly one worker,
-- retaining original civilization, and let the DLL finish the build itself.
local deployed={}
local function onBuildFinished(playerID,x,y,improvement)
    local p=Players[playerID]
    if not p or not p:IsAlive() or p:IsBarbarian() then return end
    local plot=Map.GetPlot(x,y)
    if not plot or plot:GetImprovementType()~=improvement then return end
    for i=0,plot:GetNumUnits()-1 do
        local u=plot:GetUnit(i)
        if live(u) and u:GetOwner()==playerID then
            local spec=transports[u:GetUnitType()]
            if spec and spec.improvement==improvement and u:GetBuildType()==spec.build then
                local key=Packing.key(playerID,u:GetID())
                if deployed[key]~=Game.GetGameTurn() then
                    deployed[key]=Game.GetGameTurn()
                    local worker=spawn(p,deploymentWorkerType(p,u),x,y,u:GetOriginalOwner(),true)
                    if not worker then print("Preserve and Relocate: native deployment finished but worker spawn failed") end
                end
                return
            end
        end
    end
end
GameEvents.BuildFinished.Add(onBuildFinished)

local function listTransports(p)
    local ids={}
    for u in p:Units() do
        if live(u) and transports[u:GetUnitType()] then ids[#ids+1]=u:GetID() end
    end
    table.sort(ids)
    return ids
end

-- Barbarian capture initially creates the captured type even when Capture
-- points to its own class. Defer conversion until native capture has finished
-- and assigned original ownership. Check every player turn and UI pulse.
local barbarianID=GameDefines.BARBARIAN_PLAYER
if barbarianID==nil then
    for id=0,GameDefines.MAX_PLAYERS-1 do
        if Players[id] and Players[id]:IsBarbarian() then barbarianID=id; break end
    end
end
local barbPending=true
local function normalizeBarbarians()
    if not barbPending then return end
    barbPending=false
    local p=barbarianID and Players[barbarianID]
    if not p or not p:IsAlive() then return end
    for _,id in ipairs(listTransports(p)) do
        local u=p:GetUnitByID(id)
        if live(u) then
            local worker=spawn(p,GameInfoTypes.UNIT_WORKER,u:GetX(),u:GetY(),u:GetOriginalOwner(),true)
            if worker then u:Kill(true,-1) else barbPending=true end
        end
    end
end

local function workable(p,plot)
    for city in p:Cities() do
        if Map.PlotDistance(city:GetX(),city:GetY(),plot:GetX(),plot:GetY())<=3 then return true end
    end
    return false
end

local function protected(imp)
    local row=GameInfo.Improvements[imp]
    return row and (flag(row.CreatedByGreatPerson) or flag(row.Permanent) or imp==GameInfoTypes.IMPROVEMENT_LANDMARK) or false
end

local function pathFor(p,u,spec)
    local team,owner=p:GetTeam(),p:GetID()
    local here=u:GetPlot()
    if not here then return nil end
    local start=here:GetPlotIndex()
    local cache={}
    local function canEnter(plot)
        if not plot then return false end
        local idx=plot:GetPlotIndex()
        if cache[idx]~=nil then return cache[idx] end
        -- Conservative safety check: revealed terrain, no currently visible
        -- hostile unit on the tile, and native movement legality without war.
        local ok=plot:IsRevealed(team,false) and not plot:IsImpassable()
            and not plot:IsVisibleEnemyUnit(owner)
            and u:CanMoveOrAttackInto(plot,0,1)
        cache[idx]=ok and true or false
        return cache[idx]
    end
    local function neighbors(idx)
        local result={}
        local plot=Map.GetPlotByIndex(idx)
        for d=0,5 do
            local nextPlot=Map.PlotDirection(plot:GetX(),plot:GetY(),d)
            if canEnter(nextPlot) then result[#result+1]=nextPlot:GetPlotIndex() end
        end
        return result
    end
    local function target(idx,distance)
        local plot=Map.GetPlotByIndex(idx)
        if plot:GetOwner()~=owner or plot:IsWater() or plot:IsCity() or not workable(p,plot) then return nil end
        local imp=plot:GetImprovementType()
        return Rules.targetPriority{owned=true,workable=true,
            legal=plot:CanBuild(spec.build,owner,false,true),
            safe=not plot:IsVisibleEnemyUnit(owner),distance=distance,
            improved=imp>=0,protectedImprovement=protected(imp),resourceKind=resourceKind(plot,team)}
    end
    return Route.find(start,neighbors,target,Map.GetNumPlots())
end

local function aiTurn(p)
    for _,id in ipairs(listTransports(p)) do
        -- Push only adjacent, validated native move missions; never teleport.
        for _=1,8 do
            local u=p:GetUnitByID(id)
            if not live(u) or not u:CanMove() or u:IsBusy() then break end
            local spec=transports[u:GetUnitType()]
            if not spec then break end
            local route=pathFor(p,u,spec)
            if not route then break end
            if route.distance==0 then
                if u:CanBuild(u:GetPlot(),spec.build,0,1) then
                    u:PushMission(MissionTypes.MISSION_BUILD,spec.build,-1,0,0,0)
                end
                break
            end
            local nextPlot=Map.GetPlotByIndex(route.first)
            local oldX,oldY=u:GetX(),u:GetY()
            if not nextPlot or not u:CanMoveOrAttackInto(nextPlot,0,1) then break end
            u:PushMission(MissionTypes.MISSION_MOVE_TO,nextPlot:GetX(),nextPlot:GetY(),0,0,0)
            if not live(u) or (u:GetX()==oldX and u:GetY()==oldY) then break end
        end
    end
end

GameEvents.UnitSetXY.Add(function(playerID,unitID,x,y)
    local job=packing:get(playerID,unitID)
    if job and (job.x~=x or job.y~=y) then packing:cancel(playerID,unitID) end
    if playerID==barbarianID then barbPending=true end
end)

GameEvents.PlayerDoTurn.Add(function(playerID)
    barbPending=true
    normalizeBarbarians()
    packing:prune()
    local p=Players[playerID]
    if p and p:IsAlive() and not p:IsHuman() and not p:IsBarbarian() then aiTurn(p) end
end)

-- Human packing advances once per turn after normal turn activation.
local function activeTurn()
    local id=Game.GetActivePlayer()
    local p=Players[id]
    if p and p:IsHuman() and p:IsTurnActive() then packing:turn(id) end
end
Events.ActivePlayerTurnStart.Add(activeTurn)

local L=Locale.ConvertTextKey
local function selected()
    local u=UI.GetHeadSelectedUnit()
    if not live(u) or u:GetOwner()~=Game.GetActivePlayer() then return nil end
    local p=Players[u:GetOwner()]
    if not p or not p:IsHuman() or not p:IsTurnActive() then return nil end
    return u
end
local function refresh()
    local u=selected()
    local state=u and api.state(u:GetOwner(),u:GetID())
    if not state then Controls.PackFrame:SetHide(true); return end
    local job=packing:get(u:GetOwner(),u:GetID())
    Controls.PackFrame:SetHide(false)
    local name=state.action.kind=="pack" and L("TXT_KEY_PR_PACK") or L("TXT_KEY_PR_SALVAGE")
    local help=state.action.kind=="pack" and L("TXT_KEY_PR_PACK_TIP") or L("TXT_KEY_PR_SALVAGE_TIP")
    if state.action.currency=="faith" then name=L("TXT_KEY_PR_FAITH",faithAmount()) end
    if state.action.currency=="gold" then name=L("TXT_KEY_PR_GOLD",state.action.standardAmount) end
    Controls.PackLabel:SetText(job and L("TXT_KEY_PR_CANCEL") or name)
    Controls.ProgressLabel:SetText(L("TXT_KEY_PR_PROGRESS",job and math.min(job.work,state.required) or 0,state.required))
    Controls.PackButton:SetToolTipString(help)
    Controls.PackButton:SetDisabled(not job and (not state.canWork or state.rate<=0))
end
Controls.PackButton:RegisterCallback(Mouse.eLClick,function()
    local u=selected()
    if not u then return end
    local pid,uid=u:GetOwner(),u:GetID()
    if packing:get(pid,uid) then packing:cancel(pid,uid) else packing:start(pid,uid) end
    refresh()
end)
Events.UnitSelectionChanged.Add(refresh)
Events.SerialEventUnitInfoDirty.Add(refresh)
local elapsed=0
ContextPtr:SetUpdate(function(dt)
    elapsed=elapsed+(tonumber(dt) or 0.25)
    if elapsed<0.25 then return end
    elapsed=0
    normalizeBarbarians()
    packing:prune()
    activeTurn()
    refresh()
end)
print("Preserve and Relocate loaded")
