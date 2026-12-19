--!nonstrict
-- VOID PREMIUM | Premium Purple theme | Luau | Roblox executor (Delta / PC / tablet / phone) | UI ONLY
-- No gameplay logic anywhere: every Player/Combat/Visuals/World/Misc control is a visual placeholder.
-- Working features: open/close, tabs, search, UI scale, opacity, themes, animations toggle,
-- sound toggle, save/restore/reset of interface preferences, confirmation dialogs, notifications.

local Players          = game:GetService("Players")
local UIS              = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

-- ============================================================
-- 1. App constants, executor helpers, preferences
-- ============================================================
local APP = {
    Name      = "VOID PREMIUM",
    Version   = "1.0.0",
    Build     = "UI-1",
    Channel   = "Stable",
    Developer = "VOID Studio",
    SaveFile  = "VOID_PREMIUM_settings.json",
    ToggleKey = Enum.KeyCode.RightShift,
}

local BASE_W, BASE_H = 660, 430
local SB_FULL, SB_COMPACT = 176, 64

-- Reads executor globals without referencing them as bare names.
local function ex(name)
    local ok, env = pcall(getfenv)
    if ok and type(env) == "table" then return env[name] end
    return nil
end

local getgenv_fn = ex("getgenv")
local genv = (type(getgenv_fn) == "function" and getgenv_fn()) or _G

-- Re-execution: unload the previous instance first.
if type(genv.VOID_PREMIUM_UNLOAD) == "function" then
    pcall(genv.VOID_PREMIUM_UNLOAD)
end

local DEFAULTS = { Scale = 1, Opacity = 1, Theme = "Violet", Animations = true, Sounds = true }
local Prefs = {}
for k, v in pairs(DEFAULTS) do Prefs[k] = v end

local function clamp_num(v, lo, hi, fallback)
    if type(v) ~= "number" or v ~= v then return fallback end
    return math.clamp(v, lo, hi)
end

local Themes = {
    Violet  = Color3.fromRGB(146, 112, 255),   -- #9270FF
    Crimson = Color3.fromRGB(255, 105, 150),
    Azure   = Color3.fromRGB(92, 170, 255),
    Emerald = Color3.fromRGB(72, 224, 170),
}
-- Secondary accent per theme (Violet = #BBA5FF)
local Themes2 = { Violet = Color3.fromRGB(187, 165, 255) }
for name, col in pairs(Themes) do
    if not Themes2[name] then Themes2[name] = col:Lerp(Color3.new(1, 1, 1), 0.4) end
end
local THEME_ORDER = { "Violet", "Crimson", "Azure", "Emerald" }

local function file_api()
    local wf, rf, isf = ex("writefile"), ex("readfile"), ex("isfile")
    if type(wf) == "function" and type(rf) == "function" and type(isf) == "function" then
        return wf, rf, isf
    end
    return nil
end

local function save_prefs()
    local wf = file_api()
    if not wf then return false end
    local ok = pcall(function() wf(APP.SaveFile, HttpService:JSONEncode(Prefs)) end)
    return ok
end

local function load_prefs()
    local _, rf, isf = file_api()
    if not rf then return end
    local ok, data = pcall(function()
        if isf(APP.SaveFile) then return HttpService:JSONDecode(rf(APP.SaveFile)) end
        return nil
    end)
    if not ok or type(data) ~= "table" then return end
    Prefs.Scale      = clamp_num(data.Scale, 0.7, 1.3, DEFAULTS.Scale)
    Prefs.Opacity    = clamp_num(data.Opacity, 0.4, 1, DEFAULTS.Opacity)
    Prefs.Theme      = (type(data.Theme) == "string" and Themes[data.Theme]) and data.Theme or DEFAULTS.Theme
    Prefs.Animations = (type(data.Animations) == "boolean") and data.Animations or DEFAULTS.Animations
    Prefs.Sounds     = (type(data.Sounds) == "boolean") and data.Sounds or DEFAULTS.Sounds
end
load_prefs()

-- ============================================================
-- 2. Visual toolkit
-- ============================================================
local C = {
    Bg       = Color3.fromRGB(37, 35, 59),     -- #25233B main background
    Panel    = Color3.fromRGB(52, 48, 79),     -- #34304F secondary panels
    Card     = Color3.fromRGB(72, 64, 107),    -- #48406B cards
    Row      = Color3.fromRGB(93, 83, 134),
    RowHover = Color3.fromRGB(110, 98, 156),
    Stroke   = Color3.fromRGB(124, 110, 182),
    Text     = Color3.fromRGB(255, 255, 255),  -- #FFFFFF
    Dim      = Color3.fromRGB(208, 199, 232),  -- #D0C7E8 secondary text
    Light    = Color3.fromRGB(232, 227, 245),  -- #E8E3F5 light UI elements
    Off      = Color3.fromRGB(66, 58, 100),
    Good     = Color3.fromRGB(86, 226, 170),
    Bad      = Color3.fromRGB(255, 98, 128),
    Shadow   = Color3.fromRGB(14, 11, 32),
    White    = Color3.new(1, 1, 1),
}

local accent = Themes[Prefs.Theme]
local accent2 = Themes2[Prefs.Theme]
local themed = {}
local conns = {}
local alive = true

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(conns, c)
    return c
end

-- Registers a function that repaints something with the current accent color.
local function bind_accent(fn)
    table.insert(themed, fn)
    fn(accent, accent2)
end

local function merge(base, extra)
    if extra then for k, v in pairs(extra) do base[k] = v end end
    return base
end

local function new(class, props, children)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else inst[k] = v end
    end
    for _, c in ipairs(children or {}) do c.Parent = inst end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function stroke(color, thickness, transparency)
    return new("UIStroke", {
        Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function pad(l, t, r, b)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t or l),
        PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t or l),
    })
end

local function vlist(gap)
    return new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder })
end

local function label(parent, text, size, color, font, extra)
    return new("TextLabel", merge({
        Parent = parent, BackgroundTransparency = 1, Text = text, TextSize = size,
        TextColor3 = color or C.Text, Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, extra))
end

-- Tween that degrades to an instant property set when animations are disabled.
local function tw(inst, props, dur, style, dir)
    if not Prefs.Animations then
        for k, v in pairs(props) do inst[k] = v end
        return nil
    end
    local t = TweenService:Create(inst,
        TweenInfo.new(dur or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function resolve_parent()
    local gethui_fn = ex("gethui")
    if type(gethui_fn) == "function" then
        local ok, h = pcall(gethui_fn)
        if ok and h then return h end
    end
    local ok = pcall(function() return CoreGui.Name end)
    if ok then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = new("ScreenGui", {
    Name = "VP_" .. tostring(math.random(100000, 999999)),
    ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local protect = ex("syn")
if type(protect) == "table" and type(protect.protect_gui) == "function" then pcall(protect.protect_gui, gui) end
gui.Parent = resolve_parent()

local function click_sound()
    if not Prefs.Sounds then return end
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        s.Volume = 0.35
        s.Parent = gui
        s:Play()
        task.delay(1.5, function() s:Destroy() end)
    end)
end

-- ============================================================
-- 3. Window shell
-- ============================================================
local relayout, set_open, select_tab, notify, confirm, set_theme, refresh_pulse, reset_prefs, unload
local isOpen = false
local compact = false

local holder = new("Frame", {
    Name = "Holder", Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundTransparency = 1, Visible = false,
})
local scaleObj = new("UIScale", { Parent = holder })
local scaleTarget = 1
local animK = new("NumberValue", { Value = 1 })
local function update_scale() scaleObj.Scale = scaleTarget * animK.Value end
connect(animK.Changed, update_scale)

local shadowLayers = {}
for _, def in ipairs({ { 16, 0.88 }, { 9, 0.82 }, { 4, 0.74 } }) do
    local f = new("Frame", { Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8),
        Size = UDim2.new(1, def[1] * 2, 1, def[1] * 2), BackgroundColor3 = C.Shadow, BackgroundTransparency = 1,
        BorderSizePixel = 0 }, { corner(14 + def[1]) })
    table.insert(shadowLayers, { frame = f, base = def[2] })
end
local neon = new("Frame", { Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(1, 10, 1, 10), BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0 }, { corner(19) })
bind_accent(function(a) neon.BackgroundColor3 = a end)
table.insert(shadowLayers, { frame = neon, base = 0.9 })
local function apply_shadow(show)
    for _, l in ipairs(shadowLayers) do
        local target = show and (l.base + (1 - l.base) * (1 - Prefs.Opacity)) or 1
        tw(l.frame, { BackgroundTransparency = target }, 0.25)
    end
end

local win = new("CanvasGroup", {
    Name = "Window", Parent = holder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White,
    BorderSizePixel = 0, GroupTransparency = 1,
}, { corner(14) })
local winGrad = new("UIGradient", { Parent = win, Rotation = 90 })
local winStroke = stroke(accent, 1.5, 0.2)
winStroke.Parent = win
bind_accent(function(a)
    winGrad.Color = ColorSequence.new(C.Bg:Lerp(a, 0.22), C.Bg:Lerp(a, 0.05))
    winStroke.Color = a
end)

-- Sidebar ---------------------------------------------------
local sidebar = new("Frame", {
    Name = "Sidebar", Parent = win, Size = UDim2.new(0, SB_FULL, 1, 0),
    BackgroundColor3 = C.White, BackgroundTransparency = 0, BorderSizePixel = 0, ClipsDescendants = true,
})
local sbGrad = new("UIGradient", { Parent = sidebar, Rotation = 90 })
bind_accent(function(a) sbGrad.Color = ColorSequence.new(C.Panel:Lerp(a, 0.2), C.Panel) end)
new("Frame", { Parent = sidebar, Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = C.Stroke, BorderSizePixel = 0 })

local logoZone = new("Frame", { Parent = sidebar, Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Active = true })
local logoBadge = new("Frame", { Parent = logoZone, Position = UDim2.fromOffset(15, 18), Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = C.White, BorderSizePixel = 0 }, { corner(10) })
local logoGrad = new("UIGradient", { Parent = logoBadge, Rotation = 45 })
bind_accent(function(a, a2) logoGrad.Color = ColorSequence.new(a2, a) end)
label(logoBadge, "V", 18, C.White, Enum.Font.GothamBlack,
    { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
local logoText = new("Frame", { Parent = logoZone, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -62, 1, 0), BackgroundTransparency = 1 })
label(logoText, "VOID", 17, C.Text, Enum.Font.GothamBlack, { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 20) })
local logoSub = label(logoText, "P R E M I U M", 9, C.Dim, Enum.Font.GothamBold, { Position = UDim2.fromOffset(1, 36), Size = UDim2.new(1, 0, 0, 14) })
bind_accent(function(a, a2) logoSub.TextColor3 = a2 end)

local tabList = new("ScrollingFrame", {
    Parent = sidebar, Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 1, -108),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, { vlist(4), pad(8, 4, 8, 4) })

local verLabel = label(sidebar, "v" .. APP.Version, 10, C.Dim, Enum.Font.GothamMedium,
    { Position = UDim2.new(0, 18, 1, -28), Size = UDim2.new(1, -24, 0, 16) })

-- Main area -------------------------------------------------
local main = new("Frame", { Name = "Main", Parent = win, Position = UDim2.new(0, SB_FULL, 0, 0),
    Size = UDim2.new(1, -SB_FULL, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true })
local topbar = new("Frame", { Parent = main, Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1 })
local topLine = new("Frame", { Parent = topbar, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = C.White, BorderSizePixel = 0 })
local topLineGrad = new("UIGradient", { Parent = topLine })
bind_accent(function(a, a2)
    topLineGrad.Color = ColorSequence.new(a2, a)
    topLineGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.75) })
end)

local titleLabel = label(topbar, "Home", 17, C.Text, Enum.Font.GothamBold,
    { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -250, 1, 0), Active = true })

local closeBtn = new("TextButton", { Parent = topbar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.Row, Text = "×", TextSize = 20, Font = Enum.Font.GothamBold,
    TextColor3 = C.Text, AutoButtonColor = false }, { corner(9) })
connect(closeBtn.MouseEnter, function() tw(closeBtn, { BackgroundColor3 = C.Bad }, 0.12) end)
connect(closeBtn.MouseLeave, function() tw(closeBtn, { BackgroundColor3 = C.Row }, 0.12) end)

local searchBox = new("TextBox", { Parent = topbar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0),
    Size = UDim2.fromOffset(190, 34), BackgroundColor3 = C.Row, Text = "", PlaceholderText = "Search…",
    PlaceholderColor3 = C.Dim, TextColor3 = C.Text, Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left }, { corner(9), pad(12, 0, 8, 0) })
local searchStroke = stroke(C.Stroke, 1)
searchStroke.Parent = searchBox
connect(searchBox.Focused, function() tw(searchStroke, { Color = accent }, 0.15) end)
connect(searchBox.FocusLost, function() tw(searchStroke, { Color = C.Stroke }, 0.15) end)

local content = new("Frame", { Parent = main, Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54),
    BackgroundTransparency = 1, ClipsDescendants = true })
local noResults = label(content, "", 13, C.Dim, Enum.Font.GothamMedium,
    { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false })

-- Tooltip ---------------------------------------------------
local tip = new("TextLabel", { Parent = gui, Visible = false, ZIndex = 100, AutomaticSize = Enum.AutomaticSize.XY,
    BackgroundColor3 = C.Panel, TextColor3 = C.Text, Font = Enum.Font.Gotham, TextSize = 12, Text = "",
    BorderSizePixel = 0 }, { corner(7), stroke(C.Stroke, 1), pad(10, 6) })
local function move_tip()
    local m = UIS:GetMouseLocation()
    local vp = gui.AbsoluteSize
    tip.Position = UDim2.fromOffset(
        math.clamp(m.X + 14, 4, math.max(4, vp.X - tip.AbsoluteSize.X - 6)),
        math.clamp(m.Y + 16, 4, math.max(4, vp.Y - tip.AbsoluteSize.Y - 6)))
end
local function show_tip(text) tip.Text = text; tip.Visible = true; move_tip() end
local function hide_tip() tip.Visible = false end

-- Notifications ---------------------------------------------
local notifHolder = new("Frame", { Parent = gui, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14),
    Size = UDim2.fromOffset(280, 320), BackgroundTransparency = 1 },
    { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 8) }) })
local notifCount = 0

function notify(title, text, color, duration)
    notifCount += 1
    local wrap = new("Frame", { Parent = notifHolder, Size = UDim2.fromOffset(280, 62), BackgroundTransparency = 1,
        ClipsDescendants = true, LayoutOrder = notifCount })
    local card = new("Frame", { Parent = wrap, Position = UDim2.fromOffset(300, 0), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.Card, BorderSizePixel = 0 }, { corner(10), stroke(C.Stroke, 1) })
    local bar = new("Frame", { Parent = card, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 3, 1, -20),
        BackgroundColor3 = color or accent, BorderSizePixel = 0 }, { corner(2) })
    if not color then bind_accent(function(a) bar.BackgroundColor3 = a end) end
    label(card, title, 13, C.Text, Enum.Font.GothamBold, { Position = UDim2.fromOffset(20, 9), Size = UDim2.new(1, -28, 0, 18) })
    label(card, text, 11, C.Dim, Enum.Font.Gotham, { Position = UDim2.fromOffset(20, 29), Size = UDim2.new(1, -28, 0, 24), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
    tw(card, { Position = UDim2.fromOffset(0, 0) }, 0.3)
    task.delay(duration or 3, function()
        if card.Parent then
            tw(card, { Position = UDim2.fromOffset(300, 0) }, 0.25)
            task.wait(0.3)
            wrap:Destroy()
        end
    end)
end

-- Confirmation dialog ---------------------------------------
local dialogOpen = false

local function make_button(parent, text, primary, danger)
    local b = new("TextButton", { Parent = parent, BackgroundColor3 = C.White, Text = text, TextSize = 13,
        Font = Enum.Font.GothamBold, TextColor3 = C.White, AutoButtonColor = false }, { corner(9) })
    local g = new("UIGradient", { Parent = b, Rotation = 90 })
    local st = stroke(C.Light, 1, 0.55)
    st.Parent = b
    if danger then
        g.Color = ColorSequence.new(Color3.fromRGB(255, 128, 152), Color3.fromRGB(222, 60, 96))
    elseif primary then
        bind_accent(function(a, a2) g.Color = ColorSequence.new(a:Lerp(a2, 0.25), a:Lerp(C.Bg, 0.2)) end)
    else
        g.Color = ColorSequence.new(C.RowHover, C.Row)
    end
    connect(b.MouseEnter, function() tw(b, { BackgroundTransparency = 0.12 }, 0.1) end)
    connect(b.MouseLeave, function() tw(b, { BackgroundTransparency = 0 }, 0.1) end)
    return b
end

function confirm(title, body, yesText, onYes, danger)
    if dialogOpen then return end
    dialogOpen = true
    local overlay = new("Frame", { Parent = win, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Shadow,
        BackgroundTransparency = 1, ZIndex = 50, Active = true, BorderSizePixel = 0 })
    local box = new("CanvasGroup", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14),
        Size = UDim2.fromOffset(320, 158), BackgroundColor3 = C.Card, GroupTransparency = 1 }, { corner(14), stroke(C.Stroke, 1) })
    label(box, title, 16, C.Text, Enum.Font.GothamBold, { Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 22) })
    label(box, body, 12, C.Dim, Enum.Font.Gotham, { Position = UDim2.fromOffset(20, 44), Size = UDim2.new(1, -40, 0, 44),
        TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
    local cancel = make_button(box, "Cancel", false, false)
    cancel.Position, cancel.Size = UDim2.new(0, 20, 1, -56), UDim2.new(0.5, -26, 0, 38)
    local yes = make_button(box, yesText or "Confirm", true, danger)
    yes.Position, yes.Size = UDim2.new(0.5, 6, 1, -56), UDim2.new(0.5, -26, 0, 38)
    tw(overlay, { BackgroundTransparency = 0.45 }, 0.18)
    tw(box, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.22)
    local function close()
        tw(overlay, { BackgroundTransparency = 1 }, 0.15)
        tw(box, { GroupTransparency = 1 }, 0.15)
        task.delay(0.18, function() overlay:Destroy(); dialogOpen = false end)
    end
    connect(cancel.MouseButton1Click, function() click_sound(); close() end)
    connect(yes.MouseButton1Click, function()
        click_sound(); close()
        local ok, err = pcall(onYes)
        if not ok then notify("Error", tostring(err), C.Bad) end
    end)
end

-- ============================================================
-- 4. Pages, cards and controls
-- ============================================================
local TAB_DEFS = {
    { id = "Home",     label = "Home",     mono = "HM" },
    { id = "Player",   label = "Player",   mono = "PL" },
    { id = "Combat",   label = "Combat",   mono = "CB" },
    { id = "Visuals",  label = "Visuals",  mono = "VS" },
    { id = "World",    label = "World",    mono = "WD" },
    { id = "Misc",     label = "Misc",     mono = "MS" },
    { id = "Settings", label = "Settings", mono = "ST" },
}

local Pages = {}
local tabButtons = {}
local current = nil
local H, S = {}, {}   -- handles: Home / Settings controls

local function make_page(id)
    local group = new("CanvasGroup", { Name = id, Parent = content, BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1), Visible = false, GroupTransparency = 1 })
    local scroller = new("ScrollingFrame", { Parent = group, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y }, { vlist(10), pad(14, 12, 14, 14) })
    bind_accent(function(a, a2) scroller.ScrollBarImageColor3 = a2 end)
    local page = { id = id, group = group, scroller = scroller, rows = {}, cards = {}, keywords = {} }
    Pages[id] = page
    return page
end

local function make_card(page, title, subtitle)
    local frame = new("Frame", { Parent = page.scroller, BackgroundColor3 = C.White, BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = #page.cards + 1 },
        { corner(12), stroke(C.Stroke, 1, 0.25), vlist(6), pad(12) })
    local cardGrad = new("UIGradient", { Parent = frame, Rotation = 90 })
    bind_accent(function(a) cardGrad.Color = ColorSequence.new(C.Card:Lerp(a, 0.16), C.Card) end)
    label(frame, title, 14, C.Text, Enum.Font.GothamBold, { Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 0 })
    if subtitle then
        label(frame, subtitle, 11, C.Dim, Enum.Font.Gotham, { Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 1 })
    end
    local card = { frame = frame, page = page, title = title, nextOrder = 2 }
    table.insert(page.cards, card)
    table.insert(page.keywords, title)
    return card
end

local function make_row(card, name, height, tip_text)
    local frame = new("Frame", { Parent = card.frame, BackgroundColor3 = C.Row, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height), LayoutOrder = card.nextOrder, ClipsDescendants = true }, { corner(9), stroke(C.Stroke, 1, 0.6) })
    card.nextOrder += 1
    local nameLabel = label(frame, name, 13, C.Text, Enum.Font.GothamMedium,
        { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -120, 0, 44) })
    local hit = new("TextButton", { Parent = frame, Name = "Hit", BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2 })
    connect(hit.MouseEnter, function()
        tw(frame, { BackgroundColor3 = C.RowHover }, 0.12)
        if tip_text then show_tip(tip_text) end
    end)
    connect(hit.MouseLeave, function()
        tw(frame, { BackgroundColor3 = C.Row }, 0.12)
        hide_tip()
    end)
    connect(hit.MouseMoved, function() if tip.Visible then move_tip() end end)
    table.insert(card.page.rows, { frame = frame, name = name, card = card })
    table.insert(card.page.keywords, name)
    return { frame = frame, hit = hit, label = nameLabel, card = card }
end

local UI = {}

function UI.toggle(card, o)
    local r = make_row(card, o.Name, 44, o.Tip)
    local pill = new("Frame", { Parent = r.frame, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(42, 22), BackgroundColor3 = C.Off, BorderSizePixel = 0 }, { corner(11) })
    local pillStroke = stroke(accent2, 1.5, 1)
    pillStroke.Parent = pill
    local knob = new("Frame", { Parent = pill, Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = C.White, BorderSizePixel = 0 }, { corner(8) })
    local state = false
    local function paint()
        tw(pill, { BackgroundColor3 = state and accent or C.Off }, 0.18)
        tw(pillStroke, { Transparency = state and 0.2 or 1 }, 0.18)
        tw(knob, { Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, 0.18)
    end
    bind_accent(function(a, a2) pillStroke.Color = a2; if state then pill.BackgroundColor3 = a end end)
    local function set(v, silent)
        state = v and true or false
        paint()
        if not silent and o.OnChange then
            local ok, err = pcall(o.OnChange, state)
            if not ok then notify("Error", tostring(err), C.Bad) end
        end
    end
    connect(r.hit.MouseButton1Click, function() click_sound(); set(not state) end)
    set(o.Default or false, true)
    return { Set = set, Get = function() return state end }
end

function UI.slider(card, o)
    local r = make_row(card, o.Name, 58, o.Tip)
    r.label.Size = UDim2.new(1, -110, 0, 36)
    local lo, hi, step, suffix = o.Min or 0, o.Max or 100, o.Step or 1, o.Suffix or ""
    local valLbl = label(r.frame, "", 12, C.Dim, Enum.Font.GothamMedium, { AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(80, 36), TextXAlignment = Enum.TextXAlignment.Right })
    local grab = new("TextButton", { Parent = r.frame, BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Position = UDim2.new(0, 14, 0, 32), Size = UDim2.new(1, -28, 0, 22), ZIndex = 3 })
    local track = new("Frame", { Parent = grab, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = C.Off, BorderSizePixel = 0 }, { corner(3) })
    local fill = new("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BorderSizePixel = 0 }, { corner(3) })
    local fillGrad = new("UIGradient", { Parent = fill })
    new("Frame", { Parent = fill, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.Light, BorderSizePixel = 0 }, { corner(7) })
    bind_accent(function(a, a2) fillGrad.Color = ColorSequence.new(a, a2) end)
    local value = lo
    local function set(v, silent)
        v = math.clamp(math.floor((v - lo) / step + 0.5) * step + lo, lo, hi)
        value = v
        fill.Size = UDim2.fromScale((v - lo) / (hi - lo), 1)
        valLbl.Text = tostring(math.floor(v * 100 + 0.5) / 100) .. suffix
        if not silent and o.OnChange then
            local ok, err = pcall(o.OnChange, v)
            if not ok then notify("Error", tostring(err), C.Bad) end
        end
    end
    local dragging = false
    local function from_input(input)
        local w = math.max(1, grab.AbsoluteSize.X)
        set(lo + (hi - lo) * math.clamp((input.Position.X - grab.AbsolutePosition.X) / w, 0, 1))
    end
    connect(grab.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            card.page.scroller.ScrollingEnabled = false
            from_input(input)
        end
    end)
    connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            from_input(input)
        end
    end)
    connect(UIS.InputEnded, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            card.page.scroller.ScrollingEnabled = true
        end
    end)
    set(o.Default or lo, true)
    return { Set = set, Get = function() return value end }
end

function UI.dropdown(card, o)
    local r = make_row(card, o.Name, 44, o.Tip)
    r.label.Size = UDim2.new(1, -190, 0, 44)
    r.hit.Size = UDim2.new(1, 0, 0, 44)
    local opts = o.Options or {}
    local valLbl = label(r.frame, "", 12, accent, Enum.Font.GothamMedium, { AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -34, 0, 0), Size = UDim2.fromOffset(140, 44), TextXAlignment = Enum.TextXAlignment.Right })
    local chevron = label(r.frame, "v", 12, C.Dim, Enum.Font.GothamBold, { AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(16, 44), TextXAlignment = Enum.TextXAlignment.Center })
    bind_accent(function(a, a2) valLbl.TextColor3 = a2 end)
    local selected
    local buttons = {}
    local function paint_options()
        for opt, b in pairs(buttons) do
            b.TextColor3 = (opt == selected) and accent2 or C.Text
        end
    end
    bind_accent(function() paint_options() end)
    local open = false
    local function set_open_state(v)
        open = v
        tw(r.frame, { Size = UDim2.new(1, 0, 0, open and (52 + #opts * 34) or 44) }, 0.2)
        tw(chevron, { Rotation = open and 180 or 0 }, 0.2)
    end
    local function set(v, silent)
        selected = v
        valLbl.Text = tostring(v or "")
        paint_options()
        if not silent and o.OnChange then
            local ok, err = pcall(o.OnChange, v)
            if not ok then notify("Error", tostring(err), C.Bad) end
        end
    end
    for i, opt in ipairs(opts) do
        local b = new("TextButton", { Parent = r.frame, Position = UDim2.new(0, 8, 0, 48 + (i - 1) * 34),
            Size = UDim2.new(1, -16, 0, 32), BackgroundColor3 = C.Panel, BackgroundTransparency = 1,
            Text = tostring(opt), TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = C.Text,
            AutoButtonColor = false, ZIndex = 3 }, { corner(8) })
        buttons[opt] = b
        connect(b.MouseEnter, function() tw(b, { BackgroundTransparency = 0 }, 0.1) end)
        connect(b.MouseLeave, function() tw(b, { BackgroundTransparency = 1 }, 0.1) end)
        connect(b.MouseButton1Click, function() click_sound(); set(opt); set_open_state(false) end)
    end
    connect(r.hit.MouseButton1Click, function() click_sound(); set_open_state(not open) end)
    set(o.Default or opts[1], true)
    return { Set = set, Get = function() return selected end }
end

function UI.button(card, o)
    local r = make_row(card, o.Name, 44, o.Tip)
    local btn = make_button(r.frame, o.Text or "Run", not o.Danger, o.Danger)
    btn.AnchorPoint, btn.Position, btn.Size, btn.ZIndex = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(104, 30), 3
    connect(btn.MouseButton1Click, function()
        click_sound()
        if o.OnClick then
            local ok, err = pcall(o.OnClick)
            if not ok then notify("Error", tostring(err), C.Bad) end
        end
    end)
    return btn
end

function UI.info(card, name, value, tip_text)
    local r = make_row(card, name, 38, tip_text)
    r.label.Size = UDim2.new(0.5, -14, 0, 38)
    local v = label(r.frame, tostring(value), 12, C.Dim, Enum.Font.GothamMedium, { AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0.5, -14, 0, 38), TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd })
    return { Set = function(t) v.Text = tostring(t) end, Label = v }
end

-- ---------------- Home ----------------
local function build_home()
    local page = make_page("Home")
    local name = LocalPlayer and LocalPlayer.DisplayName or "User"
    local user = LocalPlayer and LocalPlayer.Name or "user"

    local hero = new("Frame", { Parent = page.scroller, BackgroundColor3 = C.White, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 132), LayoutOrder = 0 }, { corner(12), stroke(C.Stroke, 1) })
    local heroGrad = new("UIGradient", { Parent = hero, Rotation = 25 })
    bind_accent(function(a) heroGrad.Color = ColorSequence.new(a:Lerp(C.Card, 0.3), C.Card:Lerp(a, 0.12)) end)
    local big = label(hero, "VOID", 42, C.White, Enum.Font.GothamBlack, { Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -120, 0, 48) })
    local bigGrad = new("UIGradient", { Parent = big })
    bigGrad.Color = ColorSequence.new(C.White, C.Light)
    local sub = label(hero, "P R E M I U M", 12, C.Dim, Enum.Font.GothamBold, { Position = UDim2.fromOffset(22, 60), Size = UDim2.new(1, -120, 0, 16) })
    sub.TextColor3 = C.Light
    label(hero, "Welcome back, " .. name .. ".", 14, C.Text, Enum.Font.GothamBold, { Position = UDim2.fromOffset(22, 86), Size = UDim2.new(1, -44, 0, 18) })
    label(hero, "Your interface is ready. Preferences are stored locally.", 11, C.Dim, Enum.Font.Gotham, { Position = UDim2.fromOffset(22, 106), Size = UDim2.new(1, -44, 0, 14) })
    local chip = new("Frame", { Parent = hero, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16),
        Size = UDim2.fromOffset(74, 24), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, { corner(12), stroke(C.Stroke, 1) })
    label(chip, "v" .. APP.Version, 11, C.Text, Enum.Font.GothamBold, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    table.insert(page.keywords, "welcome")
    table.insert(page.keywords, APP.Name)

    -- Profile
    local profile = make_card(page, "Profile", "Signed-in user")
    local pr = make_row(profile, "Profile", 64, "Your Roblox account name")
    pr.label.Visible = false
    local avatar = new("Frame", { Parent = pr.frame, Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(40, 40),
        BackgroundColor3 = accent, BorderSizePixel = 0 }, { corner(20) })
    bind_accent(function(a) avatar.BackgroundColor3 = a end)
    label(avatar, string.upper(string.sub(name, 1, 1)), 18, C.White, Enum.Font.GothamBlack, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    label(pr.frame, name, 14, C.Text, Enum.Font.GothamBold, { Position = UDim2.fromOffset(62, 11), Size = UDim2.new(1, -190, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd })
    label(pr.frame, "@" .. user, 11, C.Dim, Enum.Font.Gotham, { Position = UDim2.fromOffset(62, 32), Size = UDim2.new(1, -190, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
    local badge = new("Frame", { Parent = pr.frame, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(104, 24), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, { corner(12) })
    local badgeStroke = stroke(accent, 1, 0.3); badgeStroke.Parent = badge
    local badgeText = label(badge, "Premium Member", 10, accent, Enum.Font.GothamBold, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    bind_accent(function(a, a2) badgeStroke.Color = a2; badgeText.TextColor3 = a2 end)

    -- Status
    local status = make_card(page, "Status", "Live interface state")
    local sr = make_row(status, "Interface Status", 44, "The interface is running normally")
    local dot = new("Frame", { Parent = sr.frame, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -76, 0.5, 0),
        Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.Good, BorderSizePixel = 0 }, { corner(4) })
    label(sr.frame, "Online", 12, C.Good, Enum.Font.GothamBold, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0),
        Size = UDim2.fromOffset(54, 44), TextXAlignment = Enum.TextXAlignment.Right })
    H.dot = dot
    H.uptime = UI.info(status, "Session Uptime", "00:00:00", "Time since the interface was loaded")
    UI.info(status, "Build Type", "UI only", "This build contains no gameplay modules")

    -- Version
    local ver = make_card(page, "Version", "Release information")
    UI.info(ver, "Version", APP.Version)
    UI.info(ver, "Build", APP.Build)
    UI.info(ver, "Channel", APP.Channel)

    -- Menu info
    local info = make_card(page, "Menu Information", "Current interface configuration")
    UI.info(info, "Toggle Key", APP.ToggleKey.Name, "Press this key to show or hide the menu")
    UI.info(info, "Sections", tostring(#TAB_DEFS))
    H.theme = UI.info(info, "Active Theme", Prefs.Theme)
    H.scale = UI.info(info, "Interface Scale", string.format("%d%%", Prefs.Scale * 100 + 0.5))

    -- Developer
    local dev = make_card(page, "Developer", "Credits")
    UI.info(dev, "Developer", APP.Developer)
    UI.info(dev, "Role", "Interface design and engineering")
end

-- ---------------- Placeholder sections ----------------
local PLACEHOLDERS = {
    Player = {
        { "Player Settings",    { { "toggle", "Switch A" }, { "toggle", "Switch B" } } },
        { "Movement Settings",  { { "slider", "Value A" }, { "toggle", "Switch C" }, { "dropdown", "Mode A" } } },
        { "Character Settings", { { "dropdown", "Preset" }, { "slider", "Value B" } } },
        { "Other Settings",     { { "toggle", "Switch D" }, { "button", "Action A" } } },
    },
    Combat = {
        { "Combat Settings",  { { "toggle", "Switch E" }, { "slider", "Value C" } } },
        { "Weapon Settings",  { { "dropdown", "Preset B" }, { "toggle", "Switch F" }, { "slider", "Value D" } } },
        { "General Settings", { { "toggle", "Switch G" }, { "button", "Action B" } } },
    },
    Visuals = {
        { "Visual Settings",    { { "toggle", "Switch H" }, { "dropdown", "Style A" } } },
        { "Display Settings",   { { "slider", "Value E" }, { "slider", "Value F" } } },
        { "Interface Settings", { { "toggle", "Switch I" }, { "dropdown", "Style B" }, { "button", "Action C" } } },
    },
    World = {
        { "Environment",    { { "slider", "Value G" }, { "dropdown", "Preset C" } } },
        { "World Settings", { { "toggle", "Switch J" }, { "slider", "Value H" } } },
        { "Other Settings", { { "toggle", "Switch K" }, { "button", "Action D" } } },
    },
    Misc = {
        { "Miscellaneous",       { { "toggle", "Switch L" }, { "dropdown", "Mode B" } } },
        { "Experimental",        { { "toggle", "Switch M" }, { "slider", "Value I" } } },
        { "Additional Settings", { { "dropdown", "Preset D" }, { "button", "Action E" } } },
    },
}

local function placeholder_notice()
    notify("Placeholder", "This control is a visual placeholder with no function.", nil, 2.5)
end

local function build_placeholder(id)
    local page = make_page(id)
    for _, def in ipairs(PLACEHOLDERS[id]) do
        local card = make_card(page, def[1], "Interface preview. No modules attached.")
        for _, item in ipairs(def[2]) do
            local kind, name = item[1], item[2]
            if kind == "toggle" then
                UI.toggle(card, { Name = name })
            elseif kind == "slider" then
                UI.slider(card, { Name = name, Min = 0, Max = 100, Default = 50, Step = 1 })
            elseif kind == "dropdown" then
                UI.dropdown(card, { Name = name, Options = { "Standard", "Alternate", "Custom" } })
            elseif kind == "button" then
                UI.button(card, { Name = name, Text = "Run", OnClick = placeholder_notice })
            end
        end
    end
end

-- ---------------- Settings (real, interface-only) ----------------
local function build_settings()
    local page = make_page("Settings")

    local ui = make_card(page, "Interface", "Appearance of this menu")
    S.scale = UI.slider(ui, { Name = "UI Scale", Min = 70, Max = 130, Step = 5, Suffix = "%",
        Default = math.floor(Prefs.Scale * 100 + 0.5), Tip = "On small screens the menu is fitted automatically",
        OnChange = function(v) Prefs.Scale = v / 100; relayout() end })
    S.opacity = UI.slider(ui, { Name = "UI Opacity", Min = 40, Max = 100, Step = 5, Suffix = "%",
        Default = math.floor(Prefs.Opacity * 100 + 0.5),
        OnChange = function(v) Prefs.Opacity = v / 100; if isOpen then win.GroupTransparency = 1 - Prefs.Opacity; apply_shadow(true) end end })
    S.theme = UI.dropdown(ui, { Name = "Theme", Options = THEME_ORDER, Default = Prefs.Theme,
        OnChange = function(v) set_theme(v) end })

    local beh = make_card(page, "Behavior", "Motion and feedback")
    S.anim = UI.toggle(beh, { Name = "Animations", Default = Prefs.Animations, Tip = "Smooth transitions and glow effects",
        OnChange = function(v) Prefs.Animations = v; refresh_pulse() end })
    S.sound = UI.toggle(beh, { Name = "Sound Effects", Default = Prefs.Sounds, Tip = "Short click sound on interaction",
        OnChange = function(v) Prefs.Sounds = v end })

    local pref = make_card(page, "Preferences", "Stored in your executor workspace")
    UI.button(pref, { Name = "Save Preferences", Text = "Save", OnClick = function()
        if save_prefs() then
            notify("Saved", "Interface preferences were saved.", C.Good)
        else
            notify("Not saved", "This executor has no file access (writefile).", C.Bad, 4)
        end
    end })
    UI.button(pref, { Name = "Reset Interface", Text = "Reset", Danger = true, OnClick = function()
        confirm("Reset interface?", "Scale, opacity, theme and behavior return to their defaults.", "Reset", reset_prefs, true)
    end })
    UI.button(pref, { Name = "Unload Interface", Text = "Unload", Danger = true, OnClick = function()
        confirm("Unload VOID PREMIUM?", "The menu is removed completely until you execute the script again.", "Unload", function() unload() end, true)
    end })
end

for _, def in ipairs(TAB_DEFS) do
    if def.id == "Home" then build_home()
    elseif def.id == "Settings" then build_settings()
    else build_placeholder(def.id) end
end

-- ============================================================
-- 5. Tabs, search, theme, layout, open/close
-- ============================================================
local function paint_tabs()
    for id, b in pairs(tabButtons) do
        local sel = (id == current)
        b.frame.BackgroundColor3 = accent
        tw(b.frame, { BackgroundTransparency = sel and 0.55 or 1 }, 0.18)
        tw(b.badge, { BackgroundColor3 = sel and accent or C.Card }, 0.18)
        tw(b.label, { TextColor3 = sel and C.Text or C.Dim }, 0.18)
        tw(b.bar, { BackgroundTransparency = sel and 0 or 1 }, 0.18)
    end
end
bind_accent(function() paint_tabs() end)

for i, def in ipairs(TAB_DEFS) do
    local frame = new("TextButton", { Parent = tabList, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = i,
        BackgroundColor3 = C.Row, BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, { corner(10) })
    local bar = new("Frame", { Parent = frame, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 18), BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0 }, { corner(2) })
    bind_accent(function(a) bar.BackgroundColor3 = a end)
    local badge = new("Frame", { Parent = frame, Position = UDim2.fromOffset(9, 6), Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = C.Row, BorderSizePixel = 0 }, { corner(8) })
    label(badge, def.mono, 10, C.White, Enum.Font.GothamBold, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    local nameLbl = label(frame, def.label, 13, C.Dim, Enum.Font.GothamMedium, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -56, 1, 0) })
    tabButtons[def.id] = { frame = frame, badge = badge, label = nameLbl, bar = bar, def = def }
    connect(frame.MouseEnter, function()
        if current ~= def.id then tw(frame, { BackgroundTransparency = 0.85 }, 0.1) end
    end)
    connect(frame.MouseLeave, function()
        if current ~= def.id then tw(frame, { BackgroundTransparency = 1 }, 0.1) end
    end)
    connect(frame.MouseButton1Click, function() click_sound(); select_tab(def.id) end)
end

function select_tab(id)
    if current == id or not Pages[id] then return end
    local prev = current and Pages[current]
    if prev then prev.group.Visible = false end
    current = id
    local p = Pages[id]
    noResults.Visible = false
    p.group.Position = UDim2.fromOffset(0, 12)
    p.group.GroupTransparency = 1
    p.group.Visible = true
    tw(p.group, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.28)
    titleLabel.Text = tabButtons[id].def.label
    paint_tabs()
end

local function apply_search()
    local q = string.lower(searchBox.Text)
    local first = nil
    local currentVisible = false
    for _, def in ipairs(TAB_DEFS) do
        local page = Pages[def.id]
        local tabHit = (q == "") or (string.find(string.lower(def.label), q, 1, true) ~= nil)
        local anyRow = false
        for _, card in ipairs(page.cards) do
            local cardHit = tabHit or (string.find(string.lower(card.title), q, 1, true) ~= nil)
            local cardAny = cardHit
            for _, row in ipairs(page.rows) do
                if row.card == card then
                    local rowHit = cardHit or (string.find(string.lower(row.name), q, 1, true) ~= nil)
                    row.frame.Visible = rowHit
                    if rowHit then cardAny = true end
                end
            end
            card.frame.Visible = cardAny
            if cardAny then anyRow = true end
        end
        local match = tabHit or anyRow
        tabButtons[def.id].frame.Visible = match
        if match then
            first = first or def.id
            if def.id == current then currentVisible = true end
        end
    end
    if first == nil then
        local prev = current and Pages[current]
        if prev then prev.group.Visible = false end
        current = nil
        paint_tabs()
        noResults.Text = "No results for “" .. searchBox.Text .. "”"
        noResults.Visible = true
    elseif not currentVisible then
        current = nil
        select_tab(first)
    else
        noResults.Visible = false
    end
end
connect(searchBox:GetPropertyChangedSignal("Text"), apply_search)

function set_theme(name)
    if not Themes[name] then return end
    Prefs.Theme = name
    accent = Themes[name]
    accent2 = Themes2[name]
    for _, fn in ipairs(themed) do pcall(fn, accent, accent2) end
    if H.theme then H.theme.Set(name) end
end

local pulseTween = nil
function refresh_pulse()
    if pulseTween then pulseTween:Cancel(); pulseTween = nil end
    if H.dot then
        H.dot.BackgroundTransparency = 0
        if Prefs.Animations then
            pulseTween = TweenService:Create(H.dot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { BackgroundTransparency = 0.65 })
            pulseTween:Play()
        end
    end
end

function relayout()
    local vp = gui.AbsoluteSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local fitMax = math.min((vp.X - 16) / BASE_W, (vp.Y - 16) / BASE_H)
    local base = math.min(1, fitMax)
    scaleTarget = math.max(0.3, math.min(base * Prefs.Scale, fitMax))
    update_scale()
    compact = vp.X < 820
    local sbw = compact and SB_COMPACT or SB_FULL
    tw(sidebar, { Size = UDim2.new(0, sbw, 1, 0) }, 0.2)
    tw(main, { Position = UDim2.new(0, sbw, 0, 0), Size = UDim2.new(1, -sbw, 1, 0) }, 0.2)
    logoText.Visible = not compact
    verLabel.Visible = not compact
    for _, b in pairs(tabButtons) do b.label.Visible = not compact end
    local searchW = compact and 128 or 190
    searchBox.Size = UDim2.fromOffset(searchW, 34)
    titleLabel.Size = UDim2.new(1, -(searchW + 76), 1, 0)
    if H.scale then H.scale.Set(string.format("%d%%", Prefs.Scale * 100 + 0.5)) end
end

function set_open(v)
    if v == isOpen then return end
    isOpen = v
    hide_tip()
    if v then
        holder.Visible = true
        if Prefs.Animations then
            animK.Value = 0.92
            win.GroupTransparency = 1
        end
        tw(animK, { Value = 1 }, 0.28, Enum.EasingStyle.Back)
        tw(win, { GroupTransparency = 1 - Prefs.Opacity }, 0.25)
        apply_shadow(true)
    else
        tw(animK, { Value = 0.94 }, 0.2)
        tw(win, { GroupTransparency = 1 }, 0.18)
        apply_shadow(false)
        task.delay(Prefs.Animations and 0.22 or 0, function()
            if not isOpen and alive then holder.Visible = false; animK.Value = 1 end
        end)
    end
end

function reset_prefs()
    for k, v in pairs(DEFAULTS) do Prefs[k] = v end
    S.scale.Set(DEFAULTS.Scale * 100, true)
    S.opacity.Set(DEFAULTS.Opacity * 100, true)
    S.theme.Set(DEFAULTS.Theme, true)
    S.anim.Set(DEFAULTS.Animations, true)
    S.sound.Set(DEFAULTS.Sounds, true)
    set_theme(DEFAULTS.Theme)
    holder.Position = UDim2.fromScale(0.5, 0.5)
    if isOpen then win.GroupTransparency = 1 - Prefs.Opacity; apply_shadow(true) end
    relayout()
    refresh_pulse()
    notify("Interface reset", "All interface settings are back to defaults.", C.Good)
end

function unload()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    pcall(function() gui:Destroy() end)
    genv.VOID_PREMIUM_UNLOAD = nil
end

-- ============================================================
-- 6. Dragging, floating button, input
-- ============================================================
local function make_draggable(handle, target, on_tap, after)
    local dragging, startPt, origin, travel = false, Vector2.zero, nil, 0
    connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPt = Vector2.new(input.Position.X, input.Position.Y)
            origin = target.Position
            travel = 0
        end
    end)
    connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = Vector2.new(input.Position.X, input.Position.Y) - startPt
            travel = math.max(travel, d.Magnitude)
            target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    connect(UIS.InputEnded, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if travel < 6 and on_tap then on_tap() end
            if after then after() end
        end
    end)
end

make_draggable(titleLabel, holder)
make_draggable(logoZone, holder)

local float = new("Frame", { Name = "Float", Parent = gui, Size = UDim2.fromOffset(52, 52), Position = UDim2.new(0, 16, 0.5, -26),
    BackgroundColor3 = C.Card, BorderSizePixel = 0, ZIndex = 5 }, { corner(26) })
local floatStroke = stroke(accent, 1.5, 0.1); floatStroke.Parent = float
local glow = new("Frame", { Parent = float, Position = UDim2.fromOffset(-3, -3), Size = UDim2.fromOffset(58, 58),
    BackgroundTransparency = 1 }, { corner(29) })
local glowStroke = stroke(accent, 5, 0.82); glowStroke.Parent = glow
local floatLetter = label(float, "V", 22, C.White, Enum.Font.GothamBlack, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
local floatGrad = new("UIGradient", { Parent = floatLetter })
bind_accent(function(a, a2)
    floatStroke.Color = a; glowStroke.Color = a
    floatGrad.Color = ColorSequence.new(a2, C.White)
end)
local floatBtn = new("TextButton", { Parent = float, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6 })

local function clamp_float()
    local vp = gui.AbsoluteSize
    local p = float.AbsolutePosition
    float.Position = UDim2.fromOffset(math.clamp(p.X, 8, math.max(8, vp.X - 60)), math.clamp(p.Y, 8, math.max(8, vp.Y - 60)))
end
make_draggable(floatBtn, float, function() click_sound(); set_open(not isOpen) end, clamp_float)

connect(closeBtn.MouseButton1Click, function() click_sound(); set_open(false) end)
connect(UIS.InputBegan, function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == APP.ToggleKey then
        set_open(not isOpen)
    end
end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function() relayout(); clamp_float() end)

-- Uptime ticker
task.spawn(function()
    local t0 = os.clock()
    while alive do
        task.wait(1)
        if not alive then break end
        local s = math.floor(os.clock() - t0)
        if H.uptime then H.uptime.Set(string.format("%02d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)) end
    end
end)

-- ============================================================
-- 7. Start
-- ============================================================
genv.VOID_PREMIUM_UNLOAD = unload
relayout()
select_tab("Home")
refresh_pulse()
set_open(true)
notify(APP.Name, "Loaded. Press " .. APP.ToggleKey.Name .. " or tap the V button to toggle.", nil, 3.5)
