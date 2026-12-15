-- Blox Strike | VOID Sidebar Navigation
-- Roblox Luau / Delta Executor
-- UI-only: clickable pages and visual placeholders; no gameplay features.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
    local old = playerGui:FindFirstChild("VOID_BloxStrike")
    if old then old:Destroy() end
end)

local theme = {
    bg = Color3.fromRGB(13, 14, 19),
    panel = Color3.fromRGB(20, 21, 28),
    panel2 = Color3.fromRGB(28, 30, 39),
    panel3 = Color3.fromRGB(37, 40, 51),
    accent = Color3.fromRGB(174, 190, 255),
    text = Color3.fromRGB(232, 234, 242),
    muted = Color3.fromRGB(125, 130, 147),
    line = Color3.fromRGB(48, 51, 64)
}

local function new(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    new("UICorner", {CornerRadius = UDim.new(0, radius)}, obj)
end

local function makeLabel(parent, value, size, color, font)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = value,
        TextColor3 = color or theme.text,
        TextSize = size or 12,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local gui = new("ScreenGui", {
    Name = "VOID_BloxStrike",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local main = new("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(650, 440),
    BackgroundColor3 = theme.bg,
    BorderSizePixel = 0
}, gui)
round(main, 12)
new("UIStroke", {Color = theme.line, Thickness = 1}, main)

local scale = new("UIScale", {Scale = 1}, main)
local function updateScale()
    local camera = workspace.CurrentCamera
    if camera then
        local viewport = camera.ViewportSize
        scale.Scale = math.clamp(math.min(viewport.X / 720, viewport.Y / 510), 0.52, 1)
    end
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- Header
local header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, main)
round(header, 12)
new("Frame", {
    Position = UDim2.new(0, 0, 1, -12),
    Size = UDim2.new(1, 0, 0, 12),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, header)

local logo = new("Frame", {
    Position = UDim2.fromOffset(12, 9),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = theme.accent,
    BorderSizePixel = 0
}, header)
round(logo, 8)
local logoText = makeLabel(logo, "V", 18, theme.bg, Enum.Font.GothamBlack)
logoText.Size = UDim2.fromScale(1, 1)
logoText.TextXAlignment = Enum.TextXAlignment.Center

local title = makeLabel(header, "VOID", 14, theme.text, Enum.Font.GothamBold)
title.Position = UDim2.fromOffset(51, 5)
title.Size = UDim2.fromOffset(130, 20)
local subtitle = makeLabel(header, "BLOX STRIKE  /  CONTROL PANEL", 9, theme.muted, Enum.Font.GothamMedium)
subtitle.Position = UDim2.fromOffset(52, 24)
subtitle.Size = UDim2.fromOffset(220, 14)

local close = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -10, 0, 10),
    Size = UDim2.fromOffset(27, 27),
    BackgroundColor3 = Color3.fromRGB(65, 38, 46),
    Text = "×",
    TextColor3 = Color3.fromRGB(255, 170, 180),
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, header)
round(close, 7)
local menuVisible = true

-- Compact reopen control stays on-screen while the main window is hidden.
local reopen = new("TextButton", {
    Name = "VOID_Reopen",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 12, 0.55, 0),
    Size = UDim2.fromOffset(48, 48),
    BackgroundColor3 = theme.panel,
    Text = "V",
    TextColor3 = theme.accent,
    TextSize = 20,
    Font = Enum.Font.GothamBlack,
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 50
}, gui)
round(reopen, 12)
new("UIStroke", {Color = theme.accent, Thickness = 1.4}, reopen)

local function setMenuVisible(visible)
    menuVisible = visible
    main.Visible = visible
    reopen.Visible = not visible
end

close.MouseButton1Click:Connect(function()
    setMenuVisible(false)
end)

reopen.MouseButton1Click:Connect(function()
    setMenuVisible(true)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        setMenuVisible(not menuVisible)
    end
end)

-- Sidebar: all eight entries are real buttons and switch the content page.
local sidebar = new("Frame", {
    Position = UDim2.fromOffset(10, 58),
    Size = UDim2.fromOffset(48, 372),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, main)
round(sidebar, 9)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder
}, sidebar)
new("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8)
}, sidebar)

local content = new("Frame", {
    Position = UDim2.fromOffset(68, 58),
    Size = UDim2.new(1, -78, 1, -68),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, main)
round(content, 9)

local pageTitle = makeLabel(content, "ESP", 13, theme.text, Enum.Font.GothamBold)
pageTitle.Position = UDim2.fromOffset(16, 10)
pageTitle.Size = UDim2.new(1, -32, 0, 22)

local pageSubtitle = makeLabel(content, "Blox Strike  /  UI layout only", 9, theme.muted)
pageSubtitle.Position = UDim2.fromOffset(16, 31)
pageSubtitle.Size = UDim2.new(1, -32, 0, 16)

new("Frame", {
    Position = UDim2.fromOffset(15, 55),
    Size = UDim2.new(1, -30, 0, 1),
    BackgroundColor3 = theme.line,
    BorderSizePixel = 0
}, content)

local list = new("ScrollingFrame", {
    Position = UDim2.fromOffset(14, 66),
    Size = UDim2.new(1, -28, 1, -78),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = theme.accent,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, content)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, list)

local sections = {
    {name = "ESP", icon = "◉", desc = "Blox Strike  /  2D player ESP", rows = {
        "Blox 2D ESP"
    }},
    {name = "Aimbot", icon = "◎", desc = "Раздел настроек Aimbot", rows = {
        "Включить Aimbot", "Выбор цели", "Поле FOV", "Плавность",
        "Проверка видимости", "Клавиша активации"
    }},
    {name = "Skin Changer", icon = "▣", desc = "Раздел оформления оружия", rows = {
        "Выбор оружия", "Список скинов", "Предпросмотр скина",
        "Редкость", "Применение оформления"
    }},
    {name = "Player Changer", icon = "♙", desc = "Раздел моделей персонажа", rows = {
        "Выбор модели", "Предпросмотр персонажа", "Список персонажей",
        "Размер модели", "Сброс модели"
    }},
    {name = "Colors", icon = "◐", desc = "Цветовая палитра интерфейса", rows = {
        "Основной цвет", "Цвет акцента", "Цвет текста",
        "Цвет рамок", "Прозрачность цветов"
    }},
    {name = "Configs", icon = "▤", desc = "Управление конфигурациями", rows = {
        "Текущий конфиг", "Сохранить конфиг", "Загрузить конфиг",
        "Создать конфиг", "Удалить конфиг"
    }},
    {name = "Settings", icon = "⚙", desc = "Общие настройки меню", rows = {
        "Открыть / закрыть меню", "Анимации интерфейса",
        "Положение окна", "Сбросить настройки"
    }},
    {name = "UI Settings", icon = "☷", desc = "Размер и внешний вид меню", rows = {
        "Размер меню", "Масштаб интерфейса", "Прозрачность окна",
        "Скругление углов", "Цветовая тема"
    }}
}

local navButtons = {}

local function clearRows()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
end

local function addGroup(textValue)
    local group = new("Frame", {
        Size = UDim2.new(1, -4, 0, 23),
        BackgroundTransparency = 1
    }, list)
    local label = makeLabel(group, string.upper(textValue), 9, theme.accent, Enum.Font.GothamBold)
    label.Position = UDim2.fromOffset(5, 0)
    label.Size = UDim2.new(1, -10, 1, 0)
end

local function addPlaceholderRow(textValue)
    local row = new("Frame", {
        Size = UDim2.new(1, -4, 0, 34),
        BackgroundColor3 = theme.panel2,
        BorderSizePixel = 0
    }, list)
    round(row, 7)
    local label = makeLabel(row, textValue, 11, theme.text, Enum.Font.GothamMedium)
    label.Position = UDim2.fromOffset(11, 0)
    label.Size = UDim2.new(1, -55, 1, 0)
    local dots = makeLabel(row, "•••", 9, theme.muted, Enum.Font.GothamBold)
    dots.AnchorPoint = Vector2.new(1, 0.5)
    dots.Position = UDim2.new(1, -10, 0.5, 0)
    dots.Size = UDim2.fromOffset(24, 20)
    dots.TextXAlignment = Enum.TextXAlignment.Center
end

-- Blox Strike player-model resolver and 2D box renderer.
-- Model paths observed in the supplied console screenshots:
-- Workspace.Characters.<playerName>
-- ReplicatedStorage._PVS_CulledCharacters.<playerName>
-- The replicated-storage copy is only a lookup fallback; only Workspace models render.
local espEnabled = false
local espObjects = {}
local espLastSeen = {}
local espConnection = nil
local ESP_MISSING_GRACE = 0.75 -- seconds; avoids one-frame model-streaming flicker

local espGui = new("ScreenGui", {
    Name = "VOID_Blox2D_ESP",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999
}, playerGui)

local function removeEspObject(playerName)
    local object = espObjects[playerName]
    if object then
        object:Destroy()
        espObjects[playerName] = nil
    end
    espLastSeen[playerName] = nil
end

local function clearEspObjects()
    for playerName in pairs(espObjects) do
        removeEspObject(playerName)
    end
end

local function isEnemy(targetPlayer)
    -- Only classify as an enemy when the game exposes comparable team data.
    if player.Team ~= nil and targetPlayer.Team ~= nil then
        return targetPlayer.Team ~= player.Team
    end
    if player.TeamColor ~= nil and targetPlayer.TeamColor ~= nil then
        if player.TeamColor == BrickColor.new("White") or targetPlayer.TeamColor == BrickColor.new("White") then
            return false
        end
        return targetPlayer.TeamColor ~= player.TeamColor
    end
    -- Unknown team state: fail closed rather than drawing teammates as enemies.
    return false
end

local function resolvePlayerModel(targetPlayer)
    local character = targetPlayer.Character
    if character and character:IsA("Model") and character:IsDescendantOf(workspace) then
        return character
    end

    local charactersFolder = workspace:FindFirstChild("Characters")
    if charactersFolder then
        local model = charactersFolder:FindFirstChild(targetPlayer.Name)
        if model and model:IsA("Model") then
            return model
        end
    end

    -- The game probe also showed this culling folder. A model kept in
    -- ReplicatedStorage is not in world space, so it is intentionally not drawn.
    local culledFolder = ReplicatedStorage:FindFirstChild("_PVS_CulledCharacters")
    if culledFolder then
        local model = culledFolder:FindFirstChild(targetPlayer.Name)
        if model and model:IsA("Model") and model:IsDescendantOf(workspace) then
            return model
        end
    end

    return nil
end

local function getModelScreenBounds(model, camera)
    local ok, cf, size = pcall(function()
        return model:GetBoundingBox()
    end)
    if not ok then return nil end

    local half = size * 0.5
    local corners = {
        cf:PointToWorldSpace(Vector3.new(-half.X, -half.Y, -half.Z)),
        cf:PointToWorldSpace(Vector3.new(-half.X, -half.Y,  half.Z)),
        cf:PointToWorldSpace(Vector3.new(-half.X,  half.Y, -half.Z)),
        cf:PointToWorldSpace(Vector3.new(-half.X,  half.Y,  half.Z)),
        cf:PointToWorldSpace(Vector3.new( half.X, -half.Y, -half.Z)),
        cf:PointToWorldSpace(Vector3.new( half.X, -half.Y,  half.Z)),
        cf:PointToWorldSpace(Vector3.new( half.X,  half.Y, -half.Z)),
        cf:PointToWorldSpace(Vector3.new( half.X,  half.Y,  half.Z))
    }

    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local frontCount = 0

    for _, corner in ipairs(corners) do
        local point, onScreen = camera:WorldToViewportPoint(corner)
        if point.Z > 0 then
            frontCount += 1
            minX = math.min(minX, point.X)
            minY = math.min(minY, point.Y)
            maxX = math.max(maxX, point.X)
            maxY = math.max(maxY, point.Y)
        end
    end

    if frontCount == 0 then return nil end
    local viewport = camera.ViewportSize
    if maxX < 0 or maxY < 0 or minX > viewport.X or minY > viewport.Y then
        return nil
    end

    minX = math.clamp(minX, 0, viewport.X)
    minY = math.clamp(minY, 0, viewport.Y)
    maxX = math.clamp(maxX, 0, viewport.X)
    maxY = math.clamp(maxY, 0, viewport.Y)

    local width, height = maxX - minX, maxY - minY
    if width < 2 or height < 4 then return nil end
    return minX, minY, width, height
end

local function getEspFrame(playerName)
    local frame = espObjects[playerName]
    if frame then return frame end

    frame = new("Frame", {
        Name = "ESP_" .. playerName,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false
    }, espGui)

    new("UIStroke", {
        Name = "Outline",
        Color = Color3.fromRGB(174, 190, 255),
        Thickness = 1.5,
        Transparency = 0.05
    }, frame)

    local nameLabel = new("TextLabel", {
        Name = "PlayerName",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 0, -3),
        Size = UDim2.new(1, 50, 0, 16),
        BackgroundTransparency = 1,
        Text = playerName,
        TextColor3 = Color3.fromRGB(240, 242, 255),
        TextStrokeTransparency = 0.35,
        TextSize = 11,
        Font = Enum.Font.GothamBold
    }, frame)

    espObjects[playerName] = frame
    return frame
end

local function updateEsp()
    if not espEnabled then return end
    local camera = workspace.CurrentCamera
    if not camera then return end

    local now = os.clock()
    local seen = {}

    for _, targetPlayer in ipairs(Players:GetPlayers()) do
        if targetPlayer ~= player and isEnemy(targetPlayer) then
            local model = resolvePlayerModel(targetPlayer)
            if model then
                local minX, minY, width, height = getModelScreenBounds(model, camera)
                if minX then
                    local frame = getEspFrame(targetPlayer.Name)
                    frame.Position = UDim2.fromOffset(minX, minY)
                    frame.Size = UDim2.fromOffset(width, height)
                    frame.PlayerName.Text = targetPlayer.Name
                    frame.Visible = true
                    espLastSeen[targetPlayer.Name] = now
                    seen[targetPlayer.Name] = true
                end
            end
        end
    end

    for playerName, frame in pairs(espObjects) do
        if not seen[playerName] then
            local targetPlayer = Players:FindFirstChild(playerName)
            -- Team changes take effect immediately. Briefly retain the last
            -- screen rectangle only for temporary character/model replication gaps.
            if not targetPlayer or not isEnemy(targetPlayer) then
                removeEspObject(playerName)
            elseif now - (espLastSeen[playerName] or 0) > ESP_MISSING_GRACE then
                frame.Visible = false
            end
        end
    end
end

local function setEspEnabled(enabled)
    espEnabled = enabled
    if not enabled then
        if espConnection then
            espConnection:Disconnect()
            espConnection = nil
        end
        clearEspObjects()
        return
    end

    if not espConnection then
        espConnection = RunService.RenderStepped:Connect(updateEsp)
    end
end

local function showSection(index)
    local section = sections[index]
    pageTitle.Text = string.upper(section.name)
    pageSubtitle.Text = section.desc
    clearRows()

    addGroup(section.name)
    if index == 1 then
        local row = new("Frame", {
            Size = UDim2.new(1, -4, 0, 42),
            BackgroundColor3 = theme.panel2,
            BorderSizePixel = 0
        }, list)
        round(row, 7)

        local label = makeLabel(row, "Blox 2D ESP", 11, theme.text, Enum.Font.GothamMedium)
        label.Position = UDim2.fromOffset(11, 0)
        label.Size = UDim2.new(1, -100, 1, 0)

        local toggle = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -9, 0.5, 0),
            Size = UDim2.fromOffset(66, 26),
            BackgroundColor3 = espEnabled and Color3.fromRGB(76, 170, 125) or theme.panel3,
            Text = espEnabled and "ON" or "OFF",
            TextColor3 = theme.text,
            TextSize = 10,
            Font = Enum.Font.GothamBold,
            AutoButtonColor = false
        }, row)
        round(toggle, 6)

        toggle.MouseButton1Click:Connect(function()
            setEspEnabled(not espEnabled)
            toggle.Text = espEnabled and "ON" or "OFF"
            TweenService:Create(toggle, TweenInfo.new(0.12), {
                BackgroundColor3 = espEnabled and Color3.fromRGB(76, 170, 125) or theme.panel3
            }):Play()
        end)
    else
        for _, rowName in ipairs(section.rows) do
            addPlaceholderRow(rowName)
        end
    end

    for i, button in ipairs(navButtons) do
        local active = i == index
        TweenService:Create(button, TweenInfo.new(0.13), {
            BackgroundColor3 = active and theme.accent or theme.panel,
            TextColor3 = active and theme.bg or theme.muted
        }):Play()
    end
end

for index, section in ipairs(sections) do
    local button = new("TextButton", {
        LayoutOrder = index,
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = index == 1 and theme.accent or theme.panel,
        Text = section.icon,
        TextColor3 = index == 1 and theme.bg or theme.muted,
        TextSize = 16,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, sidebar)
    round(button, 8)
    button.MouseButton1Click:Connect(function()
        showSection(index)
    end)
    navButtons[index] = button
end

-- Drag window with mouse or touch.
local dragging = false
local dragStart, startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

showSection(1)
print("[VOID] UI loaded. Tap the floating V button to reopen the menu after closing it.")
