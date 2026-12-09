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
    SpeedHack = false,
    WalkSpeed = 24,
    JumpHack = false,
    JumpPower = 65,
    AntiRagdollGrab = false,
}

local BoxColor = Color3.fromRGB(74, 242, 48)
local SkeletonColor = Color3.fromRGB(235, 38, 38)

local EspGui = nil
local EspEntries = {}
local EspConnection = nil
local PlayerConnection = nil
local RagdollConnection = nil
local LastReleaseTick = 0
local SavedMotors = {}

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

local function get_local_character()
    return LocalPlayer and LocalPlayer.Character
end

local function get_local_humanoid()
    local char = get_local_character()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function get_local_root()
    local char = get_local_character()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function apply_player_hacks()
    local hum = get_local_humanoid()
    if not hum then return end

    pcall(function()
        if State.SpeedHack then
            hum.WalkSpeed = State.WalkSpeed
        end
        if State.JumpHack then
            hum.UseJumpPower = true
            hum.JumpPower = State.JumpPower
        end
    end)
end

local function release_grab_and_ragdoll()
    local char = get_local_character()
    local hum = get_local_humanoid()
    local root = get_local_root()
    if not char or not hum then return end

    pcall(function()
        for _, m in ipairs(char:GetDescendants()) do
            if m:IsA("Motor6D") and m.Part0 and m.Part1 then
                SavedMotors[m] = {
                    Part0 = m.Part0,
                    Part1 = m.Part1,
                    C0 = m.C0,
                    C1 = m.C1,
                    Parent = m.Parent,
                    Name = m.Name,
                }
            end
        end
    end)

    local inRagdoll = false
    pcall(function()
        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Ragdoll
            or state == Enum.HumanoidStateType.FallingDown
            or state == Enum.HumanoidStateType.Physics
            or state == Enum.HumanoidStateType.Seated
            or hum.PlatformStand then
            inRagdoll = true
            hum.PlatformStand = false
            hum.Sit = false
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)

    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("BallSocketConstraint") or desc:IsA("HingeConstraint")
            or desc:IsA("RopeConstraint") or desc:IsA("RodConstraint")
            or desc:IsA("SpringConstraint") or desc:IsA("AlignPosition")
            or desc:IsA("AlignOrientation") or desc:IsA("BodyVelocity")
            or desc:IsA("BodyPosition") or desc:IsA("BodyGyro")
            or desc:IsA("LinearVelocity") or desc:IsA("AngularVelocity")
            or desc:IsA("VectorForce") or desc:IsA("NoCollisionConstraint") then
            local isLimbRagdollSocket = desc:IsA("BallSocketConstraint")
                and desc.Parent
                and (desc.Parent.Name == "Left Arm" or desc.Parent.Name == "Right Arm"
                    or desc.Parent.Name == "Left Leg" or desc.Parent.Name == "Right Leg"
                    or desc.Parent.Name == "Head" or desc.Parent.Name == "Torso"
                    or desc.Parent.Name == "UpperTorso" or desc.Parent.Name == "LowerTorso")
            if inRagdoll or not isLimbRagdollSocket then
                pcall(function()
                    desc.Enabled = false
                    desc:Destroy()
                end)
            end
        elseif desc:IsA("Weld") or desc:IsA("WeldConstraint") then
            if desc.Name ~= "AccessoryWeld" then
                local p0 = desc:IsA("JointInstance") and desc.Part0 or nil
                local p1 = desc:IsA("JointInstance") and desc.Part1 or nil
                local foreignPart = (p0 and not p0:IsDescendantOf(char)) or (p1 and not p1:IsDescendantOf(char))
                local nameLow = string.lower(desc.Name)
                if foreignPart
                    or string.find(nameLow, "grab", 1, true)
                    or string.find(nameLow, "hold", 1, true)
                    or string.find(nameLow, "carry", 1, true)
                    or string.find(nameLow, "ragdoll", 1, true)
                    or string.find(nameLow, "stun", 1, true) then
                    pcall(function()
                        desc:Destroy()
                    end)
                end
            end
        elseif desc:IsA("BasePart") then
            pcall(function()
                desc.AssemblyAngularVelocity = Vector3.zero
                if inRagdoll and desc.Name ~= "HumanoidRootPart" then
                    desc.Massless = false
                end
            end)
        end
    end

    if inRagdoll then
        for m, info in pairs(SavedMotors) do
            if info.Part0 and info.Part1 and info.Part0.Parent and info.Part1.Parent then
                if not m or not m.Parent or m.Part0 ~= info.Part0 or m.Part1 ~= info.Part1 then
                    pcall(function()
                        local restored = Instance.new("Motor6D")
                        restored.Name = info.Name
                        restored.Part0 = info.Part0
                        restored.Part1 = info.Part1
                        restored.C0 = info.C0
                        restored.C1 = info.C1
                        restored.Parent = (info.Parent and info.Parent.Parent) and info.Parent or info.Part0
                        SavedMotors[restored] = info
                    end)
                end
            end
        end
    end

    if root then
        local now = os.clock()
        if now - LastReleaseTick >= 0.3 then
            local vel = root.AssemblyLinearVelocity
            if vel.Magnitude > 85 or inRagdoll then
                LastReleaseTick = now
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.new(0, math.max(0, vel.Y), 0)
                    root.AssemblyAngularVelocity = Vector3.zero
                end)
            end
        end
    end
end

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
    if len < 2 or len > 900 then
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

local function world_to_screen(camera, worldPos)
    local v3 = camera:WorldToViewportPoint(worldPos)
    return Vector2.new(v3.X, v3.Y), v3.Z
end

local function is_valid_character(char)
    if not char or not char.Parent then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return false end
    local root = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    return root ~= nil and head ~= nil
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

            if not entry or not is_valid_character(char) then
                hide_esp_entry(entry)
            else
                local root = char:FindFirstChild("HumanoidRootPart")
                local head = char:FindFirstChild("Head")
                local _, rootDepth = world_to_screen(camera, root.Position)

                if rootDepth <= 1.5 then
                    hide_esp_entry(entry)
                else
                    if State.BoxEsp then
                        local topWorld = head.Position + Vector3.new(0, head.Size.Y * 0.75 + 0.25, 0)
                        local bottomWorld = root.Position - Vector3.new(0, 3.1, 0)

                        local top2D, topZ = world_to_screen(camera, topWorld)
                        local bot2D, botZ = world_to_screen(camera, bottomWorld)

                        if topZ > 1.0 and botZ > 1.0 then
                            local h = math.abs(bot2D.Y - top2D.Y)
                            local w = math.clamp(h * 0.58, 10, 650)
                            if h >= 10 and h <= 1100 then
                                local centerX = (top2D.X + bot2D.X) * 0.5
                                local minY = math.min(top2D.Y, bot2D.Y)
                                entry.BoxFrame.Position = UDim2.new(0, centerX - w * 0.5, 0, minY)
                                entry.BoxFrame.Size = UDim2.new(0, w, 0, h)
                                entry.BoxFrame.Visible = true
                            else
                                entry.BoxFrame.Visible = false
                            end
                        else
                            entry.BoxFrame.Visible = false
                        end
                    else
                        entry.BoxFrame.Visible = false
                    end

                    if State.SkeletonEsp then
                        local head2D, headZ = world_to_screen(camera, head.Position)
                        local headTop2D, headTopZ = world_to_screen(camera, head.Position + Vector3.new(0, head.Size.Y * 0.65, 0))

                        if headZ > 1.0 and headTopZ > 1.0 then
                            local radius = math.clamp(math.abs(head2D.Y - headTop2D.Y) * 1.15, 6, 42)
                            entry.HeadCircle.Position = UDim2.new(0, head2D.X, 0, head2D.Y)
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
                                    local sA, zA = world_to_screen(camera, pA.Position)
                                    local sB, zB = world_to_screen(camera, pB.Position)
                                    if zA > 1.0 and zB > 1.0 then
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

local function refresh_player_loop()
    if State.SpeedHack or State.JumpHack then
        if not PlayerConnection then
            PlayerConnection = RunService.Stepped:Connect(function()
                apply_player_hacks()
            end)
        end
    elseif PlayerConnection then
        PlayerConnection:Disconnect()
        PlayerConnection = nil
    end

    if State.AntiRagdollGrab then
        if not RagdollConnection then
            RagdollConnection = RunService.Heartbeat:Connect(function()
                release_grab_and_ragdoll()
            end)
        end
    elseif RagdollConnection then
        RagdollConnection:Disconnect()
        RagdollConnection = nil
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
local function create_slider_row(parent, labelText, minVal, maxVal, initialVal, onChanged)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 54)
    row.BackgroundColor3 = Color3.fromRGB(24, 29, 40)
    row.BorderSizePixel = 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -24, 0, 20)
    lbl.Position = UDim2.new(0, 12, 0, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText .. ": " .. tostring(initialVal)
    lbl.TextColor3 = Color3.fromRGB(240, 244, 252)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 8)
    bar.Position = UDim2.new(0, 12, 0, 34)
    bar.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
    bar.BorderSizePixel = 0
    bar.Parent = row
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local pct = math.clamp((initialVal - minVal) / math.max(1, maxVal - minVal), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = State.Accent
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local sliding = false
    local function update_val(posX)
        local alpha = math.clamp((posX - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
        local val = math.floor(minVal + (maxVal - minVal) * alpha + 0.5)
        local ratio = (val - minVal) / math.max(1, maxVal - minVal)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        lbl.Text = labelText .. ": " .. tostring(val)
        if onChanged then
            onChanged(val)
        end
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            update_val(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update_val(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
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

    create_toggle_row(pages.PLAYER, "Speed Hack", State.SpeedHack, function(enabled)
        State.SpeedHack = enabled
        refresh_player_loop()
        apply_player_hacks()
    end)

    create_slider_row(pages.PLAYER, "WalkSpeed", 16, 300, State.WalkSpeed, function(val)
        State.WalkSpeed = val
        apply_player_hacks()
    end)

    create_toggle_row(pages.PLAYER, "Jump Hack", State.JumpHack, function(enabled)
        State.JumpHack = enabled
        refresh_player_loop()
        apply_player_hacks()
    end)

    create_slider_row(pages.PLAYER, "JumpPower", 35, 300, State.JumpPower, function(val)
        State.JumpPower = val
        apply_player_hacks()
    end)

    create_toggle_row(pages.PLAYER, "Anti Grab / Ragdoll", State.AntiRagdollGrab, function(enabled)
        State.AntiRagdollGrab = enabled
        refresh_player_loop()
    end)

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
        State.SpeedHack = false
        State.JumpHack = false
        State.AntiRagdollGrab = false
        refresh_esp_loop()
        refresh_player_loop()
        for plr in pairs(EspEntries) do
            remove_esp_entry(plr)
        end
        if EspGui then
            pcall(function() EspGui:Destroy() end)
            EspGui = nil
        end
        screenGui:Destroy()
    end)

    print("[MOD MENU] Отрисовано в " .. parentSource)
end

mount_menu()
