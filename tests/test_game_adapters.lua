-- Adapter integration tests using a deliberately small mock of the *documented*
-- Civ V API. The mock models mission/capture callback ordering, not the DLL.
local count=0
local function eq(a,b,label)
    count=count+1
    assert(a==b,label..": expected "..tostring(b)..", got "..tostring(a))
end
local function event()
    local calls={}
    return setmetatable({Add=function(fn) calls[#calls+1]=fn end},{
        __call=function(_,...) for _,fn in ipairs(calls) do fn(...) end end
    })
end
local function events() return setmetatable({}, {__index=function(t,k) local e=event(); rawset(t,k,e); return e end}) end
GameEvents,Events,LuaEvents=events(),events(),events()
local values={}
Modding={OpenSaveData=function() return {
    GetValue=function(_,key) return values[key] end,
    SetValue=function(_,key,value) values[key]=value end
} end}
local updates={}
ContextPtr={SetUpdate=function(_,fn) updates[#updates+1]=fn end}
local function pulse() for _,fn in ipairs(updates) do fn(1) end end
local function controls()
    return {SetHide=function(self,v) self.hidden=v end,
        SetText=function(self,v) self.text=v end,
        SetDisabled=function(self,v) self.disabled=v end,
        SetToolTipString=function() end,
        RegisterCallback=function(self,_,fn) self.click=fn end}
end
Controls={PackFrame=controls(),PackButton=controls(),PackLabel=controls(),ProgressLabel=controls()}
Mouse={eLClick=1}
Locale={ConvertTextKey=function(tag) return tag end}
local selected,turn= nil,1
UI={GetHeadSelectedUnit=function() return selected end}
Game={GetGameTurn=function() return turn end,GetActivePlayer=function() return 0 end,
    GetGameSpeedType=function() return 0 end,GetResourceUsageType=function(id) return id==1 and 1 or id==4 and 2 or 0 end}
GameDefines={BARBARIAN_PLAYER=3,MAX_PLAYERS=4}
MissionTypes={MISSION_BUILD=10,MISSION_MOVE_TO=11}
GameInfoTypes={
    BUILD_MINE=50,BUILD_ARCHAEOLOGY_DIG=51,UNITCLASS_WORKER=100,
    UNIT_WORKER=1,UNIT_ARCHAEOLOGIST=2,UNIT_PR_PACKED_ACADEMY=3,
    UNIT_PR_PACKED_CUSTOMS=4,UNIT_PR_PACKED_MANUFACTORY=5,
    UNIT_ADVANCED_WORKER=6,UNIT_UNIQUE_WORKER=7,UNIT_MINE_SOLDIER=8,
    UNIT_MINE_BOAT=9,UNIT_NO_MINE=10,UNIT_NO_WORK_RATE=11,
    IMPROVEMENT_ACADEMY=8,IMPROVEMENT_CUSTOMS_HOUSE=9,IMPROVEMENT_MANUFACTORY=10,
    IMPROVEMENT_HOLY_SITE=11,IMPROVEMENT_CITADEL=12,IMPROVEMENT_LANDMARK=13,
    IMPROVEMENT_ARCHAEOLOGICAL_DIG=14,RESOURCE_ARTIFACTS=2,RESOURCE_HIDDEN_ARTIFACTS=3,
}
local function rows(list)
    return setmetatable({}, {__call=function(_,filter)
        local i=0
        return function()
            while i<#list do
                i=i+1
                local row=list[i]; local ok=true
                for k,v in pairs(filter or {}) do if row[k]~=v then ok=false end end
                if ok then return row end
            end
        end
    end})
end
local improvements={}
for k,v in pairs(GameInfoTypes) do
    if k:match("^IMPROVEMENT_") then improvements[v]={Type=k,CreatedByGreatPerson=v<=12 and 1 or 0,Permanent=0} end
end
improvements[20]={Type="IMPROVEMENT_FARM",CreatedByGreatPerson=0,Permanent=0}
local units,unitBuilds={},{}
for _,name in ipairs({"UNIT_WORKER","UNIT_ADVANCED_WORKER","UNIT_UNIQUE_WORKER",
    "UNIT_MINE_SOLDIER","UNIT_MINE_BOAT","UNIT_NO_MINE","UNIT_NO_WORK_RATE"}) do
    local id=GameInfoTypes[name]
    local row={ID=id,Type=name,Domain=name=="UNIT_MINE_BOAT" and "DOMAIN_SEA" or "DOMAIN_LAND",
        Combat=name=="UNIT_MINE_SOLDIER" and 10 or 0,RangedCombat=0,
        WorkRate=name=="UNIT_NO_WORK_RATE" and 0 or 100}
    units[id]=row; units[name]=row
    if name~="UNIT_NO_MINE" then
        unitBuilds[#unitBuilds+1]={UnitType=name,BuildType="BUILD_MINE"}
    end
end
unitBuilds[#unitBuilds+1]={UnitType="UNIT_NO_MINE",BuildType="BUILD_FARM"}
GameInfo={Improvements=improvements,Units=units,Unit_Builds=rows(unitBuilds),Builds=rows({
    {ID=60,Type="BUILD_ACADEMY",ImprovementType="IMPROVEMENT_ACADEMY",Kill=1},
    {ID=61,Type="BUILD_CUSTOMS_HOUSE",ImprovementType="IMPROVEMENT_CUSTOMS_HOUSE",Kill=1},
    {ID=62,Type="BUILD_MANUFACTORY",ImprovementType="IMPROVEMENT_MANUFACTORY",Kill=1},
}),GameSpeeds={[0]={FaithPercent=150}},Civilizations={[0]={Type="CIV_TEST"},[1]={Type="CIV_CAPTURE"}},
    Civilization_UnitClassOverrides=rows({
        {CivilizationType="CIV_CAPTURE",UnitClassType="UNITCLASS_WORKER",UnitType="UNIT_UNIQUE_WORKER"}
    })}
local includes={
    RelocationRules="mods/preserve-and-relocate/Lua/RelocationRules.lua",
    PRPacking="mods/preserve-and-relocate/Lua/PRPacking.lua",
    PRRoute="mods/preserve-and-relocate/Lua/PRRoute.lua",
    LADigState="mods/less-destructive-archaeology/Lua/LADigState.lua",
}
function include(name) dofile(assert(includes[name],name)) end
local plots={}
local function mkplot(x,owner,improvement,resource)
    local p={x=x,owner=owner,imp=improvement or -1,resource=resource or -1,
        revealed=true,units={},progress=0,pillaged=false,duration=0,upgrade=0}
    function p:GetX() return self.x end
    function p:GetY() return 0 end
    function p:GetPlotIndex() return self.x end
    function p:GetOwner() return self.owner end
    function p:GetResourceType(team) assert(team~=nil and team>=0, "resource query must be reveal-aware"); return self.revealed and self.resource or -1 end
    function p:GetImprovementType() return self.imp end
    function p:SetImprovementType(v) self.imp=v; self.pillaged=false; self.duration=0; self.upgrade=0 end
    function p:IsCity() return false end
    function p:GetBuildTime() return 200 end
    function p:GetBuildProgress() return self.progress end
    function p:IsImprovementPillaged() return self.pillaged end
    function p:SetImprovementPillaged(v) self.pillaged=v end
    function p:GetImprovementDuration() return self.duration end
    function p:SetImprovementDuration(v) self.duration=v end
    function p:GetUpgradeProgress() return self.upgrade end
    function p:SetUpgradeProgress(v) self.upgrade=v end
    function p:IsWater() return false end
    function p:IsImpassable() return false end
    function p:IsRevealed() return true end
    function p:IsVisibleEnemyUnit() return false end
    function p:CanBuild() return self.imp~=13 end
    function p:GetNumUnits() return #self.units end
    function p:GetUnit(i) return self.units[i+1] end
    plots[x]=p
    return p
end
Map={GetPlot=function(x) return plots[x] end,GetPlotByIndex=function(i) return plots[i] end,
    GetNumPlots=function() return 30 end,PlotDistance=function(x,_,y) return math.abs(x-y) end,
    PlotDirection=function(x,_,d) return d==0 and plots[x+1] or d==1 and plots[x-1] or nil end}

local nextUnit=0
local function removeFromPlot(u)
    local list=u.plot.units
    for i=#list,1,-1 do if list[i]==u then table.remove(list,i); return end end
end
local buildImprovements={[60]=8,[61]=9,[62]=10}
local function mkunit(p,kind,plot)
    nextUnit=nextUnit+1
    local u={id=nextUnit,owner=p.id,kind=kind,plot=plot,origin=p.id,moves=2,rate=100,build=-1}
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner end
    function u:GetUnitType() return self.kind end
    function u:GetUnitClassType() return self.kind==1 and 100 or 101 end
    function u:GetPlot() return self.plot end
    function u:GetX() return self.plot.x end
    function u:GetY() return 0 end
    function u:IsDead() return self.dead or false end
    function u:IsDelayedDeath() return self.dead or false end
    function u:IsEmbarked() return false end
    function u:IsAutomated() return false end
    function u:GetBuildType() return self.build end
    function u:CanMove() return self.moves>0 end
    function u:IsBusy() return false end
    function u:WorkRate(max) return (max or self.moves>0) and self.rate or 0 end
    function u:FinishMoves() self.moves=0 end
    function u:GetScriptData() return self.scriptData or "" end
    function u:SetScriptData(v) self.scriptData=v end
    function u:GetOriginalOwner() return self.origin end
    function u:SetOriginalOwner(v) self.origin=v end
    function u:Kill() self.dead=true; removeFromPlot(self) end
    function u:CanMoveOrAttackInto(target) return target~=nil end
    function u:CanBuild(target,build) return target:CanBuild(build) end
    function u:PushMission(mission,a)
        if mission==MissionTypes.MISSION_MOVE_TO then
            removeFromPlot(self); self.plot=plots[a]; self.plot.units[#self.plot.units+1]=self
            self.moves=self.moves-1
            GameEvents.UnitSetXY(self.owner,self.id,a,0)
        elseif mission==MissionTypes.MISSION_BUILD then
            self.build=a
            self.plot:SetImprovementType(buildImprovements[a])
            GameEvents.BuildFinished(self.owner,self:GetX(),0,self.plot.imp)
            self:Kill()
        end
    end
    p.units[u.id]=u; plot.units[#plot.units+1]=u
    GameEvents.UnitSetXY(p.id,u.id,plot.x,0)
    return u
end
Players={}
for id=0,3 do
    local p={id=id,units={},gold=0,faith=0,cityX=5}
    function p:GetID() return self.id end
    function p:GetTeam() return self.id end
    function p:IsAlive() return true end
    function p:IsHuman() return self.id==0 end
    function p:IsBarbarian() return self.id==3 end
    function p:IsTurnActive() return self.id==0 end
    function p:GetCivilizationType() return self.id==1 and 1 or 0 end
    function p:GetUnitByID(i) return self.units[i] end
    function p:InitUnit(kind,x) return mkunit(self,kind,plots[x]) end
    function p:ChangeGold(v) self.gold=self.gold+v end
    function p:ChangeFaith(v) self.faith=self.faith+v end
    function p:Units() local k; return function() local u; k,u=next(self.units,k); return u end end
    function p:Cities() local used=false; return function() if not used then used=true;return {GetX=function() return self.cityX end,GetY=function() return 0 end} end end end
    Players[id]=p
end
local function find(p,kind,plot)
    for u in p:Units() do if u.kind==kind and not u.dead and (not plot or u.plot==plot) then return u end end
end
local function tick()
    turn=turn+1
    for p=0,3 do for u in Players[p]:Units() do if not u.dead then u.moves=2 end end end
    Events.ActivePlayerTurnStart()
    pulse()
end

dofile("mods/preserve-and-relocate/UI/PRPanel.lua")
dofile("mods/less-destructive-archaeology/Lua/LAArchaeology.lua")

-- Reveal gate, mine work, worker original owner, native deployment.
local tile=mkplot(0,0,8,1)
tile.revealed=false
local worker=mkunit(Players[0],1,tile); worker.origin=2; selected=worker
pulse()
eq(Controls.PackFrame.hidden,true,"no hidden resource action")
tile.revealed=true; pulse()
eq(Controls.PackFrame.hidden,false,"revealed strategic resource action")
Controls.PackButton.click()
eq(worker.dead,nil,"worker remains while packing")
eq(tile.imp,8,"improvement remains until complete")
tick()
eq(tile.imp,-1,"packed improvement removed")
eq(worker.dead,true,"worker consumed")
local transport=assert(find(Players[0],3,tile))
eq(transport.origin,2,"city-state original owner preserved")
local destination=mkplot(1,0,-1,-1)
transport.moves=2; transport:PushMission(MissionTypes.MISSION_MOVE_TO,1)
transport:PushMission(MissionTypes.MISSION_BUILD,60)
eq(destination.imp,8,"native deployment")
eq(transport.dead,true,"native transport consumed")
eq(assert(find(Players[0],1,destination)).origin,2,"original owner restored on worker")

-- Worker type is discovered from capabilities, not the standard class.
-- Non-workers cannot pack even if a mod grants a mine build to a combat/naval unit.
local moddedTile=mkplot(24,0,8,1)
for _,id in ipairs({8,9,10,11,2}) do
    local incompatible=mkunit(Players[0],id,moddedTile)
    selected=incompatible; pulse()
    eq(Controls.PackFrame.hidden,true,"non-worker cannot pack: "..id)
    incompatible:Kill()
end
local advanced=mkunit(Players[0],6,moddedTile)
advanced.origin=2; advanced.rate=200; selected=advanced; pulse()
eq(advanced:GetUnitClassType()~=GameInfoTypes.UNITCLASS_WORKER,true,"different worker class")
eq(Controls.PackFrame.hidden,false,"modded mine-capable worker can pack")
Controls.PackButton.click()
eq(advanced.dead,true,"modded worker consumed")
local packed=assert(find(Players[0],3,moddedTile))
eq(packed:GetScriptData(),"Zachris.PR.Worker.v1:0:UNIT_ADVANCED_WORKER","stable type string saved")
local moddedDest=mkplot(25,0,-1,-1)
-- Simulate loading the saved transport's script data into a fresh unit.
local restored=mkunit(Players[0],3,moddedDest)
restored:SetScriptData(packed:GetScriptData()); restored.origin=packed.origin
packed:Kill()
restored:PushMission(MissionTypes.MISSION_BUILD,60)
eq(moddedDest.imp,8,"modded worker transport deploys")
eq(restored.dead,true,"modded transport consumed")
eq(assert(find(Players[0],6,moddedDest)).origin,2,"exact original worker type and owner restored")
eq(find(Players[0],1,moddedDest),nil,"no extra default worker")

-- Invalid/missing/foreign script data must never spawn an unrelated unit.
for _,dataValue in ipairs({"","Zachris.PR.Worker.v1:0:UNIT_MISSING",
    "Zachris.PR.Worker.v1:0:UNIT_MINE_SOLDIER","Zachris.PR.Worker.v1:2:UNIT_ADVANCED_WORKER",
    "OtherMod:UNIT_ADVANCED_WORKER"}) do
    local fallbackTile=mkplot(26,0,-1,-1)
    local fallback=mkunit(Players[0],3,fallbackTile)
    fallback.origin=2; fallback:SetScriptData(dataValue)
    fallback:PushMission(MissionTypes.MISSION_BUILD,60)
    eq(assert(find(Players[0],1,fallbackTile)).origin,2,"safe fallback and original owner")
    eq(find(Players[0],6,fallbackTile),nil,"no restored advanced worker from invalid metadata")
end

-- Other mods may already use the transport's shared script data.
local externalTile=mkplot(27,0,8,1)
local external=mkunit(Players[0],6,externalTile)
external.rate=200; selected=external; pulse()
local init=Players[0].InitUnit
Players[0].InitUnit=function(self,kind,x)
    local u=init(self,kind,x)
    u:SetScriptData("OtherMod-owned")
    return u
end
Controls.PackButton.click()
Players[0].InitUnit=init
local externalPacked=assert(find(Players[0],3,externalTile))
eq(externalPacked:GetScriptData(),"OtherMod-owned","foreign script data untouched")
eq(external.dead,true,"packing succeeds with occupied script data")
local externalDest=mkplot(28,0,-1,-1)
externalPacked.moves=2; externalPacked:PushMission(MissionTypes.MISSION_MOVE_TO,28)
externalPacked:PushMission(MissionTypes.MISSION_BUILD,60)
assert(find(Players[0],1,externalDest),"ordinary fallback worker missing")

-- Other two transported types and visible antiquity site.
for _,case in ipairs({{x=10,imp=9,kind=4,build=61},{x=12,imp=10,kind=5,build=62}}) do
    local t=mkplot(case.x,0,case.imp,3)
    local w=mkunit(Players[0],1,t); w.rate=200; selected=w; pulse()
    Controls.PackButton.click()
    local packed=assert(find(Players[0],case.kind,t))
    eq(w.dead,true,"other type worker consumed")
    eq(t.imp,-1,"other improvement packed")
    local dest=mkplot(case.x+1,0,-1,-1)
    packed.moves=2; packed:PushMission(MissionTypes.MISSION_MOVE_TO,case.x+1)
    packed:PushMission(MissionTypes.MISSION_BUILD,case.build)
    eq(dest.imp,case.imp,"other native build")
    assert(find(Players[0],1,dest),"worker missing")
end

-- Salvage rewards once, proportional faith, no worker consumption.
local holyTile=mkplot(14,0,11,1)
local holy=mkunit(Players[0],1,holyTile); holy.rate=200; selected=holy; pulse()
Controls.PackButton.click(); pulse()
eq(Players[0].faith,750,"faith speed scaling")
eq(holyTile.imp,-1,"holy site removed")
eq(holy.dead,nil,"holy site worker remains")
Controls.PackButton.click()
eq(Players[0].faith,750,"no repeated reward")
local citTile=mkplot(15,0,12,2)
local cit=mkunit(Players[0],1,citTile); cit.rate=200; selected=cit; pulse()
Controls.PackButton.click()
eq(Players[0].gold,100,"citadel gold")
eq(citTile.owner,0,"citadel territory stays")
eq(cit.dead,nil,"citadel worker remains")

-- AI uses the farther unimproved tile rather than the current farm.
local farm=mkplot(4,1,20,-1)
local bare=mkplot(5,1,-1,-1)
local ai=mkunit(Players[1],3,farm); ai.origin=0
GameEvents.PlayerDoTurn(1)
eq(bare.imp,8,"AI prefers owned unimproved tile")
eq(farm.imp,20,"AI did not overwrite farm")
eq(ai.dead,true,"AI transport consumed")
eq(assert(find(Players[1],7,bare)).origin,0,"captor's unique worker keeps original owner")

-- Barbarian conversion is deferred until the captured original owner is set.
local barbTile=mkplot(18,3,-1,-1)
local captured=mkunit(Players[3],5,barbTile); captured.origin=2
pulse()
eq(captured.dead,true,"barbarian transport lost")
eq(assert(find(Players[3],1,barbTile)).origin,2,"barbarian worker original owner")
eq(barbTile.imp,-1,"no free improvement")

-- Human dig: preserve previous improvement during work, preserve pillage and
-- duration, retain the native choice marker, restore after artifact.
local digTile=mkplot(20,0,8,2); digTile.pillaged=true; digTile.duration=15; digTile.upgrade=22
local archae=mkunit(Players[0],2,digTile)
GameEvents.CanStartMission(0,archae.id,MissionTypes.MISSION_BUILD)
digTile:SetImprovementType(-1); digTile.progress=100; pulse()
eq(digTile.imp,8,"dig start restored")
eq(digTile.pillaged,true,"dig restored pillage")
eq(digTile.duration,15,"dig restored duration")
eq(digTile.upgrade,22,"dig restored upgrade")
digTile.progress=0; digTile.resource=-1; digTile:SetImprovementType(14)
GameEvents.BuildFinished(0,20,0,14); pulse()
eq(digTile.imp,14,"native choice marker left alone")
digTile:SetImprovementType(-1); pulse()
eq(digTile.imp,8,"artifact restored improvement")
eq(digTile.resource,-1,"no resource recreated")
digTile:SetImprovementType(-1); pulse()
eq(digTile.imp,-1,"no stale automatic resurrection")

-- AI choice occurs before BuildFinished.
local sync=mkplot(21,1,10,3); local aiarch=mkunit(Players[1],2,sync)
GameEvents.CanStartMission(1,aiarch.id,MissionTypes.MISSION_BUILD)
sync:SetImprovementType(-1); sync.resource=-1
GameEvents.BuildFinished(1,21,0,14)
eq(sync.imp,10,"AI synchronous culture restores improvement")
local landmark=mkplot(22,0,9,2); local hu=mkunit(Players[0],2,landmark)
GameEvents.CanStartMission(0,hu.id,MissionTypes.MISSION_BUILD)
landmark.resource=-1; landmark:SetImprovementType(14)
GameEvents.BuildFinished(0,22,0,14)
landmark:SetImprovementType(13); pulse()
eq(landmark.imp,13,"landmark intentionally replaces")

-- A previously snapped improvement cannot be duplicated by packing.
local conflict=mkplot(23,0,10,2); local ar=mkunit(Players[0],2,conflict)
ar:Kill()
local cw=mkunit(Players[0],1,conflict); cw.rate=200; selected=cw; pulse()
Controls.PackButton.click()
eq(conflict.imp,-1,"conflict packed")
local digger=mkunit(Players[0],2,conflict)
GameEvents.CanStartMission(0,digger.id,MissionTypes.MISSION_BUILD)
conflict.resource=-1
GameEvents.BuildFinished(0,23,0,14); pulse()
eq(conflict.imp,-1,"archaeology did not duplicate packed improvement")

print("Mock game adapter integration: "..count.." assertions passed")
