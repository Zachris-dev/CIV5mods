local State=dofile("mods/less-destructive-archaeology/Lua/LADigState.lua")
local n=0
local function eq(a,b,label) n=n+1; assert(a==b,label..": expected "..tostring(b)..", got "..tostring(a)) end
local function state(overrides)
    local p={site=true,city=false,improvement=8,dig=false,progress=0,pillaged=true,duration=15,upgrade=22}
    for k,v in pairs(overrides or {}) do p[k]=v end
    return p
end
local armed=State.snapshot(state(),4)
eq(armed.stage,"armed","snapshot before dig")
eq(armed.improvement,8,"remember existing improvement")
eq(armed.pillaged,true,"remember pillage")
eq(armed.duration,15,"remember duration")
eq(State.snapshot(state{site=false},4),nil,"not an archaeological site")
eq(State.snapshot(state{improvement=-1},4),nil,"no improvement to preserve")
eq(State.snapshot(state{city=true},4),nil,"no city")
eq(State.observe(armed,state{improvement=-1,progress=0}),"forget","unproved removal")
eq(State.observe(armed,state{improvement=-1,progress=100}),"restore-active","native dig start")
armed.stage="active"
eq(State.observe(armed,state{improvement=-1,progress=100}),"forget","do not undo intentional later removal")
eq(State.observe(armed,state{improvement=99,progress=100}),"forget","no overwrite of newer improvement")
eq(State.completed(armed,state{improvement=-1,site=false}),"restore-forget","AI artifact/culture synchronous")
eq(State.completed(armed,state{improvement=99,site=false}),"forget","AI landmark")
eq(State.completed(armed,state{improvement=200,dig=true,site=false}),"pending","human choice marker")
armed.stage="pending"
eq(State.observe(armed,state{improvement=200,dig=true,site=false}),"keep","do not interfere with choice")
eq(State.observe(armed,state{improvement=-1,site=false}),"restore-forget","human artifact/culture")
eq(State.observe(armed,state{improvement=99,site=false}),"forget","human landmark")
eq(State.observe(armed,state{city=true,site=false,improvement=-1}),"forget","no restoration into city")
local decoded=State.decode(State.encode({[42]=armed}))
eq(decoded[42].stage,"pending","pending survives save")
eq(decoded[42].team,4,"revealed team survives save")
eq(decoded[42].pillaged,true,"pillage survives save")
eq(decoded[42].upgrade,22,"upgrade survives save")
print("Archaeology lifecycle: "..n.." assertions passed")
