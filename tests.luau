local function install(vise: any)
-- INSERT SCRIPT
end
local callback,hud,world,keys,ops,errors,logs
local function native(name,sig,...)
    local a={...}
    local n=string.split(name,"::")[2]
    local args=string.split(sig,"->")[1]
    local count=0
    for arg in args:gmatch("[^,]+") do count+=if arg=="v3" then 3 else 1 end
    assert(count==select("#",...),n)
    if n=="PLAYER_PED_ID" then return "me"
    elseif n=="DOES_ENTITY_EXIST" then return not world.missing
    elseif n=="IS_ENTITY_DEAD" then return world.dead
    elseif n=="IS_PED_IN_ANY_VEHICLE" then return world.inside
    elseif n=="GET_ENTITY_COORDS" then return world.x,0,0
    elseif n=="GET_CLOSEST_VEHICLE" then return world.car
    elseif n=="GET_ENTITY_MODEL" then return "0x01"
    elseif n=="IS_THIS_MODEL_A_CAR" then return true
    elseif n=="GET_ENTITY_SPEED" then return world.speed
    elseif n=="GET_PED_IN_VEHICLE_SEAT" then
        if a[2]==-1 then return world.driver end
        return world.seats[a[2]]
    elseif n=="IS_ENTITY_A_MISSION_ENTITY" then return world.protected
    elseif n=="_IS_LAW_ENFORCEMENT_VEHICLE" then return world.police
    elseif n=="IS_PED_A_PLAYER" then return false
    elseif n=="GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS" then return 3
    elseif n=="IS_VEHICLE_SEAT_FREE" then return not world.seats[a[2]]
    elseif n=="IS_WAYPOINT_ACTIVE" then return world.marker
    elseif n=="_GET_WAYPOINT_COORDS" then return world.dest,0,0
    elseif name:find("^TASK::") or n=="BRING_VEHICLE_TO_HALT" then
        table.insert(ops,{n,a})
        return
    else error(name) end
end
local function log(s)
    table.insert(logs,s)
    if s:find("^%[HitchRide%] ERROR") then table.insert(errors,s) end
end
local function held(k) return keys[k] end
local function noop() end
local function init()
    world={car="car",driver="npc",speed=0,x=0,seats={},marker=true,dest=100,mission=false}
    keys,ops,errors,logs={},{},{},{}
    install({log=log,on_tick=function(f) callback=f end,
        input={is_down=held,pad_is_down=held},
        story={is_mission_active=function() return world.mission end},
        ui={available=function()return true end,on_hud=function(f) hud=f end,draw_rect=noop,draw_text=noop},
        native={call=native,handle_valid=function(h) return h~=nil end}})
end
local function step(k,dt)
    keys=k or {}
    callback(dt or 0.25)
    hud()
    assert(#errors==0,errors[1] or "")
end
local function board()
    step({H=true})
    assert(ops[1][1]=="TASK_ENTER_VEHICLE" and ops[1][2][4]==0)
end
local function ride()
    board()
    world.seats[0]="me"
    step()
    assert(ops[2][1]=="TASK_VEHICLE_DRIVE_TO_COORD" and ops[2][2][3]==100)
end
local total=0
local function test(name,fn)
    init()
    fn()
    total+=1
    print("ok",name)
end
for _,k in {"mission","protected","dead","missing","police","inside"} do
    test(k,function() world[k]=true
    step({H=true})
    assert(#ops==0) end)
end
test("unknown mission",function()
    world.mission=nil
    step({H=true})
    assert(#ops==0) end)
test("moving",function()
    world.speed=5
    step({H=true})
    assert(#ops==0) end)
test("empty",function()
    world.driver=nil
    step({H=true})
    assert(#ops==0) end)
test("full",function()
    world.seats={[0]="a","b","c"}
    step({H=true})
    assert(#ops==0) end)
test("rear",function()
    world.seats[0]="a"
    step({H=true})
    assert(ops[1][2][4]==1) end)
test("hold",function()
    board()
    for i=1,60 do
    step({H=true}) end
    assert(#ops==1) end)
test("timeout",function()
    board()
    step(nil,10)
    world.seats[0]="me"
    step()
    assert(#ops==1) end)
test("driver gone",function()
    board()
    world.driver="other"
    world.seats[0]="me"
    step()
    assert(#ops==1) end)
test("marker",function()
    ride()
    step(nil,5)
    assert(#ops==2) end)
test("no marker",function()
    board()
    world.marker=false
    world.seats[0]="me"
    step()
    assert(ops[2][1]=="TASK_VEHICLE_DRIVE_WANDER") end)
test("bad marker",function()
    board()
    world.dest=0
    world.seats[0]="me"
    step()
    assert(#ops==1) end)
test("arrival",function()
    ride()
    world.x=96
    step()
    step()
    assert(#ops==3 and ops[3][1]=="BRING_VEHICLE_TO_HALT") end)
test("exit",function()
    ride()
    world.seats[0]=nil
    step({J=true})
    assert(#ops==2) end)
test("mission starts",function()
    ride()
    world.mission=true
    step({H=true})
    assert(#ops==2) end)
test("pad",function()
    step({LS=true,DPAD_RIGHT=true})
    world.seats[0]="me"
    step()
    step({LS=true,DPAD_UP=true})
    step({LS=true,DPAD_DOWN=true})
    assert(ops[3][1]=="SET_DRIVE_TASK_CRUISE_SPEED" and ops[4][1]=="BRING_VEHICLE_TO_HALT") end)
test("reroute",function()
    ride()
    world.dest=200
    step({H=true})
    assert(ops[3][2][3]==200) end)
test("late seat",function()
    board()
    world.seats[0]="me"
    step(nil,10)
    assert(#ops==1)
end)
test("vehicle removed",function()
    ride()
    world.missing=true
    step({K=true})
    assert(#ops==2)
end)
test("languages",function()
    step({F7=true})
    assert(logs[#logs]:find("English"))
    step()
    step({LS=true,DPAD_LEFT=true})
    assert(logs[#logs]:find("Русский"))
    assert(#ops==0)
end)
print(total,"passed")




