local Packing=dofile("mods/preserve-and-relocate/Lua/PRPacking.lua")
local Route=dofile("mods/preserve-and-relocate/Lua/PRRoute.lua")
local n=0
local function eq(a,b,name) n=n+1; assert(a==b,name..": expected "..tostring(b)..", got "..tostring(a)) end
local turn,completed,saved,failed=1,0,"",false
local state={action={kind="pack"},x=2,y=3,improvement=7,required=600,rate=100,canWork=true}
local api={state=function() return state end,turn=function() return turn end,
    save=function(s) saved=s end,finishMoves=function() end,
    complete=function() if failed then return false end; completed=completed+1; return true end}
local machine=Packing.new(api)
eq(machine:start(1,2),"working","start")
eq(machine:get(1,2).work,100,"normal work")
eq(machine:step(machine:get(1,2)),"waiting","once per turn")
eq(machine:get(1,2).work,100,"no double progress")
turn=2; state.rate=250
eq(machine:step(machine:get(1,2)),"working","Advancing Worker rate")
eq(machine:get(1,2).work,350,"advanced rate used")
machine=Packing.new(api,Packing.decode(saved))
eq(machine:get(1,2).last,2,"turn saved")
eq(machine:get(1,2).work,350,"progress saved")
turn=3
eq(machine:step(machine:get(1,2)),"completed","complete exactly at threshold")
eq(machine:get(1,2),nil,"completed job removed")
eq(completed,1,"one reward")
eq(saved,"","saved removal")
state.rate=100; turn=4; state.canWork=false
eq(machine:start(1,2),"invalid","no moves")
state.canWork=true
eq(machine:start(1,2),"working","new job")
state.x=9; turn=5
eq(machine:step(machine:get(1,2)),"cancelled","moving cancels")
eq(completed,1,"no reward when moved")
state.x=2; state.action=nil
eq(machine:start(1,2),"invalid","no revealed eligibility")
state.action={kind="pack"}; state.required=100; failed=true
eq(machine:start(1,2),"working","failed spawn retains job")
eq(completed,1,"no failed-spawn reward")
failed=false; turn=6
eq(machine:step(machine:get(1,2)),"completed","retry completion")
eq(completed,2,"one successful reward")
turn=7; state.required=500
machine:start(1,2); state.improvement=8
machine:prune()
eq(machine:get(1,2),nil,"changed improvement cancels")
eq(Packing.encode(Packing.decode("garbage")),"","ignore invalid persisted record")

local graph={a={"b","c"},b={"a","d"},c={"a","e"},d={"b"},e={"c","f"},f={"e"}}
local function neighbors(k) return graph[k] or {} end
local function choose(targets)
    return Route.find("a",neighbors,function(k) return targets[k] end,20)
end
eq(choose({b=2,f=1}).node,"f","unimproved prioritised despite longer path")
eq(choose({b=2,f=1}).first,"c","first route step")
eq(choose({d=1,f=1}).node,"d","shortest priority one")
eq(choose({d=2,f=2}).node,"d","shortest fallback")
eq(choose({z=1}),nil,"unreachable target")
eq(choose({a=1}).distance,0,"deploy in place")
eq(choose({a=2,b=1}).node,"b","prefer bare tile over current farm")
print("Packing and route state: "..n.." assertions passed")
