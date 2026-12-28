--[[
    KAKU x MEMO-LAU — TRUE MERGE
    ─────────────────────────────────────────────────────────
    ANTI-KICK (6 layers):
      1. __namecall     — Kick / Dead / PivotTo / AC remotes
      2. __newindex     — Health=0 / velocity clamp
      3. hookfunction   — LocalPlayer.Kick
      4. GUI cleaner    — kick screen destroy
      5. attr spoof     — ClientObbyAntiTp / AnticheatSuspendedRegion
      6. Heartbeat      — health lock + velocity clamp

    MEMO-LAU FEATURES (merged in):
      · PC Spoof        · Auto Quit Admin   · TP Enemy
      · Free Cam        · Silent Aim        · Godmode (safe)

    KAKU EXTRAS (kept):
      · Speed  · Noclip  · Hitbox  · Chams  · ESP  · FOV Circle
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

    -- Memo-Lau features
    Godmode         = false,
    SilentAim       = false,
    FOV             = 120,
    FreeCam         = false,
    PCSPoof         = true,
    AutoQuitAdmin   = true,

    -- KAKU extras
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
    if Config.Verbose then warn("[KAKU-AK]", ...) end
end

local function getChar()
    return LocalPlayer.Character
end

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

        -- Silent Aim (Memo-Lau logic — mouse-location redirect)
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
-- MEMO-LAU — PC SPOOF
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
        print("[KAKU] PC spoof active — DEVICE=" .. DEVICE)
    else
        warn("[KAKU] PVP_DeviceReport not found — PC spoof skipped")
    end
end

-- ============================================================
-- MEMO-LAU — AUTO QUIT ADMIN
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
            warn("[KAKU] Admin detected: " .. plr.Name
                 .. (already and " (present)" or " (joined)"))
            game:Shutdown()
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do checkAdmin(p, true) end
    Players.PlayerAdded:Connect(function(p) checkAdmin(p, false) end)
    print("[KAKU] Auto Quit Admin active (" .. #ADMIN_LIST .. " names)")
end

-- ============================================================
-- MEMO-LAU — GODMODE (health-lock only, no velocity spike)
-- ============================================================
RunService.Heartbeat:Connect(function()
    if not Config.Godmode then return end
    local hum = getHum()
    if hum and hum.MaxHealth > 0 then
        hum.Health = hum.MaxHealth
    end
end)

-- ============================================================
-- MEMO-LAU — TP ENEMY (smooth lerp, anti-lagback)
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
    local dest = target.Position + Vector3.new(0, 0, 3)
    smoothTeleport(CFrame.new(dest), 0.18)
end

-- ============================================================
-- MEMO-LAU — FREE CAM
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
-- KAKU EXTRAS — SPEED / NOCLIP / HITBOX / CHAMS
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
            if not c:FindFirstChild("KakuHighlight") then
                local h = Instance.new("Highlight")
                h.Name = "KakuHighlight"
                h.FillColor = Color3.fromRGB(0, 200, 255)
                h.OutlineColor = Color3.fromRGB(255, 255, 255)
                h.FillTransparency = 0.5
                h.OutlineTransparency = 0
                h.Parent = c
            end
        else
            local h = c:FindFirstChild("KakuHighlight")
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
-- KAKU EXTRAS — ESP + FOV CIRCLE (Drawing)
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
            o.box.Color = Color3.fromRGB(0, 255, 255)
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
        fovCircle.Color = Color3.fromRGB(0, 255, 255)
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
-- UI
-- ============================================================
local parentGui = LocalPlayer:WaitForChild("PlayerGui")
pcall(function() if gethui then parentGui = gethui() end end)

local screen = Instance.new("ScreenGui")
screen.Name = "KakuMemoUI"
screen.ResetOnSpawn = false
screen.Parent = parentGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 270, 0, 500)
frame.Position = UDim2.new(0, 20, 0, 80)
frame.BackgroundColor3 = Color3.fromRGB(15, 18, 24)
frame.BorderSizePixel = 0
frame.Parent = screen

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
title.BorderSizePixel = 0
title.Text = "KAKU x MEMO-LAU"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = frame

local dragging, dragStart, startPos = false, nil, nil
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -34)
scroll.Position = UDim2.new(0, 0, 0, 34)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 800)
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local function addToggle(label, key, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 32)
    btn.Position = UDim2.new(0, 8, 0, 0)
    btn.BackgroundColor3 = Config[key] and Color3.fromRGB(0, 140, 90)
                         or Color3.fromRGB(30, 34, 42)
    btn.BorderSizePixel = 0
    btn.Text = string.format("%s: %s", label, tostring(Config[key]))
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(function()
        Config[key] = not Config[key]
        btn.Text = string.format("%s: %s", label, tostring(Config[key]))
        btn.BackgroundColor3 = Config[key] and Color3.fromRGB(0, 140, 90)
                             or Color3.fromRGB(30, 34, 42)
        if onClick then onClick(Config[key]) end
    end)
    return btn
end

-- Anti-kick layer
addToggle("AntiKick",    "AntiKick")

-- Memo-Lau features
addToggle("Godmode",     "Godmode")
addToggle("Silent Aim",  "SilentAim")
addToggle("Auto Quit Admin", "AutoQuitAdmin")
addToggle("Free Cam",    "FreeCam", function(v)
    if v then startFreeCam() else stopFreeCam() end
end)

-- One-shot TP button (not toggle — action on click)
do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 32)
    btn.Position = UDim2.new(0, 8, 0, 0)
    btn.BackgroundColor3 = Color3.fromRGB(120, 40, 180)
    btn.BorderSizePixel = 0
    btn.Text = "TP ENEMY (one-shot)"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(function() tpEnemy() end)
end

-- KAKU extras
addToggle("Speed",       "SpeedEnabled")
addToggle("Noclip",      "Noclip")
addToggle("Hitbox",      "Hitbox")
addToggle("Chams",       "Chams")
addToggle("ESP",         "ESP")
addToggle("FOV Circle",  "FOVCircle")

-- Value boxes
local function addBox(label, getter, setter, min, max)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -16, 0, 32)
    box.Position = UDim2.new(0, 8, 0, 0)
    box.BackgroundColor3 = Color3.fromRGB(30, 34, 42)
    box.BorderSizePixel = 0
    box.Text = label .. ": " .. tostring(getter())
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.GothamBold
    box.TextSize = 13
    box.Parent = scroll
    box.FocusLost:Connect(function()
        local n = tonumber(box.Text:match("%d+"))
        if n then setter(math.clamp(n, min, max)) end
        box.Text = label .. ": " .. tostring(getter())
    end)
end

addBox("Speed Value",
    function() return Config.SpeedValue end,
    function(v) Config.SpeedValue = v end,
    16, 200)

addBox("FOV",
    function() return Config.FOV end,
    function(v) Config.FOV = v end,
    20, 400)

addBox("Max Velocity",
    function() return Config.MaxSafeVelocity end,
    function(v) Config.MaxSafeVelocity = v end,
    50, 500)

-- ============================================================
-- NOTIFY + LOG
-- ============================================================
pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "KAKU x MEMO-LAU",
        Text = "Loaded. Anti-kick + 6 Memo features + KAKU extras.",
        Duration = 5,
    })
end)

print("[KAKU] TRUE MERGE loaded")
print("[KAKU] AntiKick=" .. tostring(Config.AntiKick)
      .. " Godmode=" .. tostring(Config.Godmode)
      .. " SilentAim=" .. tostring(Config.SilentAim)
      .. " MaxSafeVelocity=" .. tostring(Config.MaxSafeVelocity))