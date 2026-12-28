--[[
    THEO — KAKU x MEMO-LAU MERGE
    ─────────────────────────────────────────────────────────
    UI       : Theo floating menu (rounded, glow header, sections)
    Anti-Kick: 6 layers (namecall · newindex · hookfunction · GUI cleaner · attr spoof · heartbeat)
    Memo-Lau : PC Spoof · Auto Quit Admin · TP Enemy · Free Cam · Silent Aim · Godmode
    KAKU     : Speed · Noclip · Hitbox · Chams · ESP · FOV Circle · Velocity Clamp
]]

repeat task.wait() until game:IsLoaded()

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")
local StarterGui       = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    AntiKick        = true,
    MaxSafeVelocity = 250,
    MaxLagback      = 35,
    Verbose         = false,

    Godmode         = false,
    SilentAim       = false,
    FOV             = 120,
    FreeCam         = false,
    PCSPoof         = true,
    AutoQuitAdmin   = true,

    SpeedEnabled    = false,
    SpeedValue      = 32,
    Noclip          = false,
    Hitbox          = false,
    HitboxSize      = 20,
    Chams           = true,
    ESP             = true,
    FOVCircle       = true,
}

local function log(...)
    if Config.Verbose then warn("[THEO-AK]", ...) end
end

local function getChar() return LocalPlayer.Character end
local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- ============================================================
-- ANTI-KICK LAYER 1 — GLOBAL NAMECALL
-- ============================================================
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    if not checkcaller() and Config.AntiKick then
        local method = getnamecallmethod()

        if method == "Kick" and (self == LocalPlayer or self == Players) then
            log("blocked Kick"); return nil
        end

        if method == "ChangeState" and typeof(self) == "Instance"
           and self:IsA("Humanoid") then
            local state = ...
            if state == Enum.HumanoidStateType.Dead then
                log("blocked Dead"); return nil
            end
        end

        if method == "PivotTo" and typeof(self) == "Instance"
           and self:IsA("Model") and self == getChar() then
            local cf = ...
            if typeof(cf) == "CFrame" then
                local d = (self:GetPivot().Position - cf.Position).Magnitude
                if d > Config.MaxLagback then
                    log("blocked lagback", math.floor(d)); return nil
                end
            end
        end

        if method == "FireServer" or method == "InvokeServer" then
            if typeof(self) == "Instance" then
                local n = tostring(self.Name):lower()
                if n:find("anticheat") or n:find("alkedion") or n:find("reportmovement")
                   or n:find("suspicious") or n:find("ac_") or n:find("detect")
                   or n:find("movement") or n:find("flag") or n:find("security")
                   or n:find("kick") or n:find("ban") then
                    log("swallowed remote", self.Name); return nil
                end
            end
        end

        if method == "GetMouseLocation" and Config.SilentAim then
            local best, bestD = nil, Config.FOV
            local center = Vector2.new(Camera.ViewportSize.X / 2,
                                       Camera.ViewportSize.Y / 2)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local c = plr.Character
                    local h = c and c:FindFirstChild("Head")
                    if h then
                        local pos, on = Camera:WorldToViewportPoint(h.Position)
                        if on then
                            local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                            if d < bestD then
                                bestD = d
                                best = Vector2.new(pos.X, pos.Y)
                            end
                        end
                    end
                end
            end
            if best then return best end
        end
    end
    return oldNamecall(self, ...)
end))

-- ============================================================
-- ANTI-KICK LAYER 2 — __newindex
-- ============================================================
local oldNewindex
oldNewindex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
    if not checkcaller() and Config.AntiKick then
        if key == "Health" and typeof(self) == "Instance"
           and self:IsA("Humanoid") and typeof(value) == "number"
           and value <= 0 then
            log("blocked Health=0"); return
        end

        if (key == "Velocity" or key == "AssemblyLinearVelocity")
           and typeof(value) == "Vector3"
           and typeof(self) == "Instance"
           and self == getHRP()
           and value.Magnitude > Config.MaxSafeVelocity then
            value = value.Unit * Config.MaxSafeVelocity
        end
    end
    return oldNewindex(self, key, value)
end))

-- ============================================================
-- ANTI-KICK LAYER 3 — DIRECT KICK HOOK
-- ============================================================
pcall(function()
    if hookfunction and LocalPlayer.Kick then
        hookfunction(LocalPlayer.Kick, function() return nil end)
    end
end)

-- ============================================================
-- ANTI-KICK LAYER 4 — KICK GUI CLEANER
-- ============================================================
task.spawn(function()
    while task.wait(0.4) do
        if Config.AntiKick then
            pcall(function()
                local parents = {CoreGui}
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                if pg then table.insert(parents, pg) end
                for _, gui in ipairs(parents) do
                    for _, d in ipairs(gui:GetDescendants()) do
                        if d:IsA("TextLabel") or d:IsA("TextButton")
                           or d:IsA("TextBox") then
                            local t = tostring(d.Text):lower()
                            if t:find("kicked") or t:find("disconnected")
                               or t:find("suspicious movement")
                               or t:find("anticheat") then
                                local p = d.Parent
                                if p then pcall(function() p:Destroy() end) end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- ============================================================
-- ANTI-KICK LAYER 5 — ATTRIBUTE SPOOF
-- ============================================================
task.spawn(function()
    while task.wait(0.5) do
        if Config.AntiKick then
            pcall(function()
                Workspace:SetAttribute("ClientObbyAntiTp", false)
                Workspace:SetAttribute("AnticheatSuspendedRegion", nil)
            end)
        end
    end
end)

-- ============================================================
-- ANTI-KICK LAYER 6 — HEARTBEAT CLAMP
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.AntiKick then return end
    local hum = getHum()
    if hum and hum.Health <= 0 then hum.Health = hum.MaxHealth end
    local hrp = getHRP()
    if hrp then
        local v = hrp.AssemblyLinearVelocity
        if v.Magnitude > Config.MaxSafeVelocity then
            hrp.AssemblyLinearVelocity = v.Unit * Config.MaxSafeVelocity
        end
    end
end)

-- ============================================================
-- PC SPOOF
-- ============================================================
if Config.PCSPoof then
    pcall(function()
        loadstring(game:HttpGet(
            "https://raw.githubusercontent.com/lovsirs/lovsirs5/refs/heads/main/AdonisBypass"
        ))()
    end)
    task.wait(0.5)

    local DEVICE = "Computer"
    local deviceRemote = ReplicatedStorage:WaitForChild("PVP_DeviceReport", 15)
    if deviceRemote then
        local oldCall
        oldCall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if self == deviceRemote and getnamecallmethod() == "FireServer"
               and not checkcaller() then
                return oldCall(self, DEVICE)
            end
            return oldCall(self, ...)
        end))
        deviceRemote:FireServer(DEVICE)
        print("[THEO] PC spoof active — DEVICE=" .. DEVICE)
    else
        warn("[THEO] PVP_DeviceReport not found — PC spoof skipped")
    end
end

-- ============================================================
-- AUTO QUIT ADMIN
-- ============================================================
if Config.AutoQuitAdmin then
    local ADMIN_LIST = {
        "DEVraqtal", "xzxnxnx", "StyxKiller_123", "wyattsdds",
        "beldeyr", "xvxwxvw", "kiezxcc", "notcho_08", "kyosi101",
        "gfghghcug4566", "Y40MINGZ", "wvaisgksv", "aiko_14682", "ncsha90",
    }
    local function isAdmin(name)
        for _, a in ipairs(ADMIN_LIST) do
            if a:lower() == name:lower() then return true end
        end
        return false
    end
    local function checkAdmin(plr, already)
        if plr ~= LocalPlayer and isAdmin(plr.Name) then
            warn("[THEO] Admin detected: " .. plr.Name
                 .. (already and " (present)" or " (joined)"))
            game:Shutdown()
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do checkAdmin(p, true) end
    Players.PlayerAdded:Connect(function(p) checkAdmin(p, false) end)
    print("[THEO] Auto Quit Admin active (" .. #ADMIN_LIST .. " names)")
end

-- ============================================================
-- GODMODE — health-lock only
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.Godmode then return end
    local hum = getHum()
    if hum and hum.MaxHealth > 0 then
        hum.Health = hum.MaxHealth
    end
end)

-- ============================================================
-- TP ENEMY
-- ============================================================
local function nearestEnemy()
    local best, bestD = nil, math.huge
    local root = getHRP()
    if not root then return nil end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local c = plr.Character
            local h = c and c:FindFirstChild("HumanoidRootPart")
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if h and hum and hum.Health > 0 then
                local d = (h.Position - root.Position).Magnitude
                if d < bestD then bestD = d; best = h end
            end
        end
    end
    return best
end

local function smoothTeleport(targetCF, duration)
    duration = duration or 0.18
    local hrp = getHRP()
    if not hrp then return end
    local startCF = hrp.CFrame
    local t0 = tick()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        local a = math.clamp((tick() - t0) / duration, 0, 1)
        hrp.CFrame = startCF:Lerp(targetCF, a)
        if a >= 1 then conn:Disconnect() end
    end)
end

local function tpEnemy()
    local target = nearestEnemy()
    if not target then return end
    smoothTeleport(CFrame.new(target.Position + Vector3.new(0, 0, 3)), 0.18)
end

-- ============================================================
-- FREE CAM
-- ============================================================
local freeCamActive = false
local camConn
local camYaw, camPitch = 0, 0
local camPos = Vector3.new()
local camSpeed = 80

local function startFreeCam()
    if freeCamActive then return end
    freeCamActive = true
    camPos = Camera.CFrame.Position
    camYaw, camPitch = Camera.CFrame:ToEulerAnglesYXZ()
    Camera.CameraType = Enum.CameraType.Scriptable
    camConn = RunService.RenderStepped:Connect(function(dt)
        if not freeCamActive then return end
        local move = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
        if move.Magnitude > 0 then camPos += move.Unit * camSpeed * dt end
        Camera.CFrame = CFrame.new(camPos)
            * CFrame.fromEulerAnglesYXZ(camPitch, camYaw, 0)
    end)
end

local function stopFreeCam()
    freeCamActive = false
    if camConn then camConn:Disconnect(); camConn = nil end
    Camera.CameraType = Enum.CameraType.Custom
end

UserInputService.InputChanged:Connect(function(input)
    if not freeCamActive then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        camYaw   -= input.Delta.X * 0.005
        camPitch = math.clamp(camPitch - input.Delta.Y * 0.005, -1.4, 1.4)
    end
end)

-- ============================================================
-- SPEED / NOCLIP / HITBOX / CHAMS
-- ============================================================
RunService.Heartbeat:Connect(function()
    if Config.SpeedEnabled then
        local hum = getHum()
        if hum then hum.WalkSpeed = Config.SpeedValue end
    end
end)

RunService.Stepped:Connect(function()
    if not Config.Noclip then return end
    local c = getChar()
    if not c then return end
    for _, part in ipairs(c:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end)

RunService.Heartbeat:Connect(function()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        local c = plr.Character
        if not c then continue end

        if Config.Chams then
            if not c:FindFirstChild("TheoHighlight") then
                local h = Instance.new("Highlight")
                h.Name = "TheoHighlight"
                h.FillColor = Color3.fromRGB(0, 200, 255)
                h.OutlineColor = Color3.fromRGB(255, 255, 255)
                h.FillTransparency = 0.5
                h.OutlineTransparency = 0
                h.Parent = c
            end
        else
            local h = c:FindFirstChild("TheoHighlight")
            if h then h:Destroy() end
        end

        local hrp = c:FindFirstChild("HumanoidRootPart")
        if hrp and Config.Hitbox then
            hrp.Size = Vector3.new(Config.HitboxSize, Config.HitboxSize, Config.HitboxSize)
            hrp.Transparency = 0.5
            hrp.CanCollide = false
            hrp.Massless = true
        end
    end
end)

-- ============================================================
-- ESP + FOV CIRCLE
-- ============================================================
local hasDrawing = pcall(function() return Drawing.new("Square") end)
local espObjs = {}

local function updateESP()
    if not hasDrawing then return end
    if not Config.ESP then
        for _, o in pairs(espObjs) do
            for _, d in pairs(o) do
                if typeof(d) == "table" and d.Visible ~= nil then d.Visible = false end
            end
        end
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        local c = plr.Character
        local head = c and c:FindFirstChild("Head")
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if not (head and hrp and hum) then continue end

        local o = espObjs[plr]
        if not o then
            o = {
                box = Drawing.new("Square"),
                name = Drawing.new("Text"),
                hpBg = Drawing.new("Square"),
                hp = Drawing.new("Square"),
            }
            o.box.Thickness = 1
            o.box.Color = Color3.fromRGB(0, 220, 255)
            o.box.Filled = false
            o.name.Size = 14; o.name.Center = true; o.name.Outline = true
            o.name.Color = Color3.fromRGB(255, 255, 255)
            o.hpBg.Filled = true; o.hpBg.Color = Color3.fromRGB(0, 0, 0)
            o.hp.Filled = true;   o.hp.Color = Color3.fromRGB(0, 255, 0)
            espObjs[plr] = o
        end

        local hp1, on1 = Camera:WorldToViewportPoint(head.Position)
        local hp2, on2 = Camera:WorldToViewportPoint(hrp.Position)
        if on1 and on2 then
            local h = math.abs(hp2.Y - hp1.Y) * 2.1
            local w = h * 0.55
            local x, y = hp2.X - w / 2, hp2.Y - h / 2

            o.box.Position = Vector2.new(x, y)
            o.box.Size = Vector2.new(w, h)
            o.box.Visible = true

            o.name.Position = Vector2.new(hp2.X, y - 18)
            o.name.Text = string.format("%s [%d]", plr.Name, math.floor(hum.Health))
            o.name.Visible = true

            local ratio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            o.hpBg.Position = Vector2.new(x - 8, y)
            o.hpBg.Size = Vector2.new(5, h)
            o.hpBg.Visible = true
            o.hp.Position = Vector2.new(x - 8, y + h - h * ratio)
            o.hp.Size = Vector2.new(5, h * ratio)
            o.hp.Visible = true
        else
            o.box.Visible = false; o.name.Visible = false
            o.hpBg.Visible = false; o.hp.Visible = false
        end
    end
end

local fovCircle
if hasDrawing then
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 2
        fovCircle.Color = Color3.fromRGB(0, 220, 255)
        fovCircle.Transparency = 0.7
    end)
end

RunService.RenderStepped:Connect(function()
    updateESP()
    if fovCircle then
        fovCircle.Visible = Config.FOVCircle
        fovCircle.Radius = Config.FOV
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2,
                                         Camera.ViewportSize.Y / 2)
    end
end)

-- ============================================================
-- THEO FLOATING MENU — POLISHED UI
-- ============================================================
local parentGui = LocalPlayer:WaitForChild("PlayerGui")
pcall(function() if gethui then parentGui = gethui() end end)

local screen = Instance.new("ScreenGui")
screen.Name = "TheoUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.Parent = parentGui

-- Palette
local COL = {
    bg      = Color3.fromRGB(14, 16, 24),
    bgSoft  = Color3.fromRGB(22, 25, 36),
    border  = Color3.fromRGB(45, 50, 70),
    accent  = Color3.fromRGB(120, 90, 255),   -- Theo purple
    accent2 = Color3.fromRGB(0, 220, 255),    -- cyan
    text    = Color3.fromRGB(235, 238, 250),
    muted   = Color3.fromRGB(150, 158, 185),
    on      = Color3.fromRGB(70, 200, 150),
    off     = Color3.fromRGB(45, 50, 66),
    danger  = Color3.fromRGB(230, 90, 120),
}

local MAIN_W, MAIN_H = 300, 520

local root = Instance.new("Frame")
root.Name = "TheoRoot"
root.Size = UDim2.new(0, MAIN_W, 0, MAIN_H)
root.Position = UDim2.new(0, 20, 0, 80)
root.BackgroundColor3 = COL.bg
root.BorderSizePixel = 0
root.Parent = screen

local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 14)
rootCorner.Parent = root

local rootStroke = Instance.new("UIStroke")
rootStroke.Color = COL.border
rootStroke.Thickness = 1.2
rootStroke.Transparency = 0.15
rootStroke.Parent = root

-- HEADER
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 52)
header.BackgroundColor3 = COL.bg
header.BorderSizePixel = 0
header.Parent = root
local hdrCorner = Instance.new("UICorner"); hdrCorner.CornerRadius = UDim.new(0, 14); hdrCorner.Parent = header
local hdrBottom = Instance.new("Frame")
hdrBottom.Size = UDim2.new(1, 0, 0, 14)
hdrBottom.Position = UDim2.new(0, 0, 1, -14)
hdrBottom.BackgroundColor3 = COL.bg
hdrBottom.BorderSizePixel = 0
hdrBottom.Parent = header

-- accent glow bar
local glow = Instance.new("Frame")
glow.Size = UDim2.new(1, -24, 0, 2)
glow.Position = UDim2.new(0, 12, 1, -1)
glow.BackgroundColor3 = COL.accent
glow.BorderSizePixel = 0
glow.Parent = header
local glowGrad = Instance.new("UIGradient")
glowGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   COL.accent2),
    ColorSequenceKeypoint.new(0.5, COL.accent),
    ColorSequenceKeypoint.new(1,   COL.accent2),
})
glowGrad.Parent = glow

-- Logo dot
local logo = Instance.new("Frame")
logo.Size = UDim2.new(0, 28, 0, 28)
logo.Position = UDim2.new(0, 16, 0, 12)
logo.BackgroundColor3 = COL.accent
logo.BorderSizePixel = 0
logo.Parent = header
local logoC = Instance.new("UICorner"); logoC.CornerRadius = UDim.new(0, 8); logoC.Parent = logo
local logoG = Instance.new("UIGradient")
logoG.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COL.accent2),
    ColorSequenceKeypoint.new(1, COL.accent),
})
logoG.Rotation = 45
logoG.Parent = logo

local logoText = Instance.new("TextLabel")
logoText.Size = UDim2.new(1, 0, 1, 0)
logoText.BackgroundTransparency = 1
logoText.Text = "T"
logoText.TextColor3 = Color3.fromRGB(255, 255, 255)
logoText.Font = Enum.Font.GothamBlack
logoText.TextSize = 16
logoText.Parent = logo

-- Title
local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 160, 0, 20)
title.Position = UDim2.new(0, 54, 0, 10)
title.BackgroundTransparency = 1
title.Text = "THEO"
title.TextColor3 = COL.text
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0, 160, 0, 14)
subtitle.Position = UDim2.new(0, 54, 0, 28)
subtitle.BackgroundTransparency = 1
subtitle.Text = "kaku × memo-lau"
subtitle.TextColor3 = COL.muted
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 11
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

-- Live status pill
local statusPill = Instance.new("Frame")
statusPill.Size = UDim2.new(0, 62, 0, 22)
statusPill.Position = UDim2.new(1, -74, 0, 15)
statusPill.BackgroundColor3 = COL.bgSoft
statusPill.BorderSizePixel = 0
statusPill.Parent = header
local spC = Instance.new("UICorner"); spC.CornerRadius = UDim.new(1, 0); spC.Parent = statusPill

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 8, 0, 8)
statusDot.Position = UDim2.new(0, 8, 0.5, -4)
statusDot.BackgroundColor3 = COL.on
statusDot.BorderSizePixel = 0
statusDot.Parent = statusPill
local sdC = Instance.new("UICorner"); sdC.CornerRadius = UDim.new(1, 0); sdC.Parent = statusDot

local statusText = Instance.new("TextLabel")
statusText.Size = UDim2.new(1, -22, 1, 0)
statusText.Position = UDim2.new(0, 20, 0, 0)
statusText.BackgroundTransparency = 1
statusText.Text = "LIVE"
statusText.TextColor3 = COL.on
statusText.Font = Enum.Font.GothamBold
statusText.TextSize = 10
statusText.TextXAlignment = Enum.TextXAlignment.Left
statusText.Parent = statusPill

-- Drag behavior
local dragging, dragStart, startPos = false, nil, nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = root.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        root.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

-- Minimize button (small dot next to status)
local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(0, 22, 0, 22)
miniBtn.Position = UDim2.new(1, -100, 0, 15)
miniBtn.BackgroundColor3 = COL.bgSoft
miniBtn.BorderSizePixel = 0
miniBtn.Text = "−"
miniBtn.TextColor3 = COL.muted
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 16
miniBtn.AutoButtonColor = false
miniBtn.Parent = header
local mbC = Instance.new("UICorner"); mbC.CornerRadius = UDim.new(0, 6); mbC.Parent = miniBtn

-- SCROLL BODY
local body = Instance.new("ScrollingFrame")
body.Size = UDim2.new(1, -16, 1, -66)
body.Position = UDim2.new(0, 8, 0, 58)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = COL.accent
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.Parent = root

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = body

local miniState = false
miniBtn.MouseButton1Click:Connect(function()
    miniState = not miniState
    if miniState then
        root.Size = UDim2.new(0, MAIN_W, 0, 52)
        body.Visible = false
        miniBtn.Text = "+"
    else
        root.Size = UDim2.new(0, MAIN_W, 0, MAIN_H)
        body.Visible = true
        miniBtn.Text = "−"
    end
end)

-- Helpers
local function sectionHeader(text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, 22)
    lbl.BackgroundTransparency = 1
    lbl.Text = "  " .. text
    lbl.TextColor3 = COL.muted
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.LayoutOrder = -1
    lbl.Parent = body
    return lbl
end

local function makeToggle(label, key, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 34)
    btn.BackgroundColor3 = Config[key] and COL.on or COL.off
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Parent = body
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = btn

    local labelLbl = Instance.new("TextLabel")
    labelLbl.Size = UDim2.new(1, -50, 1, 0)
    labelLbl.Position = UDim2.new(0, 14, 0, 0)
    labelLbl.BackgroundTransparency = 1
    labelLbl.Text = label
    labelLbl.TextColor3 = COL.text
    labelLbl.Font = Enum.Font.GothamBold
    labelLbl.TextSize = 13
    labelLbl.TextXAlignment = Enum.TextXAlignment.Left
    labelLbl.Parent = btn

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 8, 0, 8)
    dot.Position = UDim2.new(1, -18, 0.5, -4)
    dot.BackgroundColor3 = Config[key] and Color3.fromRGB(255, 255, 255)
                            or Color3.fromRGB(110, 118, 145)
    dot.BorderSizePixel = 0
    dot.Parent = btn
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot

    btn.MouseButton1Click:Connect(function()
        Config[key] = not Config[key]
        btn.BackgroundColor3 = Config[key] and COL.on or COL.off
        dot.BackgroundColor3 = Config[key] and Color3.fromRGB(255, 255, 255)
                                            or Color3.fromRGB(110, 118, 145)
        if onClick then onClick(Config[key]) end
    end)
    return btn
end

local function makeButton(label, color, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 34)
    btn.BackgroundColor3 = color
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Parent = body
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = btn

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -20, 1, 0)
    t.Position = UDim2.new(0, 14, 0, 0)
    t.BackgroundTransparency = 1
    t.Text = label
    t.TextColor3 = Color3.fromRGB(255, 255, 255)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 13
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = btn

    btn.MouseButton1Click:Connect(onClick)
    return btn
end

local function makeBox(label, getter, setter, min, max)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -8, 0, 34)
    box.BackgroundColor3 = COL.bgSoft
    box.BorderSizePixel = 0
    box.Text = label .. "  ·  " .. tostring(getter())
    box.TextColor3 = COL.text
    box.Font = Enum.Font.GothamBold
    box.TextSize = 12
    box.ClearTextOnFocus = false
    box.Parent = body
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = box
    box.FocusLost:Connect(function()
        local n = tonumber(box.Text:match("%d+"))
        if n then setter(math.clamp(n, min, max)) end
        box.Text = label .. "  ·  " .. tostring(getter())
    end)
    return box
end

-- SECTIONS + ITEMS

-- 1) PROTECTION
sectionHeader("PROTECTION")
makeToggle("Anti-Kick (6 layers)", "AntiKick")
makeToggle("Godmode (safe)", "Godmode")
makeToggle("Auto Quit Admin", "AutoQuitAdmin")
makeBox("Max Velocity",
    function() return Config.MaxSafeVelocity end,
    function(v) Config.MaxSafeVelocity = v end,
    50, 500)

-- 2) COMBAT
sectionHeader("COMBAT")
makeToggle("Silent Aim", "SilentAim")
makeButton("TP ENEMY  →", COL.accent, function() tpEnemy() end)
makeBox("FOV",
    function() return Config.FOV end,
    function(v) Config.FOV = v end,
    20, 400)
makeToggle("Hitbox", "Hitbox")
makeToggle("Chams", "Chams")
makeToggle("ESP", "ESP")
makeToggle("FOV Circle", "FOVCircle")

-- 3) MOVEMENT
sectionHeader("MOVEMENT")
makeToggle("Speed", "SpeedEnabled")
makeBox("Speed Value",
    function() return Config.SpeedValue end,
    function(v) Config.SpeedValue = v end,
    16, 200)
makeToggle("Noclip", "Noclip")
makeToggle("Free Cam", "FreeCam", function(v)
    if v then startFreeCam() else stopFreeCam() end
end)

-- 4) STATUS FOOTER
local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -8, 0, 22)
footer.BackgroundTransparency = 1
footer.Text = "  Theo · merged build · v1.0"
footer.TextColor3 = COL.muted
footer.Font = Enum.Font.Gotham
footer.TextSize = 10
footer.TextXAlignment = Enum.TextXAlignment.Left
footer.Parent = body

-- ============================================================
-- NOTIFY + LOG
-- ============================================================
pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "Theo",
        Text = "Loaded. Anti-kick + 6 Memo features + KAKU extras.",
        Duration = 5,
    })
end)

print("[THEO] floating menu loaded")
print("[THEO] AntiKick=" .. tostring(Config.AntiKick)
      .. " Godmode=" .. tostring(Config.Godmode)
      .. " SilentAim=" .. tostring(Config.SilentAim)
      .. " MaxSafeVelocity=" .. tostring(Config.MaxSafeVelocity))