-- Paste into one Script in ServerScriptService. Use Play on a blank Baseplate.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local Players = game:GetService("Players")
local Pathfinding = game:GetService("PathfindingService")

-- Pure decisions. Unknown prices deliberately stop the simulation.
local function decide(s)
    if s.bees >= 5 then return "Done" end
    if not s.owned then return "Claim" end
    if s.eggs > 0 then return "Hatch" end
    if not s.price then return "Check price" end
    if s.honey >= s.price then return "Buy" end
    if s.pollen > 0 and (s.pollen >= s.capacity or s.honey + s.pollen >= s.price) then
        return "Convert"
    end
    return "Gather"
end

local function test()
    local s = {bees=0, owned=false, eggs=1, honey=0, pollen=0, capacity=200}
    assert(decide(s) == "Claim")
    s.owned = true
    assert(decide(s) == "Hatch")
    s.bees, s.eggs = 1, 0
    assert(decide(s) == "Check price")
    s.price, s.pollen = 1000, 199
    assert(decide(s) == "Gather")
    s.pollen = 200
    assert(decide(s) == "Convert")
    s.honey, s.pollen = 999, 1
    assert(decide(s) == "Convert")
    s.honey = 1000
    assert(decide(s) == "Buy")
    s.bees, s.eggs = 5, 1
    assert(decide(s) == "Done")
end

local function panel(player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "BeeTest"
    gui.ResetOnSpawn = false
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.85, 0, 0, 92)
    label.Position = UDim2.fromScale(0.075, 0.04)
    label.BackgroundColor3 = Color3.fromRGB(23, 34, 41)
    label.TextColor3 = Color3.fromRGB(255, 225, 128)
    label.TextSize = 17
    label.TextWrapped = true
    label.Text = "Starting tests..."
    label.Parent = gui
    gui.Parent = player:WaitForChild("PlayerGui")
    return label
end

local function walk(character, target)
    local root = character:WaitForChild("HumanoidRootPart", 8)
    local human = character:WaitForChild("Humanoid", 8)
    assert(root and human, "Character is missing its root or humanoid")
    for attempt = 1, 3 do
        if (root.Position - target).Magnitude <= 5 then return end
        local path = Pathfinding:CreatePath()
        local ok = pcall(function() path:ComputeAsync(root.Position, target) end)
        if ok and path.Status == Enum.PathStatus.Success then
            for _, point in ipairs(path:GetWaypoints()) do
                if human.Health <= 0 then error("Respawn to retry") end
                if point.Action == Enum.PathWaypointAction.Jump then human.Jump = true end
                human:MoveTo(point.Position)
                if not human.MoveToFinished:Wait() then break end
            end
        end
        if (root.Position - target).Magnitude <= 5 then return end
        task.wait(0.3)
    end
    error("Could not reach the test pad. Use a clear Baseplate and press Play.")
end

local function run(player, character)
    local label = panel(player)
    local folder = Instance.new("Folder")
    folder.Name = "BeeTest_" .. player.UserId
    folder.Parent = workspace
    local ok, message = pcall(function()
        test()
        label.Text = "8 checks passed. Preparing the test hive..."
        local root = assert(character:WaitForChild("HumanoidRootPart", 8))
        task.wait(1)
        local origin = root.Position
        local function pad(name, offset, color)
            local top = origin + offset + Vector3.new(0, 12, 0)
            local ground = assert(workspace:Raycast(top, Vector3.new(0,-80,0)), "No ground under "..name)
            local part = Instance.new("Part")
            part.Name, part.Anchored, part.CanCollide = name, true, false
            part.Size = Vector3.new(7,0.2,7)
            part.Position = ground.Position + Vector3.new(0,0.1,0)
            part.Color = color
            part.Parent = folder
            return part
        end
        local pads = {
            hive = pad("Hive", Vector3.new(20,0,0), Color3.fromRGB(255,193,54)),
            field = pad("Field", Vector3.new(20,0,20), Color3.fromRGB(85,215,112)),
            shop = pad("Shop", Vector3.new(0,0,20), Color3.fromRGB(88,163,255))
        }
        local destinations = {Claim="hive", Hatch="hive", Gather="field", Convert="hive", Buy="shop"}
        local prices = {1000,2500,4250,6708}
        -- Accelerated fixture. All balances, ownership and rewards are temporary.
        local s = {eggs=1, bees=0, honey=0, pollen=0, capacity=5000, purchases=0}
        for step = 1, 40 do
            s.price = prices[s.purchases+1]
            s.owned = pads.hive:GetAttribute("TestOwner") == player.UserId
            local action = decide(s)
            label.Text = string.format("Studio demo  •  %s  |  Bees %d/5  |  Eggs %d\nHoney %d  |  Pollen %d/%d  |  8 checks passed",
                action,s.bees,s.eggs,s.honey,s.pollen,s.capacity)
            if action == "Done" then
                assert(s.purchases == 4 and s.honey == 542 and s.eggs == 0, "Unexpected final balance")
                label.Text = label.Text .. "\nPASS  •  Five simulated bees"
                return
            end
            local target = assert(pads[destinations[action]], "No destination for "..action)
            walk(character, target.Position)
            assert(player.Character == character, "Character changed")
            if action == "Claim" then
                assert(not target:GetAttribute("TestOwner"), "Pad already owned")
                target:SetAttribute("TestOwner",player.UserId)
            elseif action == "Hatch" then
                assert(s.owned and s.eggs > 0)
                s.eggs, s.bees = s.eggs-1, s.bees+1
            elseif action == "Gather" then
                s.pollen = s.capacity
            elseif action == "Convert" then
                s.honey, s.pollen = s.honey+s.pollen, 0
            elseif action == "Buy" then
                s.honey, s.eggs, s.purchases = s.honey-s.price, s.eggs+1, s.purchases+1
            end
            task.wait(0.45)
        end
        error("Step limit exceeded")
    end)
    folder:Destroy()
    if not ok then label.Text = "Test stopped\n"..tostring(message) end
end

-- One player per test session.
local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
run(player, player.Character or player.CharacterAdded:Wait())

