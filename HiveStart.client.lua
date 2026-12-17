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
label.Size = UDim2.new(0.9,0,0,116)
label.Position = UDim2.fromScale(0.05,0.04)
label.TextWrapped = true
label.TextSize = 16
label.BackgroundColor3 = Color3.fromRGB(24,33,44)
label.TextColor3 = Color3.fromRGB(252,226,152)
label.Parent = gui
local stop = Instance.new("TextButton")
stop.Size = UDim2.fromOffset(126,32)
stop.Position = UDim2.new(0.5,-63,0.04,116)
stop.Text = "Stop / close"
stop.Parent = gui
local stopped, moving = false, nil
stop.Activated:Connect(function()
    stopped = true
    if moving then moving:Move(Vector3.zero) end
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

local function show(status)
    if stopped then return end
    local honey = number({"Honey"})
    local pollen = number({"Pollen"})
    local capacity = number({"Capacity"})
    local bees = number({"BeeCount"})
    local eggs = number({"Eggs","Basic"}, "BasicEggs")
    label.Text = string.format("Honey %s    Pollen %s/%s    Bees %s    Basic eggs %s\n%s\n? = unavailable",
        honey or "?", pollen or "?", capacity or "?", bees or "?", eggs or "?", status)
    return honey ~= nil or pollen ~= nil or bees ~= nil or eggs ~= nil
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

local function run()
    show("Reading progress before moving...")
    task.spawn(function()
        local module = rs:WaitForChild("ClientStatCache", 10)
        if module and module:IsA("ModuleScript") then
            local ok, result = pcall(require, module)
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
            local path = paths:CreatePath()
            local computed = pcall(function() path:ComputeAsync(root.Position,goal) end)
            if computed and path.Status == Enum.PathStatus.Success then
                for _, point in ipairs(path:GetWaypoints()) do
                    if not valid() or near() then break end
                    if point.Action == Enum.PathWaypointAction.Jump then human.Jump = true end
                    moving = human
                    human:MoveTo(point.Position)
                    local reached = human.MoveToFinished:Wait()
                    moving = nil
                    if not reached then break end
                end
            end
            path:Destroy()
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
local ok, err = pcall(run)
if not ok and not stopped then label.Text = "Stopped: "..tostring(err) end
