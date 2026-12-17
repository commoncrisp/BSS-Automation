-- Only run in the configured multiplayer test place.
local TEST_PLACE_ID = 1537690962
local USE_TWEEN_FLIGHT = true -- Set false to restore walking and pathfinding.
local FLIGHT_SPEED = 32 -- studs per second
local WALK_SPEED_MULTIPLIER = 2 -- 1 = normal speed, 2 = double
if game.PlaceId ~= TEST_PLACE_ID then
    warn(("HiveStart stopped. Expected place %d, got %d."):format(TEST_PLACE_ID, game.PlaceId))
    return
end
local player = game:GetService("Players").LocalPlayer
local rs = game:GetService("ReplicatedStorage")
local paths = game:GetService("PathfindingService")
local playerGui = player:WaitForChild("PlayerGui")
if playerGui:FindFirstChild("HiveStart") then return end
local gui = Instance.new("ScreenGui")
gui.Name = "HiveStart"
gui.ResetOnSpawn = false

gui.Parent=playerGui
local stopped,moving=false,nil
local rgb = Color3.fromRGB
local gold, ink, muted = rgb(255,199,83),rgb(242,245,250),rgb(166,181,201)
local slate, dark = rgb(40,50,67),rgb(20,26,38)
local function widget(parent,kind,x,y,w,h,bg,caption,size,color)
    local v=Instance.new(kind)
    v.Position=UDim2.fromOffset(x,y)
    v.Size=UDim2.fromOffset(w,h)
    v.BorderSizePixel=0
    if bg then
        v.BackgroundColor3=bg
        Instance.new("UICorner",v).CornerRadius=UDim.new(0,8)
    else v.BackgroundTransparency=1 end
    if caption then
        v.Font=kind=="TextButton" and Enum.Font.GothamMedium or Enum.Font.Gotham
        v.TextSize=size or 13
        v.TextColor3=color or ink
        v.Text=caption
        if kind=="TextLabel" then v.TextXAlignment=Enum.TextXAlignment.Left end
    end
    v.Parent=parent
    return v
end
local panel=widget(gui,"Frame",-354,16,338,328,dark)
panel.Position=UDim2.new(1,-354,0,16)
local scale=Instance.new("UIScale",panel)
local function resize()
    local k=math.min(1,gui.AbsoluteSize.X/366,gui.AbsoluteSize.Y/360)
    scale.Scale=math.max(0.1,k)
    panel.Position=UDim2.new(1,-346*scale.Scale,0,8)
end
resize()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local header=widget(panel,"TextLabel",16,10,180,28,nil,"Hive Start",18,gold)
header.Font=Enum.Font.GothamBold
local stop=widget(panel,"TextButton",263,9,61,29,rgb(77,42,51),"Stop",13,rgb(255,181,180))
local toggle=widget(panel,"TextButton",206,9,50,29,slate,"Hide")
local body=widget(panel,"Frame",0,44,338,284)
toggle.Activated:Connect(function()
    body.Visible=not body.Visible
    panel.Size=UDim2.fromOffset(338,body.Visible and 328 or 46)
    toggle.Text=body.Visible and "Hide" or "Show"
end)
local metrics={}
for i,name in ipairs({"HONEY","POLLEN","BASIC EGGS"}) do
    local x=15+(i-1)*106
    widget(body,"TextLabel",x,3,102,16,nil,name,11,muted)
    metrics[i]=widget(body,"TextLabel",x,19,104,23,nil,"—",14)
    metrics[i].Font=Enum.Font.GothamBold
    metrics[i].TextTruncate=Enum.TextTruncate.AtEnd
end
local track=widget(body,"Frame",15,46,308,5,slate)
local fill=widget(track,"Frame",0,0,0,5,gold)
local action=widget(body,"TextLabel",15,56,308,38,nil,"Reading profile",13,rgb(129,226,192))
action.TextWrapped=true
local scroll=widget(body,"ScrollingFrame",15,137,308,136)
scroll.CanvasSize=UDim2.new()
scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
scroll.ScrollBarThickness=3
local label=widget(scroll,"TextLabel",0,0,299,0,nil,"",13)
label.AutomaticSize=Enum.AutomaticSize.Y
label.TextWrapped=true
label.LineHeight=1.22
label.TextYAlignment=Enum.TextYAlignment.Top
local currentTab,tabs="Overview",{}
for i,name in ipairs({"Overview","Quests","Map","Log"}) do
    local b=widget(body,"TextButton",15+(i-1)*78,98,74,29,slate,name,12)
    tabs[name]=b
    b.Activated:Connect(function()
        tabs[currentTab].BackgroundColor3=slate
        currentTab=name
        b.BackgroundColor3=rgb(42,101,91)
        scroll.CanvasPosition=Vector2.zero
    end)
end
tabs.Overview.BackgroundColor3=rgb(42,101,91)
local log={}
local function note(msg)
    if log[1]~=msg then table.insert(log,1,msg) end
    if #log>18 then table.remove(log) end
end
local originalSpeed, appliedSpeed
local heldCollector
local function releaseCollector()
    local tool=heldCollector
    heldCollector=nil
    if tool and tool.Parent then tool:Deactivate() end
end
local activeFlight
local function stopFlight()
    local flight=activeFlight
    if not flight then return end
    activeFlight=nil
    flight.tween:Cancel()
    flight.tween:Destroy()
    if flight.root.Parent then flight.root.Anchored=flight.anchored end
end
local function endWalk()
    stopFlight()
    releaseCollector()
    local human=moving
    moving=nil
    if human and human.Parent then
        if human.WalkSpeed==appliedSpeed then human.WalkSpeed=originalSpeed end
        human:Move(Vector3.zero)
    end
end
stop.Activated:Connect(function()
    stopped = true
    endWalk()
    gui:Destroy()
end)

local cache
local function number(path, alias)
    if cache then
        local ok, result = pcall(function() return cache:Get(path) end)
        if ok and type(result) == "number" then return result end
    end
    local name = alias or path[#path]
    for _, source in ipairs({player, player:FindFirstChild("CoreStats") or player, player:FindFirstChild("leaderstats")}) do
        local attr = source:GetAttribute(name)
        if type(attr) == "number" then return attr end
        local v = source:FindFirstChild(name)
        if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return v.Value end
    end
end

local BEE_NAMES = {"Basic", "Bomber", "Brave", "Bumble", "Cool", "Hasty", "Looker", "Rad", "Rascal", "Stubborn", "Bubble", "Bucko", "Commander", "Demo", "Exhausted", "Fire", "Frosty", "Honey", "Rage", "Riley", "Shocked", "Baby", "Carpenter", "Demon", "Diamond", "Lion", "Music", "Ninja", "Shy", "Buoyant", "Fuzzy", "Precise", "Spicy", "Tadpole", "Vector", "Cobalt", "Crimson", "Digital", "Festive", "Gummy", "Photon", "Puppy", "Tabby", "Vicious", "Windy"}
local COLLECTOR_TIERS = {"Scooper", "Rake", "Clippers", "Magnet", "Vacuum", "Super-Scooper", "Pulsar", "Electro-Magnet", "Scissors", "Honey Dipper", "Bubble Wand", "Scythe", "Sticker-Seeker", "Golden Rake", "Spark Staff", "Porcelain Dipper", "Petal Wand", "Tide Popper", "Dark Scythe", "Gummyballer"}
local BACKPACK_TIERS = {"Pouch", "Jar", "Backpack", "Canister", "Mega-Jug", "Compressor", "Elite Barrel", "Port-O-Hive", "Blue Port-O-Hive", "Red Port-O-Hive", "Porcelain Port-O-Hive", "Coconut Canister"}

local function findOwnedHive()
    local hives = workspace:FindFirstChild("Honeycombs")
    if not hives then return nil end
    for _, hive in ipairs(hives:GetChildren()) do
        local owner = hive:FindFirstChild("Owner")
        if owner and (owner.Value == player or tostring(owner.Value) == player.Name) then
            return hive
        end
    end
end


local function read(key)
    if not cache then return nil end
    local ok,v=pcall(function() return cache:Get(key and {key} or {}) end)
    if ok then return v end
    return nil
end
local function eggs()
    local n=number({"Eggs","Basic"},"BasicEggs")
    if n~=nil then return n end
    local bag=read("Eggs")
    if type(bag)=="table" and read("Honey")~=nil then return bag.Basic or 0 end
end
local function fieldValue(obj,key)
    local child=obj:FindFirstChild(key)
    if child and child:IsA("ValueBase") then return child.Value end
    return obj:GetAttribute(key)
end
local function scanHive()
    local hive=findOwnedHive()
    if not hive then return end
    local folder=hive:FindFirstChild("Cells") or hive:FindFirstChild("Slots") or hive
    local result={name=hive.Name,total=0,empty=0,cells={},bees={},unknown=0}
    for _,cell in ipairs(folder:GetChildren()) do
        local x,y=cell.Name:match("^C(%d+),%s*(%d+)$")
        if x then
            local kind=fieldValue(cell,"CellType") or fieldValue(cell,"BeeType") or fieldValue(cell,"Type")
            local entry={slot=cell.Name,x=tonumber(x),y=tonumber(y),gifted=fieldValue(cell,"Gifted")==true or fieldValue(cell,"IsGifted")==true}
            local function inspect(value)
                if type(value)~="string" then return end
                if value:lower():find("gifted",1,true) then entry.gifted=true end
                for _,bee in ipairs(BEE_NAMES) do
                    if value:find(bee,1,true) then entry.bee=bee break end
                end
            end
            inspect(kind)
            for _,v in ipairs(cell:GetDescendants()) do
                if v:IsA("StringValue") and not entry.bee then inspect(v.Value) end
                if v:GetAttribute("Gifted")==true or v:GetAttribute("IsGifted")==true
                    or (v:IsA("BoolValue") and v.Name:lower():find("gifted") and v.Value) then entry.gifted=true end
            end
            result.total=result.total+1
            table.insert(result.cells,entry)
            if entry.bee then table.insert(result.bees,entry)
            elseif (kind=="Empty" or kind=="None" or kind=="" or (kind==nil and fieldValue(cell,"Empty")==true))
                and not fieldValue(cell,"Locked") and not fieldValue(cell,"Occupied") then
                result.empty=result.empty+1
                if not result.free or entry.y<result.free.y or (entry.y==result.free.y and entry.x<result.free.x) then result.free=entry end
            else result.unknown=result.unknown+1 end
        end
    end
    return result
end
local function count(h)
    local n=number({"BeeCount"}) or number({"TotalBees"})
    if h and h.total>0 and (h.unknown==0 or #h.bees>0) then return math.max(n or 0,#h.bees) end
    return n
end
local function inventoryText()
    local function item(key, alias)
        local value = key=="Basic" and eggs() or number({"Eggs", key}, alias)
        if key~="Basic" and value==nil and type(read("Eggs"))=="table" then value=0 end
        return value == nil and "?" or tostring(value)
    end
    return "Inventory: Basic " .. item("Basic", "BasicEggs")
        .. " | Silver " .. item("Silver")
        .. " | Tickets " .. item("Ticket")
        .. " | Royal Jelly " .. item("RoyalJelly")
end

local function tierSet(list)
    local set = {}
    for index, name in ipairs(list) do set[name] = index end
    return set
end

local COLLECTOR_SET = tierSet(COLLECTOR_TIERS)
local BACKPACK_SET = tierSet(BACKPACK_TIERS)

local function equippedItem(set)
    local character = player.Character
    local current=read(set==BACKPACK_SET and "EquippedBackpack" or "EquippedCollector")
    if set[current] then return current end
    if character then
        for _, item in ipairs(character:GetChildren()) do
            if set[item.Name] then return item.Name end
        end
    end
end

local function ownedItem(cacheKey, set)
    if not cache then return nil end
    local ok, items = pcall(function() return cache:Get({cacheKey}) end)
    if not ok or type(items) ~= "table" then return nil end
    local best, bestTier = nil, 0
    for key, value in pairs(items) do
        local candidate = type(value) == "string" and value or (value == true and type(key) == "string" and key)
        local tier = candidate and set[candidate]
        if tier and tier > bestTier then best, bestTier = candidate, tier end
    end
    return best
end

local function equipmentText()
    local equippedCollector = equippedItem(COLLECTOR_SET)
    local ownedCollector = ownedItem("Collectors", COLLECTOR_SET)
    local equippedBackpack = equippedItem(BACKPACK_SET)
    local ownedBackpack = ownedItem("Backpacks", BACKPACK_SET)
    local collector = equippedCollector or (ownedCollector and (ownedCollector .. " owned")) or "?"
    local backpack = equippedBackpack or (ownedBackpack and (ownedBackpack .. " owned")) or "?"
    return "Gear: collector " .. collector .. " | backpack " .. backpack
end

local function hiveText(hive)
    if not hive then return "Hive: no owned hive detected" end
    local occupied, emptySlots = {}, {}
    for _, cell in ipairs(hive.cells) do
        if cell.bee and #occupied < 5 then
            table.insert(occupied, cell.slot .. ":" .. cell.bee .. (cell.gifted and "★" or ""))
        elseif hive.free==cell and #emptySlots < 3 then
            table.insert(emptySlots, cell.slot)
        end
    end
    local cells = #occupied > 0 and table.concat(occupied, ", ") or "none"
    local empty = #emptySlots > 0 and " (e.g. " .. table.concat(emptySlots, ", ") .. ")" or ""
    return string.format("Hive: %d bees, %d/%d cells; %d empty%s | %s", #hive.bees, #hive.bees, hive.total, hive.empty, empty, cells)
end


local function capacity()
    local n=number({"Capacity"}) or number({"PollenCapacity"}) or number({"MaxPollen"}) or number({"Totals","Capacity"})
    if n and n>0 then return n end
    local bag=equippedItem(BACKPACK_SET)
    if bag=="Pouch" then return 200 elseif bag=="Jar" then return 750 end
end

local chain={"Sunflower Start","Dandelion Deed","Pollen Fetcher","Red Request","Into The Blue","Variety Fetcher"}
local indexOf=tierSet(chain)
local fields={{"Sunflower Field"},{"Dandelion Field"},{"Sunflower Field"},{"Mushroom Field"},{"Blue Flower Field"},{"Mushroom Field","Blue Flower Field","Clover Field"}}
local questDefinitions
local function quests()
    local profile=read()
    if type(profile)~="table" or not profile.Quests then
        local ok,v=pcall(function() return cache:Get() end)
        profile=ok and v or nil
    end
    local q=profile and profile.Quests or read("Quests")
    if type(q)~="table" or type(q.Active)~="table" then return "Waiting for active quests" end
    local cards,selected={},nil
    for key,item in pairs(q.Active) do
        local name=type(item)=="table" and item.Name or type(item)=="string" and item or key
        local def,progress
        pcall(function() def=questDefinitions:Get(name) end)
        pcall(function() progress=questDefinitions:Progress(name,profile) end)
        local display=def and def.DisplayName or name
        if type(display)=="function" then
            local ok,v=pcall(display,profile)
            display=ok and v or name
        end
        local id=indexOf[name] or indexOf[display]
        local tasks=def and def.Tasks
        if type(tasks)=="function" then
            local ok,v=pcall(tasks,profile)
            tasks=ok and v or nil
        end
        if type(tasks)~="table" then tasks={} end
        local card={tostring(display)}
        local state={id=id,name=name,done=#tasks>0,known=#tasks>0}
        for i,t in ipairs(tasks) do
            local p=type(progress)=="table" and progress[i]
            local ratio=type(p)=="table" and p[1] or p
            local now,goal
            if type(p)=="table" then now,goal=p[2],p[3] end
            local done=type(ratio)=="number" and ratio>=1
            if type(now)=="number" and type(goal)=="number" and goal>0 then done=now>=goal
            elseif type(ratio)~="number" then state.known=false end
            local desc=t.Description
            if not desc or t.OverrideDesc then pcall(function() desc=questDefinitions.GetTaskDescription(profile,t) end) end
            if type(desc)=="function" then local ok,v=pcall(desc,profile) desc=ok and v or nil end
            local zone=t.Zone or t.Field
            local detail=tostring(desc or zone or t.Type or "Objective")
            table.insert(card,(done and "✓ " or "• ")..detail..(now and goal and ("  "..now.."/"..goal) or ""))
            if not done then
                state.done=false
                if id and not state.field then
                    for _,f in ipairs(fields[id]) do
                        if zone==f or detail:lower():find((f:gsub(" Field$","")):lower(),1,true) then state.field=f break end
                    end
                    state.field=state.field or fields[id][i]
                end
            end
        end
        if #tasks==0 then table.insert(card,"Progress unavailable") end
        if state.done then table.insert(card,"Ready to return") end
        if id then selected=state table.insert(cards,1,table.concat(card,"\n"))
        else table.insert(cards,table.concat(card,"\n")) end
    end
    if not selected and type(q.Completed)=="table" then
        local nextId=1
        for k,v in pairs(q.Completed) do
            local n=type(v)=="table" and v.Name or type(v)=="string" and v or k
            if indexOf[n] and v~=false and v~=0 then nextId=math.max(nextId,indexOf[n]+1) end
        end
        if nextId<=#chain then selected={id=nextId,name=chain[nextId],start=true} end
    end
    return #cards>0 and table.concat(cards,"\n\n") or "No active quests",selected
end
local MAP_TARGETS = {{"Bear", "Black Bear"}, {"EggShop", "Basic Egg Shop"}, {"NoobShop", "Noob Shop"}, {"Sun", "Sunflower Field"}, {"Dan", "Dandelion Field"}, {"Mush", "Mushroom Field"}, {"Blue", "Blue Flower Field"}, {"Clover", "Clover Field"}}
local mapTextCache = "Map XZ: scanning"
local nextMapScan = 0

local function targetPosition(target)
    if target:IsA("BasePart") then return target.Position end
    if target:IsA("Attachment") then return target.WorldPosition end
    if target:IsA("Model") then
        local ok, position = pcall(function() return target:GetPivot().Position end)
        if ok then return position end
    end
    local part = target:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function mapText()
    if os.clock() < nextMapScan then return mapTextCache end
    local wanted = {}
    for _, entry in ipairs(MAP_TARGETS) do wanted[entry[2]:lower()] = entry[1] end
    local found = {}
    for _, object in ipairs(workspace:GetDescendants()) do
        local label = wanted[object.Name:lower()]
        if label and not found[label] then
            local position = targetPosition(object)
            if position then
                found[label] = string.format("%s %.1f,%.1f", label, position.X, position.Z)
            end
        end
    end
    local rows = {}
    for _, entry in ipairs(MAP_TARGETS) do
        if found[entry[1]] then table.insert(rows, found[entry[1]]) end
    end
    mapTextCache = #rows > 0 and "Map XZ: " .. table.concat(rows, "\n") or "Map XZ: targets not found"
    nextMapScan = os.clock() + 10
    return mapTextCache
end


local questActionStatus="Reading profile"
local finished=false
local function show(msg)
    if stopped then return end
    if msg then questActionStatus=msg end
    local honey,pollen,cap=number({"Honey"}),number({"Pollen"}),capacity()
    local h=scanHive()
    local n=count(h)
    local basic=eggs()
    if n and n>=5 then finished=true end
    header.Text="Hive Start   "..(n or "—").." / 5"
    metrics[1].Text=tostring(honey or "—")
    metrics[2].Text=(pollen or "—").." / "..(cap or "—")
    metrics[3].Text=tostring(basic or "—")
    fill.Size=UDim2.fromScale(math.clamp((n or 0)/5,0,1),1)
    action.Text=finished and "Five bees reached • automation stopped" or questActionStatus
    if currentTab=="Quests" then label.Text=quests()
    elseif currentTab=="Map" then label.Text=mapText()
    elseif currentTab=="Log" then label.Text=#log>0 and table.concat(log,"\n\n") or "No events yet"
    else
        label.Text=equipmentText().."\n"..inventoryText().."\n"..hiveText(h)
            ..(h and h.unknown>0 and ("\nUnverified cells: "..h.unknown) or "")
    end
    return honey~=nil or pollen~=nil or h~=nil
end
local function owner(hive)
    local v = hive:FindFirstChild("Owner")
    if not v or not v:IsA("ObjectValue") then return "unknown" end
    if v.Value == player then return "mine" end
    if v.Value == nil then return "free" end
    return "taken"
end


-- Platform centres from the project's fuzzy_alt and hive_adjuster tables.
local platformX = {-3, -42.1, -76.5, -114.5, -147.5, -185.5}
local function hiveId(h)
    local id = tonumber(h:GetAttribute("HiveId") or h.Name:match("(%d+)%s*$"))
    if id and platformX[id] then return id end
end

local function destination(h, id)
    local pad = h:FindFirstChild("ClaimPad", true)
    if pad and pad:IsA("BasePart") then return pad.Position end
    if pad and pad:IsA("Attachment") then return pad.WorldPosition end
    return Vector3.new(platformX[id], 5.9, 330.6)
end

-- Follow long straight segments continuously. Keep the navigation mesh's
-- corners and jump points, and replan from the current position on a stall.
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local function straight(points,i)
    local a,b,c=points[i-1],points[i],points[i+1]
    if not a or not c or b.Action~=Enum.PathWaypointAction.Walk or c.Action~=Enum.PathWaypointAction.Walk then return false end
    local u,v=b.Position-a.Position,c.Position-b.Position
    return u.Magnitude>0 and v.Magnitude>0 and u.Unit:Dot(v.Unit)>0.9998
end

-- Temporary test mode. Move the entire character directly to the target.
local function flyTo(root,human,goal,valid,near,tickCollector,name)
    if root.Anchored then return false,"character already anchored" end
    local distance=(goal-root.Position).Magnitude
    local duration=math.max(0.05,distance/FLIGHT_SPEED)
    local tween=game:GetService("TweenService"):Create(root,
        TweenInfo.new(duration,Enum.EasingStyle.Linear),
        {CFrame=CFrame.new(goal)*root.CFrame.Rotation})
    local flight={root=root,anchored=root.Anchored,tween=tween}
    activeFlight=flight
    human:Move(Vector3.zero)
    root.Anchored=true
    tween:Play()
    local deadline=os.clock()+duration+1
    while activeFlight==flight and valid() and root.Parent and os.clock()<deadline do
        if tween.PlaybackState~=Enum.PlaybackState.Playing then break end
        if name then questActionStatus=string.format("Flying to %s  •  %.0f studs",name,(goal-root.Position).Magnitude) end
        if tickCollector then tickCollector() end
        task.wait()
    end
    if activeFlight~=flight then return false,"cancelled" end
    local arrived=valid() and root.Parent and near()
    stopFlight()
    if not arrived then return false,"flight interrupted" end
    return true
end

local function walkTo(root,human,goal,valid,near,tickCollector,name)
    if not valid() then return false,"interrupted" end
    if near() then return true end
    if USE_TWEEN_FLIGHT then return flyTo(root,human,goal,valid,near,tickCollector,name) end
    if human.WalkSpeed<=0 then return false,"movement disabled" end
    if moving~=human then
        endWalk()
        moving=human
        originalSpeed=human.WalkSpeed
        appliedSpeed=originalSpeed*WALK_SPEED_MULTIPLIER
        human.WalkSpeed=appliedSpeed
    end
    local params=RaycastParams.new()
    params.FilterDescendantsInstances={human.Parent}
    params.RespectCanCollide=true
    local function follow(attempt)
        local index,blocked=1,false
        local path,connection
        local function route()
            local delta=goal-root.Position
            -- Short, level trips within the field need no path computation.
            if tickCollector and attempt==1 and math.abs(delta.Y)<3 and delta.Magnitude<24
                and not workspace:Blockcast(CFrame.new(root.Position),Vector3.new(3,4,3),delta,params) then
                return {{Position=goal,Action=Enum.PathWaypointAction.Walk}}
            end
            path=paths:CreatePath({AgentRadius=attempt==2 and 3 or 2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=8})
            path:ComputeAsync(root.Position,goal)
            if path.Status~=Enum.PathStatus.Success then return {} end
            connection=path.Blocked:Connect(function(i)
                if i>=index then blocked=true end
            end)
            return path:GetWaypoints()
        end
        local function traverse()
            local points=route()
            if #points==0 then return "no path" end
            for i,node in ipairs(points) do
                index=i
                if not valid() or near() then break end
                if blocked then return "blocked" end
                -- The first path waypoint is the start, not a destination.
                if (i>1 or #points==1) and not straight(points,i) then
                    local point=node.Position
                    local initial=flat(point-root.Position)
                    local final=i==#points
                    local function reached()
                        local left=flat(point-root.Position)
                        if math.abs(point.Y-root.Position.Y)>5 then return false end
                        if final then return near() end
                        return left.Magnitude<=2.3 or (left.Magnitude<=4 and left:Dot(initial)<=0)
                    end
                    if node.Action==Enum.PathWaypointAction.Jump then human.Jump=true end
                    if not reached() then
                        local best,last,issued=math.huge,os.clock(),os.clock()
                        human:MoveTo(point)
                        while valid() and not near() and not reached() do
                            if blocked then return "blocked" end
                            local d=(point-root.Position).Magnitude
                            local now=os.clock()
                            if d<best-0.35 then best,last=d,now end
                            if now-last>1.25 then return "stalled" end
                            if now-issued>6 then human:MoveTo(point) issued=now end
                            if name then questActionStatus=string.format("%s  •  %.0f studs",name,flat(goal-root.Position).Magnitude) end
                            if tickCollector then tickCollector() end
                            task.wait()
                        end
                    end
                end
            end
            return "route ended"
        end
        local ok,reason=pcall(traverse)
        if connection then connection:Disconnect() end
        if path then path:Destroy() end
        if not ok then error(reason) end
        return reason
    end
    local reason="interrupted"
    for attempt=1,3 do
        if not valid() or near() then break end
        reason=follow(attempt)
        if not valid() or near() then break end
        note("Route "..attempt.." • "..reason)
    end
    local arrived=valid() and near()
    -- Keep moving between successive field targets. A new MoveTo replaces
    -- the previous one without a stop or a speed reset at each flower.
    if not arrived or not tickCollector then endWalk() end
    if arrived then return true end
    if not valid() then return false,"interrupted" end
    task.wait(0.5)
    return false,reason
end

task.spawn(function()
        local module = rs:WaitForChild("ClientStatCache", 10)
        if module and module:IsA("ModuleScript") then
            local ok, result = pcall(function()
                local loaded = require(module)
                if loaded.WaitUntilLoad then loaded.WaitUntilLoad() end
                return loaded
            end)
            if ok then cache = result else note(tostring(result)) end
        else note("Missing ClientStatCache")
        end
    end)

task.spawn(function()
    local m=rs:WaitForChild("Quests",15)
    if m then
        local ok,v=pcall(require,m)
        if ok then questDefinitions=v else note(tostring(v)) end
    end
end)
local function run()
    local deadline = os.clock()+12
    local ready
    repeat
        task.wait(0.4)
        if stopped then return end
        ready = show("Reading progress before moving...")
    until (ready and os.clock() > deadline-10) or os.clock() >= deadline
    local hives = workspace:FindFirstChild("Honeycombs")
    if not hives then return show("Missing Workspace.Honeycombs. Check the hive folder name.") end
    local function owned()
        for _, h in ipairs(hives:GetChildren()) do
            if owner(h) == "mine" then return h end
        end
    end
    local existing = owned()
    if existing then return show("Already own "..existing.Name..". No action taken.") end
    if not ready then return show("No player stats found. Check the profile reader.") end
    local char = player.Character or player.CharacterAdded:Wait()
    local root = assert(char:WaitForChild("HumanoidRootPart", 8),"Missing root")
    local human = assert(char:WaitForChild("Humanoid", 8),"Missing humanoid")
    local events = rs:WaitForChild("Events", 5)
    local claim = events and events:WaitForChild("ClaimHive", 5)
    if not claim or not claim:IsA("RemoteEvent") then return show("Missing Events.ClaimHive RemoteEvent") end

    local function active()
        return not stopped and not finished and player.Character == char and human.Health > 0
    end
    local tried = {}
    for attempt = 1, 6 do
        if not active() then return end
        if owned() then return show("Hive already claimed") end
        local ids, duplicate = {}, {}
        for _, h in ipairs(hives:GetChildren()) do
            local id = hiveId(h)
            if id then
                if ids[id] then duplicate[id] = true end
                ids[id] = h
            end
        end
        local best, id, goal, distance = nil, nil, nil, math.huge
        for n = 1, 6 do
            local h = ids[n]
            if h and not duplicate[n] and not tried[n] and owner(h) == "free" then
                local pos = destination(h,n)
                local d = (root.Position-pos).Magnitude
                if d < distance then best,id,goal,distance = h,n,pos,d end
            end
        end
        if not best then
            return show("No reachable free hive. Check names ending in 1–6, Owner and platform positions.")
        end
        tried[id] = true
        local function valid()
            return active() and best.Parent == hives and hiveId(best) == id
                and owner(best) == "free" and not owned()
        end
        local function near()
            local d = root.Position - goal
            return math.abs(d.Y) <= 6 and Vector2.new(d.X,d.Z).Magnitude <= 4
        end
        show((USE_TWEEN_FLIGHT and "Flying to hive " or "Walking to hive ")..id.." ("..best.Name..")")
        if valid() and not near() then
            local reached, reason = walkTo(root, human, goal, valid, near)
            if not reached then return show("Could not reach hive " .. id .. ": " .. reason) end
        end
        if valid() and near() then
            show("At hive "..id..". Checking ownership...")
            if valid() and near() then
                claim:FireServer(id)
                for _ = 1, 24 do
                    if not active() then return end
                    local mine = owned()
                    if mine then return show("Confirmed ownership of "..mine.Name) end
                    if owner(best) == "taken" then break end
                    task.wait(0.25)
                end
                if owner(best) ~= "taken" then
                    if owned() then return show("Confirmed ownership of "..owned().Name) end
                    return show("Hive "..id.." did not confirm within 6 seconds. Check the pad and claim handler.")
                end
            end
        end
    end
    show("No remaining reachable free hive.")
end
local function fieldWalk(root,human,goal,valid,name,tickCollector)
    local function arrived()
        local d=root.Position-goal
        return Vector2.new(d.X,d.Z).Magnitude<=2.5 and math.abs(d.Y)<=6
    end
    return walkTo(root,human,goal,valid,arrived,tickCollector,name)
end

local function pollenFieldPosition(name)
    local zones = workspace:FindFirstChild('FlowerZones')
    local zone = zones and zones:FindFirstChild(name)
    if zone and zone:IsA('BasePart') then return zone.Position end
    for _, object in ipairs(workspace:GetDescendants()) do
        if object.Name:lower() == name:lower() then
            local pos = targetPosition(object)
            if pos then return pos end
        end
    end
end

-- One controller owns movement and all game actions. Never infer a reward from a request.
local function remote(name,...)
    if stopped or finished then return false end
    local events=rs:FindFirstChild("Events")
    local r=events and events:FindFirstChild(name)
    if not r then note("Missing Events."..name) return false end
    if r:IsA("RemoteEvent") then r:FireServer(...) return true end
    if not r:IsA("RemoteFunction") then note("Unsupported "..name) return false end
    local args=table.pack(...)
    local done,ok,result=false,false,nil
    task.spawn(function()
        ok,result=pcall(function() return r:InvokeServer(table.unpack(args,1,args.n)) end)
        done=true
    end)
    local untilTime=os.clock()+8
    repeat task.wait(0.1) until done or stopped or os.clock()>untilTime
    if not done or not ok or result==false then
        note(name.." • "..(done and tostring(result) or "response timed out"))
        return false
    end
    return true
end
local function waitFor(valid,seconds,test)
    local limit=os.clock()+seconds
    while valid() and os.clock()<limit do
        if test() then return true end
        task.wait(0.25)
    end
    return false
end
local function visit(root,human,valid,name,pos)
    if not pos then
        local obj=workspace:FindFirstChild(name,true)
        if obj then
            local pad=obj:FindFirstChild("Platform",true) or obj:FindFirstChild("Pad",true) or obj
            pos=targetPosition(pad)
        end
    end
    if not pos then note("Cannot locate "..name) return false end
    questActionStatus=(USE_TWEEN_FLIGHT and "Flying to " or "Walking to ")..name
    local function near()
        local d=root.Position-pos
        return math.abs(d.Y)<8 and Vector2.new(d.X,d.Z).Magnitude<5
    end
    local reached=walkTo(root,human,pos,valid,near)
    if not reached then note("Could not reach "..name) end
    return reached and valid() and near()
end

local function convert(valid)
    questActionStatus="Converting pollen"
    local last=number({"Pollen"})
    if not last or last==0 then return end
    local function changed()
        local n=number({"Pollen"})
        return n and n<last
    end
    -- Allow an existing conversion to continue across a restart.
    if not waitFor(valid,3,changed) and valid() and not read("MakingHoney") then
        if not remote("PlayerHiveCommand","ToggleHoneyMaking") then return end
    end
    while valid() and last>0 do
        if not waitFor(valid,12,changed) then
            if valid() then note("Conversion stalled • checking hive again") end
            return
        end
        last=number({"Pollen"}) or last
    end
    if last==0 then note("Backpack emptied") task.wait(2) end
end

local function gather(root,human,valid,name,cap,objective)
    local center=pollenFieldPosition(name)
    if not center then note("Missing "..name) task.wait(2) return end
    local zones=workspace:FindFirstChild("FlowerZones")
    local zone=zones and zones:FindFirstChild(name)
    if not zone or not zone:IsA("BasePart") then
        questActionStatus="Waiting for field boundaries"
        note("Missing FlowerZones part • "..name)
        return
    end
    local params=RaycastParams.new()
    params.FilterDescendantsInstances={player.Character}
    params.RespectCanCollide=true
    local function ground(p)
        local hit=workspace:Raycast(p+Vector3.new(0,12,0),Vector3.new(0,-60,0),params)
        return hit and hit.Position+Vector3.new(0,3,0) or p
    end
    local goal=ground(center)
    local halfX,halfZ=zone.Size.X/2,zone.Size.Z/2
    local margin=math.min(5,math.min(halfX,halfZ)*0.35)
    local function inside(p,inset)
        local d=zone.CFrame:PointToObjectSpace(p)
        return math.abs(d.X)<halfX-(inset or 0) and math.abs(d.Z)<halfZ-(inset or 0)
            and math.abs(p.Y-goal.Y)<10
    end
    local checkAt,ended=0,false
    local function active()
        local p=number({"Pollen"})
        if not valid() or not p or p>=cap or (eggs() or 0)>0 then return false end
        if objective and os.clock()>checkAt then
            checkAt=os.clock()+0.8
            local _,q=quests()
            ended=not q or q.name~=objective.name or q.done or q.field~=objective.field
        end
        return not ended
    end
    if not inside(root.Position) and not fieldWalk(root,human,goal,active,name) then return end
    if not active() or not inside(root.Position) or human.WalkSpeed<=0 then return end
    -- Travel ends here. Field targets always use normal humanoid walking.
    endWalk()
    moving=human
    originalSpeed=human.WalkSpeed
    appliedSpeed=originalSpeed*WALK_SPEED_MULTIPLIER
    human.WalkSpeed=appliedSpeed

    local function findCollector(container)
        if not container then return end
        local equipped=read("EquippedCollector")
        for _,obj in ipairs(container:GetChildren()) do
            if obj:IsA("Tool") and (COLLECTOR_SET[obj.Name] or obj.Name==equipped) then return obj end
        end
    end
    local start=number({"Pollen"})
    local lastPollen,lastGain=start,os.clock()
    local nextClick,releaseAt=0,0
    local events=rs:FindFirstChild("Events")
    local event=events and events:FindFirstChild("ToolCollect")
    local canSignal=event and event:IsA("RemoteEvent")
    local fallback=false
    local function collect()
        local now=os.clock()
        if heldCollector and now>=releaseAt then releaseCollector() end
        if now<nextClick or not inside(root.Position) then return end
        nextClick=now+0.65
        local tool=findCollector(player.Character)
        if not tool then
            local stored=findCollector(player:FindFirstChildOfClass("Backpack"))
            if stored then
                human:EquipTool(stored)
                note("Equipping "..stored.Name)
                return
            end
        end
        local pollen=number({"Pollen"})
        if pollen and lastPollen and pollen>lastPollen then lastGain=now end
        lastPollen=pollen or lastPollen
        if tool and canSignal and now-lastGain>=5 then
            fallback=not fallback
            lastGain=now
            note("No pollen • trying "..(fallback and "ToolCollect" or "Tool:Activate"))
        end
        if tool and not fallback then
            if not tool.Enabled then note(tool.Name.." • disabled or cooling down") return end
            heldCollector=tool
            releaseAt=now+0.35
            tool:Activate()
            questActionStatus=name.." • "..tool.Name
        elseif canSignal then
            event:FireServer()
            questActionStatus=name.." • ToolCollect"
        else
            note("No collector Tool in character or Backpack, no ToolCollect event")
        end
    end
    local limit=os.clock()+18
    local function patrol(pos)
        if not inside(pos,margin) then pos=goal end
        local deadline=os.clock()+2.5
        local returning=false
        human:MoveTo(pos)
        while active() and os.clock()<deadline and os.clock()<limit do
            if not inside(root.Position,margin*0.55) and not returning then
                returning=true
                pos=goal
                human:MoveTo(goal)
            end
            collect()
            if flat(root.Position-pos).Magnitude<2.5 then return end
            task.wait()
        end
    end
    local visited={}
    local radius=math.min(10,math.min(halfX,halfZ)-margin-0.25)
    local circuit={Vector3.new(1,0,0),Vector3.new(0,0,1),Vector3.new(-1,0,0),Vector3.new(0,0,-1)}
    local cursor=0
    while active() and os.clock()<limit do
        collect()
        local target,best=nil,-math.huge
        local tokens=workspace:FindFirstChild("Collectibles")
        if tokens then
            for _,v in ipairs(tokens:GetChildren()) do
                if v:IsA("BasePart") and v.Transparency<0.9 and not visited[v] and inside(v.Position,margin) then
                    local d=(v.Position-root.Position).Magnitude
                    local kind=v:GetAttribute("TokenType") or v.Name
                    local score=(tostring(kind):lower():find("ticket") and 30 or 0)-d
                    if d>2.5 and d<18 and score>best then target,best=v,score end
                end
            end
        end
        local pos
        if target then
            visited[target]=true
            pos=target.Position
            note("Token • "..tostring(target:GetAttribute("TokenType") or target.Name))
        else
            local flowers=workspace:FindFirstChild("Flowers")
            for i=1,#circuit do
                cursor=cursor%#circuit+1
                local p=goal+zone.CFrame:VectorToWorldSpace(circuit[cursor]*radius)
                if inside(p) then
                    local hit=workspace:Raycast(p+Vector3.new(0,4,0),Vector3.new(0,-12,0),params)
                    if not hit or not flowers or not hit.Instance:IsDescendantOf(flowers)
                        or (hit.Instance.Transparency<0.9 and fieldValue(hit.Instance,"Depleted")~=true) then pos=p break end
                end
            end
        end
        patrol(pos or goal)
        task.wait()
    end
    endWalk()
    if active() and number({"Pollen"})==start then note("No pollen gained • check collector and field") end
end

local triedCodes,attempts={},{}
local prices={1000,2500,4250,6708,10313}
local function step()
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local human=char and char:FindFirstChildOfClass("Humanoid")
    if not root or not human or human.Health<=0 then questActionStatus="Waiting for character" return end
    local hive=findOwnedHive()
    if not hive then run() return end
    local function valid()
        return not stopped and not finished and gui.Parent and player.Character==char and root.Parent
            and human.Health>0 and findOwnedHive()==hive
    end
    local h=scanHive()
    local n=count(h)
    local basic,honey,pollen,cap=eggs(),number({"Honey"}),number({"Pollen"}),capacity()
    if n and n>=5 then finished=true return end
    if n==nil or basic==nil or honey==nil or pollen==nil then
        questActionStatus="Waiting for "..(not n and "hive cells" or not basic and "inventory" or "player stats")
        return
    end
    local function home()
        local id=hiveId(hive)
        return id and visit(root,human,valid,"hive",destination(hive,id))
    end
    if basic>0 then
        if not h.free or #h.bees~=n then questActionStatus="Waiting for confirmed empty cell • check hive" return end
        local cell=h.free
        local key="Hatch "..cell.slot.." / "..basic
        if attempts[key] then questActionStatus="Hatch unconfirmed • see Log" return end
        if not home() then return end
        local fresh=scanHive()
        if not fresh or not fresh.free or fresh.free.slot~=cell.slot or count(fresh)~=n or eggs()~=basic then return end
        attempts[key]=true
        questActionStatus="Hatching Basic Egg • "..cell.slot
        remote("ConstructHiveCellFromEgg",cell.x,cell.y,"Basic",1,false)
        local ok=waitFor(valid,8,function()
            local state=scanHive()
            return state and #state.bees>n and (eggs() or basic)<basic
        end)
        note(ok and ("Hatched at "..cell.slot) or (key.." not confirmed"))
        return
    end
    for _,code in ipairs({"Wax","Nectar"}) do
        if not triedCodes[code] then
            triedCodes[code]=true
            local used=read("PromoCodes") or read("RedeemedCodes")
            if type(used)~="table" or not used[code] then
                questActionStatus="Checking "..code
                local sent=remote("PromoCode",code)
                local ok=sent and waitFor(valid,4,function() return (number({"Honey"}) or honey)>honey end)
                note(code..(ok and " • honey increased" or " • no reward confirmed"))
                return
            end
        end
    end
    local bought=number({"BasicEggsPurchased"}) or number({"BasicEggsBought"}) or number({"Totals","BasicEggsPurchased"})
    local livePrice=number({"BasicEggPrice"})
    local price=livePrice or prices[(bought or math.max(0,n-1))+1]
    local bag=equippedItem(BACKPACK_SET)
    local jar=bag=="Pouch" and n>0 and honey>=650 and (not price or honey<price or honey>=price+650)
    local item=jar and "Jar" or "Basic"
    local cost=jar and 650 or price
    local key=jar and "Jar" or ("Basic egg at "..n.." bees")
    if not jar and type(attempts[key])=="table" and honey>=attempts[key].retryAt then
        attempts[key]=nil
    end
    if cost and honey>=cost and not attempts[key] then
        local shop=jar and "Noob Shop" or "Basic Egg Shop"
        if visit(root,human,valid,shop) then
            if eggs()~=0 or (number({"Honey"}) or 0)<cost or count(scanHive())~=n then return end
            local owned=jar and ownedItem("Backpacks",BACKPACK_SET)=="Jar"
            attempts[key]=true
            questActionStatus=(owned and "Equipping " or "Buying ")..key
            local sent=remote("ItemPackageEvent",owned and "Equip" or "Purchase",{
                Type=jar and "Backpack" or "Egg",Name=item,Amount=1,Shop=shop})
            local ok=waitFor(valid,7,function()
                return (jar and equippedItem(BACKPACK_SET)=="Jar") or (not jar and (eggs() or 0)>0)
            end)
            if jar and not ok and valid() and not owned and ownedItem("Backpacks",BACKPACK_SET)=="Jar" then
                remote("ItemPackageEvent","Equip",{Type="Backpack",Name="Jar",Shop=shop})
                ok=waitFor(valid,4,function() return equippedItem(BACKPACK_SET)=="Jar" end)
            end
            if sent and not ok and not jar and not bought and not livePrice and number({"Honey"})==honey
                and eggs()==0 and prices[n+1] and honey<prices[n+1] then
                attempts[key]={retryAt=prices[n+1]}
                note("No spend detected • recheck at "..prices[n+1].." honey")
                return
            end
            note(key..(ok and " confirmed" or " unconfirmed • automatic repeat blocked"))
            return
        end
        attempts[key]=os.clock()+30
    end
    if type(attempts[key])=="number" and os.clock()>attempts[key] then attempts[key]=nil end
    if pollen>0 and cap and pollen>=cap then
        if home() and valid() then convert(valid) end
        return
    end
    local _,q=quests()
    if q and (q.start or (q.known and q.done)) then
        local mode=q.start and "Start" or "Finish"
        local k=mode.." "..q.name
        if not attempts[k] or os.clock()>attempts[k] then
            attempts[k]=os.clock()+45
            if visit(root,human,valid,"Black Bear") then
                local _,live=quests()
                if not live or (not q.start and not live.known) or live.name~=q.name or live.start~=q.start or live.done~=q.done then return end
                questActionStatus=k
                if remote("UpdatePlayerNPCState","Black Bear",q.id,mode) and valid() then
                    task.wait(0.25)
                    if valid() and not q.start then
                        local _,current=quests()
                        if current and current.name==q.name and current.done then remote("CompleteQuest",q.name) end
                    end
                    local ok=waitFor(valid,5,function()
                        local _,after=quests()
                        return after and ((q.start and not after.start and after.id==q.id) or (not q.start and after.id>q.id))
                    end)
                    note(k..(ok and " confirmed" or " • check Quests"))
                end
                return
            end
        end
    end
    if not cap then questActionStatus="Capacity unavailable • check backpack" return end
    local objective=q and q.known and not q.done and q.field and q or nil
    gather(root,human,valid,objective and objective.field or "Sunflower Field",cap,objective)
end

task.spawn(function()
    while not stopped and gui.Parent do
        local ok,err=pcall(show)
        if not ok then action.Text=tostring(err) note(tostring(err)) end
        task.wait(0.5)
    end
end)
while not stopped and not finished and gui.Parent do
    local ok,err=pcall(step)
    if not ok then
        endWalk()
        questActionStatus="Action failed • see Log"
        note(tostring(err))
    end
    task.wait(ok and 0.7 or 3)
end
endWalk()
