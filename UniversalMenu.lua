--[[
 Universal Menu v4.1 - FIXED VERSION
 Fixed: Tabs not appearing, added error handling
]]

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

-- Variables
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Rayfield, Window = nil, nil
local ToggleButton = nil
local MenuOpen = false
local Connections = {}
local Config = {}

-- Notify function
local function Notify(title, text, duration)
    duration = duration or 4
    pcall(function()
        if Rayfield then
            Rayfield:Notify({Title = title, Content = text, Duration = duration})
        else
            StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = duration})
        end
    end)
end

-- Cleanup function
local function Cleanup()
    for _, c in pairs(Connections) do
        pcall(function()
            if typeof(c) == "RBXScriptConnection" then c:Disconnect()
            elseif type(c) == "thread" then task.cancel(c) end
        end)
    end
    pcall(function() if ToggleButton then ToggleButton:Destroy() end end)
    pcall(function() if Window then Window:Destroy() end end)
    pcall(function() if Rayfield then Rayfield:Destroy() end end)
end

-- Load Rayfield UI
local success, RayfieldLib = pcall(function()
    return loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
end)

if not success or not RayfieldLib then
    Notify("Error", "Failed to load Rayfield UI!", 10)
    return
end

Rayfield = RayfieldLib

-- Create Window with minimal config first
Window = Rayfield:CreateWindow({
    Name = "Universal Menu v4.1",
    LoadingTitle = "Universal Menu",
    LoadingSubtitle = "Loading...",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "UniversalMenu",
        FileName = "Config"
    },
    KeySystem = false
})

-- AIMBOT SYSTEM
local Aimbot = {
    Enabled = false,
    TeamCheck = false,
    LockPart = "Head",
    TriggerKey = Enum.UserInputType.MouseButton2,
    Toggle = false,
    Running = false,
    Locked = nil,
    FOV = 120,
    ShowFOV = true,
    Smoothness = 0
}

local FOVCircle = Drawing.new("Circle")
FOVCircle.Visible = false
FOVCircle.Color = Color3.fromRGB(255, 255, 255)
FOVCircle.Thickness = 1
FOVCircle.NumSides = 32
FOVCircle.Radius = 120

function Aimbot.GetClosest()
    local closest, dist = nil, Aimbot.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and char:FindFirstChild(Aimbot.LockPart)
            if hum and part and hum.Health > 0 then
                if Aimbot.TeamCheck and p.TeamColor == LocalPlayer.TeamColor then continue end
                local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local mag = (UserInputService:GetMouseLocation() - Vector2.new(pos.X, pos.Y)).Magnitude
                    if mag < dist then dist, closest = mag, p end
                end
            end
        end
    end
    return closest
end

RunService.RenderStepped:Connect(function()
    if Aimbot.ShowFOV and Aimbot.Enabled then
        FOVCircle.Visible = true
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Radius = Aimbot.FOV
        FOVCircle.Color = Aimbot.Locked and Color3.fromRGB(255, 150, 150) or Color3.fromRGB(255, 255, 255)
    else
        FOVCircle.Visible = false
    end
    
    if Aimbot.Running and Aimbot.Enabled and Aimbot.Locked then
        local part = Aimbot.Locked.Character and Aimbot.Locked.Character:FindFirstChild(Aimbot.LockPart)
        if part then
            if Aimbot.Smoothness > 0 then
                TweenService:Create(Camera, TweenInfo.new(Aimbot.Smoothness, Enum.EasingStyle.Sine), {
                    CFrame = CFrame.new(Camera.CFrame.Position, part.Position)
                }):Play()
            else
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, part.Position)
            end
        else
            Aimbot.Locked = nil
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if Aimbot.Toggle then
        if input.UserInputType == Aimbot.TriggerKey or input.KeyCode == Aimbot.TriggerKey then
            Aimbot.Running = not Aimbot.Running
            Aimbot.Locked = Aimbot.Running and Aimbot.GetClosest() or nil
        end
    else
        if input.UserInputType == Aimbot.TriggerKey or input.KeyCode == Aimbot.TriggerKey then
            Aimbot.Running = true
            Aimbot.Locked = Aimbot.GetClosest()
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if not Aimbot.Toggle then
        if input.UserInputType == Aimbot.TriggerKey or input.KeyCode == Aimbot.TriggerKey then
            Aimbot.Running = false
            Aimbot.Locked = nil
        end
    end
end)

-- KEY CONVERTER
local function ToKey(str)
    local keys = {
        MouseButton2 = Enum.UserInputType.MouseButton2,
        MouseButton1 = Enum.UserInputType.MouseButton1,
        Q = Enum.KeyCode.Q, E = Enum.KeyCode.E, F = Enum.KeyCode.F,
        LeftControl = Enum.KeyCode.LeftControl,
        LeftShift = Enum.KeyCode.LeftShift,
        Space = Enum.KeyCode.Space
    }
    return keys[str] or Enum.UserInputType.MouseButton2
end

-- CREATE TABS WITH ERROR HANDLING
local function CreateTabs()
    local success, err = pcall(function()
        
        -- COMBAT TAB
        local Combat = Window:CreateTab("Combat", "rbxassetid://7733674079")
        
        Combat:CreateToggle({
            Name = "Enable Aimbot",
            CurrentValue = false,
            Flag = "Aim_Enabled",
            Callback = function(v)
                Aimbot.Enabled = v
                Notify("Aimbot", v and "ON" or "OFF", 3)
            end
        })
        
        Combat:CreateDropdown({
            Name = "Target Part",
            Options = {"Head", "Torso", "HumanoidRootPart"},
            CurrentOption = "Head",
            Flag = "Aim_Part",
            Callback = function(o)
                Aimbot.LockPart = o
            end
        })
        
        Combat:CreateDropdown({
            Name = "Aim Mode",
            Options = {"Hold", "Toggle"},
            CurrentOption = "Hold",
            Flag = "Aim_Mode",
            Callback = function(o)
                Aimbot.Toggle = (o == "Toggle")
            end
        })
        
        Combat:CreateDropdown({
            Name = "Keybind",
            Options = {"MouseButton2", "Q", "E", "F", "LeftControl", "LeftShift"},
            CurrentOption = "MouseButton2",
            Flag = "Aim_Key",
            Callback = function(o)
                Aimbot.TriggerKey = ToKey(o)
            end
        })
        
        Combat:CreateSlider({
            Name = "FOV Size",
            Range = {10, 500},
            Increment = 5,
            CurrentValue = 120,
            Flag = "Aim_FOV",
            Callback = function(v)
                Aimbot.FOV = v
            end
        })
        
        Combat:CreateSlider({
            Name = "Smoothness",
            Range = {0, 1},
            Increment = 0.01,
            CurrentValue = 0,
            Flag = "Aim_Smooth",
            Callback = function(v)
                Aimbot.Smoothness = v
            end
        })
        
        Combat:CreateToggle({
            Name = "Show FOV",
            CurrentValue = true,
            Flag = "Aim_ShowFOV",
            Callback = function(v)
                Aimbot.ShowFOV = v
            end
        })
        
        Combat:CreateToggle({
            Name = "Team Check",
            CurrentValue = false,
            Flag = "Aim_Team",
            Callback = function(v)
                Aimbot.TeamCheck = v
            end
        })
        
        -- AUTO CLICKER
        Config.AutoClicker = false
        Config.CPS = 10
        
        local NetMod = nil
        pcall(function()
            local m = ReplicatedStorage:WaitForChild("Modules", 2)
            if m then
                local n = m:FindFirstChild("Network")
                if n then NetMod = require(n) end
            end
        end)
        
        local function Click()
            if NetMod then
                pcall(function() NetMod:FireServer("Tap", true) end)
            else
                local r = ReplicatedStorage:FindFirstChild("Tap", true)
                if r and r:IsA("RemoteEvent") then r:FireServer(true) end
            end
        end
        
        local function StartClicker()
            if Connections.Clicker then pcall(function() task.cancel(Connections.Clicker) end) end
            Connections.Clicker = task.spawn(function()
                while Config.AutoClicker do
                    Click()
                    task.wait(1 / Config.CPS)
                end
            end)
        end
        
        Combat:CreateToggle({
            Name = "Auto Clicker",
            CurrentValue = false,
            Flag = "AC_Enabled",
            Callback = function(v)
                Config.AutoClicker = v
                Notify("Auto Clicker", v and "ON" or "OFF", 3)
                if v then StartClicker() else if Connections.Clicker then task.cancel(Connections.Clicker) end end
            end
        })
        
        Combat:CreateSlider({
            Name = "CPS",
            Range = {1, 100},
            Increment = 1,
            CurrentValue = 10,
            Flag = "AC_CPS",
            Callback = function(v)
                Config.CPS = v
            end
        })
        
        -- VISUALS TAB
        local Visuals = Window:CreateTab("Visuals", "rbxassetid://7734068321")
        
        Visuals:CreateToggle({
            Name = "Fullbright",
            CurrentValue = false,
            Flag = "Vis_Fullbright",
            Callback = function(v)
                Lighting.Brightness = v and 3 or 1
                Lighting.GlobalShadows = not v
                Lighting.FogEnd = v and 999999 or 1000
            end
        })
        
        Visuals:CreateToggle({
            Name = "Night Mode",
            CurrentValue = false,
            Flag = "Vis_Night",
            Callback = function(v)
                Lighting.ClockTime = v and 0 or 14
            end
        })
        
        Visuals:CreateToggle({
            Name = "No Fog",
            CurrentValue = false,
            Flag = "Vis_NoFog",
            Callback = function(v)
                Lighting.FogEnd = v and 999999 or 1000
            end
        })
        
        -- PLAYER TAB
        local Player = Window:CreateTab("Player", "rbxassetid://7733954760")
        
        Player:CreateSlider({
            Name = "Walk Speed",
            Range = {16, 200},
            Increment = 1,
            CurrentValue = 16,
            Flag = "Plr_Speed",
            Callback = function(v)
                local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h then h.WalkSpeed = v end
            end
        })
        
        Player:CreateSlider({
            Name = "Jump Power",
            Range = {50, 200},
            Increment = 1,
            CurrentValue = 50,
            Flag = "Plr_Jump",
            Callback = function(v)
                local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h then h.JumpPower = v end
            end
        })
        
        Player:CreateSlider({
            Name = "Gravity",
            Range = {0, 200},
            Increment = 1,
            CurrentValue = 196.2,
            Flag = "Plr_Gravity",
            Callback = function(v)
                Workspace.Gravity = v
            end
        })
        
        -- FLY
        Config.Fly = false
        Config.FlySpeed = 50
        local flyConn
        
        Player:CreateToggle({
            Name = "Fly",
            CurrentValue = false,
            Flag = "Plr_Fly",
            Callback = function(v)
                Config.Fly = v
                Notify("Fly", v and "ON (WASD + Space/Shift)" or "OFF", 3)
                if v then
                    flyConn = RunService.RenderStepped:Connect(function()
                        if not Config.Fly then return end
                        local c = LocalPlayer.Character
                        if not c then return end
                        local r = c:FindFirstChild("HumanoidRootPart")
                        if not r then return end
                        local d = Vector3.zero
                        local cf = Camera.CFrame
                        if UserInputService:IsKeyDown(Enum.KeyCode.W) then d = d + cf.LookVector end
                        if UserInputService:IsKeyDown(Enum.KeyCode.S) then d = d - cf.LookVector end
                        if UserInputService:IsKeyDown(Enum.KeyCode.A) then d = d - cf.RightVector end
                        if UserInputService:IsKeyDown(Enum.KeyCode.D) then d = d + cf.RightVector end
                        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then d = d + Vector3.new(0, 1, 0) end
                        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then d = d - Vector3.new(0, 1, 0) end
                        r.Velocity = d.Magnitude > 0 and d.Unit * Config.FlySpeed or Vector3.zero
                    end)
                else
                    if flyConn then flyConn:Disconnect() flyConn = nil end
                end
            end
        })
        
        Player:CreateSlider({
            Name = "Fly Speed",
            Range = {10, 200},
            Increment = 5,
            CurrentValue = 50,
            Flag = "Plr_FlySpeed",
            Callback = function(v)
                Config.FlySpeed = v
            end
        })
        
        -- NOCLIP
        Config.Noclip = false
        local noclipConn
        
        Player:CreateToggle({
            Name = "Noclip",
            CurrentValue = false,
            Flag = "Plr_Noclip",
            Callback = function(v)
                Config.Noclip = v
                Notify("Noclip", v and "ON" or "OFF", 3)
                if v then
                    noclipConn = RunService.Stepped:Connect(function()
                        if not Config.Noclip then return end
                        local c = LocalPlayer.Character
                        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
                    end)
                else
                    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
                end
            end
        })
        
        -- INFINITE JUMP
        Config.InfJump = false
        Player:CreateToggle({
            Name = "Infinite Jump",
            CurrentValue = false,
            Flag = "Plr_InfJump",
            Callback = function(v)
                Config.InfJump = v
            end
        })
        
        UserInputService.JumpRequest:Connect(function()
            if Config.InfJump then
                local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
            end
        end)
        
        -- WORLD TAB
        local World = Window:CreateTab("World", "rbxassetid://7733955511")
        
        World:CreateSlider({
            Name = "Time",
            Range = {0, 24},
            Increment = 0.5,
            CurrentValue = 14,
            Flag = "World_Time",
            Callback = function(v)
                Lighting.ClockTime = v
            end
        })
        
        World:CreateButton({
            Name = "Reset World",
            Callback = function()
                Lighting.Brightness = 1
                Lighting.ClockTime = 14
                Lighting.FogEnd = 1000
                Workspace.Gravity = 196.2
                Notify("World", "Reset", 3)
            end
        })
        
        -- MISC TAB
        local Misc = Window:CreateTab("Misc", "rbxassetid://7734042071")
        
        Config.AntiAFK = false
        Misc:CreateToggle({
            Name = "Anti-AFK",
            CurrentValue = false,
            Flag = "Misc_AntiAFK",
            Callback = function(v)
                Config.AntiAFK = v
                if v then
                    local vu = game:GetService("VirtualUser")
                    Connections.AFK = LocalPlayer.Idled:Connect(function()
                        if Config.AntiAFK then vu:CaptureController() vu:ClickButton2(Vector2.new()) end
                    end)
                else
                    if Connections.AFK then Connections.AFK:Disconnect() end
                end
            end
        })
        
        Misc:CreateButton({
            Name = "Rejoin",
            Callback = function()
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        })
        
        Misc:CreateButton({
            Name = "Server Hop",
            Callback = function()
                local req = request or syn_request or http_request
                if not req then Notify("Error", "HTTP not supported", 3) return end
                local res = req({
                    Url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId),
                    Method = "GET"
                })
                if res and res.Body then
                    local s, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
                    if s and data and data.data then
                        local srvs = {}
                        for _, sv in ipairs(data.data) do if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then table.insert(srvs, sv.id) end end
                        if #srvs > 0 then TeleportService:TeleportToPlaceInstance(game.PlaceId, srvs[math.random(1, #srvs)], LocalPlayer)
                        else Notify("Error", "No servers", 3) end
                    end
                end
            end
        })
        
        Misc:CreateButton({
            Name = "Unload",
            Callback = function()
                Cleanup()
                Notify("Menu", "Unloaded", 3)
            end
        })
        
        Misc:CreateLabel("Universal Menu v4.1")
        Misc:CreateLabel("Fixed Edition")
        
    end)
    
    if not success then
        warn("Failed to create tabs: " .. tostring(err))
        Notify("Error", "Failed to create menu tabs!", 5)
    end
end

-- TOGGLE BUTTON
local function CreateToggle()
    local sg = Instance.new("ScreenGui")
    sg.Name = "UMV4_Toggle"
    sg.Parent = CoreGui
    sg.ResetOnSpawn = false
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 60)
    btn.Position = UDim2.new(0, 10, 0, 10)
    btn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    btn.Text = "MENU"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.Parent = sg
    btn.Active = true
    btn.Draggable = true
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = btn
    
    btn.MouseButton1Click:Connect(function()
        MenuOpen = not MenuOpen
        if MenuOpen then
        if Window and Window.Show then
            Window:Show()
        end
        Notify("Menu", "v4.1 Loaded! Click tabs to navigate.", 4)
    else
        if Window and Window.Hide then
            Window:Hide()
        end
    end
end)

ToggleButton = btn
end

-- INITIALIZE
task.wait(0.5) -- Wait for Rayfield to fully load
CreateTabs()
CreateToggle()
Notify("Menu", "Universal Menu v4.1 Loaded!", 5)
game:BindToClose(Cleanup)
