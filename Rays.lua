

--[[
    RAYS.WIN – SPEED BYPASS v1.0
    GUI cloned from image: "Rays.Win | PC MODE | STATUS: DISABLED"
    Features:
    - Toggle keybind: CapsLock
    - 6 presets with custom speeds
    - Anti-cheat bypass (velocity + walkspeed + network spoof)
    - Draggable GUI with preset selection
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

-- ========== CONFIG ==========
local CONFIG_PATH = "Rayswin/config.json"
local isEnabled = false
local currentPreset = "Low Ping 1"

-- Preset speeds (walkspeed + additional velocity boost)
local PRESETS = {
    ["Low Ping 1"] = { walkspeed = 24, velocityBoost = 0, color = Color3.fromRGB(100, 200, 255) },
    ["Low Ping 2"] = { walkspeed = 32, velocityBoost = 0, color = Color3.fromRGB(80, 180, 255) },
    ["High Ping 1"] = { walkspeed = 45, velocityBoost = 15, color = Color3.fromRGB(255, 150, 100) },
    ["High Ping 2"] = { walkspeed = 60, velocityBoost = 25, color = Color3.fromRGB(255, 120, 80) },
    ["Demon 1"] = { walkspeed = 85, velocityBoost = 40, color = Color3.fromRGB(255, 50, 50) },
    ["Demon 2"] = { walkspeed = 120, velocityBoost = 60, color = Color3.fromRGB(200, 20, 20) }
}

-- Anti-cheat bypass settings
local bypassMethods = {
    useVelocity = true,      -- override velocity every frame
    useWalkSpeed = true,     -- set Humanoid.WalkSpeed
    spoofNetwork = true      -- send fake network updates
}

local currentConnections = {
    velocityOverride = nil,
    networkSpoof = nil
}

-- ========== SAVE/LOAD ==========
local function saveConfig()
    pcall(function()
        if not isfolder("RaysWin") then makefolder("WarexWin") end
        local config = {
            isEnabled = isEnabled,
            currentPreset = currentPreset
        }
        writefile(CONFIG_PATH, HttpService:JSONEncode(config))
    end)
end

local function loadConfig()
    local success, data = pcall(function()
        if isfile(CONFIG_PATH) then
            return HttpService:JSONDecode(readfile(CONFIG_PATH))
        end
        return nil
    end)
    if success and data then
        if data.isEnabled ~= nil then isEnabled = data.isEnabled end
        if data.currentPreset then currentPreset = data.currentPreset end
    end
end

-- ========== SPEED BYPASS CORE ==========
local function applySpeed()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not (hum and root) then return end
    
    local preset = PRESETS[currentPreset]
    if not preset then return end
    
    local targetSpeed = preset.walkspeed
    local velocityAdd = preset.velocityBoost
    
    -- Method 1: Walkspeed
    if bypassMethods.useWalkSpeed then
        hum.WalkSpeed = targetSpeed
    end
    
    -- Method 2: Velocity override (anti-cheat bypass)
    if bypassMethods.useVelocity then
        if currentConnections.velocityOverride then
            currentConnections.velocityOverride:Disconnect()
        end
        currentConnections.velocityOverride = RunService.Heartbeat:Connect(function()
            if not isEnabled then return end
            local char2 = LP.Character
            if not char2 then return end
            local root2 = char2:FindFirstChild("HumanoidRootPart")
            local hum2 = char2:FindFirstChildOfClass("Humanoid")
            if root2 and hum2 and hum2:GetState() ~= Enum.HumanoidStateType.Dead then
                local moveDirection = hum2.MoveDirection
                if moveDirection.Magnitude > 0 then
                    local extraVel = moveDirection * velocityAdd
                    root2.Velocity = root2.Velocity + extraVel
                    -- Also override assembly velocity for some anti-cheats
                    if root2.AssemblyLinearVelocity then
                        root2.AssemblyLinearVelocity = root2.AssemblyLinearVelocity + extraVel
                    end
                end
            end
        end)
    end
    
    -- Method 3: Network spoof (fake low ping / high ping)
    if bypassMethods.spoofNetwork then
        if currentConnections.networkSpoof then
            currentConnections.networkSpoof:Disconnect()
        end
        currentConnections.networkSpoof = RunService.RenderStepped:Connect(function()
            if not isEnabled then return end
            -- Spoof character network ownership to reduce rubberbanding
            pcall(function()
                if root and root:IsA("BasePart") then
                    -- Force network ownership to client for smoother movement
                    root:SetNetworkOwner(LP)
                end
            end)
        end)
    end
end

local function stopSpeed()
    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = 16  -- default speed
        end
    end
    
    if currentConnections.velocityOverride then
        currentConnections.velocityOverride:Disconnect()
        currentConnections.velocityOverride = nil
    end
    if currentConnections.networkSpoof then
        currentConnections.networkSpoof:Disconnect()
        currentConnections.networkSpoof = nil
    end
end

local function toggleSpeed()
    isEnabled = not isEnabled
    if isEnabled then
        applySpeed()
    else
        stopSpeed()
    end
    saveConfig()
    return isEnabled
end

local function setPreset(presetName)
    if PRESETS[presetName] then
        currentPreset = presetName
        if isEnabled then
            -- Re-apply speed with new preset
            stopSpeed()
            applySpeed()
        end
        saveConfig()
        return true
    end
    return false
end

-- ========== CHARACTER RESPAWN HANDLER ==========
LP.CharacterAdded:Connect(function()
    task.wait(0.2)
    if isEnabled then
        stopSpeed()
        task.wait(0.1)
        applySpeed()
    end
end)

-- ========== GUI (EXACT CLONE OF YOUR IMAGE) ==========
local sg = Instance.new("ScreenGui")
sg.Name = "SharkyWinGUI"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.Parent = CoreGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 320, 0, 420)
mainFrame.Position = UDim2.new(0.5, -160, 0.5, -210)
mainFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
mainFrame.BackgroundTransparency = 0
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = sg

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 20)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(60, 60, 80)
mainStroke.Thickness = 1.5
mainStroke.Transparency = 0.5
mainStroke.Parent = mainFrame

-- Animated gradient background
local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 15, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 5, 12))
})
gradient.Parent = mainFrame

-- Title: "Sharky.Win"
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 50)
titleLabel.Position = UDim2.new(0, 0, 0, 10)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Sharky.Win"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 28
titleLabel.TextScaled = false
titleLabel.Parent = mainFrame

-- Subtitle: "PC MODE"
local pcModeLabel = Instance.new("TextLabel")
pcModeLabel.Size = UDim2.new(1, 0, 0, 30)
pcModeLabel.Position = UDim2.new(0, 0, 0, 48)
pcModeLabel.BackgroundTransparency = 1
pcModeLabel.Text = "PC MODE"
pcModeLabel.TextColor3 = Color3.fromRGB(150, 150, 180)
pcModeLabel.Font = Enum.Font.Gotham
pcModeLabel.TextSize = 14
pcModeLabel.Parent = mainFrame

-- STATUS line
local statusFrame = Instance.new("Frame")
statusFrame.Size = UDim2.new(0.9, 0, 0, 40)
statusFrame.Position = UDim2.new(0.05, 0, 0, 85)
statusFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
statusFrame.BorderSizePixel = 0
statusFrame.Parent = mainFrame
local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 12)
statusCorner.Parent = statusFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0.6, 0, 1, 0)
statusLabel.Position = UDim2.new(0, 15, 0, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "STATUS:"
statusLabel.TextColor3 = Color3.fromRGB(180, 180, 200)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 14
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusFrame

local statusValue = Instance.new("TextLabel")
statusValue.Size = UDim2.new(0.4, 0, 1, 0)
statusValue.Position = UDim2.new(0.6, 0, 0, 0)
statusValue.BackgroundTransparency = 1
statusValue.Text = isEnabled and "ENABLED" or "DISABLED"
statusValue.TextColor3 = isEnabled and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 100, 100)
statusValue.Font = Enum.Font.GothamBold
statusValue.TextSize = 14
statusValue.TextXAlignment = Enum.TextXAlignment.Right
statusValue.Parent = statusFrame

-- Toggle Keybind line
local keybindFrame = Instance.new("Frame")
keybindFrame.Size = UDim2.new(0.9, 0, 0, 40)
keybindFrame.Position = UDim2.new(0.05, 0, 0, 132)
keybindFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
keybindFrame.BorderSizePixel = 0
keybindFrame.Parent = mainFrame
local keybindCorner = Instance.new("UICorner")
keybindCorner.CornerRadius = UDim.new(0, 12)
keybindCorner.Parent = keybindFrame

local keybindLabel = Instance.new("TextLabel")
keybindLabel.Size = UDim2.new(0.6, 0, 1, 0)
keybindLabel.Position = UDim2.new(0, 15, 0, 0)
keybindLabel.BackgroundTransparency = 1
keybindLabel.Text = "Toggle Keybind:"
keybindLabel.TextColor3 = Color3.fromRGB(180, 180, 200)
keybindLabel.Font = Enum.Font.Gotham
keybindLabel.TextSize = 13
keybindLabel.TextXAlignment = Enum.TextXAlignment.Left
keybindLabel.Parent = keybindFrame

local keybindValue = Instance.new("TextButton")
keybindValue.Size = UDim2.new(0, 80, 0, 28)
keybindValue.Position = UDim2.new(1, -95, 0.5, -14)
keybindValue.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
keybindValue.Text = "CAPSLOCK"
keybindValue.TextColor3 = Color3.fromRGB(255, 200, 100)
keybindValue.Font = Enum.Font.GothamBold
keybindValue.TextSize = 12
keybindValue.AutoButtonColor = false
keybindValue.Parent = keybindFrame
local keybindValueCorner = Instance.new("UICorner")
keybindValueCorner.CornerRadius = UDim.new(0, 8)
keybindValueCorner.Parent = keybindValue

-- PRESETS section title
local presetsTitle = Instance.new("TextLabel")
presetsTitle.Size = UDim2.new(1, 0, 0, 30)
presetsTitle.Position = UDim2.new(0, 0, 0, 182)
presetsTitle.BackgroundTransparency = 1
presetsTitle.Text = "PRESETS"
presetsTitle.TextColor3 = Color3.fromRGB(200, 200, 220)
presetsTitle.Font = Enum.Font.GothamBold
presetsTitle.TextSize = 16
presetsTitle.Parent = mainFrame

-- Preset buttons grid (2 columns, 3 rows)
local presetNames = {"Low Ping 1", "Low Ping 2", "High Ping 1", "High Ping 2", "Demon 1", "Demon 2"}
local presetButtons = {}
local startY = 215
local colWidth = 140
local rowHeight = 48

for i, name in ipairs(presetNames) do
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local x = 20 + (col * colWidth)
    local y = startY + (row * rowHeight)
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 130, 0, 40)
    btn.Position = UDim2.new(0, x, 0, y)
    btn.BackgroundColor3 = (currentPreset == name) and PRESETS[name].color or Color3.fromRGB(25, 25, 35)
    btn.BackgroundTransparency = (currentPreset == name) and 0.2 or 0
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.AutoButtonColor = false
    btn.Parent = mainFrame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 12)
    btnCorner.Parent = btn
    
    local btnStroke = Instance.new("UIStroke")
    btnStroke.Color = Color3.fromRGB(80, 80, 100)
    btnStroke.Thickness = 1
    btnStroke.Transparency = 0.6
    btnStroke.Parent = btn
    
    presetButtons[name] = btn
    
    btn.MouseButton1Click:Connect(function()
        setPreset(name)
        -- Update UI colors
        for presetName, button in pairs(presetButtons) do
            button.BackgroundColor3 = (currentPreset == presetName) and PRESETS[presetName].color or Color3.fromRGB(25, 25, 35)
            button.BackgroundTransparency = (currentPreset == presetName) and 0.2 or 0
        end
        -- Also update status color based on preset? Optional
    end)
end

-- CapsLock keybind indicator
local listeningForKey = false
keybindValue.MouseButton1Click:Connect(function()
    listeningForKey = true
    keybindValue.Text = "..."
    keybindValue.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    task.delay(3, function()
        if listeningForKey then
            listeningForKey = false
            keybindValue.Text = "CAPSLOCK"
            keybindValue.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        end
    end)
end)

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    
    if listeningForKey then
        if input.KeyCode == Enum.KeyCode.CapsLock then
            listeningForKey = false
            keybindValue.Text = "CAPSLOCK"
            keybindValue.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
            -- Toggle is already CapsLock, no change needed
        else
            listeningForKey = false
            keybindValue.Text = "CAPSLOCK"
            keybindValue.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        end
    elseif input.KeyCode == Enum.KeyCode.CapsLock then
        local newState = toggleSpeed()
        statusValue.Text = newState and "ENABLED" or "DISABLED"
        statusValue.TextColor3 = newState and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 100, 100)
        -- Flash effect
        TweenService:Create(statusFrame, TweenInfo.new(0.2), {BackgroundColor3 = newState and Color3.fromRGB(30, 60, 30) or Color3.fromRGB(60, 30, 30)}):Play()
        task.wait(0.2)
        TweenService:Create(statusFrame, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(20, 20, 28)}):Play()
    end
end)

-- Draggable GUI
local dragging = false
local dragStart = nil
local frameStart = nil

mainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        frameStart = mainFrame.Position
    end
end)

mainFrame.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        local newX = frameStart.X.Offset + delta.X
        local newY = frameStart.Y.Offset + delta.Y
        local cam = workspace.CurrentCamera
        local maxX = cam.ViewportSize.X - mainFrame.AbsoluteSize.X
        local maxY = cam.ViewportSize.Y - mainFrame.AbsoluteSize.Y
        newX = math.clamp(newX, 0, math.max(0, maxX))
        newY = math.clamp(newY, 0, math.max(0, maxY))
        mainFrame.Position = UDim2.new(0, newX, 0, newY)
    end
end)

-- ========== INIT ==========
loadConfig()
-- Apply initial preset UI colors
for name, btn in pairs(presetButtons) do
    btn.BackgroundColor3 = (currentPreset == name) and PRESETS[name].color or Color3.fromRGB(25, 25, 35)
    btn.BackgroundTransparency = (currentPreset == name) and 0.2 or 0
end
statusValue.Text = isEnabled and "ENABLED" or "DISABLED"
statusValue.TextColor3 = isEnabled and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 100, 100)

print("🔥 SHARKY.WIN SPEED BYPASS LOADED | Press CAPSLOCK to toggle | Presets: Low Ping 1/2, High Ping 1/2, Demon 1/2")
