-- Blox Strike | VOID Control Panel
-- Roblox Luau / Delta executor
-- UI-only build: every switch is cosmetic and does not affect gameplay.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Clean up an older copy
pcall(function()
    local old = CoreGui:FindFirstChild("VOID_BloxStrike")
    if old then old:Destroy() end
end)
pcall(function()
    local old = playerGui:FindFirstChild("VOID_BloxStrike")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "VOID_BloxStrike"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parented = pcall(function()
    gui.Parent = CoreGui
end)
if not parented then
    gui.Parent = playerGui
end

local C = {
    bg = Color3.fromRGB(13, 14, 19),
    panel = Color3.fromRGB(19, 20, 27),
    panel2 = Color3.fromRGB(25, 27, 36),
    panel3 = Color3.fromRGB(31, 34, 45),
    line = Color3.fromRGB(43, 46, 59),
    text = Color3.fromRGB(235, 237, 245),
    muted = Color3.fromRGB(130, 135, 153),
    accent = Color3.fromRGB(157, 177, 255),
    accentDark = Color3.fromRGB(69, 85, 145),
    green = Color3.fromRGB(126, 205, 164)
}

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function corner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, parent)
end

local function stroke(parent, color, transparency)
    make("UIStroke", {
        Color = color or C.line,
        Transparency = transparency or 0,
        Thickness = 1
    }, parent)
end

local function label(parent, text, size, color, font)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or C.text,
        TextSize = size or 13,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 22)
    }, parent)
end

local function tween(obj, props, duration)
    TweenService:Create(obj, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end

-- Main window
local main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(760, 510),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0
}, gui)
corner(main, 13)
stroke(main, Color3.fromRGB(55, 59, 76), 0.12)

local scale = make("UIScale", {Scale = 1}, main)
local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local v = camera.ViewportSize
    scale.Scale = math.clamp(math.min(v.X / 850, v.Y / 600), 0.58, 1)
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- Header
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, main)
corner(header, 13)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -13),
    Size = UDim2.new(1, 0, 0, 13),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, header)

local logo = make("Frame", {
    Position = UDim2.fromOffset(13, 10),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0
}, header)
corner(logo, 9)
make("TextLabel", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Text = "V",
    TextColor3 = Color3.fromRGB(17, 20, 31),
    TextSize = 21,
    Font = Enum.Font.GothamBlack
}, logo)

label(header, "VOID", 15, C.text, Enum.Font.GothamBold).Position = UDim2.fromOffset(57, 7)
local subtitle = label(header, "BLOX STRIKE  /  CONTROL PANEL", 9, C.muted, Enum.Font.GothamMedium)
subtitle.Position = UDim2.fromOffset(58, 27)

local status = make("TextLabel", {
    BackgroundColor3 = Color3.fromRGB(31, 48, 43),
    Position = UDim2.new(1, -157, 0, 17),
    Size = UDim2.fromOffset(76, 21),
    Text = "UI ONLY",
    TextColor3 = C.green,
    TextSize = 9,
    Font = Enum.Font.GothamBold
}, header)
corner(status, 6)

local minimize = make("TextButton", {
    Position = UDim2.new(1, -69, 0, 10),
    Size = UDim2.fromOffset(25, 28),
    BackgroundColor3 = C.panel3,
    Text = "—",
    TextColor3 = C.text,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, header)
corner(minimize, 7)

local close = make("TextButton", {
    Position = UDim2.new(1, -37, 0, 10),
    Size = UDim2.fromOffset(25, 28),
    BackgroundColor3 = Color3.fromRGB(65, 35, 43),
    Text = "×",
    TextColor3 = Color3.fromRGB(255, 165, 177),
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, header)
corner(close, 7)

-- Top navigation
local topNav = make("Frame", {
    Position = UDim2.fromOffset(62, 64),
    Size = UDim2.new(1, -75, 0, 37),
    BackgroundTransparency = 1
}, main)

local topLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, topNav)

-- Sidebar
local sidebar = make("Frame", {
    Position = UDim2.fromOffset(10, 64),
    Size = UDim2.fromOffset(43, 436),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, main)
corner(sidebar, 9)
make("UIListLayout", {
    Padding = UDim.new(0, 5),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder
}, sidebar)
make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8)
}, sidebar)

-- Content area
local content = make("Frame", {
    Position = UDim2.fromOffset(62, 109),
    Size = UDim2.new(1, -75, 1, -120),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, main)
corner(content, 10)

local sectionTitle = label(content, "PLAYER", 12, C.text, Enum.Font.GothamBold)
sectionTitle.Position = UDim2.fromOffset(16, 9)
sectionTitle.Size = UDim2.new(1, -32, 0, 24)

local sectionDesc = label(content, "Interface categories and visual placeholders", 10, C.muted)
sectionDesc.Position = UDim2.fromOffset(16, 31)
sectionDesc.Size = UDim2.new(1, -32, 0, 18)

local divider = make("Frame", {
    Position = UDim2.fromOffset(16, 57),
    Size = UDim2.new(1, -32, 0, 1),
    BackgroundColor3 = C.line,
    BorderSizePixel = 0
}, content)

local scroll = make("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 68),
    Size = UDim2.new(1, -24, 1, -80),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.accent,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, content)
make("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, scroll)

local function clearContent()
    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
end

local function addGroup(text)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 25),
        BackgroundTransparency = 1
    }, scroll)
    local t = label(row, text:upper(), 10, C.accent, Enum.Font.GothamBold)
    t.Position = UDim2.fromOffset(5, 0)
    return row
end

local function addPlaceholder(text, description)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, description and 53 or 40),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0
    }, scroll)
    corner(row, 7)
    local t = label(row, text, 12, C.text, Enum.Font.GothamMedium)
    t.Position = UDim2.fromOffset(12, description and 5 or 0)
    t.Size = UDim2.new(1, -60, 0, 23)
    if description then
        local d = label(row, description, 9, C.muted)
        d.Position = UDim2.fromOffset(12, 26)
        d.Size = UDim2.new(1, -24, 0, 17)
    end
    local tag = make("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(34, 18),
        BackgroundColor3 = C.panel3,
        Text = "SOON",
        TextColor3 = C.muted,
        TextSize = 8,
        Font = Enum.Font.GothamBold
    }, row)
    corner(tag, 5)
end

local function addVisualToggle(text)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 38),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0
    }, scroll)
    corner(row, 7)
    local t = label(row, text, 11, C.text, Enum.Font.GothamMedium)
    t.Position = UDim2.fromOffset(12, 0)
    t.Size = UDim2.new(1, -70, 1, 0)
    local toggle = make("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(35, 19),
        BackgroundColor3 = C.panel3,
        Text = "",
        AutoButtonColor = false
    }, row)
    corner(toggle, 10)
    local knob = make("Frame", {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(13, 13),
        BackgroundColor3 = C.muted,
        BorderSizePixel = 0
    }, toggle)
    corner(knob, 8)
    local on = false
    toggle.MouseButton1Click:Connect(function()
        on = not on
        tween(toggle, {BackgroundColor3 = on and C.accentDark or C.panel3})
        tween(knob, {
            Position = on and UDim2.new(1, -16, 0, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = on and C.accent or C.muted
        })
    end)
end

local function addPreview()
    local preview = make("Frame", {
        Size = UDim2.new(1, -5, 0, 104),
        BackgroundColor3 = Color3.fromRGB(16, 18, 25),
        BorderSizePixel = 0
    }, scroll)
    corner(preview, 8)
    stroke(preview, C.line, 0.2)
    label(preview, "PREVIEW", 9, C.muted, Enum.Font.GothamBold).Position = UDim2.fromOffset(12, 7)
    local avatar = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.58, 0),
        Size = UDim2.fromOffset(42, 42),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0
    }, preview)
    corner(avatar, 21)
    stroke(avatar, C.accent, 0.15)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "V",
        TextColor3 = C.accent,
        TextSize = 22,
        Font = Enum.Font.GothamBlack
    }, avatar)
    label(preview, "PLAYER MODEL PREVIEW", 8, C.muted).Position = UDim2.new(0, 12, 1, -21)
end

local pages = {
    ["Игрок"] = {
        icon = "P",
        groups = {
            {"ESP", {"Включить ESP", "Противники", "Союзники", "Показывать выбранную команду"}},
            {"Элементы отображения", {"Рамка", "Скелет", "Полоса здоровья", "Полоса брони", "Полоса патронов", "Ник", "Оружие", "Подписи", "Стрелки вне экрана", "Аватар"}},
            {"Дополнительно", {"Читаемость", "ESP", "Ник"}}
        }
    },
    ["Мир"] = {
        icon = "◈",
        groups = {
            {"Окружение", {"Объекты мира", "Элементы карты", "Информация об окружении"}},
            {"Отображение", {"Дистанция объектов", "Метки окружения", "Дополнительные подписи"}}
        }
    },
    ["HUD"] = {
        icon = "⌗",
        groups = {
            {"Интерфейс", {"Информация игрока", "Индикаторы", "Счётчик кадров", "Состояние сети"}},
            {"Расположение", {"Позиция HUD", "Масштаб интерфейса", "Прозрачность элементов"}}
        }
    },
    ["Свет"] = {
        icon = "☼",
        groups = {
            {"Освещение", {"Яркость", "Контраст", "Тон освещения", "Цветовая температура"}},
            {"Эффекты", {"Мягкое освещение", "Настройки теней"}}
        }
    },
    ["Post FX"] = {
        icon = "✧",
        groups = {
            {"Постобработка", {"Bloom", "Blur", "Color Correction", "Depth of Field", "Saturation"}},
            {"Параметры", {"Интенсивность эффектов", "Цветовой фильтр"}}
        }
    },
    ["Камера"] = {
        icon = "◎",
        groups = {
            {"Камера", {"Поле зрения", "Смещение камеры", "Плавность камеры", "Режим обзора"}},
            {"Дополнительно", {"Настройки перспективы", "Настройки движения камеры"}}
        }
    },
    ["Модели"] = {
        icon = "♙",
        groups = {
            {"Модели игроков", {"Отображение моделей", "Материалы", "Цвет модели", "Контур модели"}},
            {"Предпросмотр", {"Модель персонажа", "Оружие в предпросмотре"}}
        }
    }
}

local currentPage = "Игрок"
local topButtons = {}
local sideButtons = {}

local function renderPage(name)
    currentPage = name
    local page = pages[name]
    sectionTitle.Text = string.upper(name)
    sectionDesc.Text = "Blox Strike  /  " .. name .. "  /  UI placeholders"
    clearContent()

    if name == "Игрок" then
        addGroup("ESP")
        addVisualToggle("Включить ESP")
        addPlaceholder("Противники", "Переключатель команды — пока только макет")
        addPlaceholder("Союзники", "Переключатель команды — пока только макет")
        addVisualToggle("Показывать выбранную команду")
        addGroup("Элементы отображения")
        addVisualToggle("Рамка")
        addVisualToggle("Скелет")
        addVisualToggle("Полоса здоровья")
        addVisualToggle("Полоса брони")
        addVisualToggle("Полоса патронов")
        addVisualToggle("Ник")
        addVisualToggle("Оружие")
        addVisualToggle("Подписи")
        addVisualToggle("Стрелки вне экрана")
        addVisualToggle("Аватар")
        addGroup("Предпросмотр")
        addPreview()
        addGroup("Дополнительные разделы")
        addPlaceholder("Читаемость")
        addPlaceholder("ESP")
        addPlaceholder("Ник")
    else
        for _, group in ipairs(page.groups) do
            addGroup(group[1])
            for _, item in ipairs(group[2]) do
                addPlaceholder(item, "Раздел интерфейса. Игровая функция ещё не добавлена.")
            end
        end
        if name == "Модели" then
            addGroup("Предпросмотр")
            addPreview()
        end
    end

    for pageName, button in pairs(topButtons) do
        local active = pageName == name
        tween(button, {
            BackgroundColor3 = active and C.accent or C.panel,
            TextColor3 = active and Color3.fromRGB(18, 21, 32) or C.muted
        })
    end
    for pageName, button in pairs(sideButtons) do
        local active = pageName == name
        tween(button, {
            BackgroundColor3 = active and C.accent or C.panel,
            TextColor3 = active and Color3.fromRGB(18, 21, 32) or C.muted
        })
    end
end

local order = {"Игрок", "Мир", "HUD", "Свет", "Post FX", "Камера", "Модели"}
for i, name in ipairs(order) do
    local top = make("TextButton", {
        LayoutOrder = i,
        Size = UDim2.fromOffset(name == "Post FX" and 72 or 67, 30),
        BackgroundColor3 = C.panel,
        Text = name,
        TextColor3 = C.muted,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, topNav)
    corner(top, 7)
    top.MouseButton1Click:Connect(function() renderPage(name) end)
    topButtons[name] = top

    local side = make("TextButton", {
        LayoutOrder = i,
        Size = UDim2.fromOffset(31, 31),
        BackgroundColor3 = C.panel,
        Text = pages[name].icon,
        TextColor3 = C.muted,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, sidebar)
    corner(side, 7)
    side.MouseButton1Click:Connect(function() renderPage(name) end)
    sideButtons[name] = side
end

-- Footer
local footer = make("TextLabel", {
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -13, 1, -7),
    Size = UDim2.fromOffset(160, 14),
    BackgroundTransparency = 1,
    Text = "VOID  •  BLOX STRIKE",
    TextColor3 = C.muted,
    TextSize = 8,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Right
}, main)

-- Drag window (mouse + touch)
local dragging = false
local dragStart
local startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local minimized = false
local oldSize = main.Size
minimize.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        oldSize = main.Size
        tween(main, {Size = UDim2.fromOffset(270, 54)}, 0.2)
        topNav.Visible = false
        sidebar.Visible = false
        content.Visible = false
        footer.Visible = false
        minimize.Text = "+"
    else
        main.Size = oldSize
        topNav.Visible = true
        sidebar.Visible = true
        content.Visible = true
        footer.Visible = true
        minimize.Text = "—"
    end
end)

close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

renderPage("Игрок")
print("[VOID] Blox Strike UI loaded. UI-only build; no gameplay functions are connected.")
