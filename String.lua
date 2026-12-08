local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local State = {
    ActiveTab = "HOME",
    Minimized = false,
    Accent = Color3.fromRGB(0, 210, 255),
    BoxEsp = false,
}

local BoxEspObjects = {}
local EspConnection = nil

local function get_parent_container()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then
            return hui, "gethui()"
        end
    end

    if LocalPlayer then
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            return pg, "PlayerGui"
        end
        for _ = 1, 20 do
            pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                return pg, "PlayerGui"
            end
            task.wait(0.25)
        end
    end

    return game:GetService("CoreGui"), "CoreGui"
end

local function tween(inst, props, timeSec)
    if not inst or not inst.Parent then return end
    local tw = TweenService:Create(
        inst,
        TweenInfo.new(timeSec or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        props
    )
    tw:Play()
end

local function make_draggable(handle, frame)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function clear_box_for(plr)
    local box = BoxEspObjects[plr]
    if box then
        pcall(function()
            box:Destroy()
        end)
        BoxEspObjects[plr] = nil
    end
end

local function clear_all_box_esp()
    for plr in pairs(BoxEspObjects) do
        clear_box_for(plr)
    end
end

local function update_box_esp()
    if not State.BoxEsp then
        clear_all_box_esp()
        return
    end

    local container = (type(gethui) == "function" and pcall(gethui)) and gethui() or game:GetService("CoreGui")

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then
            clear_box_for(plr)
        else
            local char = plr.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")

            if not char or not root then
                clear_box_for(plr)
            else
                local box = BoxEspObjects[plr]
                if not box or not box.Parent then
                    box = Instance.new("BoxHandleAdornment")
                    box.Name = "ModBoxEsp_" .. plr.Name
                    box.Size = Vector3.new(4, 6, 3)
                    box.Color3 = State.Accent
                    box.Transparency = 0.55
                    box.AlwaysOnTop = true
                    box.ZIndex = 10
                    box.Adornee = root
                    box.Parent = container
                    BoxEspObjects[plr] = box
                else
                    box.Adornee = root
                    box.Color3 = State.Accent
                end
            end
        end
    end
end

local function set_box_esp(enabled)
    State.BoxEsp = enabled
    if enabled then
        update_box_esp()
        if not EspConnection then
            local lastTick = 0
            EspConnection = RunService.RenderStepped:Connect(function()
                if not State.BoxEsp then return end
                local now = os.clock()
                if now - lastTick >= 0.1 then
                    lastTick = now
                    update_box_esp()
                end
            end)
        end
    else
        if EspConnection then
            EspConnection:Disconnect()
            EspConnection = nil
        end
        clear_all_box_esp()
    end
end

local function create_toggle_row(parent, labelText, initialState, onChanged)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundColor3 = Color3.fromRGB(24, 29, 40)
    row.BorderSizePixel = 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -74, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(240, 244, 252)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 52, 0, 26)
    btn.Position = UDim2.new(1, -62, 0.5, -13)
    btn.BackgroundColor3 = initialState and State.Accent or Color3.fromRGB(52, 60, 80)
    btn.Text = initialState and "ON" or "OFF"
    btn.TextColor3 = initialState and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(220, 226, 238)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.BorderSizePixel = 0
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local active = initialState
    btn.MouseButton1Click:Connect(function()
        active = not active
        btn.Text = active and "ON" or "OFF"
        btn.BackgroundColor3 = active and State.Accent or Color3.fromRGB(52, 60, 80)
        btn.TextColor3 = active and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(220, 226, 238)
        if onChanged then
            onChanged(active)
        end
    end)

    return row
end

local function mount_menu()
    local parent, parentSource = get_parent_container()
    if not parent then
        warn("[MOD MENU] Нет родителя для GUI")
        return
    end

    local old = parent:FindFirstChild("CleanModMenu")
    if old then
        old:Destroy()
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "CleanModMenu"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.DisplayOrder = 999999
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = parent

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.new(0, 500, 0, 310)
    main.Position = UDim2.new(0.5, -250, 0.5, -155)
    main.BackgroundColor3 = Color3.fromRGB(16, 19, 27)
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.Visible = true
    main.Parent = screenGui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

    local stroke = Instance.new("UIStroke")
    stroke.Color = State.Accent
    stroke.Thickness = 1.5
    stroke.Parent = main

    local uiScale = Instance.new("UIScale")
    uiScale.Scale = 0.9
    uiScale.Parent = main

    local topbar = Instance.new("Frame")
    topbar.Size = UDim2.new(1, 0, 0, 42)
    topbar.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
    topbar.BorderSizePixel = 0
    topbar.Parent = main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 1, 0)
    title.Position = UDim2.new(0, 14, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "MOD MENU"
    title.TextColor3 = Color3.fromRGB(240, 244, 252)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = topbar

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 30, 0, 26)
    minBtn.Position = UDim2.new(1, -68, 0.5, -13)
    minBtn.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
    minBtn.Text = "-"
    minBtn.TextColor3 = Color3.fromRGB(240, 244, 252)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.BorderSizePixel = 0
    minBtn.Parent = topbar
    Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 26)
    closeBtn.Position = UDim2.new(1, -34, 0.5, -13)
    closeBtn.BackgroundColor3 = Color3.fromRGB(180, 45, 45)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 12
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = topbar
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

    make_draggable(topbar, main)

    local tabsBar = Instance.new("Frame")
    tabsBar.Size = UDim2.new(0, 120, 1, -42)
    tabsBar.Position = UDim2.new(0, 0, 0, 42)
    tabsBar.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
    tabsBar.BorderSizePixel = 0
    tabsBar.Parent = main

    local tabsLayout = Instance.new("UIListLayout")
    tabsLayout.Padding = UDim.new(0, 6)
    tabsLayout.Parent = tabsBar

    local tabsPad = Instance.new("UIPadding")
    tabsPad.PaddingTop = UDim.new(0, 10)
    tabsPad.PaddingLeft = UDim.new(0, 8)
    tabsPad.PaddingRight = UDim.new(0, 8)
    tabsPad.Parent = tabsBar

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, -120, 1, -42)
    body.Position = UDim2.new(0, 120, 0, 42)
    body.BackgroundTransparency = 1
    body.Parent = main

    local pages = {}
    local buttons = {}
    local tabList = { "HOME", "PLAYER", "VISUALS", "SETTINGS", "ABOUT" }

    local function select_tab(tabName)
        State.ActiveTab = tabName
        for name, page in pairs(pages) do
            page.Visible = (name == tabName)
        end
        for name, btn in pairs(buttons) do
            local active = (name == tabName)
            tween(btn, {
                BackgroundColor3 = active and State.Accent or Color3.fromRGB(24, 29, 40),
                TextColor3 = active and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(240, 244, 252),
            }, 0.14)
        end
    end

    for _, name in ipairs(tabList) do
        local page = Instance.new("ScrollingFrame")
        page.Name = name
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.ScrollBarThickness = 4
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = (name == State.ActiveTab)
        page.Parent = body

        local pageLayout = Instance.new("UIListLayout")
        pageLayout.Padding = UDim.new(0, 8)
        pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
        pageLayout.Parent = page

        local pPad = Instance.new("UIPadding")
        pPad.PaddingTop = UDim.new(0, 12)
        pPad.PaddingLeft = UDim.new(0, 12)
        pPad.PaddingRight = UDim.new(0, 12)
        pPad.PaddingBottom = UDim.new(0, 12)
        pPad.Parent = page

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 36)
        lbl.BackgroundColor3 = Color3.fromRGB(24, 29, 40)
        lbl.Text = name .. " (" .. parentSource .. ")"
        lbl.TextColor3 = Color3.fromRGB(240, 244, 252)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.BorderSizePixel = 0
        lbl.Parent = page
        Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)

        pages[name] = page

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 34)
        btn.BackgroundColor3 = (name == State.ActiveTab) and State.Accent or Color3.fromRGB(24, 29, 40)
        btn.Text = name
        btn.TextColor3 = (name == State.ActiveTab) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(240, 244, 252)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BorderSizePixel = 0
        btn.Parent = tabsBar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        btn.MouseButton1Click:Connect(function()
            select_tab(name)
        end)
        buttons[name] = btn
    end

    create_toggle_row(pages.VISUALS, "Box ESP (кубики сквозь стены)", State.BoxEsp, function(enabled)
        set_box_esp(enabled)
    end)

    Players.PlayerRemoving:Connect(function(plr)
        clear_box_for(plr)
    end)

    minBtn.MouseButton1Click:Connect(function()
        State.Minimized = not State.Minimized
        tween(main, { Size = State.Minimized and UDim2.new(0, 500, 0, 42) or UDim2.new(0, 500, 0, 310) }, 0.16)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        set_box_esp(false)
        screenGui:Destroy()
    end)

    print("[MOD MENU] Отрисовано в " .. parentSource)
end

mount_menu()
