-- LocalScript for StarterPlayerScripts in your own Studio test place.
-- Uses existing game data and a standard ProximityPrompt. No simulated rewards.
-- Runs on join in your own test place, including outside Studio.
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
local stopped, moving, holding = false, nil, nil
local function release()
    if holding then
        local prompt = holding
        holding = nil
        if prompt.Parent then prompt:InputHoldEnd() end
    end
end
stop.Activated:Connect(function()
    stopped = true
    release()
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

local function claimPrompt(hive)
    for _, p in ipairs(hive:GetDescendants()) do
        if p:IsA("ProximityPrompt") and p.Enabled and
            (p.ActionText:lower():find("claim",1,true) or p.Name:lower():find("claim",1,true)) then
            local parent = p.Parent
            if parent:IsA("Attachment") then return p, parent.WorldPosition end
            if parent:IsA("BasePart") or parent:IsA("Model") then return p, parent:GetPivot().Position end
        end
    end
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
    local best, prompt, goal, distance = nil, nil, nil, math.huge
    local free, known = 0, 0
    for _, h in ipairs(hives:GetChildren()) do
        local state = owner(h)
        if state ~= "unknown" then known = known+1 end
        if state == "free" then
            free = free+1
            local p, pos = claimPrompt(h)
            if p and (pos-root.Position).Magnitude < distance then
                best, prompt, goal, distance = h, p, pos, (pos-root.Position).Magnitude
            end
        end
    end
    if known == 0 then return show("No Owner ObjectValues found. Check the hive layout.") end
    if free == 0 then return show("No confirmed free hive.") end
    if not prompt then return show(free.." free hive(s). No standard Claim prompt. Check the interaction script.") end
    local function valid()
        return not stopped and player.Character == char and human.Health > 0 and
            not owned() and owner(best) == "free" and prompt:IsDescendantOf(best) and prompt.Enabled
    end
    local function near()
        return (root.Position-goal).Magnitude <= prompt.MaxActivationDistance
    end
    if not near() then
        show("Walking to "..best.Name)
        local path = paths:CreatePath()
        path:ComputeAsync(root.Position,goal)
        if path.Status ~= Enum.PathStatus.Success then return show("No walkable path to "..best.Name) end
        for _, point in ipairs(path:GetWaypoints()) do
            if near() or not valid() then break end
            moving = human
            if point.Action == Enum.PathWaypointAction.Jump then human.Jump = true end
            human:MoveTo(point.Position)
            local reached = human.MoveToFinished:Wait()
            moving = nil
            if not reached then break end
        end
    end
    if not valid() then return show("Character or hive state changed. No claim attempted.") end
    if not near() then return show("Outside claim range. Check the path to the platform.") end
    show("Trying the Claim prompt on "..best.Name)
    if not valid() or not near() then return end
    holding = prompt
    prompt:InputHoldBegin()
    task.wait(prompt.HoldDuration+0.15)
    release()
    for _ = 1, 24 do
        if stopped then return end
        if owner(best) == "mine" then return show("Claim confirmed for "..best.Name) end
        task.wait(0.25)
    end
    show("Claim attempted. Ownership was not confirmed. Check the game's claim handler.")
end
local ok, err = pcall(run)
release()
if not ok and not stopped then label.Text = "Stopped: "..tostring(err) end
