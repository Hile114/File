-- Luau | Roblox executor (Delta / mobile + PC) | Blox Strike | UI only, no features
-- Elements: Toggle, Slider, Dropdown, Keybind, Button, Label, Search, Notify

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")

local Library = { Flags = {}, _conns = {}, _items = {}, _binds = {} }

local Theme = {
    Bg      = Color3.fromRGB(16, 16, 20),
    Panel   = Color3.fromRGB(24, 24, 30),
    Row     = Color3.fromRGB(32, 32, 40),
    Stroke  = Color3.fromRGB(52, 52, 66),
    Text    = Color3.fromRGB(235, 235, 242),
    Dim     = Color3.fromRGB(140, 140, 156),
    Accent  = Color3.fromRGB(120, 90, 255),
    Off     = Color3.fromRGB(60, 60, 74),
}

local function make(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if parent then o.Parent = parent end
    return o
end

local function tween(o, props, t)
    TweenService:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function corner(r) return make("UICorner", { CornerRadius = UDim.new(0, r or 8) }) end
local function stroke(c, t) return make("UIStroke", { Color = c or Theme.Stroke, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Library._conns, c)
    return c
end

local function ui_parent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok = pcall(function() return CoreGui.Name end)
    if ok then return CoreGui end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function key_name(k)
    return k and k.Name or "None"
end

-- ============ Window ============
function Library:CreateWindow(opts)
    opts = opts or {}
    local title    = opts.Title or "Menu"
    local toggle_k = opts.ToggleKey or Enum.KeyCode.RightShift

    local gui = make("ScreenGui", {
        Name = "UI_" .. tostring(math.random(100000, 999999)),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    gui.Parent = ui_parent()
    self.Gui = gui

    local main = make("Frame", {
        Parent = gui, Size = UDim2.fromOffset(400, 470),
        Position = UDim2.new(0.5, -200, 0.5, -235),
        BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, ClipsDescendants = true,
    }, { corner(12), stroke(Theme.Stroke, 1) })

    local top = make("Frame", {
        Parent = main, Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    }, { corner(12) })
    make("Frame", { Parent = top, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = Theme.Panel, BorderSizePixel = 0 })

    make("Frame", { Parent = top, Size = UDim2.fromOffset(4, 18), Position = UDim2.fromOffset(14, 13),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, { corner(2) })
    make("TextLabel", { Parent = top, BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0),
        Size = UDim2.new(1, -110, 1, 0), Font = Enum.Font.GothamBold, TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Text, Text = title })

    local min_btn = make("TextButton", { Parent = top, Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -72, 0, 7),
        BackgroundColor3 = Theme.Row, Text = "–", Font = Enum.Font.GothamBold, TextSize = 16,
        TextColor3 = Theme.Text, AutoButtonColor = false }, { corner(8) })
    local close_btn = make("TextButton", { Parent = top, Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -38, 0, 7),
        BackgroundColor3 = Theme.Row, Text = "×", Font = Enum.Font.GothamBold, TextSize = 18,
        TextColor3 = Theme.Text, AutoButtonColor = false }, { corner(8) })

    local search = make("TextBox", { Parent = main, Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 0, 32),
        BackgroundColor3 = Theme.Row, PlaceholderText = "Поиск…", PlaceholderColor3 = Theme.Dim, Text = "",
        TextColor3 = Theme.Text, Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left }, { corner(8), stroke(),
        make("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })

    local list = make("ScrollingFrame", { Parent = main, Position = UDim2.fromOffset(12, 94),
        Size = UDim2.new(1, -24, 1, -128), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y }, {
        make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
        make("UIPadding", { PaddingRight = UDim.new(0, 6) }),
    })

    local footer = make("TextLabel", { Parent = main, BackgroundTransparency = 1, Position = UDim2.new(0, 14, 1, -28),
        Size = UDim2.new(1, -28, 0, 20), Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Theme.Dim,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "" })

    local function refresh_footer()
        footer.Text = ("Toggle: %s   |   Esc при выборе клавиши — очистить"):format(key_name(toggle_k))
    end
    refresh_footer()

    -- drag
    do
        local dragging, start, origin
        connect(top.InputBegan, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging, start, origin = true, i.Position, main.Position
            end
        end)
        connect(UserInputService.InputChanged, function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - start
                main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
            end
        end)
        connect(UserInputService.InputEnded, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end

    -- visibility + mobile launcher
    local visible = true
    local function set_visible(v)
        visible = v
        main.Visible = v
    end

    local launcher = make("TextButton", { Parent = gui, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 12, 0.5, -22),
        BackgroundColor3 = Theme.Accent, Text = "≡", Font = Enum.Font.GothamBold, TextSize = 22,
        TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false }, { corner(22) })
    connect(launcher.MouseButton1Click, function() set_visible(not visible) end)

    local minimized = false
    connect(min_btn.MouseButton1Click, function()
        minimized = not minimized
        search.Visible, list.Visible, footer.Visible = not minimized, not minimized, not minimized
        tween(main, { Size = minimized and UDim2.fromOffset(400, 44) or UDim2.fromOffset(400, 470) }, 0.2)
    end)
    connect(close_btn.MouseButton1Click, function() Library:Unload() end)

    -- search
    local function apply_search()
        local q = search.Text:lower()
        for _, it in ipairs(Library._items) do
            it.Frame.Visible = (q == "") or (it.Name:lower():find(q, 1, true) ~= nil)
        end
    end
    connect(search:GetPropertyChangedSignal("Text"), apply_search)

    -- global key handling: menu toggle + element keybinds
    local listening -- function(key) when a keybind button waits for input
    connect(UserInputService.InputBegan, function(i, processed)
        if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if listening then
            local fn = listening
            listening = nil
            fn(i.KeyCode)
            return
        end
        if processed then return end
        if i.KeyCode == toggle_k then set_visible(not visible) return end
        for _, b in ipairs(Library._binds) do
            if b.Key and i.KeyCode == b.Key then
                task.spawn(b.Callback, b.Key)
            end
        end
    end)

    local Window = {}
    local order = 0
    local function add_row(height, name)
        order += 1
        local row = make("Frame", { Parent = list, Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Theme.Row,
            BorderSizePixel = 0, LayoutOrder = order, ClipsDescendants = true }, { corner(8), stroke() })
        table.insert(Library._items, { Name = name, Frame = row })
        return row
    end
    local function row_label(row, text)
        return make("TextLabel", { Parent = row, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -90, 0, 38), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left, Text = text })
    end

    function Window:Toggle(o)
        local name, flag, cb = o.Name or "Toggle", o.Flag or o.Name, o.Callback or function() end
        local row = add_row(38, name)
        row_label(row, name)
        local pill = make("Frame", { Parent = row, Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -50, 0, 9),
            BackgroundColor3 = Theme.Off, BorderSizePixel = 0 }, { corner(10) })
        local knob = make("Frame", { Parent = pill, Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, { corner(7) })
        local btn = make("TextButton", { Parent = row, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "" })
        local state = false
        local function set(v, silent)
            state = v and true or false
            Library.Flags[flag] = state
            tween(pill, { BackgroundColor3 = state and Theme.Accent or Theme.Off })
            tween(knob, { Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) })
            if not silent then task.spawn(cb, state) end
        end
        connect(btn.MouseButton1Click, function() set(not state) end)
        set(o.Default or false, true)
        return { Set = set, Get = function() return state end }
    end

    function Window:Slider(o)
        local name, flag, cb = o.Name or "Slider", o.Flag or o.Name, o.Callback or function() end
        local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
        local suffix = o.Suffix or ""
        local row = add_row(54, name)
        row_label(row, name).Size = UDim2.new(1, -90, 0, 28)
        local val = make("TextLabel", { Parent = row, BackgroundTransparency = 1, Position = UDim2.new(1, -82, 0, 0),
            Size = UDim2.fromOffset(70, 28), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
        local track = make("Frame", { Parent = row, Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -24, 0, 6),
            BackgroundColor3 = Theme.Off, BorderSizePixel = 0 }, { corner(3) })
        local fill = make("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0 }, { corner(3) })
        local value = min
        local function set(v, silent)
            v = math.clamp(math.floor((v - min) / step + 0.5) * step + min, min, max)
            value = v
            Library.Flags[flag] = v
            fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
            val.Text = tostring(math.floor(v * 1000 + 0.5) / 1000) .. suffix
            if not silent then task.spawn(cb, v) end
        end
        local dragging = false
        local function from_input(i)
            local a = math.clamp((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            set(min + (max - min) * a)
        end
        connect(track.InputBegan, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                list.ScrollingEnabled = false
                from_input(i)
            end
        end)
        connect(UserInputService.InputChanged, function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                from_input(i)
            end
        end)
        connect(UserInputService.InputEnded, function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                list.ScrollingEnabled = true
            end
        end)
        set(o.Default or min, true)
        return { Set = set, Get = function() return value end }
    end

    function Window:Dropdown(o)
        local name, flag, cb = o.Name or "Dropdown", o.Flag or o.Name, o.Callback or function() end
        local opts_list = o.Options or {}
        local row = add_row(38, name)
        local lbl = row_label(row, name)
        local cur = make("TextLabel", { Parent = row, BackgroundTransparency = 1, Position = UDim2.new(1, -150, 0, 0),
            Size = UDim2.fromOffset(120, 38), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Accent,
            TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
        local arrow = make("TextLabel", { Parent = row, BackgroundTransparency = 1, Position = UDim2.new(1, -26, 0, 0),
            Size = UDim2.fromOffset(20, 38), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.Dim, Text = "v" })
        lbl.Size = UDim2.new(1, -170, 0, 38)
        local head = make("TextButton", { Parent = row, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), Text = "" })
        local holder = make("Frame", { Parent = row, Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 0, #opts_list * 28),
            BackgroundTransparency = 1 }, { make("UIListLayout", { Padding = UDim.new(0, 0) }) })
        local open, selected = false, nil
        local function set(v, silent)
            selected = v
            Library.Flags[flag] = v
            cur.Text = tostring(v or "")
            if not silent then task.spawn(cb, v) end
        end
        for _, opt in ipairs(opts_list) do
            local b = make("TextButton", { Parent = holder, Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Theme.Panel,
                BackgroundTransparency = 1, Text = tostring(opt), Font = Enum.Font.Gotham, TextSize = 12,
                TextColor3 = Theme.Text, AutoButtonColor = false }, { corner(6) })
            connect(b.MouseEnter, function() tween(b, { BackgroundTransparency = 0 }, 0.1) end)
            connect(b.MouseLeave, function() tween(b, { BackgroundTransparency = 1 }, 0.1) end)
            connect(b.MouseButton1Click, function()
                set(opt)
                open = false
                tween(row, { Size = UDim2.new(1, 0, 0, 38) }, 0.18)
                arrow.Text = "v"
            end)
        end
        connect(head.MouseButton1Click, function()
            open = not open
            tween(row, { Size = UDim2.new(1, 0, 0, open and (44 + #opts_list * 28) or 38) }, 0.18)
            arrow.Text = open and "^" or "v"
        end)
        set(o.Default or opts_list[1], true)
        return { Set = set, Get = function() return selected end }
    end

    function Window:Keybind(o)
        local name, flag, cb = o.Name or "Keybind", o.Flag or o.Name, o.Callback or function() end
        local row = add_row(38, name)
        row_label(row, name)
        local btn = make("TextButton", { Parent = row, Position = UDim2.new(1, -92, 0, 6), Size = UDim2.fromOffset(80, 26),
            BackgroundColor3 = Theme.Panel, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Text,
            AutoButtonColor = false, Text = "" }, { corner(6), stroke() })
        local bind = { Key = nil, Callback = cb }
        table.insert(Library._binds, bind)
        local function set(k)
            bind.Key = k
            Library.Flags[flag] = k
            btn.Text = key_name(k)
        end
        connect(btn.MouseButton1Click, function()
            btn.Text = "..."
            listening = function(k)
                set(k ~= Enum.KeyCode.Escape and k or nil)
            end
        end)
        set(o.Default)
        return { Set = set, Get = function() return bind.Key end }
    end

    function Window:Button(o)
        local name, cb = o.Name or "Button", o.Callback or function() end
        local row = add_row(38, name)
        local btn = make("TextButton", { Parent = row, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            Text = name, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text, AutoButtonColor = false })
        connect(btn.MouseButton1Click, function()
            tween(row, { BackgroundColor3 = Theme.Accent }, 0.08)
            task.delay(0.12, function() if row.Parent then tween(row, { BackgroundColor3 = Theme.Row }, 0.2) end end)
            task.spawn(cb)
        end)
    end

    function Window:Label(text)
        local row = add_row(30, text)
        local l = make("TextLabel", { Parent = row, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -24, 1, 0), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Left, Text = text })
        return { Set = function(t) l.Text = t end }
    end

    Window.SetVisible = set_visible
    Library.Window = Window
    return Window
end

function Library:Notify(text, dur)
    if not self.Gui then return end
    local n = make("TextLabel", { Parent = self.Gui, AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 300, 1, -16), Size = UDim2.fromOffset(260, 40), BackgroundColor3 = Theme.Panel,
        Text = text, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.Text }, { corner(8), stroke(Theme.Accent) })
    tween(n, { Position = UDim2.new(1, -16, 1, -16) }, 0.25)
    task.delay(dur or 2.5, function()
        if n.Parent then
            tween(n, { Position = UDim2.new(1, 300, 1, -16) }, 0.25)
            task.wait(0.3)
            n:Destroy()
        end
    end)
end

function Library:Unload()
    for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
    table.clear(self._conns); table.clear(self._items); table.clear(self._binds)
    if self.Gui then self.Gui:Destroy() self.Gui = nil end
end

-- ============ Menu (no features, callbacks are empty) ============
local W = Library:CreateWindow({ Title = "Blox Strike", ToggleKey = Enum.KeyCode.RightShift })

local noop = function() end

W:Toggle({ Name = "ESP",              Flag = "esp",         Callback = noop })
W:Toggle({ Name = "Box",              Flag = "esp_box",     Callback = noop })
W:Toggle({ Name = "Skeleton",         Flag = "esp_skel",    Callback = noop })
W:Toggle({ Name = "Health / Name",    Flag = "esp_info",    Callback = noop })
W:Toggle({ Name = "Chams",            Flag = "chams",       Callback = noop })
W:Toggle({ Name = "Aim Assist",       Flag = "aim",         Callback = noop })
W:Slider({ Name = "Aim FOV",          Flag = "aim_fov",     Min = 1, Max = 360, Default = 90, Suffix = "°", Callback = noop })
W:Slider({ Name = "Smoothing",        Flag = "aim_smooth",  Min = 0, Max = 100, Default = 30, Suffix = "%", Callback = noop })
W:Dropdown({ Name = "Target Part",    Flag = "aim_part",    Options = { "Head", "Torso", "Closest" }, Callback = noop })
W:Keybind({ Name = "Aim Key",         Flag = "aim_key",     Default = Enum.KeyCode.E, Callback = noop })
W:Toggle({ Name = "Triggerbot",       Flag = "trigger",     Callback = noop })
W:Slider({ Name = "Trigger Delay",    Flag = "trig_delay",  Min = 0, Max = 500, Default = 50, Suffix = " ms", Callback = noop })
W:Toggle({ Name = "No Recoil",        Flag = "norecoil",    Callback = noop })
W:Slider({ Name = "Walk Speed",       Flag = "speed",       Min = 16, Max = 100, Default = 16, Callback = noop })
W:Toggle({ Name = "Bhop",             Flag = "bhop",        Callback = noop })
W:Slider({ Name = "Camera FOV",       Flag = "cam_fov",     Min = 40, Max = 120, Default = 70, Callback = noop })
W:Button({ Name = "Unload",           Callback = function() Library:Unload() end })

Library:Notify("Menu loaded — RightShift to toggle")
