local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local Theme = {
    BgMain = Color3.fromRGB(11, 14, 20),
    BgSidebar = Color3.fromRGB(15, 19, 27),
    BgTopbar = Color3.fromRGB(9, 11, 16),
    BgCard = Color3.fromRGB(19, 24, 34),
    BgCardHover = Color3.fromRGB(24, 30, 42),
    Border = Color3.fromRGB(34, 43, 58),
    Accent = Color3.fromRGB(245, 158, 11),
    AccentSoft = Color3.fromRGB(66, 46, 14),
    TextPrimary = Color3.fromRGB(242, 246, 252),
    TextMuted = Color3.fromRGB(145, 156, 176),
    Success = Color3.fromRGB(34, 197, 94),
    Danger = Color3.fromRGB(239, 68, 68),
}

local ColorPresets = {
    { name = "Green", color = Color3.fromRGB(34, 197, 94) },
    { name = "Red", color = Color3.fromRGB(239, 68, 68) },
    { name = "Cyan", color = Color3.fromRGB(6, 182, 212) },
    { name = "Amber", color = Color3.fromRGB(245, 158, 11) },
    { name = "Purple", color = Color3.fromRGB(168, 85, 247) },
    { name = "White", color = Color3.fromRGB(248, 250, 252) },
}

local EspState = {
    BoxEnabled = false,
    TracersEnabled = false,
    SkeletonEnabled = false,
    HeadDotEnabled = false,
    OffscreenEnabled = false,
    AimBotEnabled = false,
    FovCircleEnabled = false,
    FovRadius = 110,
    AimColor = Color3.fromRGB(245, 158, 11),
    AimSettingsOpen = false,
    BoxColor = Color3.fromRGB(34, 197, 94),
    EnemyOnly = true,
    SettingsOpen = false,
    RenderConn = nil,
    BoxDrawings = {},
    TracerDrawings = {},
    SkeletonDrawings = {},
    HeadDotDrawings = {},
    OffscreenDrawings = {},
    FovOutlineDrawing = nil,
    FovCircleDrawing = nil,
    FallbackBoxes = {},
    SmoothedBoxes = {},
}

local MenuState = {
    ActiveTab = "ESP",
    Minimized = false,
    Gui = nil,
}

local function copy_to_clipboard(text)
    if type(text) ~= "string" then return false end
    local ok = false
    if type(setclipboard) == "function" then
        ok = pcall(setclipboard, text)
    end
    if not ok and type(toclipboard) == "function" then
        ok = pcall(toclipboard, text)
    end
    return ok and true or false
end

local function clear_box_visuals()
    for _, pack in pairs(EspState.BoxDrawings) do
        if pack.box then pcall(function() pack.box:Remove() end) end
        if pack.outline then pcall(function() pack.outline:Remove() end) end
    end
    EspState.BoxDrawings = {}

    for _, fb in pairs(EspState.FallbackBoxes) do
        if fb.gui then pcall(function() fb.gui:Destroy() end) end
    end
    EspState.FallbackBoxes = {}
    EspState.SmoothedBoxes = {}
end

local function clear_tracer_visuals()
    for _, tPack in pairs(EspState.TracerDrawings) do
        if tPack.line then pcall(function() tPack.line:Remove() end) end
        if tPack.outline then pcall(function() tPack.outline:Remove() end) end
    end
    EspState.TracerDrawings = {}
end

local function clear_skeleton_visuals()
    for _, sList in pairs(EspState.SkeletonDrawings) do
        for _, seg in ipairs(sList) do
            if seg.line then pcall(function() seg.line:Remove() end) end
            if seg.outline then pcall(function() seg.outline:Remove() end) end
        end
    end
    EspState.SkeletonDrawings = {}
end

local function hide_skeleton_visuals()
    for _, sList in pairs(EspState.SkeletonDrawings) do
        for _, seg in ipairs(sList) do
            if seg.line then seg.line.Visible = false end
            if seg.outline then seg.outline.Visible = false end
        end
    end
end

local function get_or_create_skeleton_segments(key, count)
    local sList = EspState.SkeletonDrawings[key]
    if sList and #sList == count then
        return sList
    end
    if sList then
        for _, seg in ipairs(sList) do
            if seg.line then pcall(function() seg.line:Remove() end) end
            if seg.outline then pcall(function() seg.outline:Remove() end) end
        end
    end
    sList = {}
    for i = 1, count do
        local outline = Drawing.new("Line")
        outline.Thickness = 3
        outline.Color = Color3.fromRGB(0, 0, 0)
        outline.Transparency = 0.75
        outline.Visible = false

        local line = Drawing.new("Line")
        line.Thickness = 1.5
        line.Color = EspState.BoxColor
        line.Transparency = 1
        line.Visible = false

        sList[i] = { line = line, outline = outline }
    end
    EspState.SkeletonDrawings[key] = sList
    return sList
end

local function get_skeleton_bones(model, centerWorld, head)
    local bones = {}
    local function add_bone(pA, pB)
        if typeof(pA) == "Vector3" and typeof(pB) == "Vector3" then
            table.insert(bones, { pA, pB })
        end
    end

    if model and model.Parent then
        local hPart = head or model:FindFirstChild("Head")
        local uTorso = model:FindFirstChild("UpperTorso")
        local lTorso = model:FindFirstChild("LowerTorso")
        local torso = model:FindFirstChild("Torso")
        local root = model:FindFirstChild("HumanoidRootPart")

        if hPart and uTorso and lTorso then
            local pHead = hPart:IsA("BasePart") and hPart.Position or (centerWorld + Vector3.new(0, 2.0, 0))
            local pNeck = uTorso:IsA("BasePart") and (uTorso.Position + Vector3.new(0, uTorso.Size.Y * 0.45, 0)) or (centerWorld + Vector3.new(0, 1.35, 0))
            local pPelvis = lTorso:IsA("BasePart") and lTorso.Position or centerWorld
            add_bone(pHead, pNeck)
            add_bone(pNeck, pPelvis)

            local pairsR6 = {
                { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
                { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
                { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
                { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
            }
            for _, pr in ipairs(pairsR6) do
                local a = model:FindFirstChild(pr[1])
                local b = model:FindFirstChild(pr[2])
                if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                    add_bone(a.Position, b.Position)
                end
            end
            if #bones >= 2 then return bones end
        end

        if torso and torso:IsA("BasePart") then
            local pHead = (hPart and hPart:IsA("BasePart")) and hPart.Position or (torso.Position + Vector3.new(0, 1.5, 0))
            local pTop = torso.Position + Vector3.new(0, torso.Size.Y * 0.45, 0)
            local pBot = torso.Position - Vector3.new(0, torso.Size.Y * 0.45, 0)
            add_bone(pHead, pTop)
            add_bone(pTop, pBot)

            local la = model:FindFirstChild("Left Arm")
            local ra = model:FindFirstChild("Right Arm")
            local ll = model:FindFirstChild("Left Leg")
            local rl = model:FindFirstChild("Right Leg")
            if la and la:IsA("BasePart") then add_bone(pTop + Vector3.new(-torso.Size.X * 0.5, 0, 0), la.Position - Vector3.new(0, la.Size.Y * 0.35, 0)) end
            if ra and ra:IsA("BasePart") then add_bone(pTop + Vector3.new(torso.Size.X * 0.5, 0, 0), ra.Position - Vector3.new(0, ra.Size.Y * 0.35, 0)) end
            if ll and ll:IsA("BasePart") then add_bone(pBot + Vector3.new(-torso.Size.X * 0.25, 0, 0), ll.Position - Vector3.new(0, ll.Size.Y * 0.45, 0)) end
            if rl and rl:IsA("BasePart") then add_bone(pBot + Vector3.new(torso.Size.X * 0.25, 0, 0), rl.Position - Vector3.new(0, rl.Size.Y * 0.45, 0)) end
            return bones
        end

        if root and root:IsA("BasePart") then
            local pHead = (hPart and hPart:IsA("BasePart")) and hPart.Position or (root.Position + Vector3.new(0, 2.0, 0))
            local pHip = root.Position - Vector3.new(0, 0.8, 0)
            local pFootL = root.Position + Vector3.new(-0.6, -2.7, 0)
            local pFootR = root.Position + Vector3.new(0.6, -2.7, 0)
            add_bone(pHead, root.Position + Vector3.new(0, 1.1, 0))
            add_bone(root.Position + Vector3.new(0, 1.1, 0), pHip)
            add_bone(pHip, pFootL)
            add_bone(pHip, pFootR)
            return bones
        end
    end

    if centerWorld then
        local pHead = centerWorld + Vector3.new(0, 2.0, 0)
        local pHip = centerWorld - Vector3.new(0, 0.7, 0)
        add_bone(pHead, centerWorld + Vector3.new(0, 1.1, 0))
        add_bone(centerWorld + Vector3.new(0, 1.1, 0), pHip)
        add_bone(pHip, centerWorld + Vector3.new(-0.55, -2.7, 0))
        add_bone(pHip, centerWorld + Vector3.new(0.55, -2.7, 0))
    end
    return bones
end

local function clear_headdot_visuals()
    for _, hPack in pairs(EspState.HeadDotDrawings) do
        if hPack.circle then pcall(function() hPack.circle:Remove() end) end
        if hPack.outline then pcall(function() hPack.outline:Remove() end) end
    end
    EspState.HeadDotDrawings = {}
end

local function hide_headdot_visuals()
    for _, hPack in pairs(EspState.HeadDotDrawings) do
        if hPack.circle then hPack.circle.Visible = false end
        if hPack.outline then hPack.outline.Visible = false end
    end
end

local function get_or_create_headdot_drawing(key)
    local hPack = EspState.HeadDotDrawings[key]
    if hPack then return hPack end

    local outline = Drawing.new("Circle")
    outline.Filled = false
    outline.NumSides = 20
    outline.Thickness = 3
    outline.Color = Color3.fromRGB(0, 0, 0)
    outline.Transparency = 0.8
    outline.Visible = false

    local circle = Drawing.new("Circle")
    circle.Filled = true
    circle.NumSides = 20
    circle.Thickness = 1.5
    circle.Color = EspState.BoxColor
    circle.Transparency = 0.9
    circle.Visible = false

    hPack = { circle = circle, outline = outline }
    EspState.HeadDotDrawings[key] = hPack
    return hPack
end

local function clear_offscreen_visuals()
    for _, oPack in pairs(EspState.OffscreenDrawings) do
        if oPack.tri then pcall(function() oPack.tri:Remove() end) end
        if oPack.outline then pcall(function() oPack.outline:Remove() end) end
    end
    EspState.OffscreenDrawings = {}
end

local function hide_offscreen_visuals()
    for _, oPack in pairs(EspState.OffscreenDrawings) do
        if oPack.tri then oPack.tri.Visible = false end
        if oPack.outline then oPack.outline.Visible = false end
    end
end

local function get_or_create_offscreen_drawing(key)
    local oPack = EspState.OffscreenDrawings[key]
    if oPack then return oPack end

    local outline = Drawing.new("Triangle")
    outline.Filled = false
    outline.Thickness = 3
    outline.Color = Color3.fromRGB(0, 0, 0)
    outline.Transparency = 0.8
    outline.Visible = false

    local tri = Drawing.new("Triangle")
    tri.Filled = true
    tri.Thickness = 1.5
    tri.Color = EspState.BoxColor
    tri.Transparency = 0.92
    tri.Visible = false

    oPack = { tri = tri, outline = outline }
    EspState.OffscreenDrawings[key] = oPack
    return oPack
end

local HAS_DRAWING = (type(Drawing) == "table" or type(Drawing) == "function") and type(Drawing.new) == "function"

local function normalize_team_value(val)
    if val == nil then return nil end
    if typeof(val) == "BrickColor" then
        return string.lower(val.Name)
    end
    if typeof(val) == "Team" then
        return string.lower(val.Name)
    end
    return string.lower(tostring(val))
end
local function get_player_team(plr)
    if not plr then return nil end

    local attrKeys = { "Team", "TeamId", "Side", "Faction", "Squad" }
    for _, key in ipairs(attrKeys) do
        local a = plr:GetAttribute(key)
        if a ~= nil and tostring(a) ~= "" then
            return normalize_team_value(a)
        end
    end

    if plr.Team ~= nil then
        return normalize_team_value(plr.Team)
    end

    for _, key in ipairs(attrKeys) do
        local v = plr:FindFirstChild(key)
        if v and v:IsA("ValueBase") and v.Value ~= nil and tostring(v.Value) ~= "" then
            return normalize_team_value(v.Value)
        end
    end

    if plr.TeamColor ~= nil and not plr.Neutral then
        return normalize_team_value(plr.TeamColor)
    end

    return nil
end
local function is_enemy_player(plr)
    if not plr or plr == LocalPlayer then
        return false
    end
    if not EspState.EnemyOnly then
        return true
    end

    local myTeam = get_player_team(LocalPlayer)
    local plTeam = get_player_team(plr)

    if myTeam and plTeam then
        return myTeam ~= plTeam
    end

    return false
end
local function find_model_in_container(container, plr)
    if not container or not plr then return nil end
    local byName = container:FindFirstChild(plr.Name)
    if byName and byName:IsA("Model") then
        return byName
    end
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("Model") then
            if child.Name == plr.Name or child:GetAttribute("UserId") == plr.UserId or child:GetAttribute("PlayerName") == plr.Name then
                return child
            end
        end
    end
    return nil
end
local function get_character_model(plr)
    if not plr then return nil end

    local m1 = find_model_in_container(Workspace:FindFirstChild("Characters"), plr)
    if m1 then return m1 end

    local m2 = find_model_in_container(ReplicatedStorage:FindFirstChild("_PVS_CulledCharacters"), plr)
    if m2 then return m2 end

    local m3 = find_model_in_container(Workspace, plr)
    if m3 then return m3 end

    if plr.Character and plr.Character:IsA("Model") then
        return plr.Character
    end

    return nil
end
local function parse_vec3_attr(val)
    if typeof(val) == "Vector3" then
        return val
    end
    if typeof(val) == "CFrame" then
        return val.Position
    end
    if type(val) == "string" then
        local x, y, z = string.match(val, "^%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*$")
        if x and y and z then
            return Vector3.new(tonumber(x), tonumber(y), tonumber(z))
        end
    end
    return nil
end
local function estimate_pos_from_spawn_attr(plr)
    if not plr then return nil end
    local keys = { "PresentationSpawnPosition", "LastPosition", "Position", "SpawnPosition", "ServerPosition" }
    for _, k in ipairs(keys) do
        local v = parse_vec3_attr(plr:GetAttribute(k))
        if v then
            return v
        end
    end
    return nil
end
local function is_player_dead(plr, model)
    if plr then
        if plr:GetAttribute("Dead") == true or plr:GetAttribute("IsDead") == true then
            return true
        end
        local hpAttr = plr:GetAttribute("Health")
        if type(hpAttr) == "number" and hpAttr <= 0 then
            return true
        end
    end

    if model and model.Parent then
        if model:GetAttribute("Dead") == true or model:GetAttribute("IsDead") == true then
            return true
        end
        local mHp = model:GetAttribute("Health") or model:GetAttribute("HP")
        if type(mHp) == "number" and mHp <= 0 then
            return true
        end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            return true
        end
    end

    return false
end
local function get_model_parts_and_alive(plr, model)
    if not plr then
        return nil, nil, false, nil
    end

    if is_player_dead(plr, model) then
        return nil, nil, false, nil
    end

    if model and model.Parent then
        local root = model:FindFirstChild("HumanoidRootPart")
            or model:FindFirstChild("Torso")
            or model:FindFirstChild("UpperTorso")
            or model.PrimaryPart

        local head = model:FindFirstChild("Head")
        if head and not head:IsA("BasePart") then
            head = nil
        end

        if root and root:IsA("BasePart") then
            return root, head, true, nil
        end

        local okPiv, piv = pcall(function() return model:GetPivot() end)
        if okPiv and typeof(piv) == "CFrame" and piv.Position.Magnitude > 0.1 then
            return nil, head, true, piv.Position
        end
    end

    local spawnPos = estimate_pos_from_spawn_attr(plr)
    if spawnPos then
        return nil, nil, true, spawnPos
    end

    return nil, nil, false, nil
end
local function get_aim_target_position(model, centerWorld, head)
    if head and head:IsA("BasePart") then
        return head.Position
    end
    if model and model.Parent then
        local hPart = model:FindFirstChild("Head")
        if hPart and hPart:IsA("BasePart") then
            return hPart.Position
        end
    end
    if centerWorld then
        return centerWorld + Vector3.new(0, 1.65, 0)
    end
    return nil
end
local function clear_fov_visuals()
    if EspState.FovCircleDrawing then
        pcall(function() EspState.FovCircleDrawing:Remove() end)
        EspState.FovCircleDrawing = nil
    end
    if EspState.FovOutlineDrawing then
        pcall(function() EspState.FovOutlineDrawing:Remove() end)
        EspState.FovOutlineDrawing = nil
    end
end

local function hide_fov_visuals()
    if EspState.FovCircleDrawing then EspState.FovCircleDrawing.Visible = false end
    if EspState.FovOutlineDrawing then EspState.FovOutlineDrawing.Visible = false end
end

local function ensure_fov_drawings()
    if not HAS_DRAWING then return nil, nil end
    if not EspState.FovOutlineDrawing then
        local outC = Drawing.new("Circle")
        outC.Filled = false
        outC.NumSides = 64
        outC.Thickness = 3
        outC.Color = Color3.fromRGB(0, 0, 0)
        outC.Transparency = 0.7
        outC.Visible = false
        EspState.FovOutlineDrawing = outC
    end
    if not EspState.FovCircleDrawing then
        local inC = Drawing.new("Circle")
        inC.Filled = false
        inC.NumSides = 64
        inC.Thickness = 1.6
        inC.Color = EspState.AimColor
        inC.Transparency = 0.92
        inC.Visible = false
        EspState.FovCircleDrawing = inC
    end
    return EspState.FovOutlineDrawing, EspState.FovCircleDrawing
end


local function step_fov_circle(cam, vp)
    if not EspState.FovCircleEnabled or not HAS_DRAWING then
        hide_fov_visuals()
        return
    end
    local outC, inC = ensure_fov_drawings()
    if not outC or not inC then return end

    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local rad = math.clamp(EspState.FovRadius or 110, 24, 340)

    outC.Position = center
    outC.Radius = rad
    outC.Visible = true

    inC.Position = center
    inC.Radius = rad
    inC.Color = EspState.AimColor
    inC.Visible = true
end

local function step_aimbot(cam, vp)
    if not EspState.AimBotEnabled then return end
    local activeCam = Workspace.CurrentCamera or cam
    if not activeCam then return end

    local screenCenter = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local maxRadius = math.clamp(EspState.FovRadius or 110, 24, 340)
    local bestWorldPos = nil
    local bestDist2D = maxRadius

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and is_enemy_player(plr) then
            local model = get_character_model(plr)
            local root, head, alive, fallbackPos = get_model_parts_and_alive(plr, model)
            local centerWorld = root and root.Position or fallbackPos
            if alive and centerWorld then
                local aimPos = get_aim_target_position(model, centerWorld, head)
                if aimPos then
                    local sp = activeCam:WorldToViewportPoint(aimPos)
                    local inBounds = sp.Z > 0.1 and sp.X >= -20 and sp.X <= vp.X + 20 and sp.Y >= -20 and sp.Y <= vp.Y + 20
                    if inBounds then
                        local pt2D = Vector2.new(sp.X, sp.Y)
                        local d2D = (pt2D - screenCenter).Magnitude
                        if d2D <= bestDist2D then
                            bestDist2D = d2D
                            bestWorldPos = aimPos
                        end
                    end
                end
            end
        end
    end

    if bestWorldPos then
        local camPos = activeCam.CFrame.Position
        local desiredLook = (bestWorldPos - camPos)
        if desiredLook.Magnitude > 1e-4 then
            if activeCam.CameraType == Enum.CameraType.Fixed or activeCam.CameraType == Enum.CameraType.Scriptable then
                local targetCf = CFrame.lookAt(camPos, bestWorldPos)
                activeCam.CFrame = activeCam.CFrame:Lerp(targetCf, 0.45)
            else
                local currentLook = activeCam.CFrame.LookVector
                local targetLook = desiredLook.Unit
                local blendedLook = currentLook:Lerp(targetLook, 0.45)
                if blendedLook.Magnitude > 1e-4 then
                    activeCam.CFrame = CFrame.lookAt(camPos, camPos + blendedLook.Unit)
                end
            end
        end
    end
end

local function cleanup_esp_storage()
    if EspState.RenderConn then
        EspState.RenderConn:Disconnect()
        EspState.RenderConn = nil
    end
    clear_box_visuals()
    clear_tracer_visuals()
    clear_skeleton_visuals()
    clear_headdot_visuals()
    clear_offscreen_visuals()
    clear_fov_visuals()
end










local function get_origin_position(cam)
    local myModel = get_character_model(LocalPlayer)
    if myModel and myModel.Parent then
        local myRoot = myModel:FindFirstChild("HumanoidRootPart")
            or myModel:FindFirstChild("Torso")
            or myModel:FindFirstChild("UpperTorso")
            or myModel.PrimaryPart
        if myRoot and myRoot:IsA("BasePart") then
            return myRoot.Position
        end
    end
    return cam and cam.CFrame.Position or Vector3.zero
end

local function get_or_create_box_drawing(key)
    local pack = EspState.BoxDrawings[key]
    if pack then return pack end

    local outline = Drawing.new("Square")
    outline.Filled = false
    outline.Thickness = 3
    outline.Color = Color3.fromRGB(0, 0, 0)
    outline.Transparency = 0.85
    outline.Visible = false

    local box = Drawing.new("Square")
    box.Filled = false
    box.Thickness = 1.5
    box.Color = EspState.BoxColor
    box.Transparency = 1
    box.Visible = false

    pack = { box = box, outline = outline }
    EspState.BoxDrawings[key] = pack
    return pack
end

local function get_or_create_dist_drawing(key)
    local dPack = EspState.DistDrawings[key]
    if dPack then return dPack end

    local txt = Drawing.new("Text")
    txt.Text = ""
    txt.Size = 13
    txt.Center = true
    txt.Outline = true
    txt.OutlineColor = Color3.fromRGB(0, 0, 0)
    txt.Color = Color3.fromRGB(255, 255, 255)
    txt.Transparency = 1
    txt.Visible = false

    dPack = { text = txt }
    EspState.DistDrawings[key] = dPack
    return dPack
end

local function get_or_create_tracer_drawing(key)
    local tPack = EspState.TracerDrawings[key]
    if tPack then return tPack end

    local outline = Drawing.new("Line")
    outline.Thickness = 3
    outline.Color = Color3.fromRGB(0, 0, 0)
    outline.Transparency = 0.75
    outline.Visible = false

    local line = Drawing.new("Line")
    line.Thickness = 1.5
    line.Color = EspState.BoxColor
    line.Transparency = 1
    line.Visible = false

    tPack = { line = line, outline = outline }
    EspState.TracerDrawings[key] = tPack
    return tPack
end

local function update_fallback_box(key, root, show)
    local fb = EspState.FallbackBoxes[key]
    if not show or not root then
        if fb and fb.gui then
            fb.gui.Enabled = false
        end
        return
    end

    if not fb or not fb.gui or fb.gui.Parent ~= root then
        if fb and fb.gui then pcall(function() fb.gui:Destroy() end) end
        local bg = Instance.new("BillboardGui")
        bg.Name = "BS_BoxESP"
        bg.Adornee = root
        bg.Size = UDim2.new(4.2, 0, 5.6, 0)
        bg.StudsOffset = Vector3.new(0, -0.3, 0)
        bg.AlwaysOnTop = true
        bg.Parent = root

        local frame = Instance.new("Frame")
        frame.Name = "BoxFrame"
        frame.Size = UDim2.new(1, 0, 1, 0)
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.Parent = bg

        local outerStroke = Instance.new("UIStroke")
        outerStroke.Color = Color3.fromRGB(0, 0, 0)
        outerStroke.Thickness = 2.6
        outerStroke.Parent = frame

        local inner = Instance.new("Frame")
        inner.Size = UDim2.new(1, -2, 1, -2)
        inner.Position = UDim2.new(0, 1, 0, 1)
        inner.BackgroundTransparency = 1
        inner.BorderSizePixel = 0
        inner.Parent = frame

        local innerStroke = Instance.new("UIStroke")
        innerStroke.Color = EspState.BoxColor
        innerStroke.Thickness = 1.5
        innerStroke.Parent = inner

        fb = { gui = bg, stroke = innerStroke }
        EspState.FallbackBoxes[key] = fb
    end

    fb.stroke.Color = EspState.BoxColor
    fb.gui.Enabled = true
end

    if not dfb or not dfb.gui or dfb.gui.Parent ~= root then
        if dfb and dfb.gui then pcall(function() dfb.gui:Destroy() end) end
        local bg = Instance.new("BillboardGui")
        bg.Name = "BS_DistESP"
        bg.Adornee = root
        bg.Size = UDim2.new(3.0, 0, 1.2, 0)
        bg.StudsOffset = Vector3.new(0, -3.4, 0)
        bg.AlwaysOnTop = true
        bg.Parent = root

        local lbl = Instance.new("TextLabel")
        lbl.Name = "DistTag"
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = ""
        lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        lbl.TextStrokeTransparency = 0.15
        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.Parent = bg

        dfb = { gui = bg, lbl = lbl }
        EspState.FallbackDists[key] = dfb
    end

    dfb.lbl.Text = string.format("%dm", math.floor(distMeters + 0.5))
    dfb.gui.Enabled = true
end

local function hide_box_visuals()
    for _, pack in pairs(EspState.BoxDrawings) do
        if pack.box then pack.box.Visible = false end
        if pack.outline then pack.outline.Visible = false end
    end
    for _, fb in pairs(EspState.FallbackBoxes) do
        if fb.gui then fb.gui.Enabled = false end
    end
end

local function hide_tracer_visuals()
    for _, tPack in pairs(EspState.TracerDrawings) do
        if tPack.line then tPack.line.Visible = false end
        if tPack.outline then tPack.outline.Visible = false end
    end
end

-- Проекция бокса по опорным точкам головы/корпуса/ног без раздувания при движении
local function compute_stable_box(cam, centerWorld, head)
    local topWorld = head and (head.Position + Vector3.new(0, 0.72, 0)) or (centerWorld + Vector3.new(0, 2.55, 0))
    local botWorld = centerWorld - Vector3.new(0, 2.85, 0)

    local top2D = cam:WorldToViewportPoint(topWorld)
    local bot2D = cam:WorldToViewportPoint(botWorld)
    local mid2D = cam:WorldToViewportPoint(centerWorld)

    if mid2D.Z <= 0.1 then
        return nil
    end

    local rawHeight = math.abs(bot2D.Y - top2D.Y)
    if rawHeight < 8 then
        rawHeight = math.clamp(420 / math.max(mid2D.Z, 1), 12, 260)
    end

    local height = math.clamp(rawHeight, 12, 420)
    local width = height * 0.56
    local x = mid2D.X - width * 0.5
    local y = top2D.Y

    return x, y, width, height
end

local function step_esp_features()
    local cam = Workspace.CurrentCamera
    if not cam then return end

    if not EspState.BoxEnabled then
        hide_box_visuals()
    end
    if not EspState.TracersEnabled then
        hide_tracer_visuals()
    end
    if not EspState.SkeletonEnabled then
        hide_skeleton_visuals()
    end
    if not EspState.HeadDotEnabled then
        hide_headdot_visuals()
    end
    if not EspState.OffscreenEnabled then
        hide_offscreen_visuals()
    end
    if not EspState.FovCircleEnabled then
        hide_fov_visuals()
    end
    local anyActive = EspState.BoxEnabled or EspState.TracersEnabled or EspState.SkeletonEnabled or EspState.HeadDotEnabled or EspState.OffscreenEnabled or EspState.AimBotEnabled or EspState.FovCircleEnabled
    if not anyActive then
        return
    end

    local activeKeys = {}
    local originPos = get_origin_position(cam)
    local vp = cam.ViewportSize
    local tracerStart = Vector2.new(vp.X * 0.5, vp.Y)

    step_fov_circle(cam, vp)
    step_aimbot(cam, vp)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local key = plr.Name
            activeKeys[key] = true

            local model = get_character_model(plr)
            local root, head, alive, fallbackPos = get_model_parts_and_alive(plr, model)
            local validTarget = alive and is_enemy_player(plr)
            local centerWorld = root and root.Position or fallbackPos
            local distMeters = (validTarget and centerWorld) and ((centerWorld - originPos).Magnitude * 0.28) or nil

            -- 1. Функция Box ESP (вкладка Esp)
            if EspState.BoxEnabled then
                if not HAS_DRAWING then
                    update_fallback_box(key, root, validTarget and centerWorld ~= nil)
                else
                    local pack = get_or_create_box_drawing(key)
                    if not validTarget or not centerWorld then
                        pack.box.Visible = false
                        pack.outline.Visible = false
                        EspState.SmoothedBoxes[key] = nil
                    else
                        local tx, ty, tw, th = compute_stable_box(cam, centerWorld, head)
                        if not tx then
                            pack.box.Visible = false
                            pack.outline.Visible = false
                            EspState.SmoothedBoxes[key] = nil
                        else
                            local prev = EspState.SmoothedBoxes[key]
                            local alpha = 0.65
                            local sx = prev and (prev.x + (tx - prev.x) * alpha) or tx
                            local sy = prev and (prev.y + (ty - prev.y) * alpha) or ty
                            local sw = prev and (prev.w + (tw - prev.w) * alpha) or tw
                            local sh = prev and (prev.h + (th - prev.h) * alpha) or th
                            EspState.SmoothedBoxes[key] = { x = sx, y = sy, w = sw, h = sh }

                            pack.outline.Position = Vector2.new(sx, sy)
                            pack.outline.Size = Vector2.new(sw, sh)
                            pack.outline.Visible = true

                            pack.box.Position = Vector2.new(sx, sy)
                            pack.box.Size = Vector2.new(sw, sh)
                            pack.box.Color = EspState.BoxColor
                            pack.box.Visible = true
                        end
                    end
                end
            end

            -- 2. Функция Tracers (вкладка Esp, рядом с Box ESP)
            if EspState.TracersEnabled and HAS_DRAWING then
                local tPack = get_or_create_tracer_drawing(key)
                if not validTarget or not centerWorld then
                    tPack.line.Visible = false
                    tPack.outline.Visible = false
                else
                    local footScreen = cam:WorldToViewportPoint(centerWorld - Vector3.new(0, 2.85, 0))
                    if footScreen.Z > 0.1 then
                        local endPt = Vector2.new(footScreen.X, footScreen.Y)
                        tPack.outline.From = tracerStart
                        tPack.outline.To = endPt
                        tPack.outline.Visible = true

                        tPack.line.From = tracerStart
                        tPack.line.To = endPt
                        tPack.line.Color = EspState.BoxColor
                        tPack.line.Visible = true
                    else
                        tPack.line.Visible = false
                        tPack.outline.Visible = false
                    end
                end
            end

            -- 2b. Функция Skeleton (вкладка Esp, рядом с Box ESP и Tracers)
            if EspState.SkeletonEnabled and HAS_DRAWING then
                local bones = validTarget and centerWorld and get_skeleton_bones(model, centerWorld, head) or {}
                local sList = get_or_create_skeleton_segments(key, math.max(#bones, 1))
                for idx, seg in ipairs(sList) do
                    local b = bones[idx]
                    if b then
                        local sA, onA = cam:WorldToViewportPoint(b[1])
                        local sB, onB = cam:WorldToViewportPoint(b[2])
                        if sA.Z > 0.1 and sB.Z > 0.1 and (onA or onB or (sA.X >= -200 and sA.X <= vp.X + 200)) then
                            local ptA = Vector2.new(sA.X, sA.Y)
                            local ptB = Vector2.new(sB.X, sB.Y)
                            seg.outline.From = ptA
                            seg.outline.To = ptB
                            seg.outline.Visible = true

                            seg.line.From = ptA
                            seg.line.To = ptB
                            seg.line.Color = EspState.BoxColor
                            seg.line.Visible = true
                        else
                            seg.line.Visible = false
                            seg.outline.Visible = false
                        end
                    else
                        seg.line.Visible = false
                        seg.outline.Visible = false
                    end
                end
            end

            -- 2c. Функция HeadDot (вкладка Esp)
            if EspState.HeadDotEnabled and HAS_DRAWING then
                local hPack = get_or_create_headdot_drawing(key)
                if not validTarget or not centerWorld then
                    hPack.circle.Visible = false
                    hPack.outline.Visible = false
                else
                    local headPos = (head and head:IsA("BasePart")) and head.Position or (centerWorld + Vector3.new(0, 2.0, 0))
                    local hScreen = cam:WorldToViewportPoint(headPos)
                    if hScreen.Z > 0.1 then
                        local radius = math.clamp(48 / math.max(hScreen.Z, 1), 3, 14)
                        local pt = Vector2.new(hScreen.X, hScreen.Y)

                        hPack.outline.Position = pt
                        hPack.outline.Radius = radius
                        hPack.outline.Visible = true

                        hPack.circle.Position = pt
                        hPack.circle.Radius = radius
                        hPack.circle.Color = EspState.BoxColor
                        hPack.circle.Visible = true
                    else
                        hPack.circle.Visible = false
                        hPack.outline.Visible = false
                    end
                end
            end

            -- 2d. Функция Offscreen Arrows (вкладка Esp)
            if EspState.OffscreenEnabled and HAS_DRAWING then
                local oPack = get_or_create_offscreen_drawing(key)
                if not validTarget or not centerWorld then
                    oPack.tri.Visible = false
                    oPack.outline.Visible = false
                else
                    local screenPt, onScreen = cam:WorldToViewportPoint(centerWorld)
                    local isBehind = screenPt.Z <= 0.1
                    local outOfBounds = onScreen == false
                        or screenPt.X < 0 or screenPt.X > vp.X
                        or screenPt.Y < 0 or screenPt.Y > vp.Y

                    if isBehind or outOfBounds then
                        local centerScreen = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
                        local target2D = Vector2.new(screenPt.X, screenPt.Y)
                        if isBehind then
                            target2D = centerScreen - (target2D - centerScreen)
                        end
                        local dir = target2D - centerScreen
                        if dir.Magnitude < 1e-4 then
                            dir = Vector2.new(0, -1)
                        else
                            dir = dir.Unit
                        end

                        local edgeMargin = 46
                        local ringRx = math.max(vp.X * 0.5 - edgeMargin, 40)
                        local ringRy = math.max(vp.Y * 0.5 - edgeMargin, 40)
                        local tip = centerScreen + Vector2.new(dir.X * ringRx, dir.Y * ringRy)
                        local perp = Vector2.new(-dir.Y, dir.X)
                        local baseCenter = tip - dir * 14
                        local halfW = 7
                        local p1 = tip
                        local p2 = baseCenter + perp * halfW
                        local p3 = baseCenter - perp * halfW

                        oPack.outline.PointA = p1
                        oPack.outline.PointB = p2
                        oPack.outline.PointC = p3
                        oPack.outline.Visible = true

                        oPack.tri.PointA = p1
                        oPack.tri.PointB = p2
                        oPack.tri.PointC = p3
                        oPack.tri.Color = EspState.BoxColor
                        oPack.tri.Visible = true
                    else
                        oPack.tri.Visible = false
                        oPack.outline.Visible = false
                    end
                end
            end
        end
                end
            end
        end
    end

    for key, pack in pairs(EspState.BoxDrawings) do
        if not activeKeys[key] or not EspState.BoxEnabled then
            if pack.box then pack.box.Visible = false end
            if pack.outline then pack.outline.Visible = false end
        end
    end
    for key, fb in pairs(EspState.FallbackBoxes) do
        if (not activeKeys[key] or not EspState.BoxEnabled) and fb.gui then
            fb.gui.Enabled = false
        end
    end

    for key, tPack in pairs(EspState.TracerDrawings) do
        if not activeKeys[key] or not EspState.TracersEnabled then
            if tPack.line then tPack.line.Visible = false end
            if tPack.outline then tPack.outline.Visible = false end
        end
    end

    for key, sList in pairs(EspState.SkeletonDrawings) do
        if not activeKeys[key] or not EspState.SkeletonEnabled then
            for _, seg in ipairs(sList) do
                if seg.line then seg.line.Visible = false end
                if seg.outline then seg.outline.Visible = false end
            end
        end
    end

    for key, hPack in pairs(EspState.HeadDotDrawings) do
        if not activeKeys[key] or not EspState.HeadDotEnabled then
            if hPack.circle then hPack.circle.Visible = false end
            if hPack.outline then hPack.outline.Visible = false end
        end
    end

    for key, oPack in pairs(EspState.OffscreenDrawings) do
        if not activeKeys[key] or not EspState.OffscreenEnabled then
            if oPack.tri then oPack.tri.Visible = false end
            if oPack.outline then oPack.outline.Visible = false end
        end
    end
    end
end

local function sync_esp_loop()
    if EspState.BoxEnabled or EspState.TracersEnabled or EspState.SkeletonEnabled or EspState.HeadDotEnabled or EspState.OffscreenEnabled or EspState.AimBotEnabled or EspState.FovCircleEnabled then
        if not EspState.RenderConn then
            EspState.RenderConn = RunService.RenderStepped:Connect(step_esp_features)
        end
    else
        if EspState.RenderConn then
            EspState.RenderConn:Disconnect()
            EspState.RenderConn = nil
        end
        hide_box_visuals()
        hide_tracer_visuals()
        hide_skeleton_visuals()
        hide_headdot_visuals()
        hide_offscreen_visuals()
        hide_fov_visuals()
    end
end

local function get_gui_root()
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

local function tween_props(inst, props, dur, style)
    if not inst or not inst.Parent then return end
    local tw = TweenService:Create(
        inst,
        TweenInfo.new(dur or 0.16, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        props
    )
    tw:Play()
    return tw
end

local function add_corner(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = inst
    return c
end

local function add_stroke(inst, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function add_padding(inst, top, right, bottom, left)
    local p = Instance.new("UIPadding")
    p.PaddingTop = UDim.new(0, top or 10)
    p.PaddingRight = UDim.new(0, right or 10)
    p.PaddingBottom = UDim.new(0, bottom or 10)
    p.PaddingLeft = UDim.new(0, left or 10)
    p.Parent = inst
    return p
end

local function make_draggable(handle, target)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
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

local function create_badge(parent, text, bgColor, textColor)
    local badge = Instance.new("Frame")
    badge.Size = UDim2.new(0, 0, 0, 20)
    badge.AutomaticSize = Enum.AutomaticSize.X
    badge.BackgroundColor3 = bgColor or Theme.AccentSoft
    badge.BorderSizePixel = 0
    badge.Parent = parent
    add_corner(badge, 5)
    add_stroke(badge, Theme.Accent, 1, 0.55)
    add_padding(badge, 0, 7, 0, 7)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 0, 1, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.X
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = textColor or Theme.Accent
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.Parent = badge

    return badge
end

local function create_section_header(parent, titleText, subText, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "SectionHeader"
    card.LayoutOrder = orderIndex or 1
    card.Size = UDim2.new(1, 0, 0, subText and 54 or 38)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parent
    add_corner(card, 8)
    add_stroke(card, Theme.Border, 1, 0.25)

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 3, 1, -12)
    accentBar.Position = UDim2.new(0, 8, 0, 6)
    accentBar.BackgroundColor3 = Theme.Accent
    accentBar.BorderSizePixel = 0
    accentBar.Parent = card
    add_corner(accentBar, 2)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 18)
    title.Position = UDim2.new(0, 18, 0, subText and 8 or 10)
    title.BackgroundTransparency = 1
    title.Text = titleText
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    if subText then
        local sub = Instance.new("TextLabel")
        sub.Size = UDim2.new(1, -24, 0, 16)
        sub.Position = UDim2.new(0, 18, 0, 28)
        sub.BackgroundTransparency = 1
        sub.Text = subText
        sub.TextColor3 = Theme.TextMuted
        sub.Font = Enum.Font.Gotham
        sub.TextSize = 10
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.Parent = card
    end

    return card
end

local function create_future_card(parent, tabLabel, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "FutureModuleSlot"
    card.LayoutOrder = orderIndex or 2
    card.Size = UDim2.new(1, 0, 0, 58)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parent
    add_corner(card, 8)
    add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -110, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = tabLabel
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -110, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 31)
    desc.BackgroundTransparency = 1
    desc.Text = "Раздел запланирован. Функции добавим в следующих обновлениях."
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 86, 0, 24)
    pill.Position = UDim2.new(1, -98, 0.5, -12)
    pill.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    pill.BorderSizePixel = 0
    pill.Parent = card
    add_corner(pill, 6)
    add_stroke(pill, Theme.Border, 1, 0.2)

    local pillLbl = Instance.new("TextLabel")
    pillLbl.Size = UDim2.new(1, 0, 1, 0)
    pillLbl.BackgroundTransparency = 1
    pillLbl.Text = "В будущем"
    pillLbl.TextColor3 = Theme.TextMuted
    pillLbl.Font = Enum.Font.GothamBold
    pillLbl.TextSize = 10
    pillLbl.Parent = pill

    return card
end

local function build_fov_circle_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "FovCircleCard"
    card.LayoutOrder = orderIndex or 4
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "FOV Circle"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -100, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Отдельная функция: показ радиуса наводки на экране"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "FovCircleToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local function sync_fov_visual()
        if EspState.FovCircleEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.FovCircleEnabled = not EspState.FovCircleEnabled
        sync_fov_visual()
        sync_esp_loop()
    end)

    sync_fov_visual()
    return card
end

local function build_aimbot_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "AimBotCard"
    card.LayoutOrder = orderIndex or 2
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local aimDot = Instance.new("Frame")
    aimDot.Name = "AimColorPreview"
    aimDot.Size = UDim2.new(0, 10, 0, 10)
    aimDot.Position = UDim2.new(0, 12, 0, 15)
    aimDot.BackgroundColor3 = EspState.AimColor
    aimDot.BorderSizePixel = 0
    aimDot.Parent = card
    add_corner(aimDot, 5)
    add_stroke(aimDot, Color3.fromRGB(255, 255, 255), 1, 0.4)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -165, 0, 18)
    title.Position = UDim2.new(0, 28, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "AimBot"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -165, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Автонаводка на цель в радиусе FOV"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local cfgBtn = Instance.new("TextButton")
    cfgBtn.Name = "AimSettingsBtn"
    cfgBtn.Size = UDim2.new(0, 64, 0, 28)
    cfgBtn.Position = UDim2.new(1, -146, 0.5, -14)
    cfgBtn.BackgroundColor3 = Color3.fromRGB(26, 33, 46)
    cfgBtn.Text = "НАСТР."
    cfgBtn.TextColor3 = Theme.TextPrimary
    cfgBtn.Font = Enum.Font.GothamBold
    cfgBtn.TextSize = 10
    cfgBtn.BorderSizePixel = 0
    cfgBtn.AutoButtonColor = false
    cfgBtn.Parent = card
    add_corner(cfgBtn, 6)
    local cfgStroke = add_stroke(cfgBtn, Theme.Border, 1, 0.25)

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "AimBotToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local panel = Instance.new("Frame")
    panel.Name = "AimBotSettingsPanel"
    panel.LayoutOrder = (orderIndex or 2) + 1
    panel.Size = UDim2.new(1, 0, 0, 174)
    panel.BackgroundColor3 = Color3.fromRGB(16, 20, 29)
    panel.BorderSizePixel = 0
    panel.Visible = EspState.AimSettingsOpen
    panel.Parent = parentPage
    add_corner(panel, 8)
    add_stroke(panel, Theme.Border, 1, 0.25)
    add_padding(panel, 10, 12, 10, 12)

    local pTitle = Instance.new("TextLabel")
    pTitle.Size = UDim2.new(1, -74, 0, 16)
    pTitle.Position = UDim2.new(0, 0, 0, 0)
    pTitle.BackgroundTransparency = 1
    pTitle.Text = "НАСТРОЙКА AIMBOT (ЦВЕТ И КРУГ)"
    pTitle.TextColor3 = Theme.TextPrimary
    pTitle.Font = Enum.Font.GothamBold
    pTitle.TextSize = 11
    pTitle.TextXAlignment = Enum.TextXAlignment.Left
    pTitle.Parent = panel

    local hexLbl = Instance.new("TextLabel")
    hexLbl.Size = UDim2.new(0, 74, 0, 16)
    hexLbl.Position = UDim2.new(1, -74, 0, 0)
    hexLbl.BackgroundTransparency = 1
    hexLbl.Text = "#F59E0B"
    hexLbl.TextColor3 = EspState.AimColor
    hexLbl.Font = Enum.Font.Code
    hexLbl.TextSize = 11
    hexLbl.TextXAlignment = Enum.TextXAlignment.Right
    hexLbl.Parent = panel

    local presetsRow = Instance.new("Frame")
    presetsRow.Size = UDim2.new(1, 0, 0, 26)
    presetsRow.Position = UDim2.new(0, 0, 0, 20)
    presetsRow.BackgroundTransparency = 1
    presetsRow.Parent = panel

    local pLayout = Instance.new("UIListLayout")
    pLayout.FillDirection = Enum.FillDirection.Horizontal
    pLayout.Padding = UDim.new(0, 6)
    pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    pLayout.Parent = presetsRow

    local rgbSetters = {}

    local function apply_aim_color(newColor, skipSliders)
        EspState.AimColor = newColor
        aimDot.BackgroundColor3 = newColor
        hexLbl.TextColor3 = newColor
        local r = math.floor(newColor.R * 255 + 0.5)
        local g = math.floor(newColor.G * 255 + 0.5)
        local b = math.floor(newColor.B * 255 + 0.5)
        hexLbl.Text = string.format("#%02X%02X%02X", r, g, b)
        if not skipSliders then
            if rgbSetters.R then rgbSetters.R(r) end
            if rgbSetters.G then rgbSetters.G(g) end
            if rgbSetters.B then rgbSetters.B(b) end
        end
    end

    for _, preset in ipairs(ColorPresets) do
        local pBtn = Instance.new("TextButton")
        pBtn.Size = UDim2.new(0, 48, 0, 22)
        pBtn.BackgroundColor3 = preset.color
        pBtn.Text = preset.name
        pBtn.TextColor3 = (preset.name == "White") and Color3.fromRGB(15, 23, 42) or Color3.fromRGB(255, 255, 255)
        pBtn.Font = Enum.Font.GothamBold
        pBtn.TextSize = 9
        pBtn.BorderSizePixel = 0
        pBtn.AutoButtonColor = false
        pBtn.Parent = presetsRow
        add_corner(pBtn, 5)
        add_stroke(pBtn, Color3.fromRGB(0, 0, 0), 1, 0.45)

        pBtn.MouseButton1Click:Connect(function()
            apply_aim_color(preset.color, false)
        end)
    end

    local aimRgb = {
        R = math.floor(EspState.AimColor.R * 255 + 0.5),
        G = math.floor(EspState.AimColor.G * 255 + 0.5),
        B = math.floor(EspState.AimColor.B * 255 + 0.5),
    }

    local rgbCh = {
        { key = "R", label = "R", col = Color3.fromRGB(239, 68, 68), y = 52 },
        { key = "G", label = "G", col = Color3.fromRGB(34, 197, 94), y = 74 },
        { key = "B", label = "B", col = Color3.fromRGB(59, 130, 246), y = 96 },
    }

    for _, ch in ipairs(rgbCh) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 18)
        row.Position = UDim2.new(0, 0, 0, ch.y)
        row.BackgroundTransparency = 1
        row.Parent = panel

        local chLbl = Instance.new("TextLabel")
        chLbl.Size = UDim2.new(0, 16, 1, 0)
        chLbl.BackgroundTransparency = 1
        chLbl.Text = ch.label
        chLbl.TextColor3 = ch.col
        chLbl.Font = Enum.Font.GothamBold
        chLbl.TextSize = 10
        chLbl.TextXAlignment = Enum.TextXAlignment.Left
        chLbl.Parent = row

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 34, 1, 0)
        valLbl.Position = UDim2.new(1, -34, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = tostring(aimRgb[ch.key])
        valLbl.TextColor3 = Theme.TextMuted
        valLbl.Font = Enum.Font.Code
        valLbl.TextSize = 10
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.Parent = row

        local track = Instance.new("TextButton")
        track.Size = UDim2.new(1, -58, 0, 9)
        track.Position = UDim2.new(0, 20, 0.5, -4.5)
        track.BackgroundColor3 = Color3.fromRGB(27, 34, 48)
        track.Text = ""
        track.BorderSizePixel = 0
        track.AutoButtonColor = false
        track.Parent = row
        add_corner(track, 4)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(aimRgb[ch.key] / 255, 0, 1, 0)
        fill.BackgroundColor3 = ch.col
        fill.BorderSizePixel = 0
        fill.Parent = track
        add_corner(fill, 4)

        local function set_ch(v)
            v = math.clamp(math.floor(v + 0.5), 0, 255)
            aimRgb[ch.key] = v
            valLbl.Text = tostring(v)
            fill.Size = UDim2.new(v / 255, 0, 1, 0)
        end
        rgbSetters[ch.key] = set_ch

        local sliding = false
        local function upd_x(sx)
            local rel = math.clamp((sx - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            set_ch(rel * 255)
            apply_aim_color(Color3.fromRGB(aimRgb.R, aimRgb.G, aimRgb.B), true)
        end

        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                upd_x(input.Position.X)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                upd_x(input.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = false
            end
        end)
    end

    -- Ползунок размера круга FOV внутри настроек AimBot
    local fovRow = Instance.new("Frame")
    fovRow.Size = UDim2.new(1, 0, 0, 22)
    fovRow.Position = UDim2.new(0, 0, 0, 124)
    fovRow.BackgroundTransparency = 1
    fovRow.Parent = panel

    local fovLbl = Instance.new("TextLabel")
    fovLbl.Size = UDim2.new(0, 62, 1, 0)
    fovLbl.BackgroundTransparency = 1
    fovLbl.Text = "КРУГ FOV"
    fovLbl.TextColor3 = Theme.Accent
    fovLbl.Font = Enum.Font.GothamBold
    fovLbl.TextSize = 10
    fovLbl.TextXAlignment = Enum.TextXAlignment.Left
    fovLbl.Parent = fovRow

    local fovValLbl = Instance.new("TextLabel")
    fovValLbl.Size = UDim2.new(0, 42, 1, 0)
    fovValLbl.Position = UDim2.new(1, -42, 0, 0)
    fovValLbl.BackgroundTransparency = 1
    fovValLbl.Text = tostring(EspState.FovRadius) .. "px"
    fovValLbl.TextColor3 = Theme.TextPrimary
    fovValLbl.Font = Enum.Font.Code
    fovValLbl.TextSize = 10
    fovValLbl.TextXAlignment = Enum.TextXAlignment.Right
    fovValLbl.Parent = fovRow

    local fovTrack = Instance.new("TextButton")
    fovTrack.Size = UDim2.new(1, -112, 0, 10)
    fovTrack.Position = UDim2.new(0, 66, 0.5, -5)
    fovTrack.BackgroundColor3 = Color3.fromRGB(27, 34, 48)
    fovTrack.Text = ""
    fovTrack.BorderSizePixel = 0
    fovTrack.AutoButtonColor = false
    fovTrack.Parent = fovRow
    add_corner(fovTrack, 5)

    local fovRatio = (EspState.FovRadius - 24) / (340 - 24)
    local fovFill = Instance.new("Frame")
    fovFill.Size = UDim2.new(math.clamp(fovRatio, 0, 1), 0, 1, 0)
    fovFill.BackgroundColor3 = Theme.Accent
    fovFill.BorderSizePixel = 0
    fovFill.Parent = fovTrack
    add_corner(fovFill, 5)

    local slidingFov = false
    local function upd_fov(sx)
        local rel = math.clamp((sx - fovTrack.AbsolutePosition.X) / math.max(fovTrack.AbsoluteSize.X, 1), 0, 1)
        local rad = math.floor(24 + rel * (340 - 24) + 0.5)
        EspState.FovRadius = rad
        fovValLbl.Text = tostring(rad) .. "px"
        fovFill.Size = UDim2.new((rad - 24) / (340 - 24), 0, 1, 0)
    end

    fovTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            slidingFov = true
            upd_fov(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if slidingFov and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            upd_fov(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            slidingFov = false
        end
    end)

    local function sync_aim_visual()
        if EspState.AimBotEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.AimBotEnabled = not EspState.AimBotEnabled
        sync_aim_visual()
        sync_esp_loop()
    end)

    cfgBtn.MouseButton1Click:Connect(function()
        EspState.AimSettingsOpen = not EspState.AimSettingsOpen
        panel.Visible = EspState.AimSettingsOpen
        tween_props(cfgBtn, {
            BackgroundColor3 = EspState.AimSettingsOpen and Theme.AccentSoft or Color3.fromRGB(26, 33, 46),
        }, 0.14)
        cfgBtn.TextColor3 = EspState.AimSettingsOpen and Theme.Accent or Theme.TextPrimary
        cfgStroke.Color = EspState.AimSettingsOpen and Theme.Accent or Theme.Border
    end)

    sync_aim_visual()
    return card
end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.DistanceEnabled = not EspState.DistanceEnabled
        sync_dist_visual()
        sync_esp_loop()
    end)

    sync_dist_visual()
    return card
end

local function build_tracers_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "TracersEspCard"
    card.LayoutOrder = orderIndex or 4
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "Tracers"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -100, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Линии до соперников в разделе ESP"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "TracersToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local function sync_tracer_visual()
        if EspState.TracersEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.TracersEnabled = not EspState.TracersEnabled
        sync_tracer_visual()
        sync_esp_loop()
    end)

    sync_tracer_visual()
    return card
end

local function build_skeleton_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "SkeletonEspCard"
    card.LayoutOrder = orderIndex or 5
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "Skeleton"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -100, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Скелет соперников (голова, корпус, руки и ноги)"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "SkeletonToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local function sync_skel_visual()
        if EspState.SkeletonEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.SkeletonEnabled = not EspState.SkeletonEnabled
        sync_skel_visual()
        sync_esp_loop()
    end)

    sync_skel_visual()
    return card
end

local function build_headdot_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "HeadDotEspCard"
    card.LayoutOrder = orderIndex or 6
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "HeadDot"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -100, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Маркер головы соперника с масштабом по дистанции"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "HeadDotToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local function sync_headdot_visual()
        if EspState.HeadDotEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.HeadDotEnabled = not EspState.HeadDotEnabled
        sync_headdot_visual()
        sync_esp_loop()
    end)

    sync_headdot_visual()
    return card
end

local function build_offscreen_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "OffscreenEspCard"
    card.LayoutOrder = orderIndex or 7
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 18)
    title.Position = UDim2.new(0, 12, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "Offscreen"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -100, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "Стрелки на врагов вне поля зрения экрана"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "OffscreenToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local function sync_offscreen_visual()
        if EspState.OffscreenEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.OffscreenEnabled = not EspState.OffscreenEnabled
        sync_offscreen_visual()
        sync_esp_loop()
    end)

    sync_offscreen_visual()
    return card
end

local function build_box_esp_module(parentPage, orderIndex)
    local card = Instance.new("Frame")
    card.Name = "BoxEspCard"
    card.LayoutOrder = orderIndex or 2
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BorderSizePixel = 0
    card.Parent = parentPage
    add_corner(card, 8)
    local cardStroke = add_stroke(card, Theme.Border, 1, 0.35)

    local colorDot = Instance.new("Frame")
    colorDot.Name = "ColorPreview"
    colorDot.Size = UDim2.new(0, 10, 0, 10)
    colorDot.Position = UDim2.new(0, 12, 0, 15)
    colorDot.BackgroundColor3 = EspState.BoxColor
    colorDot.BorderSizePixel = 0
    colorDot.Parent = card
    add_corner(colorDot, 5)
    add_stroke(colorDot, Color3.fromRGB(255, 255, 255), 1, 0.4)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -165, 0, 18)
    title.Position = UDim2.new(0, 28, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "Box ESP"
    title.TextColor3 = Theme.TextPrimary
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -165, 0, 16)
    desc.Position = UDim2.new(0, 12, 0, 33)
    desc.BackgroundTransparency = 1
    desc.Text = "2D рамка без смешивания с Distance"
    desc.TextColor3 = Theme.TextMuted
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 10
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.Parent = card

    local cfgBtn = Instance.new("TextButton")
    cfgBtn.Name = "ColorSettingsBtn"
    cfgBtn.Size = UDim2.new(0, 56, 0, 28)
    cfgBtn.Position = UDim2.new(1, -138, 0.5, -14)
    cfgBtn.BackgroundColor3 = Color3.fromRGB(26, 33, 46)
    cfgBtn.Text = "ЦВЕТ"
    cfgBtn.TextColor3 = Theme.TextPrimary
    cfgBtn.Font = Enum.Font.GothamBold
    cfgBtn.TextSize = 10
    cfgBtn.BorderSizePixel = 0
    cfgBtn.AutoButtonColor = false
    cfgBtn.Parent = card
    add_corner(cfgBtn, 6)
    local cfgStroke = add_stroke(cfgBtn, Theme.Border, 1, 0.25)

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "BoxEspToggle"
    toggleBtn.Size = UDim2.new(0, 66, 0, 28)
    toggleBtn.Position = UDim2.new(1, -76, 0.5, -14)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(28, 35, 48)
    toggleBtn.Text = "OFF"
    toggleBtn.TextColor3 = Theme.TextMuted
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 11
    toggleBtn.BorderSizePixel = 0
    toggleBtn.AutoButtonColor = false
    toggleBtn.Parent = card
    add_corner(toggleBtn, 6)
    local toggleStroke = add_stroke(toggleBtn, Theme.Border, 1, 0.25)

    local settingsPanel = Instance.new("Frame")
    settingsPanel.Name = "BoxEspSettingsPanel"
    settingsPanel.LayoutOrder = (orderIndex or 2) + 1
    settingsPanel.Size = UDim2.new(1, 0, 0, 148)
    settingsPanel.BackgroundColor3 = Color3.fromRGB(16, 20, 29)
    settingsPanel.BorderSizePixel = 0
    settingsPanel.Visible = EspState.SettingsOpen
    settingsPanel.Parent = parentPage
    add_corner(settingsPanel, 8)
    add_stroke(settingsPanel, Theme.Border, 1, 0.25)
    add_padding(settingsPanel, 10, 12, 10, 12)

    local panelTitle = Instance.new("TextLabel")
    panelTitle.Size = UDim2.new(1, -75, 0, 16)
    panelTitle.Position = UDim2.new(0, 0, 0, 0)
    panelTitle.BackgroundTransparency = 1
    panelTitle.Text = "НАСТРОЙКА ЦВЕТА BOX ESP"
    panelTitle.TextColor3 = Theme.TextPrimary
    panelTitle.Font = Enum.Font.GothamBold
    panelTitle.TextSize = 11
    panelTitle.TextXAlignment = Enum.TextXAlignment.Left
    panelTitle.Parent = settingsPanel

    local hexBadge = Instance.new("TextLabel")
    hexBadge.Size = UDim2.new(0, 74, 0, 16)
    hexBadge.Position = UDim2.new(1, -74, 0, 0)
    hexBadge.BackgroundTransparency = 1
    hexBadge.Text = "#22C55E"
    hexBadge.TextColor3 = EspState.BoxColor
    hexBadge.Font = Enum.Font.Code
    hexBadge.TextSize = 11
    hexBadge.TextXAlignment = Enum.TextXAlignment.Right
    hexBadge.Parent = settingsPanel

    local presetsRow = Instance.new("Frame")
    presetsRow.Size = UDim2.new(1, 0, 0, 26)
    presetsRow.Position = UDim2.new(0, 0, 0, 22)
    presetsRow.BackgroundTransparency = 1
    presetsRow.Parent = settingsPanel

    local pLayout = Instance.new("UIListLayout")
    pLayout.FillDirection = Enum.FillDirection.Horizontal
    pLayout.Padding = UDim.new(0, 6)
    pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    pLayout.Parent = presetsRow

    local sliderSetters = {}

    local function apply_box_color(newColor, skipSliders)
        EspState.BoxColor = newColor
        colorDot.BackgroundColor3 = newColor
        hexBadge.TextColor3 = newColor
        local r = math.floor(newColor.R * 255 + 0.5)
        local g = math.floor(newColor.G * 255 + 0.5)
        local b = math.floor(newColor.B * 255 + 0.5)
        hexBadge.Text = string.format("#%02X%02X%02X", r, g, b)

        if not skipSliders then
            if sliderSetters.R then sliderSetters.R(r) end
            if sliderSetters.G then sliderSetters.G(g) end
            if sliderSetters.B then sliderSetters.B(b) end
        end
    end

    for _, preset in ipairs(ColorPresets) do
        local pBtn = Instance.new("TextButton")
        pBtn.Size = UDim2.new(0, 48, 0, 22)
        pBtn.BackgroundColor3 = preset.color
        pBtn.Text = preset.name
        pBtn.TextColor3 = (preset.name == "White") and Color3.fromRGB(15, 23, 42) or Color3.fromRGB(255, 255, 255)
        pBtn.Font = Enum.Font.GothamBold
        pBtn.TextSize = 9
        pBtn.BorderSizePixel = 0
        pBtn.AutoButtonColor = false
        pBtn.Parent = presetsRow
        add_corner(pBtn, 5)
        add_stroke(pBtn, Color3.fromRGB(0, 0, 0), 1, 0.45)

        pBtn.MouseButton1Click:Connect(function()
            apply_box_color(preset.color, false)
        end)
    end

    local rgbState = {
        R = math.floor(EspState.BoxColor.R * 255 + 0.5),
        G = math.floor(EspState.BoxColor.G * 255 + 0.5),
        B = math.floor(EspState.BoxColor.B * 255 + 0.5),
    }

    local channels = {
        { key = "R", label = "R", barColor = Color3.fromRGB(239, 68, 68), y = 56 },
        { key = "G", label = "G", barColor = Color3.fromRGB(34, 197, 94), y = 82 },
        { key = "B", label = "B", barColor = Color3.fromRGB(59, 130, 246), y = 108 },
    }

    for _, ch in ipairs(channels) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 20)
        row.Position = UDim2.new(0, 0, 0, ch.y)
        row.BackgroundTransparency = 1
        row.Parent = settingsPanel

        local chLbl = Instance.new("TextLabel")
        chLbl.Size = UDim2.new(0, 16, 1, 0)
        chLbl.BackgroundTransparency = 1
        chLbl.Text = ch.label
        chLbl.TextColor3 = ch.barColor
        chLbl.Font = Enum.Font.GothamBold
        chLbl.TextSize = 10
        chLbl.TextXAlignment = Enum.TextXAlignment.Left
        chLbl.Parent = row

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 30, 1, 0)
        valLbl.Position = UDim2.new(1, -30, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = tostring(rgbState[ch.key])
        valLbl.TextColor3 = Theme.TextMuted
        valLbl.Font = Enum.Font.Code
        valLbl.TextSize = 10
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.Parent = row

        local track = Instance.new("TextButton")
        track.Size = UDim2.new(1, -54, 0, 10)
        track.Position = UDim2.new(0, 20, 0.5, -5)
        track.BackgroundColor3 = Color3.fromRGB(27, 34, 48)
        track.Text = ""
        track.BorderSizePixel = 0
        track.AutoButtonColor = false
        track.Parent = row
        add_corner(track, 5)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(rgbState[ch.key] / 255, 0, 1, 0)
        fill.BackgroundColor3 = ch.barColor
        fill.BorderSizePixel = 0
        fill.Parent = track
        add_corner(fill, 5)

        local function set_channel_val(v)
            v = math.clamp(math.floor(v + 0.5), 0, 255)
            rgbState[ch.key] = v
            valLbl.Text = tostring(v)
            fill.Size = UDim2.new(v / 255, 0, 1, 0)
        end

        sliderSetters[ch.key] = set_channel_val

        local sliding = false
        local function update_from_x(screenX)
            local rel = math.clamp((screenX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            set_channel_val(rel * 255)
            apply_box_color(Color3.fromRGB(rgbState.R, rgbState.G, rgbState.B), true)
        end

        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                update_from_x(input.Position.X)
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if not sliding then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                update_from_x(input.Position.X)
            end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = false
            end
        end)
    end

    local function sync_toggle_visual()
        if EspState.BoxEnabled then
            toggleBtn.Text = "ON"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(20, 68, 38) }, 0.14)
            toggleBtn.TextColor3 = Theme.Success
            toggleStroke.Color = Theme.Success
            cardStroke.Color = Theme.Success
            cardStroke.Transparency = 0.35
        else
            toggleBtn.Text = "OFF"
            tween_props(toggleBtn, { BackgroundColor3 = Color3.fromRGB(28, 35, 48) }, 0.14)
            toggleBtn.TextColor3 = Theme.TextMuted
            toggleStroke.Color = Theme.Border
            cardStroke.Color = Theme.Border
            cardStroke.Transparency = 0.35
        end
    end

    toggleBtn.MouseButton1Click:Connect(function()
        EspState.BoxEnabled = not EspState.BoxEnabled
        sync_toggle_visual()
        sync_esp_loop()
    end)

    cfgBtn.MouseButton1Click:Connect(function()
        EspState.SettingsOpen = not EspState.SettingsOpen
        settingsPanel.Visible = EspState.SettingsOpen
        tween_props(cfgBtn, {
            BackgroundColor3 = EspState.SettingsOpen and Theme.AccentSoft or Color3.fromRGB(26, 33, 46),
        }, 0.14)
        cfgBtn.TextColor3 = EspState.SettingsOpen and Theme.Accent or Theme.TextPrimary
        cfgStroke.Color = EspState.SettingsOpen and Theme.Accent or Theme.Border
    end)

    sync_toggle_visual()
    return card
end

local function build_main_window(rootGui)
    local main = Instance.new("Frame")
    main.Name = "BloxStrikeHub"
    main.Size = UDim2.new(0, 560, 0, 340)
    main.Position = UDim2.new(0.5, -280, 0.5, -170)
    main.BackgroundColor3 = Theme.BgMain
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.Active = true
    main.Parent = rootGui
    add_corner(main, 12)
    add_stroke(main, Theme.Border, 1.2, 0.1)

    local uiScale = Instance.new("UIScale")
    uiScale.Name = "ResponsiveScale"
    uiScale.Parent = main

    local function sync_scale()
        local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        local sx = (vp.X - 36) / 560
        local sy = (vp.Y - 36) / 340
        local targetScale = math.clamp(math.min(sx, sy, 1.0), 0.62, 1.0)
        uiScale.Scale = targetScale
    end

    sync_scale()
    if Workspace.CurrentCamera then
        Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(sync_scale)
    end

    local topbar = Instance.new("Frame")
    topbar.Name = "Topbar"
    topbar.Size = UDim2.new(1, 0, 0, 44)
    topbar.BackgroundColor3 = Theme.BgTopbar
    topbar.BorderSizePixel = 0
    topbar.Parent = main

    local topLine = Instance.new("Frame")
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.Position = UDim2.new(0, 0, 1, -1)
    topLine.BackgroundColor3 = Theme.Border
    topLine.BackgroundTransparency = 0.35
    topLine.BorderSizePixel = 0
    topLine.Parent = topbar

    local brandDot = Instance.new("Frame")
    brandDot.Size = UDim2.new(0, 8, 0, 8)
    brandDot.Position = UDim2.new(0, 14, 0.5, -4)
    brandDot.BackgroundColor3 = Theme.Accent
    brandDot.BorderSizePixel = 0
    brandDot.Parent = topbar
    add_corner(brandDot, 4)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(0, 145, 1, 0)
    titleLbl.Position = UDim2.new(0, 28, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = "BLOX STRIKE"
    titleLbl.TextColor3 = Theme.TextPrimary
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 13
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Parent = topbar

    local tagHolder = Instance.new("Frame")
    tagHolder.Size = UDim2.new(0, 190, 0, 20)
    tagHolder.Position = UDim2.new(0, 125, 0.5, -10)
    tagHolder.BackgroundTransparency = 1
    tagHolder.Parent = topbar

    local tagLayout = Instance.new("UIListLayout")
    tagLayout.FillDirection = Enum.FillDirection.Horizontal
    tagLayout.Padding = UDim.new(0, 6)
    tagLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tagLayout.Parent = tagHolder

    create_badge(tagHolder, "COMBAT v3.9", Theme.AccentSoft, Theme.Accent)
    create_badge(tagHolder, "ENEMY ONLY", Color3.fromRGB(18, 46, 32), Theme.Success)

    local minBtn = Instance.new("TextButton")
    minBtn.Name = "MinimizeBtn"
    minBtn.Size = UDim2.new(0, 30, 0, 26)
    minBtn.Position = UDim2.new(1, -72, 0.5, -13)
    minBtn.BackgroundColor3 = Theme.BgCard
    minBtn.Text = "-"
    minBtn.TextColor3 = Theme.TextPrimary
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.BorderSizePixel = 0
    minBtn.AutoButtonColor = false
    minBtn.Parent = topbar
    add_corner(minBtn, 6)
    add_stroke(minBtn, Theme.Border, 1, 0.3)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 30, 0, 26)
    closeBtn.Position = UDim2.new(1, -36, 0.5, -13)
    closeBtn.BackgroundColor3 = Color3.fromRGB(54, 18, 22)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Theme.Danger
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 12
    closeBtn.BorderSizePixel = 0
    closeBtn.AutoButtonColor = false
    closeBtn.Parent = topbar
    add_corner(closeBtn, 6)
    add_stroke(closeBtn, Theme.Danger, 1, 0.45)

    make_draggable(topbar, main)

    local contentWrap = Instance.new("Frame")
    contentWrap.Name = "ContentWrap"
    contentWrap.Size = UDim2.new(1, 0, 1, -44)
    contentWrap.Position = UDim2.new(0, 0, 0, 44)
    contentWrap.BackgroundTransparency = 1
    contentWrap.Parent = main

    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.new(0, 152, 1, 0)
    sidebar.Position = UDim2.new(0, 0, 0, 0)
    sidebar.BackgroundColor3 = Theme.BgSidebar
    sidebar.BorderSizePixel = 0
    sidebar.Parent = contentWrap

    local sideDivider = Instance.new("Frame")
    sideDivider.Size = UDim2.new(0, 1, 1, 0)
    sideDivider.Position = UDim2.new(1, -1, 0, 0)
    sideDivider.BackgroundColor3 = Theme.Border
    sideDivider.BackgroundTransparency = 0.35
    sideDivider.BorderSizePixel = 0
    sideDivider.Parent = sidebar

    local pagesHost = Instance.new("Frame")
    pagesHost.Name = "PagesHost"
    pagesHost.Size = UDim2.new(1, -152, 1, 0)
    pagesHost.Position = UDim2.new(0, 152, 0, 0)
    pagesHost.BackgroundTransparency = 1
    pagesHost.Parent = contentWrap

    local tabs = {
        { id = "ESP", label = "Esp", future = false, sub = "Box ESP, Tracers, Skeleton, HeadDot и Offscreen" },
        { id = "COMBAT", label = "Combat", future = false, sub = "AimBot и FOV Circle — две отдельные функции" },
        { id = "MOVEMENT", label = "Movement", future = true, sub = "Раздел в разработке" },
        { id = "WEAPON", label = "Weapon", future = true, sub = "Раздел в разработке" },
        { id = "MISC", label = "Misc", future = true, sub = "Раздел в разработке" },
    }

    local pages = {}
    local navButtons = {}

    local function switch_tab(tabId)
        MenuState.ActiveTab = tabId
        for id, page in pairs(pages) do
            page.Visible = (id == tabId)
            if id == tabId then
                page.CanvasPosition = Vector2.new(0, 0)
            end
        end
        for id, item in pairs(navButtons) do
            local isSel = (id == tabId)
            tween_props(item.btn, {
                BackgroundColor3 = isSel and Theme.AccentSoft or Theme.BgCard,
            }, 0.14)
            tween_props(item.indicator, {
                BackgroundTransparency = isSel and 0 or 1,
            }, 0.14)
            tween_props(item.label, {
                TextColor3 = isSel and Theme.Accent or (item.future and Theme.TextMuted or Theme.TextPrimary),
            }, 0.14)
            item.stroke.Color = isSel and Theme.Accent or Theme.Border
            item.stroke.Transparency = isSel and 0.25 or 0.55
        end
    end

    local curY = 8
    for idx, tabInfo in ipairs(tabs) do
        local btnH = tabInfo.future and 42 or 36
        local navBtn = Instance.new("TextButton")
        navBtn.Name = "Tab_" .. tabInfo.id
        navBtn.LayoutOrder = idx
        navBtn.Size = UDim2.new(1, -16, 0, btnH)
        navBtn.Position = UDim2.new(0, 8, 0, curY)
        navBtn.BackgroundColor3 = Theme.BgCard
        navBtn.Text = ""
        navBtn.BorderSizePixel = 0
        navBtn.AutoButtonColor = false
        navBtn.Parent = sidebar
        add_corner(navBtn, 7)
        local nStroke = add_stroke(navBtn, Theme.Border, 1, 0.55)

        curY = curY + btnH + 5

        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.new(0, 3, 0, 18)
        indicator.Position = UDim2.new(0, 6, 0.5, -9)
        indicator.BackgroundColor3 = Theme.Accent
        indicator.BackgroundTransparency = 1
        indicator.BorderSizePixel = 0
        indicator.Parent = navBtn
        add_corner(indicator, 2)

        local nLabel = Instance.new("TextLabel")
        nLabel.Size = UDim2.new(1, -20, 0, 16)
        nLabel.Position = UDim2.new(0, 16, 0, tabInfo.future and 4 or 10)
        nLabel.BackgroundTransparency = 1
        nLabel.Text = tabInfo.label
        nLabel.TextColor3 = tabInfo.future and Theme.TextMuted or Theme.TextPrimary
        nLabel.Font = Enum.Font.GothamBold
        nLabel.TextSize = 12
        nLabel.TextXAlignment = Enum.TextXAlignment.Left
        nLabel.Parent = navBtn

        if tabInfo.future then
            local fSub = Instance.new("TextLabel")
            fSub.Size = UDim2.new(1, -20, 0, 14)
            fSub.Position = UDim2.new(0, 16, 0, 21)
            fSub.BackgroundTransparency = 1
            fSub.Text = "В будущем"
            fSub.TextColor3 = Color3.fromRGB(110, 122, 144)
            fSub.Font = Enum.Font.Gotham
            fSub.TextSize = 9
            fSub.TextXAlignment = Enum.TextXAlignment.Left
            fSub.Parent = navBtn
        end

        navButtons[tabInfo.id] = {
            btn = navBtn,
            indicator = indicator,
            label = nLabel,
            stroke = nStroke,
            future = tabInfo.future,
        }

        local page = Instance.new("ScrollingFrame")
        page.Name = "Page_" .. tabInfo.id
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.ScrollBarThickness = 4
        page.ScrollBarImageColor3 = Theme.Accent
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.Parent = pagesHost
        add_padding(page, 10, 10, 12, 10)

        local pLayout = Instance.new("UIListLayout")
        pLayout.Padding = UDim.new(0, 8)
        pLayout.SortOrder = Enum.SortOrder.LayoutOrder
        pLayout.Parent = page

        create_section_header(page, string.upper(tabInfo.label) .. " MODULE", tabInfo.sub, 1)

        if tabInfo.id == "ESP" then
            build_box_esp_module(page, 2)
            build_tracers_module(page, 4)
            build_skeleton_module(page, 5)
            build_headdot_module(page, 6)
            build_offscreen_module(page, 7)
        elseif tabInfo.id == "COMBAT" then
            build_aimbot_module(page, 2)
            build_fov_circle_module(page, 4)
        else
            create_future_card(page, tabInfo.label, 2)
        end

        pages[tabInfo.id] = page

        navBtn.MouseEnter:Connect(function()
            if MenuState.ActiveTab ~= tabInfo.id then
                tween_props(navBtn, { BackgroundColor3 = Theme.BgCardHover }, 0.12)
            end
        end)

        navBtn.MouseLeave:Connect(function()
            if MenuState.ActiveTab ~= tabInfo.id then
                tween_props(navBtn, { BackgroundColor3 = Theme.BgCard }, 0.12)
            end
        end)

        navBtn.MouseButton1Click:Connect(function()
            switch_tab(tabInfo.id)
        end)
    end

    minBtn.MouseEnter:Connect(function()
        tween_props(minBtn, { BackgroundColor3 = Theme.BgCardHover }, 0.12)
    end)
    minBtn.MouseLeave:Connect(function()
        tween_props(minBtn, { BackgroundColor3 = Theme.BgCard }, 0.12)
    end)

    minBtn.MouseButton1Click:Connect(function()
        MenuState.Minimized = not MenuState.Minimized
        minBtn.Text = MenuState.Minimized and "+" or "-"
        contentWrap.Visible = not MenuState.Minimized
        tween_props(main, {
            Size = MenuState.Minimized and UDim2.new(0, 560, 0, 44) or UDim2.new(0, 560, 0, 340),
        }, 0.18)
    end)

    closeBtn.MouseEnter:Connect(function()
        tween_props(closeBtn, { BackgroundColor3 = Color3.fromRGB(78, 22, 28) }, 0.12)
    end)
    closeBtn.MouseLeave:Connect(function()
        tween_props(closeBtn, { BackgroundColor3 = Color3.fromRGB(54, 18, 22) }, 0.12)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        cleanup_esp_storage()
        if MenuState.Gui then
            MenuState.Gui:Destroy()
            MenuState.Gui = nil
        end
    end)

    switch_tab(MenuState.ActiveTab)
    return main
end

local function mount_blox_strike_menu()
    cleanup_esp_storage()

    local parent, parentName = get_gui_root()
    if not parent then
        warn("[BLOX STRIKE UI] Не удалось найти родителя для GUI")
        return
    end

    local existing = parent:FindFirstChild("BloxStrikeModMenu")
    if existing then
        existing:Destroy()
    end

    local sg = Instance.new("ScreenGui")
    sg.Name = "BloxStrikeModMenu"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder = 999999
    sg.Parent = parent

    MenuState.Gui = sg
    build_main_window(sg)

    local launchCmd = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/Hile114/File/refs/heads/main/String.lua%20(2).txt?v=" .. tostring(os.clock())))()'
    local copied = copy_to_clipboard(launchCmd)
    print("[BLOX STRIKE UI] Загружено в " .. tostring(parentName) .. (copied and " | Строка запуска скопирована в буфер" or ""))
end

mount_blox_strike_menu()
