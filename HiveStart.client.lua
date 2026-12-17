-- Only run in the configured multiplayer test place.
local TEST_PLACE_ID = 1537690962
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
gui.Parent = playerGui
local label = Instance.new("TextLabel")
label.Size = UDim2.new(0.9,0,0,204)
label.Position = UDim2.fromScale(0.05,0.04)
label.TextWrapped = true
label.TextSize = 14
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextXAlignment = Enum.TextXAlignment.Left
label.BackgroundColor3 = Color3.fromRGB(24,33,44)
label.TextColor3 = Color3.fromRGB(252,226,152)
label.Parent = gui
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0.9,0,0,220)
panel.Position = UDim2.fromScale(0.05,0.04)
panel.BackgroundColor3 = Color3.fromRGB(18,25,36)
panel.Parent = gui
label.Parent = panel
label.Position = UDim2.fromOffset(12,58)
label.Size = UDim2.new(1,-24,1,-70)
label.BackgroundTransparency = 1
local header = Instance.new("TextLabel")
header.Size = UDim2.new(1,-140,0,38)
header.Position = UDim2.fromOffset(12,8)
header.Text = "HIVE START  •  LIVE"
header.Font = Enum.Font.GothamBold
header.TextSize = 18
header.TextXAlignment = Enum.TextXAlignment.Left
header.TextColor3 = Color3.fromRGB(115,220,185)
header.BackgroundTransparency = 1
header.Parent = panel
local stop = Instance.new("TextButton")
stop.Size = UDim2.fromOffset(112,34)
stop.Position = UDim2.new(1,-124,0,10)
stop.Text = "Stop"
stop.Parent = panel
local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(84,32)
toggle.Position = UDim2.fromScale(0.05,0.04)
toggle.Text = "Hide"
toggle.Parent = gui
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1,-24,0,34)
tabBar.Position = UDim2.fromOffset(12,48)
tabBar.BackgroundTransparency = 1
tabBar.Parent = panel
local currentTab = "Overview"
local function setTab(name)
    currentTab = name
    for _, button in ipairs(tabBar:GetChildren()) do
        if button:IsA("TextButton") then button.BackgroundColor3 = button.Text == name and Color3.fromRGB(50,110,95) or Color3.fromRGB(38,48,62) end
    end
end
for i,name in ipairs({"Overview","Quests","Map"}) do
    local b=Instance.new("TextButton")
    b.Size=UDim2.new(1/3,-4,1,0); b.Position=UDim2.new((i-1)/3,0,0,0)
    b.Text=name; b.Parent=tabBar
    b.Activated:Connect(function() setTab(name) end)
end
setTab("Overview")
toggle.Activated:Connect(function()
    panel.Visible = not panel.Visible
    toggle.Text = panel.Visible and "Hide" or "Show"
end)
local stopped, moving = false, nil
stop.Activated:Connect(function()
    stopped = true
    if moving then
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root then moving:MoveTo(root.Position) end
        moving:Move(Vector3.zero)
    end
    gui:Destroy()
end)

local cache
local function number(path, alias)
    if cache then
        local ok, result = pcall(function() return cache:Get(path) end)
        if ok and type(result) == "number" then return result end
    end
    local name = alias or path[1]
    for _, source in ipairs({player, player:FindFirstChild("leaderstats")}) do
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

local function scanHive()
    local hive = findOwnedHive()
    if not hive then return nil end
    local cellsFolder = hive:FindFirstChild("Cells") or hive:FindFirstChild("Slots") or hive
    local result = {name = hive.Name, total = 0, empty = 0, cells = {}, bees = {}}
    for _, cell in ipairs(cellsFolder:GetChildren()) do
        result.total = result.total + 1
        local entry = {slot = cell.Name, bee = nil, gifted = false}
        entry.gifted = cell:GetAttribute("Gifted") == true or cell:GetAttribute("IsGifted") == true
        for _, object in ipairs(cell:GetDescendants()) do
            if object:GetAttribute("Gifted") == true or object:GetAttribute("IsGifted") == true then
                entry.gifted = true
            end
            if object:IsA("ValueBase") then
                local value = tostring(object.Value)
                if not entry.bee then
                    for _, beeName in ipairs(BEE_NAMES) do
                        if value:find(beeName, 1, true) then
                            entry.bee = beeName
                            break
                        end
                    end
                end
                if object.Name:lower():find("gifted", 1, true) then
                    if object:IsA("BoolValue") and object.Value == true or value:lower() == "true" then
                        entry.gifted = true
                    end
                end
                if object:IsA("StringValue") and value:lower():find("gifted", 1, true) then
                    entry.gifted = true
                end
            end
        end
        table.insert(result.cells, entry)
        if entry.bee then
            table.insert(result.bees, entry)
        else
            result.empty = result.empty + 1
        end
    end
    return result
end

local function detectedBeeCount()
    local hive = scanHive()
    return hive and #hive.bees or nil
end

local function inventoryText()
    local function item(key, alias)
        local value = number({"Eggs", key}, alias)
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
        elseif not cell.bee and #emptySlots < 3 then
            table.insert(emptySlots, cell.slot)
        end
    end
    local cells = #occupied > 0 and table.concat(occupied, ", ") or "none"
    local empty = #emptySlots > 0 and " (e.g. " .. table.concat(emptySlots, ", ") .. ")" or ""
    return string.format("Hive: %d bees, %d/%d cells; %d empty%s | %s", #hive.bees, #hive.bees, hive.total, hive.empty, empty, cells)
end

local questDefinitions

local function questText()
    if not cache then return "Quests: waiting for profile cache", false end
    local ok, profile = pcall(function() return cache:Get() end)
    if not ok or type(profile) ~= "table" then return "Quests: profile not ready", false end
    if type(profile.Quests) ~= "table" or type(profile.Quests.Active) ~= "table" then
        return "Quests: active list unavailable", false
    end
    if not questDefinitions then
        local module = rs:FindFirstChild("Quests")
        if module and module:IsA("ModuleScript") then
            local loaded, result = pcall(require, module)
            if loaded then questDefinitions = result end
        end
    end
    if not questDefinitions then return "Quests: ReplicatedStorage.Quests unavailable", false end

    local cards, dandelionReady = {}, false
    for _, activeQuest in ipairs(profile.Quests.Active) do
        local name = activeQuest.Name
        if type(name) == "string" then
            local definition
            pcall(function() definition = questDefinitions:Get(name) end)
            local display = definition and (definition.DisplayName or name) or name
            if type(display) == "function" then
                local resolved, value = pcall(display, profile)
                if resolved and type(value) == "string" then display = value else display = name end
            end

            local tasks = definition and definition.Tasks or {}
            if type(tasks) == "function" then
                local resolved, value = pcall(tasks, profile)
                tasks = resolved and type(value) == "table" and value or {}
            end
            local progress
            pcall(function() progress = questDefinitions:Progress(name, profile) end)
            local complete = type(progress) == "table" and #tasks > 0
            local parts = {tostring(display)}
            for index, taskInfo in ipairs(tasks) do
                local status = type(progress) == "table" and progress[index] or nil
                local done = status and type(status[1]) == "number" and status[1] >= 1
                if not done then complete = false end

                local description = taskInfo.Description
                if description == nil or taskInfo.OverrideDesc then
                    pcall(function() description = questDefinitions.GetTaskDescription(profile, taskInfo) end)
                end
                if type(description) == "function" then
                    local resolved, value = pcall(description, profile)
                    description = resolved and value or nil
                end
                if type(description) == "string" then
                    if status and status[2] ~= nil and status[3] ~= nil then
                        description = description .. " " .. tostring(status[2]) .. "/" .. tostring(status[3])
                    end
                    if done then description = "✓ " .. description end
                    table.insert(parts, description)
                end
            end

            local npc = definition and definition.NPC
            table.insert(parts, complete and (npc and ("Complete; return to " .. tostring(npc)) or "Complete") or "In progress")
            table.insert(cards, table.concat(parts, " | "))
            if name == "Dandelion Deed" and complete then dandelionReady = true end
        end
    end
    if #cards == 0 then return "Quests: no active quests", false end
    return ("Quests: " .. table.concat(cards, " || ")):sub(1, 180), dandelionReady
end

local dandelionTurnInBusy, dandelionTurnInSent = false, false
local questActionStatus = ""
local function tryTurnInDandelionDeed(ready)
    if not ready or dandelionTurnInBusy or dandelionTurnInSent or stopped then return end
    dandelionTurnInBusy=true
    questActionStatus="Turning in Dandelion Deed..."
    task.spawn(function()
        local events=rs:FindFirstChild("Events")
        local update=events and events:FindFirstChild("UpdatePlayerNPCState")
        local complete=events and events:FindFirstChild("CompleteQuest")
        local ok,err=pcall(function()
            assert(update and update:IsA("RemoteEvent"),"Missing UpdatePlayerNPCState")
            assert(complete and complete:IsA("RemoteEvent"),"Missing CompleteQuest")
            update:FireServer("Black Bear",2,"Finish")
            task.wait(0.25)
            complete:FireServer("Dandelion Deed")
            task.wait(0.25)
            update:FireServer("Black Bear",3,"Start")
        end)
        dandelionTurnInSent=true
        dandelionTurnInBusy=false
        if not ok then
            questActionStatus="Quest turn-in failed: "..tostring(err)
            return
        end
        for _=1,12 do
            task.wait(0.5)
            local display=questText()
            if display:find("Pollen Fetcher",1,true) then
                questActionStatus="Turn-in confirmed; Pollen Fetcher is active"
                return
            end
        end
        questActionStatus="Turn-in sent; next quest not confirmed in GUI"
    end)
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
    mapTextCache = #rows > 0 and "Map XZ: " .. table.concat(rows, "; ") or "Map XZ: targets not found"
    nextMapScan = os.clock() + 10
    return mapTextCache
end

local function show(status)
    if stopped then return end
    local honey = number({"Honey"})
    local pollen = number({"Pollen"})
    local capacity = number({"Capacity"})
    if capacity == nil and player.Character then
        for _, item in ipairs(player.Character:GetChildren()) do
            if item.Name == "Pouch" then capacity = 200 end
            if item.Name == "Jar" then capacity = 750 end
        end
    end
    local hive = scanHive()
    local bees = number({"BeeCount"})
    if bees == nil then bees = hive and #hive.bees or nil end
    local eggs = number({"Eggs", "Basic"}, "BasicEggs")
    local questDisplay, dandelionReady = questText()
    tryTurnInDandelionDeed(dandelionReady)
    local overview=string.format("Honey %s  •  Pollen %s/%s  •  Bees %s  •  Eggs %s\n%s\n%s\n%s",honey or "?",pollen or "?",capacity or "?",bees or "?",eggs or "?",inventoryText(),equipmentText(),hiveText(hive))
    if currentTab=="Quests" then label.Text=questDisplay
    elseif currentTab=="Map" then label.Text=mapText().."\n"..(questActionStatus~="" and questActionStatus or status)
    else label.Text=overview.."\n"..(questActionStatus~="" and questActionStatus or status) end
    return honey ~= nil or pollen ~= nil or bees ~= nil or eggs ~= nil or hive ~= nil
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

local function walkTo(root, humanoid, goal, valid, near)
    for attempt = 1, 3 do
        if not valid() then return false, "interrupted" end
        if near() then return true end
        local path = paths:CreatePath()
        local computed = pcall(function() path:ComputeAsync(root.Position, goal) end)
        if computed and path.Status == Enum.PathStatus.Success then
            for _, point in ipairs(path:GetWaypoints()) do
                if not valid() then path:Destroy(); return false, "interrupted" end
                if near() then break end
                if point.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                moving = humanoid
                humanoid:MoveTo(point.Position)
                local reached = humanoid.MoveToFinished:Wait()
                moving = nil
                if not reached then break end
            end
        end
        path:Destroy()
        if near() then return true end
        if not valid() then return false, "interrupted" end
    end
    return false, "path failed after 3 attempts"
end

local function run()
    show("Reading progress before moving...")
    task.spawn(function()
        local module = rs:WaitForChild("ClientStatCache", 10)
        if module and module:IsA("ModuleScript") then
            local ok, result = pcall(function()
                local loaded = require(module)
                if loaded.WaitUntilLoad then loaded.WaitUntilLoad() end
                return loaded
            end)
            if ok then cache = result end
        end
    end)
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
        return not stopped and player.Character == char and human.Health > 0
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
        show("Walking to hive "..id.." ("..best.Name..")")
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
local runActive = false
local function runSafely()
    if runActive or stopped then return end
    runActive = true
    local ok, err = pcall(run)
    runActive = false
    if not ok and not stopped then
        label.Text = "Stopped: " .. tostring(err)
    end
end

player.CharacterAdded:Connect(function()
    task.spawn(function()
        while runActive and not stopped do task.wait(0.25) end
        if not stopped then
            task.wait(0.5)
            show("Restarting after respawn")
            runSafely()
        end
    end)
end)

runSafely()
task.spawn(function()
    while not stopped and gui.Parent do
        task.wait(1)
        show("Live player state")
    end
end)


-- Complete active pollen objectives by walking to their field, using the equipped collector,
-- and returning to the owned hive when the backpack fills.
local pollenAutomationBusy = false
local function pollenObjective()
    if not cache or not questDefinitions then return nil end
    local ok, profile = pcall(function() return cache:Get() end)
    if not ok or type(profile) ~= "table" or type(profile.Quests) ~= "table" then return nil end
    for _, activeQuest in ipairs(profile.Quests.Active or {}) do
        local name = activeQuest.Name
        local definition
        pcall(function() definition = questDefinitions:Get(name) end)
        local tasks = definition and definition.Tasks or {}
        if type(tasks) == "function" then
            local loaded, value = pcall(tasks, profile)
            tasks = loaded and type(value) == "table" and value or {}
        end
        local progress
        pcall(function() progress = questDefinitions:Progress(name, profile) end)
        for index, taskInfo in ipairs(tasks) do
            local status = type(progress) == "table" and progress[index] or nil
            local done = status and type(status[1]) == "number" and status[1] >= 1
            local description = taskInfo.Description
            if description == nil or taskInfo.OverrideDesc then
                pcall(function() description = questDefinitions.GetTaskDescription(profile, taskInfo) end)
            end
            if type(description) == "function" then
                local loaded, value = pcall(description, profile)
                description = loaded and value or nil
            end
            if not done and type(description) == "string" and description:lower():find("pollen", 1, true) then
                return {quest=name, description=description, current=status and status[2] or 0, target=status and status[3]}
            end
        end
    end
end

local function pollenField(description, root)
    local names = {"Sunflower Field", "Dandelion Field", "Mushroom Field", "Blue Flower Field", "Clover Field", "Strawberry Field", "Spider Field", "Bamboo Field", "Pineapple Patch"}
    local lower = description:lower()
    local candidates = {}
    for _, name in ipairs(names) do
        local short = name:gsub(" Field$", ""):gsub(" Patch$", ""):lower()
        if lower:find(short, 1, true) then return name end
    end
    if lower:find("red pollen", 1, true) then candidates={"Mushroom Field","Strawberry Field"}
    elseif lower:find("blue pollen", 1, true) then candidates={"Blue Flower Field","Bamboo Field"}
    else candidates={"Dandelion Field","Sunflower Field","Clover Field","Mushroom Field","Blue Flower Field"} end
    local chosen, nearest
    for _, name in ipairs(candidates) do
        for _, object in ipairs(workspace:GetDescendants()) do
            if object.Name:lower() == name:lower() then
                local pos = targetPosition(object)
                if pos then
                    local distance = (root.Position-pos).Magnitude
                    if not nearest or distance < nearest then chosen,nearest=name,distance end
                end
                break
            end
        end
    end
    return chosen
end

local function fieldWalk(root, human, goal, valid, name, tickCollector)
    local function distance(p)
        local d = root.Position - p
        return Vector2.new(d.X,d.Z).Magnitude
    end
    local function arrived()
        return distance(goal) <= 2.5 and math.abs(root.Position.Y-goal.Y) <= 6
    end
    local function follow(point, mode)
        local best, last = math.huge, os.clock()
        while valid() and not arrived() do
            local left = distance(point)
            if left < 1.6 then return true end
            if left < best - 0.4 then best, last = left, os.clock() end
            if os.clock()-last > 1.6 then return false end
            questActionStatus = string.format('%s %s | %.1f studs | XYZ %.0f %.0f %.0f -> %.0f %.0f %.0f', mode,name,distance(goal),root.Position.X,root.Position.Y,root.Position.Z,goal.X,goal.Y,goal.Z)
            moving = human
            human:MoveTo(point)
            if tickCollector then tickCollector() end
            task.wait(0.15)
        end
        return arrived()
    end
    local reason = 'stalled'
    if valid() and not arrived() then
        questActionStatus = 'Routing to '..name
        local path = paths:CreatePath({AgentRadius=1.5, WaypointSpacing=6})
        local ok = pcall(function() path:ComputeAsync(root.Position,goal) end)
        local points = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
        if #points == 0 then reason = tostring(path.Status) end
        path:Destroy()
        for _, node in ipairs(points) do
            if arrived() or not valid() then break end
            if node.Action == Enum.PathWaypointAction.Jump then human.Jump=true end
            if not follow(node.Position, 'Path') then break end
        end
        if valid() and not arrived() then follow(goal, 'Direct') end
    end
    if moving == human then
        if human.Parent and root.Parent then human:MoveTo(root.Position) end
        moving=nil
    end
    if valid() and not arrived() then
        questActionStatus=string.format('%s %s | direct stalled %.1f studs away | speed %.1f | anchored %s | %s',name,reason,distance(goal),human.WalkSpeed,tostring(root.Anchored),human:GetState().Name)
        task.wait(3)
    end
    return valid() and arrived()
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

task.spawn(function()
    while not stopped and gui.Parent do
        if not pollenAutomationBusy then
            pollenAutomationBusy = true
            task.spawn(function()
                local ok, err = pcall(function()
                    while not stopped and gui.Parent do
                        local objective = pollenObjective()
                        if not objective then
                            questActionStatus = "Waiting for an active pollen objective"
                            task.wait(2)
                            continue
                        end
                        local character = player.Character
                        local root = character and character:FindFirstChild("HumanoidRootPart")
                        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                        if runActive or not root or not humanoid then task.wait(1); continue end
                        local capacity = number({"Capacity"}) or 200
                        local pollen = number({"Pollen"}) or 0
                        local function valid()
                            return not stopped and gui.Parent and player.Character == character and humanoid.Health > 0
                        end
                        if pollen >= capacity - 10 then
                            local hive = findOwnedHive()
                            local id = hive and hiveId(hive)
                            if id then
                                local goal = destination(hive,id)
                                local function nearHive()
                                    local delta=root.Position-goal
                                    return math.abs(delta.Y)<=8 and Vector2.new(delta.X,delta.Z).Magnitude<=7
                                end
                                questActionStatus="Returning to hive to convert pollen"
                                if not nearHive() then walkTo(root,humanoid,goal,valid,nearHive) end
                                local events=rs:FindFirstChild("Events")
                                local command=events and events:FindFirstChild("PlayerHiveCommand")
                                if command and command:IsA("RemoteEvent") then
                                    command:FireServer("ToggleHoneyMaking")
                                    questActionStatus="Converting at hive"
                                    while valid() do
                                        task.wait(0.5)
                                        if (number({"Pollen"}) or 0)<=0 then
                                            task.wait(4)
                                            break
                                        end
                                    end
                                    if valid() and (number({"Pollen"}) or 0)>0 then
                                        questActionStatus="Conversion timed out; pollen remains"
                                    end
                                else
                                    questActionStatus="Missing Events.PlayerHiveCommand"
                                end
                            else
                                questActionStatus="Pollen full; owned hive not found"
                                task.wait(2)
                            end
                        else
                            local fieldName=pollenField(objective.description,root)
                            local fieldPosition=fieldName and pollenFieldPosition(fieldName)
                            if not fieldPosition then
                                questActionStatus="Cannot locate pollen field"
                                task.wait(2)
                            else
                                local params = RaycastParams.new()
                                params.FilterDescendantsInstances = {character}
                                params.RespectCanCollide = true
                                local floorHit = workspace:Raycast(fieldPosition + Vector3.new(0,12,0), Vector3.new(0,-60,0), params)
                                local goal = floorHit and floorHit.Position + Vector3.new(0,3,0) or fieldPosition
                                local function active()
                                    if not valid() or runActive or (number({'Pollen'}) or 0) >= capacity-10 then return false end
                                    local current = pollenObjective()
                                    return current and current.quest == objective.quest and current.description == objective.description
                                end
                                if fieldWalk(root,humanoid,goal,active,fieldName) then
                                    local offsets={Vector3.new(8,0,0),Vector3.new(0,0,8),Vector3.new(-8,0,0),Vector3.new(0,0,-8)}
                                    local step, nextClick = 1, 0
                                    local function collect()
                                        if os.clock()<nextClick or (root.Position-goal).Magnitude>13 then return end
                                        nextClick=os.clock()+0.6
                                        for _, tool in ipairs(character:GetChildren()) do
                                            if tool:IsA('Tool') and COLLECTOR_SET[tool.Name] then
                                                local events=rs:FindFirstChild("Events")
                                                local collect=events and events:FindFirstChild("ToolCollect")
                                                if collect and collect:IsA("RemoteEvent") then collect:FireServer() end
                                                return
                                            end
                                        end
                                        questActionStatus='Patrolling '..fieldName..' | collector Tool missing'
                                    end
                                    while active() and (root.Position-goal).Magnitude<=13 do
                                        collect()
                                        if not fieldWalk(root,humanoid,goal+offsets[step],active,fieldName,collect) then break end
                                        step=step%#offsets+1
                                        task.wait(0.25)
                                    end
                                end
                            end
                        end
                        task.wait(0.4)
                    end
                end)
                pollenAutomationBusy=false
                if not ok and not stopped then questActionStatus="Pollen action error: "..tostring(err) end
            end)
        end
        task.wait(1)
    end
end)


-- Release the collector between Activate calls so each cycle is a fresh click.
task.spawn(function()
    while not stopped and gui.Parent do
        local character = player.Character
        if character then
            for _, tool in ipairs(character:GetChildren()) do
                if tool:IsA("Tool") and COLLECTOR_SET[tool.Name] then
                    pcall(function() tool:Deactivate() end)
                end
            end
        end
        task.wait(0.15)
    end
end)

