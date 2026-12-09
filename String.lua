local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local State = {
    ActiveTab = "HOME",
    Minimized = false,
    Accent = Color3.fromRGB(0, 210, 255),
    BoxEsp = false,
    SkeletonEsp = false,
}

local BoxColor = Color3.fromRGB(74, 242, 48)
local SkeletonColor = Color3.fromRGB(235, 38, 38)

local EspGui = nil
local EspEntries = {}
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
local R15_BONES = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
}

local function ensure_esp_gui()
    if EspGui and EspGui.Parent then
        return EspGui
    end
    local parent = get_parent_container()
    if not parent then return nil end

    local old = parent:FindFirstChild("Clean2DEspOverlay")
    if old then old:Destroy() end

    local sg = Instance.new("ScreenGui")
    sg.Name = "Clean2DEspOverlay"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 999990
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = parent
    EspGui = sg
    return sg
end

local function set_line_points(lineFrame, p1, p2, thickness)
    local dx = p2.X - p1.X
    local dy = p2.Y - p1.Y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1 then
        lineFrame.Visible = false
        return
    end
    local angleDeg = math.deg(math.atan2(dy, dx))
    lineFrame.Size = UDim2.new(0, len, 0, thickness or 2)
    lineFrame.Position = UDim2.new(0, (p1.X + p2.X) * 0.5, 0, (p1.Y + p2.Y) * 0.5)
    lineFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    lineFrame.Rotation = angleDeg
    lineFrame.Visible = true
end

local function create_line_frame(parent, color)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = color
    f.BorderSizePixel = 0
    f.Visible = false
    f.Parent = parent
    return f
end

local function get_or_create_esp_entry(plr)
    if EspEntries[plr] then
        return EspEntries[plr]
    end
    local gui = ensure_esp_gui()
    if not gui then return nil end

    local holder = Instance.new("Frame")
    holder.Name = "Esp_" .. plr.Name
    holder.Size = UDim2.new(1, 0, 1, 0)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local boxFrame = Instance.new("Frame")
    boxFrame.BackgroundTransparency = 1
    boxFrame.Visible = false
    boxFrame.Parent = holder

    local boxStroke = Instance.new("UIStroke")
    boxStroke.Color = BoxColor
    boxStroke.Thickness = 2
    boxStroke.Parent = boxFrame

    local headCircle = Instance.new("Frame")
    headCircle.BackgroundTransparency = 1
    headCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    headCircle.Visible = false
    headCircle.Parent = holder
    Instance.new("UICorner", headCircle).CornerRadius = UDim.new(1, 0)

    local headStroke = Instance.new("UIStroke")
    headStroke.Color = SkeletonColor
    headStroke.Thickness = 2
    headStroke.Parent = headCircle

    local boneLines = {}
    for i = 1, #R15_BONES do
        boneLines[i] = create_line_frame(holder, SkeletonColor)
    end

    local entry = {
        Holder = holder,
        BoxFrame = boxFrame,
        HeadCircle = headCircle,
        BoneLines = boneLines,
    }
    EspEntries[plr] = entry
    return entry
end

local function hide_esp_entry(entry)
    if not entry then return end
    entry.BoxFrame.Visible = false
    entry.HeadCircle.Visible = false
    for _, ln in ipairs(entry.BoneLines) do
        ln.Visible = false
    end
end

local function remove_esp_entry(plr)
    local entry = EspEntries[plr]
    if entry then
        pcall(function()
            if entry.Holder then
                entry.Holder:Destroy()
            end
        end)
        EspEntries[plr] = nil
    end
end

local function clear_all_esp()
    for plr in pairs(EspEntries) do
        remove_esp_entry(plr)
    end
    if EspGui then
        pcall(function() EspGui:Destroy() end)
        EspGui = nil
    end
end

local function world_to_screen(camera, worldPos)
    local v3, onScreen = camera:WorldToViewportPoint(worldPos)
    return Vector2.new(v3.X, v3.Y), v3.Z > 0, onScreen
end

local function update_esp()
    if not State.BoxEsp and not State.SkeletonEsp then
        for _, entry in pairs(EspEntries) do
            hide_esp_entry(entry)
        end
        return
    end

    local camera = Workspace.CurrentCamera
    if not camera then return end

    ensure_esp_gui()

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then
            remove_esp_entry(plr)
        else
            local entry = get_or_create_esp_entry(plr)
            local char = plr.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and char:FindFirstChild("Head")

            if not entry or not char or not root or not head then
                hide_esp_entry(entry)
            else
                if State.BoxEsp then
                    local cf, size = char:GetBoundingBox()
                    local halfX = size.X * 0.52
                    local halfY = size.Y * 0.54
                    local halfZ = size.Z * 0.52

                    local corners = {
                        cf * Vector3.new(-halfX, -halfY, -halfZ),
                        cf * Vector3.new(halfX, -halfY, -halfZ),
                        cf * Vector3.new(-halfX, halfY, -halfZ),
                        cf * Vector3.new(halfX, halfY, -halfZ),
                        cf * Vector3.new(-halfX, -halfY, halfZ),
                        cf * Vector3.new(halfX, -halfY, halfZ),
                        cf * Vector3.new(-halfX, halfY, halfZ),
                        cf * Vector3.new(halfX, halfY, halfZ),
                    }

                    local minX, minY = math.huge, math.huge
                    local maxX, maxY = -math.huge, -math.huge
                    local anyInFront = false

                    for _, cPos in ipairs(corners) do
                        local p2, inFront = world_to_screen(camera, cPos)
                        if inFront then
                            anyInFront = true
                        end
                        if p2.X < minX then minX = p2.X end
                        if p2.Y < minY then minY = p2.Y end
                        if p2.X > maxX then maxX = p2.X end
                        if p2.Y > maxY then maxY = p2.Y end
                    end

                    local w = maxX - minX
                    local h = maxY - minY
                    if anyInFront and w > 4 and h > 4 and w < 3000 and h < 3000 then
                        entry.BoxFrame.Position = UDim2.new(0, minX, 0, minY)
                        entry.BoxFrame.Size = UDim2.new(0, w, 0, h)
                        entry.BoxFrame.Visible = true
                    else
                        entry.BoxFrame.Visible = false
                    end
                else
                    entry.BoxFrame.Visible = false
                end

                if State.SkeletonEsp then
                    local headScreen, headFront = world_to_screen(camera, head.Position)
                    local topHeadScreen, topHeadFront = world_to_screen(camera, head.Position + Vector3.new(0, head.Size.Y * 0.65, 0))
                    if headFront and topHeadFront then
                        local radius = math.clamp(math.abs(headScreen.Y - topHeadScreen.Y) * 1.15, 10, 70)
                        entry.HeadCircle.Position = UDim2.new(0, headScreen.X, 0, headScreen.Y)
                        entry.HeadCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
                        entry.HeadCircle.Visible = true
                    else
                        entry.HeadCircle.Visible = false
                    end

                    local bones = char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
                    local lineIdx = 1
                    for _, pair in ipairs(bones) do
                        local pA = char:FindFirstChild(pair[1])
                        local pB = char:FindFirstChild(pair[2])
                        local ln = entry.BoneLines[lineIdx]
                        if ln then
                            if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
                                local sA, fA = world_to_screen(camera, pA.Position)
                                local sB, fB = world_to_screen(camera, pB.Position)
                                if fA and fB then
                                    set_line_points(ln, sA, sB, 2)
                                else
                                    ln.Visible = false
                                end
                            else
                                ln.Visible = false
                            end
                        end
                        lineIdx += 1
                    end
                    for i = lineIdx, #entry.BoneLines do
                        entry.BoneLines[i].Visible = false
                    end
                else
                    entry.HeadCircle.Visible = false
                    for _, ln in ipairs(entry.BoneLines) do
                        ln.Visible = false
                    end
                end
            end
        end
    end
end

local function refresh_esp_loop()
    if State.BoxEsp or State.SkeletonEsp then
        if not EspConnection then
            EspConnection = RunService.RenderStepped:Connect(function()
                update_esp()
            end)
        end
    else
        if EspConnection then
            EspConnection:Disconnect()
            EspConnection = nil
        end
        for _, entry in pairs(EspEntries) do
            hide_esp_entry(entry)
        end
    end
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

    create_toggle_row(pages.VISUALS, "Box ESP", State.BoxEsp, function(enabled)
        State.BoxEsp = enabled
        refresh_esp_loop()
    end)

    create_toggle_row(pages.VISUALS, "Skeleton ESP", State.SkeletonEsp, function(enabled)
        State.SkeletonEsp = enabled
        refresh_esp_loop()
    end)

    Players.PlayerRemoving:Connect(function(plr)
        remove_esp_entry(plr)
    end)

    minBtn.MouseButton1Click:Connect(function()
        State.Minimized = not State.Minimized
        tween(main, { Size = State.Minimized and UDim2.new(0, 500, 0, 42) or UDim2.new(0, 500, 0, 310) }, 0.16)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        State.BoxEsp = false
        State.SkeletonEsp = false
        refresh_esp_loop()
        clear_all_esp()
        screenGui:Destroy()
    end)

    print("[MOD MENU] Отрисовано в " .. parentSource)
end

mount_menu()
