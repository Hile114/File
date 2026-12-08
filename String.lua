local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local SETTINGS_FILE = "PremiumAAA_ModMenu_v2.json"

local DefaultSettings = {
    WalkSpeedEnabled = false,
    WalkSpeed = 24,
    JumpPowerEnabled = false,
    JumpPower = 65,
    NoClip = false,
    InfiniteJump = false,
    TargetFilter = "All Players",
    TargetSearch = "",

    PlayerEsp = false,
    PlayerHighlightColor = "Cyan",
    ShowPlayerNames = true,
    ShowPlayerDistance = true,
    ItemEsp = false,
    ItemSearch = "",
    HighlightEquippedOnly = false,

    AccentTheme = "Cyan",
    AnimSpeed = 0.20,
    CompactMobileScale = true,
    ShowNotifications = true,
}

local function clone_table(tbl)
    local out = {}
    for k, v in pairs(tbl) do
        out[k] = type(v) == "table" and clone_table(v) or v
    end
    return out
end

local Settings = clone_table(DefaultSettings)

local Runtime = {
    IsMinimized = false,
    ActiveTab = "HOME",
    Connections = {},
    PlayerEspObjects = {},
    ItemEspObjects = {},
    NotifyContainer = nil,
    MainFrame = nil,
    RootGui = nil,
}

local Themes = {
    Cyan = Color3.fromRGB(0, 210, 255),
    Violet = Color3.fromRGB(152, 96, 255),
    Emerald = Color3.fromRGB(24, 214, 132),
}

local Palette = {
    BgVoid = Color3.fromRGB(10, 12, 17),
    BgPanel = Color3.fromRGB(16, 19, 27),
    BgCard = Color3.fromRGB(22, 26, 37),
    BgCardAlt = Color3.fromRGB(27, 32, 45),
    StrokeSubtle = Color3.fromRGB(42, 49, 68),
    TextPrimary = Color3.fromRGB(240, 244, 252),
    TextSecondary = Color3.fromRGB(154, 165, 188),
    Danger = Color3.fromRGB(239, 68, 68),
}

local function get_accent()
    return Themes[Settings.AccentTheme] or Themes.Cyan
end

local function has_file_api()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function save_settings()
    if not has_file_api() then
        return false, "File API недоступен — сохранено в памяти сессии."
    end
    local okEnc, jsonStr = pcall(function()
        return HttpService:JSONEncode(Settings)
    end)
    if not okEnc or type(jsonStr) ~= "string" then
        return false, "Ошибка JSONEncode."
    end
    local okWr = pcall(writefile, SETTINGS_FILE, jsonStr)
    if not okWr then
        return false, "Ошибка writefile."
    end
    return true, "Сохранено в " .. SETTINGS_FILE
end

local function load_settings()
    if not has_file_api() then
        return false, "Настройки сессии."
    end
    local okEx, exists = pcall(isfile, SETTINGS_FILE)
    if not okEx or not exists then
        return false, "Файл настроек не найден."
    end
    local okRd, raw = pcall(readfile, SETTINGS_FILE)
    if not okRd or type(raw) ~= "string" then
        return false, "Ошибка readfile."
    end
    local okDec, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if okDec and type(data) == "table" then
        for k, v in pairs(data) do
            if DefaultSettings[k] ~= nil and typeof(v) == typeof(DefaultSettings[k]) then
                Settings[k] = v
            end
        end
        return true, "Загружено из " .. SETTINGS_FILE
    end
    return false, "Ошибка JSONDecode."
end

local function tween_obj(obj, props, duration)
    if not obj or not obj.Parent then return nil end
    local ok, tw = pcall(function()
        local info = TweenInfo.new(
            duration or Settings.AnimSpeed,
            Enum.EasingStyle.Quint,
            Enum.EasingDirection.Out
        )
        local t = TweenService:Create(obj, info, props)
        t:Play()
        return t
    end)
    return ok and tw or nil
end

local function push_notification(titleText, bodyText, accentOverride)
    if not Settings.ShowNotifications or not Runtime.NotifyContainer or not Runtime.NotifyContainer.Parent then
        return
    end
    pcall(function()
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, 0, 0, 54)
        card.BackgroundColor3 = Palette.BgCardAlt
        card.BackgroundTransparency = 0.08
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.Parent = Runtime.NotifyContainer
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

        local stroke = Instance.new("UIStroke")
        stroke.Color = accentOverride or get_accent()
        stroke.Thickness = 1.2
        stroke.Parent = card

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 4, 1, -12)
        bar.Position = UDim2.new(0, 6, 0, 6)
        bar.BackgroundColor3 = accentOverride or get_accent()
        bar.BorderSizePixel = 0
        bar.Parent = card
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local tLbl = Instance.new("TextLabel")
        tLbl.Size = UDim2.new(1, -22, 0, 18)
        tLbl.Position = UDim2.new(0, 16, 0, 6)
        tLbl.BackgroundTransparency = 1
        tLbl.Text = tostring(titleText)
        tLbl.TextColor3 = Palette.TextPrimary
        tLbl.Font = Enum.Font.GothamBold
        tLbl.TextSize = 12
        tLbl.TextXAlignment = Enum.TextXAlignment.Left
        tLbl.Parent = card

        local bLbl = Instance.new("TextLabel")
        bLbl.Size = UDim2.new(1, -22, 0, 22)
        bLbl.Position = UDim2.new(0, 16, 0, 25)
        bLbl.BackgroundTransparency = 1
        bLbl.Text = tostring(bodyText)
        bLbl.TextColor3 = Palette.TextSecondary
        bLbl.Font = Enum.Font.Gotham
        bLbl.TextSize = 11
        bLbl.TextWrapped = true
        bLbl.TextXAlignment = Enum.TextXAlignment.Left
        bLbl.Parent = card

        card.Position = UDim2.new(0.2, 0, 0, 0)
        tween_obj(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.2)

        task.delay(3.0, function()
            if card and card.Parent then
                local tw = tween_obj(card, { BackgroundTransparency = 1 }, 0.2)
                if tw then tw.Completed:Wait() end
                pcall(function() card:Destroy() end)
            end
        end)
    end)
end
local function get_character(plr)
    return plr and plr.Character
end

local function get_humanoid(plr)
    local c = get_character(plr)
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function get_root(plr)
    local c = get_character(plr)
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function apply_character_stats()
    local hum = get_humanoid(LocalPlayer)
    if not hum then return end
    pcall(function()
        if Settings.WalkSpeedEnabled then
            hum.WalkSpeed = Settings.WalkSpeed
        end
        if Settings.JumpPowerEnabled then
            if hum.UseJumpPower then
                hum.JumpPower = Settings.JumpPower
            else
                hum.JumpHeight = math.max(7.2, Settings.JumpPower * 0.28)
            end
        end
    end)
end

local function clear_player_esp_for(plr)
    local entry = Runtime.PlayerEspObjects[plr]
    if not entry then return end
    pcall(function()
        if entry.Highlight then entry.Highlight:Destroy() end
        if entry.Billboard then entry.Billboard:Destroy() end
    end)
    Runtime.PlayerEspObjects[plr] = nil
end

local function clear_all_player_esp()
    for plr in pairs(Runtime.PlayerEspObjects) do
        clear_player_esp_for(plr)
    end
end

local function player_matches_filter(plr)
    if plr == LocalPlayer and Settings.TargetFilter == "Others Only" then
        return false
    end
    local q = string.lower(string.gsub(Settings.TargetSearch or "", "^%s*(.-)%s*$", "%1"))
    if q ~= "" then
        local n1 = string.lower(plr.Name)
        local n2 = string.lower(plr.DisplayName or "")
        if not string.find(n1, q, 1, true) and not string.find(n2, q, 1, true) then
            return false
        end
    end
    if Settings.TargetFilter == "Characters w/ Tools" then
        local char = get_character(plr)
        local hasTool = false
        if char then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Tool") then
                    hasTool = true
                    break
                end
            end
        end
        if not hasTool then return false end
    end
    return true
end

local function get_esp_color()
    local map = {
        Cyan = Color3.fromRGB(0, 210, 255),
        Emerald = Color3.fromRGB(34, 197, 94),
        Amber = Color3.fromRGB(245, 158, 11),
        Crimson = Color3.fromRGB(239, 68, 68),
    }
    return map[Settings.PlayerHighlightColor] or get_accent()
end

local function get_esp_container()
    return Runtime.RootGui
end

local function update_player_esp()
    if not Settings.PlayerEsp then
        clear_all_player_esp()
        return
    end
    local espParent = get_esp_container()
    if not espParent then return end

    local col = get_esp_color()
    local myRoot = get_root(LocalPlayer)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer and Settings.TargetFilter == "Others Only" then
            clear_player_esp_for(plr)
        else
            local char = get_character(plr)
            local head = char and char:FindFirstChild("Head")
            local root = char and char:FindFirstChild("HumanoidRootPart")

            if not char or not head or not root or not player_matches_filter(plr) then
                clear_player_esp_for(plr)
            else
                local entry = Runtime.PlayerEspObjects[plr]
                if not entry then
                    local hl = Instance.new("Highlight")
                    hl.Name = "Mod_PlayerHighlight"
                    hl.Adornee = char
                    hl.FillTransparency = 0.72
                    hl.OutlineTransparency = 0.05
                    hl.Parent = espParent

                    local bb = Instance.new("BillboardGui")
                    bb.Name = "Mod_PlayerTag"
                    bb.Adornee = head
                    bb.Size = UDim2.new(0, 150, 0, 32)
                    bb.StudsOffset = Vector3.new(0, 2.2, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = espParent

                    local lbl = Instance.new("TextLabel")
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundColor3 = Palette.BgVoid
                    lbl.BackgroundTransparency = 0.35
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 11
                    lbl.TextWrapped = true
                    lbl.Parent = bb
                    Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)

                    entry = { Highlight = hl, Billboard = bb, Label = lbl }
                    Runtime.PlayerEspObjects[plr] = entry
                end

                entry.Highlight.FillColor = col
                entry.Highlight.OutlineColor = col

                local parts = {}
                if Settings.ShowPlayerNames then
                    table.insert(parts, plr.DisplayName)
                end
                if Settings.ShowPlayerDistance and myRoot then
                    table.insert(parts, tostring(math.floor((root.Position - myRoot.Position).Magnitude)) .. "m")
                end
                entry.Label.Text = #parts > 0 and table.concat(parts, " • ") or plr.Name
                entry.Label.TextColor3 = col
            end
        end
    end
end

local function clear_all_item_esp()
    for inst, entry in pairs(Runtime.ItemEspObjects) do
        pcall(function()
            if entry.Highlight then entry.Highlight:Destroy() end
            if entry.Billboard then entry.Billboard:Destroy() end
        end)
        Runtime.ItemEspObjects[inst] = nil
    end
end

local function is_world_item_candidate(inst)
    if inst:IsA("Tool") then
        local inSelf = inst:IsDescendantOf(LocalPlayer) or (LocalPlayer.Character and inst:IsDescendantOf(LocalPlayer.Character))
        if Settings.HighlightEquippedOnly and inSelf then
            return false
        end
        return true
    end
    if inst:IsA("BasePart") or inst:IsA("Model") then
        local n = string.lower(inst.Name)
        if string.find(n, "drop", 1, true)
            or string.find(n, "item", 1, true)
            or string.find(n, "pickup", 1, true)
            or string.find(n, "loot", 1, true)
            or string.find(n, "weapon", 1, true)
            or string.find(n, "coin", 1, true)
            or string.find(n, "crate", 1, true) then
            return true
        end
    end
    return false
end

local function get_item_adornee_and_pos(inst)
    if inst:IsA("Tool") then
        local handle = inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
        return inst, handle and handle.Position or nil
    elseif inst:IsA("BasePart") then
        return inst, inst.Position
    elseif inst:IsA("Model") then
        local prim = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        return inst, prim and prim.Position or nil
    end
    return nil, nil
end

local function update_item_esp()
    clear_all_item_esp()
    if not Settings.ItemEsp then return end
    local espParent = get_esp_container()
    if not espParent then return end

    local q = string.lower(string.gsub(Settings.ItemSearch or "", "^%s*(.-)%s*$", "%1"))
    local myRoot = get_root(LocalPlayer)
    local count = 0

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if count >= 45 then break end
        if is_world_item_candidate(desc) then
            local matchesName = (q == "") or (string.find(string.lower(desc.Name), q, 1, true) ~= nil)
            if matchesName then
                local adornee, pos = get_item_adornee_and_pos(desc)
                if adornee and pos then
                    count += 1
                    local hl = Instance.new("Highlight")
                    hl.Name = "Mod_ItemHighlight"
                    hl.Adornee = adornee
                    hl.FillColor = Color3.fromRGB(250, 204, 21)
                    hl.OutlineColor = Color3.fromRGB(254, 240, 138)
                    hl.FillTransparency = 0.65
                    hl.OutlineTransparency = 0.05
                    hl.Parent = espParent

                    local distText = myRoot and (" [" .. tostring(math.floor((pos - myRoot.Position).Magnitude)) .. "m]") or ""
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "Mod_ItemTag"
                    bb.Adornee = adornee
                    bb.Size = UDim2.new(0, 140, 0, 22)
                    bb.StudsOffset = Vector3.new(0, 1.5, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = espParent

                    local lbl = Instance.new("TextLabel")
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundColor3 = Palette.BgVoid
                    lbl.BackgroundTransparency = 0.35
                    lbl.Text = desc.Name .. distText
                    lbl.TextColor3 = Color3.fromRGB(250, 204, 21)
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 10
                    lbl.Parent = bb
                    Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)

                    Runtime.ItemEspObjects[desc] = { Highlight = hl, Billboard = bb }
                end
            end
        end
    end
end

local function scan_world_summary()
    local playerCount = #Players:GetPlayers()
    local bp = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    local toolCount = bp and #bp:GetChildren() or 0
    local char = get_character(LocalPlayer)
    if char then
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Tool") then
                toolCount += 1
            end
        end
    end

    local worldItems = 0
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if is_world_item_candidate(desc) then
            worldItems += 1
        end
    end

    return { players = playerCount, items = worldItems, tools = toolCount }
end

local function teleport_to_nearest_player()
    local myRoot = get_root(LocalPlayer)
    if not myRoot then
        push_notification("Телепорт", "Персонаж не найден.", Palette.Danger)
        return
    end

    local closestPlr, closestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and player_matches_filter(plr) then
            local r = get_root(plr)
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if d < closestDist then
                    closestDist = d
                    closestPlr = plr
                end
            end
        end
    end

    if not closestPlr then
        push_notification("Телепорт", "Подходящие игроки не найдены.", Palette.Danger)
        return
    end

    local targetRoot = get_root(closestPlr)
    if targetRoot then
        pcall(function()
            myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3.5)
        end)
        push_notification("Телепорт", string.format("К %s (%.0fm)", closestPlr.DisplayName, closestDist))
    end
end

local function equip_first_backpack_tool()
    local bp = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    local hum = get_humanoid(LocalPlayer)
    if not bp or not hum then
        push_notification("Вещи", "Backpack или Humanoid не найдены.", Palette.Danger)
        return
    end
    local tool = bp:FindFirstChildOfClass("Tool")
    if not tool then
        push_notification("Вещи", "В рюкзаке нет Tool.", Palette.Danger)
        return
    end
    pcall(function()
        hum:EquipTool(tool)
    end)
    push_notification("Вещи", "Экипировано: " .. tool.Name)
end

local function start_runtime_loops()
    for _, c in ipairs(Runtime.Connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Runtime.Connections)

    table.insert(Runtime.Connections, RunService.Stepped:Connect(function()
        if Settings.NoClip then
            local char = get_character(LocalPlayer)
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end
        end
        apply_character_stats()
    end))

    table.insert(Runtime.Connections, UserInputService.JumpRequest:Connect(function()
        if Settings.InfiniteJump then
            local hum = get_humanoid(LocalPlayer)
            if hum then
                pcall(function()
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end)
            end
        end
    end))

    local lastEspTick = 0
    table.insert(Runtime.Connections, RunService.Heartbeat:Connect(function()
        local now = os.clock()
        if now - lastEspTick >= 0.45 then
            lastEspTick = now
            if Settings.PlayerEsp then update_player_esp() end
            if Settings.ItemEsp then update_item_esp() end
        end
    end))

    table.insert(Runtime.Connections, Players.PlayerRemoving:Connect(function(plr)
        clear_player_esp_for(plr)
    end))
end
local function resolve_gui_parent()
    if LocalPlayer then
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            return pg, "PlayerGui"
        end
        local okWait, pgWait = pcall(function()
            return LocalPlayer:WaitForChild("PlayerGui", 5)
        end)
        if okWait and pgWait then
            return pgWait, "PlayerGui"
        end
    end
    return game:GetService("CoreGui"), "CoreGui"
end

local function make_draggable(dragHandle, targetFrame)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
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

local function create_card(parent, height)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, height or 46)
    card.BackgroundColor3 = Palette.BgCard
    card.BackgroundTransparency = 0.05
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Palette.StrokeSubtle
    stroke.Thickness = 1
    stroke.Parent = card

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 33, 46)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 21, 30)),
    })
    grad.Rotation = 90
    grad.Parent = card

    return card
end

local function add_toggle_switch(parent, labelText, initialVal, onChanged)
    local card = create_card(parent, 46)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -76, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Palette.TextPrimary
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 50, 0, 26)
    pill.Position = UDim2.new(1, -62, 0.5, -13)
    pill.BackgroundColor3 = initialVal and get_accent() or Color3.fromRGB(48, 55, 74)
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.BorderSizePixel = 0
    pill.Parent = card
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 20, 0, 20)
    knob.Position = initialVal and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local state = initialVal
    pill.MouseButton1Click:Connect(function()
        state = not state
        tween_obj(pill, { BackgroundColor3 = state and get_accent() or Color3.fromRGB(48, 55, 74) }, 0.16)
        tween_obj(knob, { Position = state and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10) }, 0.16)
        if onChanged then onChanged(state) end
    end)

    return card
end

local function add_checkbox(parent, labelText, initialVal, onChanged)
    local card = create_card(parent, 44)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -64, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Palette.TextPrimary
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local box = Instance.new("TextButton")
    box.Size = UDim2.new(0, 24, 0, 24)
    box.Position = UDim2.new(1, -38, 0.5, -12)
    box.BackgroundColor3 = initialVal and get_accent() or Palette.BgPanel
    box.Text = initialVal and "✓" or ""
    box.TextColor3 = Palette.BgVoid
    box.Font = Enum.Font.GothamBold
    box.TextSize = 14
    box.BorderSizePixel = 0
    box.Parent = card
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

    local stroke = Instance.new("UIStroke")
    stroke.Color = get_accent()
    stroke.Thickness = 1
    stroke.Parent = box

    local checked = initialVal
    box.MouseButton1Click:Connect(function()
        checked = not checked
        box.Text = checked and "✓" or ""
        tween_obj(box, { BackgroundColor3 = checked and get_accent() or Palette.BgPanel }, 0.14)
        if onChanged then onChanged(checked) end
    end)

    return card
end

local function add_slider(parent, labelText, minVal, maxVal, initialVal, onChanged)
    local card = create_card(parent, 56)

    local topLbl = Instance.new("TextLabel")
    topLbl.Size = UDim2.new(1, -28, 0, 20)
    topLbl.Position = UDim2.new(0, 14, 0, 6)
    topLbl.BackgroundTransparency = 1
    topLbl.Text = string.format("%s: %s", labelText, tostring(initialVal))
    topLbl.TextColor3 = Palette.TextPrimary
    topLbl.Font = Enum.Font.GothamMedium
    topLbl.TextSize = 12
    topLbl.TextXAlignment = Enum.TextXAlignment.Left
    topLbl.Parent = card

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -28, 0, 8)
    track.Position = UDim2.new(0, 14, 0, 34)
    track.BackgroundColor3 = Palette.BgVoid
    track.BorderSizePixel = 0
    track.Parent = card
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local pct = math.clamp((initialVal - minVal) / math.max(1e-5, (maxVal - minVal)), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = get_accent()
    fill.BorderSizePixel = 0
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local draggingSlider = false
    local function apply_from_x(inputX)
        local rel = math.clamp((inputX - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        local val = math.floor((minVal + (maxVal - minVal) * rel) + 0.5)
        local norm = (val - minVal) / math.max(1e-5, (maxVal - minVal))
        tween_obj(fill, { Size = UDim2.new(norm, 0, 1, 0) }, 0.06)
        topLbl.Text = string.format("%s: %s", labelText, tostring(val))
        if onChanged then onChanged(val) end
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            apply_from_x(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            apply_from_x(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = false
        end
    end)

    return card
end

local function add_action_button(parent, btnText, colorOverride, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 42)
    btn.BackgroundColor3 = colorOverride or get_accent()
    btn.Text = btnText
    btn.TextColor3 = Palette.BgVoid
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

    btn.MouseButton1Click:Connect(function()
        tween_obj(btn, { BackgroundTransparency = 0.25 }, 0.08)
        task.delay(0.08, function()
            tween_obj(btn, { BackgroundTransparency = 0 }, 0.12)
        end)
        if onClick then onClick() end
    end)

    return btn
end

local function add_dropdown(parent, labelText, options, initialOption, onSelect)
    local card = create_card(parent, 46)
    local currentIdx = 1
    for i, opt in ipairs(options) do
        if opt == initialOption then currentIdx = i break end
    end

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.48, -14, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Palette.TextPrimary
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local cycleBtn = Instance.new("TextButton")
    cycleBtn.Size = UDim2.new(0.48, 0, 0, 30)
    cycleBtn.Position = UDim2.new(0.5, 0, 0.5, -15)
    cycleBtn.BackgroundColor3 = Palette.BgPanel
    cycleBtn.Text = tostring(options[currentIdx]) .. "  ▾"
    cycleBtn.TextColor3 = get_accent()
    cycleBtn.Font = Enum.Font.GothamBold
    cycleBtn.TextSize = 11
    cycleBtn.BorderSizePixel = 0
    cycleBtn.Parent = card
    Instance.new("UICorner", cycleBtn).CornerRadius = UDim.new(0, 7)

    local st = Instance.new("UIStroke")
    st.Color = Palette.StrokeSubtle
    st.Thickness = 1
    st.Parent = cycleBtn

    cycleBtn.MouseButton1Click:Connect(function()
        currentIdx = (currentIdx % #options) + 1
        local chosen = options[currentIdx]
        cycleBtn.Text = tostring(chosen) .. "  ▾"
        if onSelect then onSelect(chosen) end
    end)

    return card
end

local function add_search_bar(parent, placeholderText, initialText, onChanged)
    local card = create_card(parent, 44)

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -24, 1, -10)
    box.Position = UDim2.new(0, 12, 0, 5)
    box.BackgroundTransparency = 1
    box.ClearTextOnFocus = false
    box.Text = initialText or ""
    box.PlaceholderText = placeholderText
    box.PlaceholderColor3 = Palette.TextSecondary
    box.TextColor3 = Palette.TextPrimary
    box.Font = Enum.Font.Gotham
    box.TextSize = 12
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.Parent = card

    box:GetPropertyChangedSignal("Text"):Connect(function()
        if onChanged then onChanged(box.Text) end
    end)

    return card
end
local function build_ui()
    local parent, parentName = resolve_gui_parent()
    if not parent then
        warn("[AAA_MOD] Не удалось найти родительский контейнер GUI")
        return
    end

    local old = parent:FindFirstChild("UltimatePremiumModMenu_v2")
    if old then old:Destroy() end

    load_settings()
    start_runtime_loops()

    local gui = Instance.new("ScreenGui")
    gui.Name = "UltimatePremiumModMenu_v2"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 2147483647
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent
    Runtime.RootGui = gui

    local notifHolder = Instance.new("Frame")
    notifHolder.Name = "Notifications"
    notifHolder.Size = UDim2.new(0, 250, 0, 210)
    notifHolder.Position = UDim2.new(1, -262, 0, 14)
    notifHolder.BackgroundTransparency = 1
    notifHolder.Parent = gui
    Runtime.NotifyContainer = notifHolder

    local nLayout = Instance.new("UIListLayout")
    nLayout.Padding = UDim.new(0, 8)
    nLayout.SortOrder = Enum.SortOrder.LayoutOrder
    nLayout.Parent = notifHolder

    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainWindow"
    mainFrame.Size = UDim2.new(0, 520, 0, 330)
    mainFrame.Position = UDim2.new(0.5, -260, 0.5, -165)
    mainFrame.BackgroundColor3 = Palette.BgPanel
    mainFrame.BackgroundTransparency = 0.02
    mainFrame.BorderSizePixel = 0
    mainFrame.ClipsDescendants = true
    mainFrame.Visible = true
    mainFrame.Parent = gui
    Runtime.MainFrame = mainFrame
    Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

    local scaleConstraint = Instance.new("UIScale")
    scaleConstraint.Name = "MobileScale"
    scaleConstraint.Scale = Settings.CompactMobileScale and 0.9 or 1.0
    scaleConstraint.Parent = mainFrame

    local mainStroke = Instance.new("UIStroke")
    mainStroke.Color = get_accent()
    mainStroke.Thickness = 1.5
    mainStroke.Parent = mainFrame

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 44)
    header.BackgroundColor3 = Palette.BgVoid
    header.BorderSizePixel = 0
    header.Parent = mainFrame

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -110, 1, 0)
    titleLbl.Position = UDim2.new(0, 16, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "AAA MOD MENU v2  •  PEOPLE & ITEMS"
    titleLbl.TextColor3 = Palette.TextPrimary
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Parent = header

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 32, 0, 28)
    minBtn.Position = UDim2.new(1, -74, 0.5, -14)
    minBtn.BackgroundColor3 = Palette.BgCard
    minBtn.Text = "—"
    minBtn.TextColor3 = Palette.TextPrimary
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.BorderSizePixel = 0
    minBtn.Parent = header
    Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 32, 0, 28)
    closeBtn.Position = UDim2.new(1, -38, 0.5, -14)
    closeBtn.BackgroundColor3 = Color3.fromRGB(165, 42, 42)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 13
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = header
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

    make_draggable(header, mainFrame)

    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 128, 1, -44)
    sidebar.Position = UDim2.new(0, 0, 0, 44)
    sidebar.BackgroundColor3 = Palette.BgVoid
    sidebar.BackgroundTransparency = 0.2
    sidebar.BorderSizePixel = 0
    sidebar.Parent = mainFrame

    local sideList = Instance.new("UIListLayout")
    sideList.Padding = UDim.new(0, 6)
    sideList.Parent = sidebar

    local sidePad = Instance.new("UIPadding")
    sidePad.PaddingTop = UDim.new(0, 10)
    sidePad.PaddingLeft = UDim.new(0, 8)
    sidePad.PaddingRight = UDim.new(0, 8)
    sidePad.Parent = sidebar

    local contentArea = Instance.new("Frame")
    contentArea.Size = UDim2.new(1, -128, 1, -44)
    contentArea.Position = UDim2.new(0, 128, 0, 44)
    contentArea.BackgroundTransparency = 1
    contentArea.Parent = mainFrame

    local pages = {}
    local tabButtons = {}

    local function make_page(name)
        local sf = Instance.new("ScrollingFrame")
        sf.Name = "Page_" .. name
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.BackgroundTransparency = 1
        sf.ScrollBarThickness = 4
        sf.ScrollBarImageColor3 = get_accent()
        sf.CanvasSize = UDim2.new(0, 0, 0, 0)
        sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
        sf.Visible = (name == Runtime.ActiveTab)
        sf.Parent = contentArea

        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 8)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Parent = sf

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 10)
        pad.PaddingBottom = UDim.new(0, 12)
        pad.PaddingLeft = UDim.new(0, 12)
        pad.PaddingRight = UDim.new(0, 12)
        pad.Parent = sf

        pages[name] = sf
        return sf
    end

    local function switch_tab(name)
        Runtime.ActiveTab = name
        for pName, page in pairs(pages) do
            page.Visible = (pName == name)
            if page.Visible then
                page.Position = UDim2.new(0.03, 0, 0, 0)
                tween_obj(page, { Position = UDim2.new(0, 0, 0, 0) }, 0.16)
            end
        end
        for tName, btn in pairs(tabButtons) do
            local active = (tName == name)
            tween_obj(btn, {
                BackgroundColor3 = active and get_accent() or Palette.BgCard,
                TextColor3 = active and Palette.BgVoid or Palette.TextPrimary,
            }, 0.14)
        end
    end

    local tabNames = { "HOME", "PLAYER", "VISUALS", "SETTINGS", "ABOUT" }
    for _, tName in ipairs(tabNames) do
        make_page(tName)
        local tBtn = Instance.new("TextButton")
        tBtn.Size = UDim2.new(1, 0, 0, 36)
        tBtn.BackgroundColor3 = (tName == Runtime.ActiveTab) and get_accent() or Palette.BgCard
        tBtn.Text = tName
        tBtn.TextColor3 = (tName == Runtime.ActiveTab) and Palette.BgVoid or Palette.TextPrimary
        tBtn.Font = Enum.Font.GothamBold
        tBtn.TextSize = 11
        tBtn.BorderSizePixel = 0
        tBtn.Parent = sidebar
        Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 8)
        tBtn.MouseButton1Click:Connect(function()
            switch_tab(tName)
        end)
        tabButtons[tName] = tBtn
    end

    -- 1. HOME
    do
        local p = pages.HOME
        local infoCard = create_card(p, 74)
        local hTitle = Instance.new("TextLabel")
        hTitle.Size = UDim2.new(1, -24, 0, 22)
        hTitle.Position = UDim2.new(0, 12, 0, 8)
        hTitle.BackgroundTransparency = 1
        hTitle.Text = "GUI ЗАГРУЖЕН В: " .. tostring(parentName)
        hTitle.TextColor3 = get_accent()
        hTitle.Font = Enum.Font.GothamBold
        hTitle.TextSize = 12
        hTitle.TextXAlignment = Enum.TextXAlignment.Left
        hTitle.Parent = infoCard

        local sumLbl = Instance.new("TextLabel")
        sumLbl.Size = UDim2.new(1, -24, 0, 34)
        sumLbl.Position = UDim2.new(0, 12, 0, 30)
        sumLbl.BackgroundTransparency = 1
        sumLbl.Text = "Нажми «Сканировать мир» для подсчёта игроков и вещей."
        sumLbl.TextColor3 = Palette.TextSecondary
        sumLbl.Font = Enum.Font.Gotham
        sumLbl.TextSize = 11
        sumLbl.TextWrapped = true
        sumLbl.TextXAlignment = Enum.TextXAlignment.Left
        sumLbl.Parent = infoCard

        add_action_button(p, "СКАНИРОВАТЬ ИГРОКОВ И ВЕЩИ", nil, function()
            local s = scan_world_summary()
            sumLbl.Text = string.format("Людей: %d  |  Вещей в мире: %d  |  У тебя тулзов: %d", s.players, s.items, s.tools)
            push_notification("Сканер готов", string.format("Людей: %d, вещей: %d", s.players, s.items))
        end)

        add_action_button(p, "ТЕЛЕПОРТ К БЛИЖАЙШЕМУ ИГРОКУ", Color3.fromRGB(34, 197, 94), function()
            teleport_to_nearest_player()
        end)
    end

    -- 2. PLAYER
    do
        local p = pages.PLAYER
        add_toggle_switch(p, "WalkSpeed Override", Settings.WalkSpeedEnabled, function(v)
            Settings.WalkSpeedEnabled = v
            apply_character_stats()
        end)
        add_slider(p, "WalkSpeed", 16, 100, Settings.WalkSpeed, function(val)
            Settings.WalkSpeed = val
            apply_character_stats()
        end)
        add_toggle_switch(p, "JumpPower Override", Settings.JumpPowerEnabled, function(v)
            Settings.JumpPowerEnabled = v
            apply_character_stats()
        end)
        add_slider(p, "JumpPower", 35, 160, Settings.JumpPower, function(val)
            Settings.JumpPower = val
            apply_character_stats()
        end)
        add_toggle_switch(p, "NoClip", Settings.NoClip, function(v)
            Settings.NoClip = v
            push_notification("NoClip", v and "Включён" or "Выключен")
        end)
        add_toggle_switch(p, "Infinite Jump", Settings.InfiniteJump, function(v)
            Settings.InfiniteJump = v
        end)
        add_dropdown(p, "Фильтр людей", { "All Players", "Others Only", "Characters w/ Tools" }, Settings.TargetFilter, function(opt)
            Settings.TargetFilter = opt
            update_player_esp()
        end)
        add_search_bar(p, "Поиск игрока по имени...", Settings.TargetSearch, function(txt)
            Settings.TargetSearch = txt
            update_player_esp()
        end)
        add_action_button(p, "ЭКИПИРОВАТЬ ПРЕДМЕТ ИЗ РЮКЗАКА", nil, function()
            equip_first_backpack_tool()
        end)
    end

    -- 3. VISUALS
    do
        local p = pages.VISUALS
        add_toggle_switch(p, "Player ESP (люди)", Settings.PlayerEsp, function(v)
            Settings.PlayerEsp = v
            update_player_esp()
        end)
        add_checkbox(p, "Показывать имена игроков", Settings.ShowPlayerNames, function(v)
            Settings.ShowPlayerNames = v
            update_player_esp()
        end)
        add_checkbox(p, "Показывать дистанцию (м)", Settings.ShowPlayerDistance, function(v)
            Settings.ShowPlayerDistance = v
            update_player_esp()
        end)
        add_dropdown(p, "Цвет ESP людей", { "Cyan", "Emerald", "Amber", "Crimson" }, Settings.PlayerHighlightColor, function(opt)
            Settings.PlayerHighlightColor = opt
            update_player_esp()
        end)
        add_toggle_switch(p, "Item ESP (вещи / Tool)", Settings.ItemEsp, function(v)
            Settings.ItemEsp = v
            update_item_esp()
        end)
        add_checkbox(p, "Игнорировать свои вещи", Settings.HighlightEquippedOnly, function(v)
            Settings.HighlightEquippedOnly = v
            update_item_esp()
        end)
        add_search_bar(p, "Фильтр вещей по названию...", Settings.ItemSearch, function(txt)
            Settings.ItemSearch = txt
            update_item_esp()
        end)
    end

    -- 4. SETTINGS
    do
        local p = pages.SETTINGS
        add_dropdown(p, "Акцентная тема", { "Cyan", "Violet", "Emerald" }, Settings.AccentTheme, function(opt)
            Settings.AccentTheme = opt
            mainStroke.Color = get_accent()
            switch_tab(Runtime.ActiveTab)
            push_notification("Тема", "Акцент: " .. opt)
        end)
        add_slider(p, "Длительность анимаций (мс)", 80, 450, math.floor(Settings.AnimSpeed * 1000), function(ms)
            Settings.AnimSpeed = ms / 1000
        end)
        add_toggle_switch(p, "Компактный масштаб Android", Settings.CompactMobileScale, function(v)
            Settings.CompactMobileScale = v
            scaleConstraint.Scale = v and 0.9 or 1.0
        end)
        add_toggle_switch(p, "Уведомления", Settings.ShowNotifications, function(v)
            Settings.ShowNotifications = v
        end)
        add_action_button(p, "СОХРАНИТЬ НАСТРОЙКИ", Color3.fromRGB(34, 197, 94), function()
            local _, msg = save_settings()
            push_notification("Сохранение", msg)
        end)
        add_action_button(p, "СБРОСИТЬ НАСТРОЙКИ", Color3.fromRGB(239, 68, 68), function()
            Settings = clone_table(DefaultSettings)
            scaleConstraint.Scale = Settings.CompactMobileScale and 0.9 or 1.0
            mainStroke.Color = get_accent()
            update_player_esp()
            update_item_esp()
            switch_tab(Runtime.ActiveTab)
            push_notification("Сброс", "Значения по умолчанию восстановлены.", Palette.Danger)
        end)
    end

    -- 5. ABOUT
    do
        local p = pages.ABOUT
        local aboutCard = create_card(p, 112)
        local aTitle = Instance.new("TextLabel")
        aTitle.Size = UDim2.new(1, -24, 0, 22)
        aTitle.Position = UDim2.new(0, 12, 0, 10)
        aTitle.BackgroundTransparency = 1
        aTitle.Text = "PREMIUM AAA UI v2"
        aTitle.TextColor3 = get_accent()
        aTitle.Font = Enum.Font.GothamBold
        aTitle.TextSize = 12
        aTitle.TextXAlignment = Enum.TextXAlignment.Left
        aTitle.Parent = aboutCard

        local aBody = Instance.new("TextLabel")
        aBody.Size = UDim2.new(1, -24, 0, 72)
        aBody.Position = UDim2.new(0, 12, 0, 34)
        aBody.BackgroundTransparency = 1
        aBody.Text = "Клиентский модуль для работы с игроками и предметами в Roblox.\nОкно монтируется в PlayerGui (или CoreGui при недоступности PlayerGui)."
        aBody.TextColor3 = Palette.TextSecondary
        aBody.Font = Enum.Font.Gotham
        aBody.TextSize = 11
        aBody.TextWrapped = true
        aBody.TextXAlignment = Enum.TextXAlignment.Left
        aBody.Parent = aboutCard
    end

    minBtn.MouseButton1Click:Connect(function()
        Runtime.IsMinimized = not Runtime.IsMinimized
        local targetSize = Runtime.IsMinimized and UDim2.new(0, 520, 0, 44) or UDim2.new(0, 520, 0, 330)
        tween_obj(mainFrame, { Size = targetSize }, 0.2)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        clear_all_player_esp()
        clear_all_item_esp()
        for _, c in ipairs(Runtime.Connections) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(Runtime.Connections)
        pcall(function() gui:Destroy() end)
    end)

    print("[AAA_MOD] UI смонтирован успешно в " .. tostring(parentName))
end

build_ui()
