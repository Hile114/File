-- Blox Strike | VOID UI Layout
-- Roblox Luau / Delta Executor
-- UI shell only. No gameplay functions, toggles, hooks, or game-state access.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
    local old = playerGui:FindFirstChild("VOID_BloxStrike")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "VOID_BloxStrike"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local theme = {
    background = Color3.fromRGB(15, 15, 19),
    panel = Color3.fromRGB(20, 20, 25),
    panel2 = Color3.fromRGB(27, 27, 34),
    selected = Color3.fromRGB(174, 190, 255),
    text = Color3.fromRGB(225, 226, 235),
    muted = Color3.fromRGB(112, 114, 129),
    line = Color3.fromRGB(47, 47, 57)
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function round(object, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius)}, object)
end

local function text(parent, value, size, color, font, align)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = value,
        TextColor3 = color or theme.text,
        TextSize = size or 12,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 1, 0)
    }, parent)
end

local main = create("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(740, 490),
    BackgroundColor3 = theme.background,
    BorderSizePixel = 0
}, gui)
round(main, 12)

local uiScale = create("UIScale", {Scale = 1}, main)
local function fitToScreen()
    local camera = workspace.CurrentCamera
    if camera then
        local viewport = camera.ViewportSize
        uiScale.Scale = math.clamp(math.min(viewport.X / 820, viewport.Y / 570), 0.55, 1)
    end
end
fitToScreen()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
end

-- Header
local header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 47),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, main)
round(header, 12)
create("Frame", {
    Position = UDim2.new(0, 0, 1, -10),
    Size = UDim2.new(1, 0, 0, 10),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, header)

local logo = create("Frame", {
    Position = UDim2.fromOffset(12, 8),
    Size = UDim2.fromOffset(29, 29),
    BackgroundColor3 = theme.selected,
    BorderSizePixel = 0
}, header)
round(logo, 7)
local logoText = text(logo, "V", 18, theme.background, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)

local title = create("TextLabel", {
    Position = UDim2.fromOffset(49, 5),
    Size = UDim2.fromOffset(160, 19),
    BackgroundTransparency = 1,
    Text = "VOID",
    TextColor3 = theme.text,
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)
local subtitle = create("TextLabel", {
    Position = UDim2.fromOffset(50, 23),
    Size = UDim2.fromOffset(210, 14),
    BackgroundTransparency = 1,
    Text = "BLOX STRIKE",
    TextColor3 = theme.muted,
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left
}, header)

local close = create("TextButton", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -10, 0, 9),
    Size = UDim2.fromOffset(28, 27),
    BackgroundColor3 = Color3.fromRGB(61, 37, 44),
    Text = "×",
    TextColor3 = Color3.fromRGB(255, 170, 180),
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, header)
round(close, 6)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

-- Seven top-level tabs, matching the reference image.
local topBar = create("Frame", {
    Position = UDim2.fromOffset(60, 55),
    Size = UDim2.new(1, -72, 0, 35),
    BackgroundTransparency = 1
}, main)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, topBar)

-- Left icon rail from the reference image. Decorative only.
local rail = create("Frame", {
    Position = UDim2.fromOffset(9, 55),
    Size = UDim2.fromOffset(42, 425),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0
}, main)
round(rail, 8)
create("UIListLayout", {
    Padding = UDim.new(0, 5),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder
}, rail)
create("UIPadding", {PaddingTop = UDim.new(0, 7)}, rail)

local railIcons = {"◉", "◎", "⚑", "⌁", "♙", "◌", "⚒", "⚙", "▤"}
for index, glyph in ipairs(railIcons) do
    local icon = create("Frame", {
        LayoutOrder = index,
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = index == 1 and theme.selected or theme.panel,
        BorderSizePixel = 0
    }, rail)
    round(icon, 7)
    text(icon, glyph, 16, index == 1 and theme.background or theme.text,
        Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
end

-- Main content
local content = create("Frame", {
    Position = UDim2.fromOffset(60, 98),
    Size = UDim2.new(1, -72, 1, -109),
    BackgroundColor3 = theme.panel,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, main)
round(content, 9)

local pageTitle = create("TextLabel", {
    Position = UDim2.fromOffset(16, 8),
    Size = UDim2.new(1, -32, 0, 22),
    BackgroundTransparency = 1,
    Text = "ИГРОК",
    TextColor3 = theme.text,
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

local pageLine = create("Frame", {
    Position = UDim2.fromOffset(15, 35),
    Size = UDim2.new(1, -30, 0, 1),
    BackgroundColor3 = theme.line,
    BorderSizePixel = 0
}, content)

local innerTabs = create("Frame", {
    Position = UDim2.fromOffset(15, 43),
    Size = UDim2.fromOffset(330, 30),
    BackgroundTransparency = 1
}, content)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 8)
}, innerTabs)

local list = create("ScrollingFrame", {
    Position = UDim2.fromOffset(15, 82),
    Size = UDim2.new(0.56, -18, 1, -94),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = theme.selected,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, content)
create("UIListLayout", {
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder
}, list)

-- Right-side preview panel, visual only.
local preview = create("Frame", {
    Position = UDim2.new(0.59, 0, 0, 82),
    Size = UDim2.new(0.38, -15, 1, -94),
    BackgroundColor3 = Color3.fromRGB(17, 17, 22),
    BorderSizePixel = 0
}, content)
round(preview, 8)
text(preview, "ПРЕДПРОСМОТР", 9, theme.muted, Enum.Font.GothamMedium).Position =
    UDim2.fromOffset(10, 7)
local avatarCircle = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.43, 0),
    Size = UDim2.fromOffset(62, 62),
    BackgroundColor3 = theme.panel2,
    BorderSizePixel = 0
}, preview)
round(avatarCircle, 31)
create("UIStroke", {Color = theme.selected, Transparency = 0.2, Thickness = 1}, avatarCircle)
text(avatarCircle, "V", 27, theme.selected, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)

local previewBars = {
    {"Здоровье", 0.82},
    {"Броня", 1},
    {"Патроны", 0.68}
}
for index, item in ipairs(previewBars) do
    local y = 0.69 + (index - 1) * 0.085
    local name = create("TextLabel", {
        Position = UDim2.new(0, 10, y, 0),
        Size = UDim2.new(0.72, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = item[1],
        TextColor3 = theme.muted,
        TextSize = 8,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left
    }, preview)
    local barBack = create("Frame", {
        Position = UDim2.new(0, 10, y, 14),
        Size = UDim2.new(1, -20, 0, 5),
        BackgroundColor3 = theme.panel2,
        BorderSizePixel = 0
    }, preview)
    round(barBack, 3)
    local barFill = create("Frame", {
        Size = UDim2.new(item[2], 0, 1, 0),
        BackgroundColor3 = theme.selected,
        BorderSizePixel = 0
    }, barBack)
    round(barFill, 3)
end

local topTabs = {"Игрок", "Мир", "HUD", "Свет", "Post FX", "Камера", "Модели"}
local topButtons = {}
local innerButtons = {}

local playerRows = {
    "Рамка",
    "Скелет",
    "Полоса здоровья",
    "Полоса брони",
    "Полоса патронов",
    "Ник",
    "Оружие",
    "Подписи",
    "Стрелки вне экрана",
    "Аватар"
}

local function clearList()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
end

local function addStaticRow(value)
    local row = create("Frame", {
        Size = UDim2.new(1, -5, 0, 27),
        BackgroundTransparency = 1
    }, list)
    local name = create("TextLabel", {
        Position = UDim2.fromOffset(9, 0),
        Size = UDim2.new(1, -35, 1, 0),
        BackgroundTransparency = 1,
        Text = value,
        TextColor3 = theme.text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)
    local dots = create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 0),
        Size = UDim2.fromOffset(20, 27),
        BackgroundTransparency = 1,
        Text = "•••",
        TextColor3 = theme.muted,
        TextSize = 8,
        Font = Enum.Font.GothamBold
    }, row)
end

local function showPlayerSubtab(subtab)
    for name, button in pairs(innerButtons) do
        local active = name == subtab
        button.BackgroundColor3 = active and theme.selected or theme.panel2
        button.TextColor3 = active and theme.background or theme.muted
    end
    clearList()
    if subtab == "ESP" then
        addStaticRow("Включить ESP")
        addStaticRow("Противники")
        addStaticRow("Союзники")
        addStaticRow("Показывать выбранную команду")
        addStaticRow("Рамка")
        addStaticRow("Скелет")
        addStaticRow("Полоса здоровья")
        addStaticRow("Полоса брони")
        addStaticRow("Полоса патронов")
        addStaticRow("Ник")
        addStaticRow("Оружие")
        addStaticRow("Подписи")
        addStaticRow("Стрелки вне экрана")
        addStaticRow("Аватар")
    else
        addStaticRow("Чамсы")
        addStaticRow("Противники")
        addStaticRow("Союзники")
        addStaticRow("Цвет модели")
        addStaticRow("Материал")
        addStaticRow("Прозрачность")
    end
end

local function showPage(name)
    pageTitle.Text = string.upper(name)
    for tabName, button in pairs(topButtons) do
        local active = tabName == name
        button.BackgroundColor3 = active and theme.selected or theme.panel
        button.TextColor3 = active and theme.background or theme.muted
    end

    for _, child in ipairs(innerTabs:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    innerButtons = {}
    clearList()

    if name == "Игрок" then
        for index, subtab in ipairs({"ESP", "Чамсы"}) do
            local button = create("TextButton", {
                LayoutOrder = index,
                Size = UDim2.fromOffset(112, 27),
                BackgroundColor3 = subtab == "ESP" and theme.selected or theme.panel2,
                Text = subtab,
                TextColor3 = subtab == "ESP" and theme.background or theme.muted,
                TextSize = 10,
                Font = Enum.Font.GothamBold,
                AutoButtonColor = false
            }, innerTabs)
            round(button, 6)
            innerButtons[subtab] = button
            button.MouseButton1Click:Connect(function()
                showPlayerSubtab(subtab)
            end)
        end
        showPlayerSubtab("ESP")
    else
        local placeholders = {
            ["Мир"] = {"Объекты", "Карта", "Окружение"},
            ["HUD"] = {"Элементы HUD", "Индикаторы", "Расположение"},
            ["Свет"] = {"Яркость", "Контраст", "Освещение"},
            ["Post FX"] = {"Bloom", "Blur", "Color Correction"},
            ["Камера"] = {"Поле зрения", "Положение камеры", "Перспектива"},
            ["Модели"] = {"Модели игроков", "Материалы", "Предпросмотр"}
        }
        for _, item in ipairs(placeholders[name] or {}) do
            addStaticRow(item)
        end
    end
end

for index, name in ipairs(topTabs) do
    local width = name == "Post FX" and 76 or (name == "Модели" and 68 or 65)
    local button = create("TextButton", {
        LayoutOrder = index,
        Size = UDim2.fromOffset(width, 29),
        BackgroundColor3 = theme.panel,
        Text = name,
        TextColor3 = theme.muted,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, topBar)
    round(button, 6)
    topButtons[name] = button
    button.MouseButton1Click:Connect(function()
        showPage(name)
    end)
end

-- Drag with mouse or touch.
local dragging = false
local dragInput, dragStart, startPosition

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

showPage("Игрок")
print("[VOID] Blox Strike UI layout loaded. No gameplay functions are present.")
