-- HitchRide 0.1.0 | VISE 0.6.0 / 1.0.2.1 | single-player
-- H or LS+Right: board / update route. J or LS+Down: stop.
-- K or LS+Up: cycle pace. Use the game's own exit control after stopping.
-- Set to false for English.
local russian = true
local ru = {
    ["Start on foot near a stopped car"]="Подойди пешком к стоящей машине",
    ["Move closer to a car"]="Подойди ближе к машине",
    ["Choose a stopped car"]="Нужна остановившаяся машина",
    ["Choose a civilian car with a driver"]="Нужна гражданская машина с водителем",
    ["Boarding as a passenger"]="Садимся на пассажирское место",
    ["No free passenger seat"]="Нет свободных мест",
    ["Wait for the car to stop"]="Дождись остановки",
    ["Invalid map marker"]="Проверь метку на карте",
    ["Free roam only"]="Доступно в свободном режиме",
    ["Player unavailable"]="Персонаж недоступен",
    ["Ride ended"]="Поездка завершена",
    ["Boarding cancelled"]="Посадка отменена",
    ["Use normal exit now"]="Выходи обычной кнопкой выхода",
    ["Still moving / retry stop"]="Ещё едем. Повтори остановку",
    ["Action failed / see vise.log"]="Ошибка команды. Подробности в vise.log",
    Waypoint="К метке",Cruise="Прогулка",Passenger="Пассажир",Boarding="Посадка",
    Stopping="Тормозим",Stopped="Остановка",Relaxed="Спокойно",Normal="Обычно",Fast="Быстро",
}
local function tr(text)
    if russian then return ru[text] or text end
    return text
end
local input, native = vise.input, vise.native
local call = native.call
local zero = "0x0000000000000000"
local styles = {"Relaxed", "Normal", "Fast"}
local speeds = {8.0, 13.0, 19.0} -- metres per second
local drivingFlags = 0x104083
local ride, hint, expires, now, nextCheck = nil, "", 0, 0, 0
local previous = {}
local function message(text)
    hint, expires = text, now + 3.5
    vise.log("[HitchRide] " .. text)
end
local function reset(text)
    ride = nil
    message(text)
end
local function pressed(key, arrow)
    local held = input.is_down(key) or (input.pad_is_down("LS") and input.pad_is_down(arrow))
    local edge = held and not previous[key]
    previous[key] = held
    return edge
end
local function alive(h)
    return native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
        and not call("ENTITY::IS_ENTITY_DEAD", "h->b", h)
end
local function seat(car, index)
    return call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, index)
end
local function protected(h)
    return call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
end
local function pos(h)
    return call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
end
local function speed(car)
    return call("ENTITY::GET_ENTITY_SPEED", "h->f32", car)
end
local function distance2(x,y,z,a,b,c)
    return (x-a)^2 + (y-b)^2 + (z-c)^2
end
local function allowed(car, driver)
    return alive(car) and alive(driver) and seat(car,-1) == driver
        and not protected(car) and not protected(driver)
        and not call("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE","h->b",car)
        and not call("PED::IS_PED_A_PLAYER","h->b",driver)
end
local function board(ped)
    if call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,true,false,false) then
        return message("Start on foot near a stopped car")
    end
    local x,y,z = pos(ped)
    local car = call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",x,y,z,5.5,zero,71)
    if not alive(car) or distance2(x,y,z,pos(car)) > 5.5^2 then
        return message("Move closer to a car")
    end
    local model = call("ENTITY::GET_ENTITY_MODEL","h->u64",car)
    if not call("VEHICLE::IS_THIS_MODEL_A_CAR","u64->b",model) or speed(car) > 1.0 then
        return message("Choose a stopped car")
    end
    local driver = seat(car,-1)
    if not allowed(car,driver) then return message("Choose a civilian car with a driver") end
    local count = call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",car)
    for i=0, math.min(3,count)-1 do
        if call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",car,i)
            and not native.handle_valid(seat(car,i)) then
            call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32->",ped,car,8000,i,1.0,0)
            ride = {ped=ped,car=car,driver=driver,index=i,style=2,state="Boarding",deadline=now+9}
            return message("Boarding as a passenger")
        end
    end
    return message("No free passenger seat")
end
local function stop(r)
    call("VEHICLE::BRING_VEHICLE_TO_HALT","h,f32,i32,b,b->",r.car,6.0,10000,false,false)
    r.state, r.target, r.deadline = "Stopping", nil, now+12
    message("Wait for the car to stop")
end
local function drive(r)
    r.distance = nil
    local pace = speeds[r.style]
    if call("MAP::IS_WAYPOINT_ACTIVE","->b") then
        local x,y,z = call("MAP::_GET_WAYPOINT_COORDS","->v3")
        if not (math.abs(x)<100000 and math.abs(y)<100000 and math.abs(z)<10000)
            or (x==0 and y==0 and z==0) then return message("Invalid map marker") end
        -- Keep both legacy slots so driving flags and arrival radius line up.
        call("TASK::TASK_VEHICLE_DRIVE_TO_COORD","h,h,v3,f32,i32,u64,i32,f32,f32->",
            r.driver,r.car,x,y,z,pace,0,zero,drivingFlags,7.0,1.0)
        r.state, r.target = "Waypoint", {x,y,z}
    else
        call("TASK::TASK_VEHICLE_DRIVE_WANDER","h,h,f32,i32,b->",r.driver,r.car,pace,drivingFlags,false)
        r.state, r.target = "Cruise", nil
    end
    return message(tr(r.state) .. " / " .. tr(styles[r.style]))
end
local function tick(dt)
    now += math.max(0,dt)
    if pressed("F7","DPAD_LEFT") then
        russian = not russian
        message(russian and "HitchRide / Русский" or "HitchRide / English")
    end
    local go = pressed("H","DPAD_RIGHT")
    local brake = pressed("J","DPAD_DOWN")
    local cycle = pressed("K","DPAD_UP")
    if not ride and not go then return end
    if now < nextCheck and not (go or brake or cycle) then return end
    nextCheck = now + 0.2
    if vise.story.is_mission_active() ~= false then return reset("Free roam only") end
    local ped = call("PLAYER::PLAYER_PED_ID","->h")
    if not alive(ped) then return reset("Player unavailable") end
    local r = ride
    if not r then return board(ped) end
    if r.ped ~= ped or not allowed(r.car,r.driver) then return reset("Ride ended") end
    local occupant = seat(r.car,r.index)
    if r.state=="Boarding" then
        if now>=r.deadline then return reset("Boarding cancelled") end
        if occupant==ped then
            r.state="Passenger"
            if brake then return stop(r) end
            return drive(r)
        end
        if native.handle_valid(occupant) then return reset("Boarding cancelled") end
        return
    end
    if occupant~=ped then return reset("Ride ended") end
    if brake then return stop(r) end
    if r.state=="Stopping" then
        if speed(r.car)<0.5 then
            r.state="Stopped"
            message("Use normal exit now")
        elseif now>r.deadline then
            r.state="Passenger"
            message("Still moving / retry stop")
        end
        return
    end
    if r.state=="Stopped" and now<r.deadline then return end
    if r.state=="Stopped" then r.state="Passenger" end
    if cycle then
        r.style = r.style%3+1
        call("TASK::SET_DRIVE_TASK_CRUISE_SPEED","h,f32->",r.driver,speeds[r.style])
        message(styles[r.style])
    end
    if go then return drive(r) end
    if r.target then
        local x,y,z = pos(r.car)
        r.distance = math.sqrt(distance2(x,y,z,r.target[1],r.target[2],r.target[3]))
        if r.distance<12 then return stop(r) end
    end
    return
end
vise.on_tick(function(dt)
    local ok, err = pcall(tick,dt)
    if not ok then
        ride=nil
        hint,expires="Action failed / see vise.log",now+4
        vise.log("[HitchRide] ERROR " .. tostring(err))
    end
end)
if vise.ui.available() then
    vise.ui.on_hud(function()
        if not ride and now>=expires then return end
        local r=ride
        local line=tr(hint)
        if r and now>=expires then
            local dist = r.target and r.distance and (" / "..math.floor(r.distance).." m") or ""
            line=tr(r.state).." / "..tr(styles[r.style])..dist
        end
        local ui=vise.ui
        ui.draw_rect(24,68,490,r and 84 or 56,11,16,32,224,8)
        ui.draw_rect(24,76,4,39,255,92,147,255,2)
        ui.draw_text(40,75,"HITCHRIDE",65,235,217,255)
        ui.draw_text(40,97,line,255,255,255,255)
        if r then ui.draw_text(40,123,russian and "H Маршрут   J Стоп   K Темп   |   L3 + вправо / вниз / вверх" or "H Route   J Stop   K Pace   |   L3 + Right / Down / Up",202,211,233,255) end
    end)
end
vise.log("[HitchRide] 0.1.0 loaded / H or LS + D-pad Right")





