--[[
    ALADIA PVP - JUT FUSION (VESSEL REBUILD)
    Features: Silent Aim, Aimbot (Max 100), FOV 1000, Noclip (Fixed), ESP, Device Spoofer.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- 1. SPOOFER (Galing sa binigay mo)
task.spawn(function()
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/lovsirs/lovsirs5/refs/heads/main/AdonisBypass'))()
        wait(1)
        local SPOOF_AS = "PC"
        local remote = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("UpdateDevice")
        local old
        old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if self == remote and getnamecallmethod() == "FireServer" and not checkcaller() then
                return old(self, SPOOF_AS)
            end
            return old(self, ...)
        end))
        remote:FireServer(SPOOF_AS)
    end)
end)

-- 2. CONFIG & VARIABLES
local Config = {
    SilentAim = false, FovSize = 300, WallCheck = true,
    Aimbot = false, AimbotSmooth = 100, -- 100 = Instant Snap
    ESP = false, Noclip = false
}
local SilentTarget = nil
local NoclipConn = nil
local ESPObjects = {}

-- 3. TEAM CHECK
local function IsTeammate(TargetPlayer)
    if not TargetPlayer or TargetPlayer == LocalPlayer then return true end
    local LC = LocalPlayer.Character
    local TC = TargetPlayer.Character
    if LC and TC then
        local LM, TM = LC:GetAttribute("MatchId"), TC:GetAttribute("MatchId")
        if LM ~= nil or TM ~= nil then
            local LT, TT = LC:GetAttribute("PvPTeam"), TC:GetAttribute("PvPTeam")
            return LM ~= nil and LM == TM and LT ~= nil and TT ~= nil and LT == TT
        end
    end
    return LocalPlayer.Team ~= nil and TargetPlayer.Team == LocalPlayer.Team
end

-- 4. WALL CHECK & TARGETING
local function IsVisible(targetPart)
    if not targetPart then return false end
    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character, targetPart.Parent }
    local result = Workspace:Raycast(origin, direction, rayParams)
    return result == nil
end

local function GetTarget()
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    local bestPart, bestScore = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not IsTeammate(p) and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local head = p.Character:FindFirstChild("Head")
            if hum and hum.Health > 0 and head and not p.Character:FindFirstChildOfClass("ForceField") then
                if Config.WallCheck and not IsVisible(head) then continue end
                local scr, on = Camera:WorldToViewportPoint(head.Position)
                if on and scr.Z > 0 then
                    local dSq = (scr.X-center.X)^2 + (scr.Y-center.Y)^2
                    if dSq <= Config.FovSize^2 and dSq < bestScore then
                        bestScore = dSq; bestPart = head
                    end
                end
            end
        end
    end
    return bestPart
end

-- 5. SILENT AIM (Hook)
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and Config.SilentAim and SilentTarget then
        if method == "Raycast" then
            local args = {...}
            if typeof(args[2]) == "Vector3" and args[2].Magnitude > 25 then
                args[2] = (SilentTarget.Position - args[1]).Unit * args[2].Magnitude
                return oldNamecall(self, unpack(args))
            end
        elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" then
            local args = {...}
            if typeof(args[1]) == "Ray" and args[1].Direction.Magnitude > 25 then
                args[1] = Ray.new(args[1].Origin, (SilentTarget.Position - args[1].Origin).Unit * args[1].Direction.Magnitude)
                return oldNamecall(self, unpack(args))
            end
        elseif method == "FireServer" or method == "InvokeServer" then
            local args = {...}
            for i, v in pairs(args) do
                if typeof(v) == "CFrame" and v.Position.Magnitude > 1 then
                    args[i] = CFrame.lookAt(v.Position, SilentTarget.Position)
                end
            end
            return oldNamecall(self, unpack(args))
        end
    end
    return oldNamecall(self, ...)
end)

-- 6. ESP FUNCTION
local function UpdateESP()
    if not Config.ESP then
        for _, obj in pairs(ESPObjects) do if obj then obj:Destroy() end end
        table.clear(ESPObjects)
        return
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not IsTeammate(p) and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                if not ESPObjects[p] or not ESPObjects[p].Parent then
                    local hl = Instance.new("Highlight")
                    hl.Name = "AladiaESP"
                    hl.FillColor = Color3.fromRGB(255, 0, 0)
                    hl.FillTransparency = 0.5
                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Adornee = p.Character
                    hl.Parent = p.Character
                    ESPObjects[p] = hl
                else
                    ESPObjects[p].Adornee = p.Character
                end
            elseif ESPObjects[p] then
                ESPObjects[p]:Destroy()
                ESPObjects[p] = nil
            end
        elseif ESPObjects[p] then
            ESPObjects[p]:Destroy()
            ESPObjects[p] = nil
        end
    end
end

-- 7. MAIN RENDER LOOP
RunService.RenderStepped:Connect(function(dt)
    if Config.SilentAim then SilentTarget = GetTarget() else SilentTarget = nil end
    local targetPart = GetTarget()

    -- Aiming Logic
    if targetPart and not Config.SilentAim then
        if Config.Aimbot then
            -- 100 = Instant snap, 1 = Slow smooth
            local smoothFactor = math.clamp(Config.AimbotSmooth / 100, 0.01, 1)
            local newCFrame = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
            Camera.CFrame = Camera.CFrame:Lerp(newCFrame, smoothFactor)
        end
    end

    UpdateESP()
end)

-- 8. NOCLIP LOGIC (FIXED)
local function ToggleNoclip(state)
    if NoclipConn then NoclipConn:Disconnect(); NoclipConn = nil end
    if not state then
        local char = LocalPlayer.Character
        if char then 
            for _, part in ipairs(char:GetDescendants()) do 
                if part:IsA("BasePart") then 
                    part.CanCollide = true -- Ibalik sa normal pag in-off
                end 
            end 
        end
        return
    end
    NoclipConn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do 
            if part:IsA("BasePart") and part.CanCollide then 
                part.CanCollide = false 
            end 
        end
    end)
end

-- ==========================================
-- 9. UI LIBRARY (Gaya sa Jut v1.2)
-- ==========================================
local Theme = {
    Background = Color3.fromRGB(15, 15, 18),
    Sidebar = Color3.fromRGB(22, 22, 28),
    Element = Color3.fromRGB(30, 30, 38),
    Text = Color3.fromRGB(255, 255, 255),
    TextDim = Color3.fromRGB(150, 150, 160),
    Accent = Color3.fromRGB(255, 60, 90), -- Red/Pink
}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AladiaUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local Icon = Instance.new("TextButton")
Icon.Size = UDim2.new(0, 45, 0, 45)
Icon.Position = UDim2.new(0, 20, 0.5, -22)
Icon.BackgroundColor3 = Theme.Accent
Icon.Text = "A"
Icon.TextColor3 = Theme.Text
Icon.Font = Enum.Font.GothamBlack
Icon.TextSize = 24
Icon.Parent = ScreenGui
Instance.new("UICorner", Icon).CornerRadius = UDim.new(1, 0)

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 500, 0, 340)
Main.Position = UDim2.new(0.5, -250, 0.5, -170)
Main.BackgroundColor3 = Theme.Background
Main.BorderSizePixel = 0
Main.Visible = false
Main.Active = true
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 40)
TopBar.BackgroundColor3 = Theme.Sidebar
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)
local TopBarFix = Instance.new("Frame")
TopBarFix.Size = UDim2.new(1, 0, 0, 10)
TopBarFix.Position = UDim2.new(0, 0, 1, -10)
TopBarFix.BackgroundColor3 = Theme.Sidebar
TopBarFix.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -100, 1, 0)
Title.Position = UDim2.new(0, 20, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "ALADIA PVP - JUT"
Title.TextColor3 = Theme.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -40, 0.5, -15)
CloseBtn.BackgroundColor3 = Theme.Accent
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Theme.Text
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 8)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 120, 1, -50)
Sidebar.Position = UDim2.new(0, 10, 0, 45)
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.Parent = Main
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 8)
Instance.new("UIListLayout", Sidebar).Padding = UDim.new(0, 5)

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -140, 1, -50)
Content.Position = UDim2.new(0, 130, 0, 45)
Content.BackgroundColor3 = Theme.Background
Content.Parent = Main

local Pages = {}
local function CreateTab(name)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 2
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = Content
    Instance.new("UIListLayout", page).Padding = UDim.new(0, 8)
    Pages[name] = page

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 30)
    btn.BackgroundColor3 = Theme.Element
    btn.Text = name
    btn.TextColor3 = Theme.TextDim
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = Sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.MouseButton1Click:Connect(function()
        for _, p in pairs(Pages) do p.Visible = false end
        page.Visible = true
        for _, c in pairs(Sidebar:GetChildren()) do
            if c:IsA("TextButton") then c.BackgroundColor3 = Theme.Element; c.TextColor3 = Theme.TextDim end
        end
        btn.BackgroundColor3 = Theme.Accent
        btn.TextColor3 = Theme.Text
    end)
    return page
end

local function CreateToggle(parent, text, default, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = Theme.Element
    btn.Text = ""
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -60, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Theme.Text
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = btn

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 36, 0, 18)
    track.Position = UDim2.new(1, -46, 0.5, -9)
    track.BackgroundColor3 = default and Theme.Accent or Theme.Element
    track.Parent = btn
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Theme.Text
    knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local isOn = default
    btn.MouseButton1Click:Connect(function()
        isOn = not isOn
        TweenService:Create(track, TweenInfo.new(0.2), {BackgroundColor3 = isOn and Theme.Accent or Theme.Element}):Play()
        TweenService:Create(knob, TweenInfo.new(0.2), {Position = isOn and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)}):Play()
        callback(isOn)
    end)
end

local function CreateSlider(parent, text, min, max, default, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 45)
    frame.BackgroundColor3 = Theme.Element
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.7, 0, 0, 20)
    label.Position = UDim2.new(0, 12, 0, 4)
    label.BackgroundTransparency = 1
    label.Text = text .. ": " .. default
    label.TextColor3 = Theme.Text
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 4)
    bar.Position = UDim2.new(0, 12, 1, -15)
    bar.BackgroundColor3 = Theme.Sidebar
    bar.Parent = frame
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local val = math.floor(min + (max-min)*rel + 0.5)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            label.Text = text .. ": " .. val
            callback(val)
        end
    end)
end

local CombatTab = CreateTab("Combat")
local VisualTab = CreateTab("Visual")
local MiscTab = CreateTab("Misc")

local function SelectTab(page, btn)
    for _, p in pairs(Pages) do p.Visible = false end
    page.Visible = true
    for _, c in pairs(Sidebar:GetChildren()) do
        if c:IsA("TextButton") then c.BackgroundColor3 = Theme.Element; c.TextColor3 = Theme.TextDim end
    end
    btn.BackgroundColor3 = Theme.Accent
    btn.TextColor3 = Theme.Text
end

local btnCombat = CreateTab("Combat") -- Dummy to get the btn
for _, c in pairs(Sidebar:GetChildren()) do
    if c:IsA("TextButton") and c.Text == "Combat" then btnCombat = c end
end
SelectTab(CombatTab, btnCombat)

CreateToggle(CombatTab, "Silent Aim", false, function(v) Config.SilentAim = v end)
CreateToggle(CombatTab, "Aimbot", false, function(v) Config.Aimbot = v end)
CreateSlider(CombatTab, "Aimbot Smooth (Max 100)", 1, 100, 100, function(v) Config.AimbotSmooth = v end)
CreateSlider(CombatTab, "FOV Size (Max 1000)", 100, 1000, 300, function(v) Config.FovSize = v end)
CreateToggle(CombatTab, "Wall Check", true, function(v) Config.WallCheck = v end)

CreateToggle(VisualTab, "ESP (Highlight)", false, function(v) Config.ESP = v end)

CreateToggle(MiscTab, "Noclip (Anti-Lubak)", false, function(v) Config.Noclip = v; ToggleNoclip(v) end)

-- Dragging Logic
local dragging, dragInput, dragStart, startPos
TopBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = Main.Position
    end
end)
TopBar.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
TopBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

Icon.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)