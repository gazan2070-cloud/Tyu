--[[
    🔪 ULTIMATE MURDER MYSTERY HELPER v3.0 STABLE
    Полностью стабильная версия с красивым UI
    by Scripting Team
]]

-- Сервисы
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

-- Переменные
local player = Players.LocalPlayer
local character, humanoid, humanoidRootPart

-- Конфигурация
local CONFIG = {
    ESP_MAX_DISTANCE = 150,
    DODGE_DISTANCE = 12,
    DODGE_VELOCITY = 55,
    ANTI_GRAB_DISTANCE = 8,
    ANTI_GRAB_FORCE = 75,
    FARM_COIN_RADIUS = 50,
    FARM_SPEED = 30,
}

-- Состояния
local States = {
    ESP = true,
    AntiGrab = true,
    AutoDodge = true,
    AutoFarm = false,
    MenuOpen = true,
}

-- Статистика
local Stats = {
    collectedCoins = 0,
    dodges = 0,
    grabsBlocked = 0,
}

-- Инициализация персонажа
local function InitCharacter()
    character = player.Character or player.CharacterAdded:Wait()
    humanoid = character:WaitForChild("Humanoid")
    humanoidRootPart = character:WaitForChild("HumanoidRootPart")
end
InitCharacter()

player.CharacterAdded:Connect(function(newChar)
    character = newChar
    humanoid = character:WaitForChild("Humanoid")
    humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    task.wait(0.5)
end)

-- ============================================
-- 🔮 ESP СИСТЕМА (ЛЁГКАЯ И ТОЧНАЯ)
-- ============================================
local espFolder = Instance.new("Folder")
espFolder.Name = "ESP_Folder"
espFolder.Parent = CoreGui

local function getPlayerRole(playerObj)
    if not playerObj.Character then return "Dead" end
    local char = playerObj.Character
    
    for _, item in pairs(char:GetChildren()) do
        if item:IsA("Tool") then
            local name = item.Name:lower()
            if name:find("knife") or name:find("dagger") or name:find("blade") then
                return "Murderer"
            elseif name:find("gun") or name:find("pistol") or name:find("revolver") then
                return "Sheriff"
            end
        end
    end
    
    local backpack = playerObj:FindFirstChild("Backpack")
    if backpack then
        for _, item in pairs(backpack:GetChildren()) do
            if item:IsA("Tool") then
                local name = item.Name:lower()
                if name:find("knife") or name:find("dagger") or name:find("blade") then
                    return "Murderer"
                elseif name:find("gun") or name:find("pistol") or name:find("revolver") then
                    return "Sheriff"
                end
            end
        end
    end
    
    return "Innocent"
end

local function createESP(targetPlayer)
    if not targetPlayer.Character then return end
    local targetChar = targetPlayer.Character
    local targetHead = targetChar:FindFirstChild("Head")
    local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
    if not targetHead or not targetHRP then return end
    
    -- Highlight для подсветки персонажа
    local highlight = Instance.new("Highlight")
    highlight.Name = "ESP_Highlight"
    highlight.FillTransparency = 1
    highlight.OutlineTransparency = 0.3
    highlight.Adornee = targetChar
    highlight.Parent = targetChar
    
    -- Билборд с информацией
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ESP_Billboard"
    billboard.Size = UDim2.new(0, 200, 0, 40)
    billboard.StudsOffset = Vector3.new(0, 3.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = targetHead
    
    -- Красивый фон
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.65
    bg.BorderSizePixel = 0
    bg.Parent = billboard
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = bg
    
    -- Градиент на фоне
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 200))
    })
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.85),
        NumberSequenceKeypoint.new(1, 0.95)
    })
    gradient.Parent = bg
    
    -- Имя и роль
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = targetPlayer.Name
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextSize = 13
    label.Font = Enum.Font.GothamBold
    label.TextStrokeTransparency = 0.5
    label.Parent = bg
    
    -- Обновление
    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not targetPlayer.Character or not targetHead.Parent or not targetHRP.Parent then
            connection:Disconnect()
            if highlight.Parent then highlight:Destroy() end
            if billboard.Parent then billboard:Destroy() end
            return
        end
        
        local role = getPlayerRole(targetPlayer)
        
        -- Цвета по ролям
        local color = Color3.fromRGB(50, 205, 50) -- Зелёный для Innocent
        if role == "Murderer" then
            color = Color3.fromRGB(255, 30, 30) -- Красный
        elseif role == "Sheriff" then
            color = Color3.fromRGB(30, 144, 255) -- Синий
        end
        
        highlight.OutlineColor = color
        
        if character and humanoidRootPart then
            local distance = (humanoidRootPart.Position - targetHRP.Position).Magnitude
            local isVisible = (distance <= CONFIG.ESP_MAX_DISTANCE and States.ESP)
            highlight.Enabled = isVisible
            billboard.Enabled = isVisible
            
            if isVisible then
                label.Text = string.format("%s [%s] - %.1fm", targetPlayer.Name, role, distance)
                label.TextColor3 = color
            end
        end
    end)
end

local function updateESP()
    -- Очистка старых ESP
    for _, child in pairs(espFolder:GetChildren()) do
        child:Destroy()
    end
    
    if not States.ESP then return end
    
    -- Создание ESP для всех игроков
    for _, otherPlayer in pairs(Players:GetPlayers()) do
        if otherPlayer ~= player and otherPlayer.Character then
            createESP(otherPlayer)
        end
    end
end

-- Обновление ESP
Players.PlayerAdded:Connect(function(newPlayer)
    newPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        updateESP()
    end)
    updateESP()
end)
Players.PlayerRemoving:Connect(updateESP)

-- Периодическое обновление ESP (каждые 2 секунды для надёжности)
task.spawn(function()
    while task.wait(2) do
        pcall(updateESP)
    end
end)

-- ============================================
-- 🎯 АВТОУКЛОНЕНИЕ (ИСПРАВЛЕНО)
-- ============================================
local lastDodgeTime = 0
local dodgeCooldown = 0.4

local KNIFE_NAMES = {
    "knife", "dagger", "blade", "sword", "axe", "spear", 
    "cleaver", "scythe", "machete", "katana", "scissors",
    "butcher", "carver", "shank", "shiv", "stiletto"
}

local function isKnife(obj)
    if not obj:IsA("BasePart") then return false end
    if obj.Size.Magnitude > 5 then return false end -- Слишком большой объект
    
    local name = obj.Name:lower()
    for _, knifeName in pairs(KNIFE_NAMES) do
        if name:find(knifeName) then return true end
    end
    
    if obj.Parent then
        local parentName = obj.Parent.Name:lower()
        for _, knifeName in pairs(KNIFE_NAMES) do
            if parentName:find(knifeName) then return true end
        end
    end
    
    return false
end

local function predictDodge()
    if not States.AutoDodge then return end
    if not character or not humanoidRootPart then return end
    if tick() - lastDodgeTime < dodgeCooldown then return end
    
    for _, obj in pairs(Workspace:GetDescendants()) do
        if not obj:IsA("BasePart") then continue end
        if obj.Velocity.Magnitude < 20 then continue end
        if not isKnife(obj) then continue end
        
        local futurePos = obj.Position + obj.Velocity * 0.35
        local distanceToPlayer = (futurePos - humanoidRootPart.Position).Magnitude
        
        if distanceToPlayer < CONFIG.DODGE_DISTANCE then
            local toPlayer = (humanoidRootPart.Position - obj.Position).Unit
            local objDir = obj.Velocity.Unit
            local dotProduct = toPlayer:Dot(objDir)
            
            if dotProduct > 0.7 then
                -- Уклонение в сторону
                local dodgeRight = humanoidRootPart.CFrame.RightVector
                local randomSign = math.random() > 0.5 and 1 or -1
                local dodgeDirection = (dodgeRight * randomSign + Vector3.new(0, 0.3, 0)).Unit
                
                humanoidRootPart.Velocity = dodgeDirection * CONFIG.DODGE_VELOCITY
                humanoid.Jump = true
                lastDodgeTime = tick()
                Stats.dodges = Stats.dodges + 1
                
                print("💨 Уклонение! Всего уклонений:", Stats.dodges)
                break
            end
        end
    end
end

-- ============================================
-- 🛡️ АНТИ-ГРАБ
-- ============================================
local function findMurderer()
    for _, otherPlayer in pairs(Players:GetPlayers()) do
        if otherPlayer ~= player and otherPlayer.Character then
            local role = getPlayerRole(otherPlayer)
            if role == "Murderer" then
                return otherPlayer
            end
        end
    end
    return nil
end

local function antiGrab()
    if not States.AntiGrab then return end
    if not character or not humanoidRootPart then return end
    
    local murderer = findMurderer()
    if not murderer or not murderer.Character then return end
    
    local murdererHRP = murderer.Character:FindFirstChild("HumanoidRootPart")
    if not murdererHRP then return end
    
    local distance = (humanoidRootPart.Position - murdererHRP.Position).Magnitude
    
    -- Проверка анимаций захвата
    local animator = character:FindFirstChild("Animator")
    if animator then
        for _, track in pairs(animator:GetPlayingAnimationTracks()) do
            local animId = track.Animation.AnimationId:lower()
            if animId:find("grab") or animId:find("kill") or animId:find("attack") or animId:find("stab") then
                track:Stop(0)
                local knockbackDir = (humanoidRootPart.Position - murdererHRP.Position).Unit
                humanoidRootPart.Velocity = knockbackDir * CONFIG.ANTI_GRAB_FORCE + Vector3.new(0, 35, 0)
                humanoid.Jump = true
                lastDodgeTime = tick()
                Stats.grabsBlocked = Stats.grabsBlocked + 1
                print("🛡️ Захват предотвращён! Всего:", Stats.grabsBlocked)
                return
            end
        end
    end
    
    -- Превентивная защита при приближении
    if distance < CONFIG.ANTI_GRAB_DISTANCE and tick() - lastDodgeTime > dodgeCooldown then
        local escapeDir = (humanoidRootPart.Position - murdererHRP.Position).Unit
        humanoidRootPart.Velocity = escapeDir * 45 + Vector3.new(0, 25, 0)
        humanoid.Jump = true
        lastDodgeTime = tick()
    end
end

-- ============================================
-- 💰 АВТОФАРМ МОНЕТ
-- ============================================
local farmCoinTarget = nil

local function findBestCoin()
    if not humanoidRootPart then return nil end
    local nearest = nil
    local nearestDist = CONFIG.FARM_COIN_RADIUS
    
    for _, obj in pairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name:lower():find("coin") then
            if obj.Transparency < 1 and obj.Size.Magnitude < 10 then
                local dist = (humanoidRootPart.Position - obj.Position).Magnitude
                if dist < nearestDist then
                    nearest = obj
                    nearestDist = dist
                end
            end
        end
    end
    
    return nearest
end

local function collectCoin(coin)
    if not coin or not coin.Parent then return false end
    
    -- Метод 1: ClickDetector
    local clickDetector = coin:FindFirstChild("ClickDetector")
    if clickDetector then
        fireclickdetector(clickDetector)
        Stats.collectedCoins = Stats.collectedCoins + 1
        return true
    end
    
    -- Метод 2: ProximityPrompt
    local prompt = coin:FindFirstChild("ProximityPrompt")
    if prompt then
        prompt:InputHoldBegin()
        task.wait(0.1)
        prompt:InputHoldEnd()
        Stats.collectedCoins = Stats.collectedCoins + 1
        return true
    end
    
    -- Метод 3: Touch
    if coin:FindFirstChild("TouchInterest") then
        firetouchinterest(coin, humanoidRootPart, 0)
        firetouchinterest(coin, humanoidRootPart, 1)
        Stats.collectedCoins = Stats.collectedCoins + 1
        return true
    end
    
    return false
end

local function farmCoins()
    if not States.AutoFarm or not humanoidRootPart then return end
    
    if not farmCoinTarget or not farmCoinTarget.Parent then
        farmCoinTarget = findBestCoin()
    end
    
    if farmCoinTarget and farmCoinTarget.Parent then
        local distance = (humanoidRootPart.Position - farmCoinTarget.Position).Magnitude
        
        if distance < 5 then
            if collectCoin(farmCoinTarget) then
                print("🪙 Монета собрана! Всего:", Stats.collectedCoins)
                farmCoinTarget = nil
            end
        else
            local direction = (farmCoinTarget.Position - humanoidRootPart.Position).Unit
            humanoidRootPart.Velocity = direction * CONFIG.FARM_SPEED
            
            -- Поворот к монете
            local lookAt = CFrame.lookAt(humanoidRootPart.Position, farmCoinTarget.Position)
            humanoidRootPart.CFrame = humanoidRootPart.CFrame:Lerp(lookAt, 0.2)
        end
    end
end

-- ============================================
-- 🎨 КРАСИВЫЙ UI С ВОЗМОЖНОСТЬЮ ЗАКРЫТИЯ
-- ============================================
local function createUI()
    -- Защита от дублирования
    if CoreGui:FindFirstChild("MurderHelper_MainUI") then
        CoreGui:FindFirstChild("MurderHelper_MainUI"):Destroy()
    end
    
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MurderHelper_MainUI"
    screenGui.Parent = CoreGui
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    -- Главный контейнер
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0, 280, 0, 350)
    mainFrame.Position = UDim2.new(0, 20, 0.5, -175)
    mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    mainFrame.BorderSizePixel = 0
    mainFrame.Visible = true
    mainFrame.Parent = screenGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = mainFrame
    
    -- Тень
    local shadow = Instance.new("ImageLabel")
    shadow.Size = UDim2.new(1, 20, 1, 20)
    shadow.Position = UDim2.new(0, -10, 0, -10)
    shadow.BackgroundTransparency = 1
    shadow.Image = "rbxassetid://6014261993"
    shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
    shadow.ImageTransparency = 0.5
    shadow.ScaleType = Enum.ScaleType.Slice
    shadow.SliceCenter = Rect.new(49, 49, 449, 449)
    shadow.ZIndex = 0
    shadow.Parent = mainFrame
    
    -- Заголовок
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 45)
    header.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    header.BorderSizePixel = 0
    header.Parent = mainFrame
    
    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 12)
    headerCorner.Parent = header
    
    -- Исправление нижних углов заголовка
    local headerFix = Instance.new("Frame")
    headerFix.Size = UDim2.new(1, 0, 0, 12)
    headerFix.Position = UDim2.new(0, 0, 1, -12)
    headerFix.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    headerFix.BorderSizePixel = 0
    headerFix.Parent = header
    
    -- Логотип/заголовок
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0, 200, 1, 0)
    title.Position = UDim2.new(0, 15, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "🔪 MURDER HELPER v3.0"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header
    
    -- Кнопка закрытия
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -40, 0.5, -15)
    closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 16
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.AutoButtonColor = false
    closeBtn.Parent = header
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeBtn
    
    -- Кнопка сворачивания
    local minimizeBtn = Instance.new("TextButton")
    minimizeBtn.Size = UDim2.new(0, 30, 0, 30)
    minimizeBtn.Position = UDim2.new(1, -75, 0.5, -15)
    minimizeBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    minimizeBtn.BorderSizePixel = 0
    minimizeBtn.Text = "−"
    minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minimizeBtn.TextSize = 20
    minimizeBtn.Font = Enum.Font.GothamBold
    minimizeBtn.AutoButtonColor = false
    minimizeBtn.Parent = header
    
    local minCorner = Instance.new("UICorner")
    minCorner.CornerRadius = UDim.new(0, 6)
    minCorner.Parent = minimizeBtn
    
    -- Контейнер для кнопок
    local buttonsFrame = Instance.new("ScrollingFrame")
    buttonsFrame.Size = UDim2.new(1, -20, 1, -100)
    buttonsFrame.Position = UDim2.new(0, 10, 0, 55)
    buttonsFrame.BackgroundTransparency = 1
    buttonsFrame.BorderSizePixel = 0
    buttonsFrame.ScrollBarThickness = 3
    buttonsFrame.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 70)
    buttonsFrame.CanvasSize = UDim2.new(0, 0, 0, 250)
    buttonsFrame.Parent = mainFrame
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 10)
    listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = buttonsFrame
    
    -- Функция создания красивой кнопки
    local function createToggleButton(name, icon, state, callback)
        local button = Instance.new("TextButton")
        button.Size = UDim2.new(1, 0, 0, 42)
        button.BackgroundColor3 = state and Color3.fromRGB(40, 140, 40) or Color3.fromRGB(140, 40, 40)
        button.BorderSizePixel = 0
        button.Text = ""
        button.AutoButtonColor = false
        button.Parent = buttonsFrame
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 8)
        btnCorner.Parent = button
        
        -- Градиент на кнопке
        local btnGradient = Instance.new("UIGradient")
        btnGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 200))
        })
        btnGradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(1, 1)
        })
        btnGradient.Parent = button
        
        -- Иконка и текст
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.7, 0, 1, 0)
        label.Position = UDim2.new(0, 15, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = icon .. " " .. name
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextSize = 13
        label.Font = Enum.Font.GothamSemibold
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = button
        
        -- Статус
        local statusLabel = Instance.new("TextLabel")
        statusLabel.Size = UDim2.new(0, 50, 1, 0)
        statusLabel.Position = UDim2.new(0.8, 0, 0, 0)
        statusLabel.BackgroundTransparency = 1
        statusLabel.Text = state and "ON" or "OFF"
        statusLabel.TextColor3 = state and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 100, 100)
        statusLabel.TextSize = 12
        statusLabel.Font = Enum.Font.GothamBold
        statusLabel.Parent = button
        
        -- Анимации наведения
        button.MouseEnter:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.15), {
                BackgroundColor3 = state and Color3.fromRGB(50, 160, 50) or Color3.fromRGB(160, 50, 50)
            }):Play()
        end)
        
        button.MouseLeave:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.15), {
                BackgroundColor3 = state and Color3.fromRGB(40, 140, 40) or Color3.fromRGB(140, 40, 40)
            }):Play()
        end)
        
        -- Клик
        button.MouseButton1Click:Connect(function()
            state = not state
            TweenService:Create(button, TweenInfo.new(0.2), {
                BackgroundColor3 = state and Color3.fromRGB(40, 140, 40) or Color3.fromRGB(140, 40, 40)
            }):Play()
            statusLabel.Text = state and "ON" or "OFF"
            statusLabel.TextColor3 = state and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 100, 100)
            callback(state)
        end)
        
        return button
    end
    
    -- Создание кнопок
    createToggleButton("ESP System", "🎯", States.ESP, function(s) States.ESP = s; updateESP() end)
    createToggleButton("Anti-Grab", "🛡️", States.AntiGrab, function(s) States.AntiGrab = s end)
    createToggleButton("Auto Dodge", "💨", States.AutoDodge, function(s) States.AutoDodge = s end)
    createToggleButton("Auto Farm", "💰", States.AutoFarm, function(s) States.AutoFarm = s end)
    
    -- Статистика
    local statsFrame = Instance.new("Frame")
    statsFrame.Size = UDim2.new(1, 0, 0, 55)
    statsFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    statsFrame.BorderSizePixel = 0
    statsFrame.Parent = buttonsFrame
    
    local statsCorner = Instance.new("UICorner")
    statsCorner.CornerRadius = UDim.new(0, 8)
    statsCorner.Parent = statsFrame
    
    local statsTitle = Instance.new("TextLabel")
    statsTitle.Size = UDim2.new(1, 0, 0, 18)
    statsTitle.Position = UDim2.new(0, 0, 0, 5)
    statsTitle.BackgroundTransparency = 1
    statsTitle.Text = "📊 СТАТИСТИКА"
    statsTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    statsTitle.TextSize = 11
    statsTitle.Font = Enum.Font.GothamBold
    statsTitle.Parent = statsFrame
    
    local statsText = Instance.new("TextLabel")
    statsText.Size = UDim2.new(1, 0, 0, 30)
    statsText.Position = UDim2.new(0, 0, 0, 23)
    statsText.BackgroundTransparency = 1
    statsText.Text = "Монет: 0 | Уклонений: 0 | Блоков: 0"
    statsText.TextColor3 = Color3.fromRGB(200, 200, 200)
    statsText.TextSize = 10
    statsText.Font = Enum.Font.Gotham
    statsText.Parent = statsFrame
    
    -- Версия и копирайт
    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, 0, 0, 30)
    footer.Position = UDim2.new(0, 0, 1, -35)
    footer.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    footer.BorderSizePixel = 0
    footer.Text = "v3.0 Stable | F5 для скрытия/показа"
    footer.TextColor3 = Color3.fromRGB(150, 150, 150)
    footer.TextSize = 10
    footer.Font = Enum.Font.Gotham
    footer.Parent = mainFrame
    
    local footerCorner = Instance.new("UICorner")
    footerCorner.CornerRadius = UDim.new(0, 12)
    footerCorner.Parent = footer
    
    local footerFix = Instance.new("Frame")
    footerFix.Size = UDim2.new(1, 0, 0, 12)
    footerFix.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    footerFix.BorderSizePixel = 0
    footerFix.Parent = footer
    
    -- Функционал кнопок
    local isMinimized = false
    
    closeBtn.MouseButton1Click:Connect(function()
        States.MenuOpen = false
        TweenService:Create(mainFrame, TweenInfo.new(0.25), {
            Size = UDim2.new(0, 0, 0, 0),
            Position = UDim2.new(0, 20, 0.5, 0),
        }):Play()
        task.wait(0.25)
        mainFrame.Visible = false
    end)
    
    minimizeBtn.MouseButton1Click:Connect(function()
        isMinimized = not isMinimized
        if isMinimized then
            TweenService:Create(mainFrame, TweenInfo.new(0.3), {
                Size = UDim2.new(0, 280, 0, 50)
            }):Play()
            buttonsFrame.Visible = false
            footer.Visible = false
            minimizeBtn.Text = "+"
        else
            TweenService:Create(mainFrame, TweenInfo.new(0.3), {
                Size = UDim2.new(0, 280, 0, 350)
            }):Play()
            task.wait(0.3)
            buttonsFrame.Visible = true
            footer.Visible = true
            minimizeBtn.Text = "−"
        end
    end)
    
    -- Обновление статистики
    RunService.RenderStepped:Connect(function()
        statsText.Text = string.format("Монет: %d | Уклонений: %d | Блоков: %d", 
            Stats.collectedCoins, Stats.dodges, Stats.grabsBlocked)
    end)
    
    -- Горячая клавиша F5 для показа/скрытия меню
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.F5 then
            States.MenuOpen = not States.MenuOpen
            if States.MenuOpen then
                mainFrame.Visible = true
                mainFrame.Size = UDim2.new(0, 0, 0, 0)
                TweenService:Create(mainFrame, TweenInfo.new(0.3), {
                    Size = isMinimized and UDim2.new(0, 280, 0, 50) or UDim2.new(0, 280, 0, 350)
                }):Play()
            else
                TweenService:Create(mainFrame, TweenInfo.new(0.25), {
                    Size = UDim2.new(0, 0, 0, 0)
                }):Play()
                task.wait(0.25)
                mainFrame.Visible = false
            end
        end
    end)
    
    return screenGui
end

-- Создание UI
local ui = createUI()

-- ============================================
-- 🔄 ГЛАВНЫЙ ЦИКЛ
-- ============================================
RunService.Heartbeat:Connect(function()
    if not character or not humanoidRootPart then return end
    pcall(function()
        antiGrab()
        predictDodge()
    end)
end)

-- Цикл фарма
task.spawn(function()
    while task.wait(0.3) do
        if States.AutoFarm and character and humanoidRootPart then
            pcall(farmCoins)
        end
    end
end)

-- Инициализация
updateESP()

-- ============================================
-- 🎉 ЗАПУСК
-- ============================================
print([[
    ╔══════════════════════════════════════════╗
    ║     🔪 MURDER HELPER v3.0 STABLE        ║
    ║     ═══════════════════════════════       ║
    ║  ✅ ESP - Лёгкое и точное               ║
    ║  ✅ Anti-Grab - Надёжное                ║
    ║  ✅ Auto Dodge - Работает корректно     ║
    ║  ✅ Auto Farm - Стабильное              ║
    ║  ✅ UI - Красивый и функциональный      ║
    ║                                         ║
    ║  F5 - показать/скрыть меню              ║
    ╚══════════════════════════════════════════╝
]])

game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "🔪 Murder Helper v3.0",
    Text = "Скрипт загружен! F5 - открыть/закрыть меню",
    Duration = 5,
    Button1 = "OK"
})
