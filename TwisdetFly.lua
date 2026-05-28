-- Защита от повторного запуска
if getgenv().CustomFlyLoaded then
    local oldGui = game:GetService("CoreGui"):FindFirstChild("CustomFlyGui")
    if oldGui then oldGui:Destroy() end
    if getgenv().CustomFlyConnection then getgenv().CustomFlyConnection:Disconnect() end
    if getgenv().FullbrightLoop then getgenv().FullbrightLoop:Disconnect() end
    if getgenv().LocalLight then getgenv().LocalLight:Destroy() end
end
getgenv().CustomFlyLoaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer

-- НАСТРОЙКИ
local isFlying = false
local flySpeed = 100 
local isLightEnabled = false
local keysPressed = {W = false, S = false, A = false, D = false, Space = false, LeftShift = false}

-- 1. ИНТЕРФЕЙС (UI-LIST С НАДЕЖНОЙ ОТРИСОВКОЙ)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CustomFlyGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 240, 0, 220)
MainFrame.Position = UDim2.new(0.05, 0, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.ZIndex = 1
MainFrame.Parent = ScreenGui

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
local UIStroke = Instance.new("UIStroke")
UIStroke.Thickness = 1.5
UIStroke.Color = Color3.fromRGB(60, 60, 75)
UIStroke.Parent = MainFrame

local ContentContainer = Instance.new("Frame")
ContentContainer.Size = UDim2.new(1, -20, 1, -20)
ContentContainer.Position = UDim2.new(0, 10, 0, 10)
ContentContainer.BackgroundTransparency = 1
ContentContainer.ZIndex = 2
ContentContainer.Parent = MainFrame

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 8)
ListLayout.Parent = ContentContainer

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 25)
Title.BackgroundTransparency = 1
Title.Text = "HYPER FLY CONTROL"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 14
Title.Font = Enum.Font.GothamBold
Title.LayoutOrder = 1
Title.ZIndex = 3
Title.Parent = ContentContainer

local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(1, 0, 0, 40)
ToggleButton.BackgroundColor3 = Color3.fromRGB(180, 45, 45)
ToggleButton.Text = "FLY: DISABLED"
ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleButton.TextSize = 12
ToggleButton.Font = Enum.Font.GothamBold
ToggleButton.LayoutOrder = 2
ToggleButton.ZIndex = 3
ToggleButton.Parent = ContentContainer

Instance.new("UICorner", ToggleButton).CornerRadius = UDim.new(0, 8)

local LightButton = Instance.new("TextButton")
LightButton.Size = UDim2.new(1, 0, 0, 35)
LightButton.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
LightButton.Text = "LIGHT: DISABLED"
LightButton.TextColor3 = Color3.fromRGB(230, 230, 240)
LightButton.TextSize = 11
LightButton.Font = Enum.Font.GothamBold
LightButton.LayoutOrder = 3
LightButton.ZIndex = 3
LightButton.Parent = ContentContainer

Instance.new("UICorner", LightButton).CornerRadius = UDim.new(0, 6)

local SpeedRow = Instance.new("Frame")
SpeedRow.Size = UDim2.new(1, 0, 0, 35)
SpeedRow.BackgroundTransparency = 1
SpeedRow.LayoutOrder = 4
SpeedRow.ZIndex = 3
SpeedRow.Parent = ContentContainer

local SpeedLabel = Instance.new("TextLabel")
SpeedLabel.Size = UDim2.new(0.6, 0, 1, 0)
SpeedLabel.BackgroundTransparency = 1
SpeedLabel.Text = "СКОРОСТЬ (max 10k):"
SpeedLabel.TextColor3 = Color3.fromRGB(180, 180, 190)
SpeedLabel.TextSize = 11
SpeedLabel.Font = Enum.Font.GothamBold
SpeedLabel.ZIndex = 4
SpeedLabel.Parent = SpeedRow

local SpeedInput = Instance.new("TextBox")
SpeedInput.Size = UDim2.new(0.4, 0, 1, 0)
SpeedInput.Position = UDim2.new(0.6, 0, 0, 0)
SpeedInput.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
SpeedInput.Text = tostring(flySpeed)
SpeedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedInput.TextSize = 12
SpeedInput.Font = Enum.Font.GothamBold
SpeedInput.ZIndex = 4
SpeedInput.Parent = SpeedRow

Instance.new("UICorner", SpeedInput).CornerRadius = UDim.new(0, 6)
local InputStroke = Instance.new("UIStroke")
InputStroke.Thickness = 1
InputStroke.Color = Color3.fromRGB(70, 70, 90)
InputStroke.Parent = SpeedInput


-- 2. МОЩНАЯ ИСХОДНАЯ ЛОГИКА СВЕТА (ОБХОД ЭФФЕКТОВ И КАСТOMНЫЙ ИСТОЧНИК)
local function updateFullbright()
    if isLightEnabled then
        -- Агрессивно убираем темноту и сбрасываем туман
        Lighting.Ambient = Color3.fromRGB(160, 160, 160)
        Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 160)
        Lighting.Brightness = 1.5
        Lighting.GlobalShadows = false
        Lighting.ClockTime = 14 -- Принудительный полдень
        Lighting.FogEnd = 999999 -- Убираем черный туман
        
        -- Выключаем размытие или затемнение от создателей карты
        for _, effect in pairs(Lighting:GetChildren()) do
            if effect:IsA("ColorCorrectionEffect") or effect:IsA("BloomEffect") or effect:IsA("Atmosphere") then
                effect.Enabled = false
            end
        end
        
        -- Создаем кастомный свет вокруг головы (подсветка темных углов)
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("Head") and not getgenv().LocalLight then
            local light = Instance.new("PointLight")
            light.Name = "CheatFullbrightLight"
            light.Brightness = 1.5 -- Не слепит, но идеально подсвечивает
            light.Range = 200 -- Огромный радиус работы
            light.Shadows = false
            light.Parent = char.Head
            getgenv().LocalLight = light
        end
    end
end

local function toggleLight(state)
    isLightEnabled = state
    if isLightEnabled then
        LightButton.Text = "LIGHT: ENABLED"
        LightButton.BackgroundColor3 = Color3.fromRGB(45, 120, 140)
        updateFullbright()
    else
        LightButton.Text = "LIGHT: DISABLED"
        LightButton.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        
        -- Удаляем подсветку
        if getgenv().LocalLight then
            getgenv().LocalLight:Destroy()
            getgenv().LocalLight = nil
        end
        
        -- Включаем обратно эффекты карты
        for _, effect in pairs(Lighting:GetChildren()) do
            if effect:IsA("ColorCorrectionEffect") or effect:IsA("BloomEffect") or effect:IsA("Atmosphere") then
                effect.Enabled = true
            end
        end
    end
end

LightButton.MouseButton1Click:Connect(function()
    toggleLight(not isLightEnabled)
end)

-- Проверка каждую секунду, чтобы перебивать скрипты карты
getgenv().FullbrightLoop = RunService.Heartbeat:Connect(updateFullbright)


-- 3. ВВОД СКОРОСТИ
SpeedInput.FocusLost:Connect(function()
    local inputAmount = tonumber(SpeedInput.Text)
    if inputAmount and inputAmount > 0 then
        if inputAmount > 10000 then inputAmount = 10000 end
        flySpeed = inputAmount
        SpeedInput.Text = tostring(flySpeed)
    else
        SpeedInput.Text = tostring(flySpeed)
    end
end)


-- 4. СТАБИЛЬНЫЙ ЦИКЛ ПОЛЕТА С АНТИ-ПРОВАЛИВАНИЕМ
getgenv().CustomFlyConnection = RunService.RenderStepped:Connect(function(dt)
    local character = LocalPlayer.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local camera = workspace.CurrentCamera
    
    if root and humanoid then
        if not isFlying then 
            if root.Anchored then root.Anchored = false end
            return 
        end
        
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        
        local moveVector = Vector3.new(0, 0, 0)
        if keysPressed.W then moveVector = moveVector + camera.CFrame.LookVector end
        if keysPressed.S then moveVector = moveVector - camera.CFrame.LookVector end
        if keysPressed.D then moveVector = moveVector + camera.CFrame.RightVector end
        if keysPressed.A then moveVector = moveVector - camera.CFrame.RightVector end
        if keysPressed.Space then moveVector = moveVector + Vector3.new(0, 1, 0) end
        if keysPressed.LeftShift then moveVector = moveVector - Vector3.new(0, 1, 0) end
        
        if moveVector.Magnitude > 0 then
            root.Anchored = false
            root.CFrame = root.CFrame + (moveVector.Unit * flySpeed * dt)
        else
            root.Anchored = true
        end
        
        camera.Focus = root.CFrame
    end
end)

local function toggleFly(state)
    isFlying = state
    local character = LocalPlayer.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    
    if root then root.Anchored = false end
    
    if isFlying then
        ToggleButton.Text = "FLY: ENABLED"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(45, 140, 45)
    else
        ToggleButton.Text = "FLY: DISABLED"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(180, 45, 45)
    end
end

ToggleButton.MouseButton1Click:Connect(function()
    toggleFly(not isFlying)
end)

-- СЧИТЫВАНИЕ КЛАВИШ
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    local code = input.KeyCode.Name
    if keysPressed[code] ~= nil then keysPressed[code] = true end
end)

UserInputService.InputEnded:Connect(function(input)
    local code = input.KeyCode.Name
    if keysPressed[code] ~= nil then keysPressed[code] = false end
end)

-- Сброс кастомного источника света при смерти персонажа, чтобы создать новый в новой голове
