-- local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/EmpressPhoenix/Gui/main/gui_framework.lua"))()
-- GUI Framework (โครงสร้าง GUI อย่างเดียว ไม่มีฟังก์ชันเกม)
-- โหลดผ่านเว็บ: loadstring(game:HttpGet("URL"))()
-- ใช้งาน: local UI = loadstring(game:HttpGet("URL"))()
--         local tab = UI.AddTab("Main")
--         UI.AddCheckbox(tab, "Example", "Example")  -- ผูกกับ UI.Config.Example

local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local env = (getgenv and getgenv()) or _G

-- ปิดตัวเก่าก่อนโหลดซ้ำ
if env.GuiFramework and env.GuiFramework.Unload then
    pcall(env.GuiFramework.Unload)
end

----------------------------------------------------------------
-- Theme / Config
----------------------------------------------------------------
local Theme = {
    WindowBg = Color3.fromRGB(8, 8, 9),
    PopupBg = Color3.fromRGB(18, 18, 20),
    TitleActive = Color3.fromRGB(22, 10, 12),
    FrameBg = Color3.fromRGB(30, 22, 24),
    CheckMark = Color3.fromRGB(255, 30, 40),
    SliderGrab = Color3.fromRGB(255, 30, 40),
    Button = Color3.fromRGB(38, 26, 28),
    ButtonHover = Color3.fromRGB(72, 28, 34),
    Header = Color3.fromRGB(255, 30, 40),
    Border = Color3.fromRGB(90, 16, 22),
    Separator = Color3.fromRGB(60, 16, 20),
    Text = Color3.fromRGB(240, 236, 236),
}

local Config = {
    Show = true,
    Unload = false,
    MenuKey = "RightControl",
    Title = "",
}

local api = { Config = Config, Theme = Theme }

----------------------------------------------------------------
-- Utils
----------------------------------------------------------------
local clamp, floor = math.clamp, math.floor
local conns = {}

local function connect(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
end

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        o[k] = v
    end
    o.Parent = parent
    return o
end

local function text(props, parent)
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.Font = Enum.Font.GothamMedium
    props.TextSize = props.TextSize or 13
    props.TextColor3 = props.TextColor3 or Theme.Text
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    return make("TextLabel", props, parent)
end

local function button(props, parent)
    props.AutoButtonColor = false
    props.BorderSizePixel = 0
    props.Font = Enum.Font.GothamBold
    props.TextSize = props.TextSize or 13
    props.TextColor3 = props.TextColor3 or Theme.Text
    props.Text = props.Text or ""
    return make("TextButton", props, parent)
end

local function stroke(parent)
    return make("UIStroke", {
        Color = Theme.Border,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function hover(obj, normal, over)
    connect(obj.MouseEnter, function() obj.BackgroundColor3 = over end)
    connect(obj.MouseLeave, function() obj.BackgroundColor3 = normal end)
end

local function isPress(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function isMove(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
end

----------------------------------------------------------------
-- ScreenGui
----------------------------------------------------------------
local parentGui = (gethui and gethui())
    or game:GetService("CoreGui")
    or Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = make("ScreenGui", {
    Name = "GuiFramework",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parentGui)

----------------------------------------------------------------
-- Window
----------------------------------------------------------------
local viewport = workspace.CurrentCamera.ViewportSize
local winW = math.min(420, viewport.X - 16)
local winH = math.min(300, viewport.Y - 16)
local TOP = 40

local window = make("Frame", {
    Size = UDim2.fromOffset(winW, winH),
    Position = UDim2.fromOffset(floor((viewport.X - winW) / 2), floor((viewport.Y - winH) / 2)),
    BackgroundColor3 = Theme.WindowBg,
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 16) }, window)
stroke(window)

-- Title bar
local titleBar = make("Frame", {
    Size = UDim2.new(1, 0, 0, TOP - 4),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, window)
make("Frame", {
    Size = UDim2.new(1, -24, 0, 1),
    Position = UDim2.new(0, 12, 1, 0),
    BackgroundColor3 = Theme.Text,
    BackgroundTransparency = 0.9,
    BorderSizePixel = 0,
}, titleBar)
local titleLbl = text({
    Size = UDim2.new(1, -52, 1, 0),
    Position = UDim2.fromOffset(16, 0),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    Text = Config.Title,
}, titleBar)

-- Close button (X)
local closeBtn = button({
    Size = UDim2.fromOffset(24, 24),
    Position = UDim2.new(1, -12, 0.5, 0),
    AnchorPoint = Vector2.new(1, 0.5),
    BackgroundColor3 = Theme.Text,
    BackgroundTransparency = 1,
}, titleBar)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)
for _, rot in ipairs({ 45, -45 }) do
    local line = make("Frame", {
        Size = UDim2.fromOffset(13, 2),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Rotation = rot,
        BackgroundColor3 = Theme.Text,
        BorderSizePixel = 0,
    }, closeBtn)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
end
connect(closeBtn.MouseEnter, function() closeBtn.BackgroundTransparency = 0.93 end)
connect(closeBtn.MouseLeave, function() closeBtn.BackgroundTransparency = 1 end)

-- Sidebar (tabs) + content area
local leftW = winW < 460 and 96 or 130

local left = make("ScrollingFrame", {
    Position = UDim2.fromOffset(8, TOP),
    Size = UDim2.new(0, leftW, 1, -(TOP + 8)),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.SliderGrab,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, window)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, left)
make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 4) }, left)

local right = make("Frame", {
    Position = UDim2.fromOffset(leftW + 16, TOP),
    Size = UDim2.new(1, -(leftW + 24), 1, -(TOP + 8)),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, window)

----------------------------------------------------------------
-- Drag / Resize / Slider state
----------------------------------------------------------------
local activeSlider, lockedScroll
local dragStart, startPos
local resizeStart, resizeSize
local fab, fabDrag, fabStart, fabMoved = nil, nil, nil, false

-- Resize grip (มุมขวาล่าง)
local grip = button({
    Size = UDim2.fromOffset(20, 20),
    Position = UDim2.new(1, -20, 1, -20),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, window)
connect(grip.InputBegan, function(input)
    if isPress(input) then
        resizeStart = input.Position
        resizeSize = window.AbsoluteSize
    end
end)

connect(titleBar.InputBegan, function(input)
    if isPress(input) then
        dragStart = input.Position
        startPos = window.Position
    end
end)

----------------------------------------------------------------
-- Components
----------------------------------------------------------------
local refreshers = {}
local function refreshUI()
    for _, f in ipairs(refreshers) do pcall(f) end
end
api.Refresh = refreshUI

local function newPage()
    local scroll = make("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.SliderGrab,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
    }, right)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12),
    }, scroll)
    return { scroll = scroll, order = 0 }
end

local function row(page, height)
    page.order = page.order + 1
    return make("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        LayoutOrder = page.order,
    }, page.scroll)
end

local function panel(r)
    r.BackgroundColor3 = Theme.Text
    r.BackgroundTransparency = 0.95
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, r)
    make("UIStroke", {
        Color = Theme.Text, Transparency = 0.93, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, r)
    return r
end

function api.AddText(page, label)
    local r = row(page, 18)
    text({ Size = UDim2.fromScale(1, 1), Text = label }, r)
end

function api.AddSeparator(page)
    local r = row(page, 8)
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = Theme.Separator,
        BorderSizePixel = 0,
    }, r)
end

function api.AddSpacing(page)
    row(page, 6)
end

-- Toggle switch  (key = ชื่อ field ใน Config, onChange(value) = callback ถ้าต้องการ)
function api.AddCheckbox(page, label, key, onChange)
    if Config[key] == nil then Config[key] = false end
    local r = panel(row(page, 32))
    local hit = button({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, r)
    local W, H = 38, 20
    local sw = make("Frame", {
        Size = UDim2.fromOffset(W, H),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        BackgroundColor3 = Theme.FrameBg,
        BorderSizePixel = 0,
    }, hit)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, sw)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(H - 6, H - 6),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, sw)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
    text({
        Size = UDim2.new(1, -(10 + W + 8) - 10, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = label,
    }, hit)
    local function render()
        local on = Config[key] and true or false
        sw.BackgroundColor3 = on and Theme.CheckMark or Theme.FrameBg
        knob.Position = on and UDim2.new(1, -(H - 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
    end
    render()
    connect(hit.MouseEnter, function() r.BackgroundTransparency = 0.92 end)
    connect(hit.MouseLeave, function() r.BackgroundTransparency = 0.95 end)
    refreshers[#refreshers + 1] = render
    connect(hit.Activated, function()
        Config[key] = not Config[key]
        render()
        if onChange then task.spawn(onChange, Config[key]) end
    end)
end

local function makeSlider(parent, props, min, max, decimals, get, set, scroll)
    props.BackgroundTransparency = 1
    local bar = button(props, parent)
    local THUMB = 14
    local track = make("Frame", {
        Size = UDim2.new(1, -THUMB, 0, 4),
        Position = UDim2.new(0, THUMB / 2, 1, -9),
        BackgroundColor3 = Theme.Text,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
    }, bar)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
    local fill = make("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme.SliderGrab,
        BorderSizePixel = 0,
    }, track)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
    local grab = make("Frame", {
        Size = UDim2.fromOffset(THUMB, THUMB),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, bar)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, grab)
    local value = make("TextBox", {
        Size = UDim2.fromOffset(54, 16),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = Theme.FrameBg,
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Center,
        ClearTextOnFocus = false,
        ZIndex = 2,
    }, bar)
    make("UICorner", { CornerRadius = UDim.new(0, 4) }, value)

    local mult = 10 ^ decimals
    local fmt = "%." .. decimals .. "f"
    local function render()
        local v = get()
        local a = clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(a, 0, 1, 0)
        grab.Position = UDim2.new(a, -a * THUMB, 1, -7)
        if not value:IsFocused() then
            value.Text = string.format(fmt, v)
        end
    end
    local function fromX(x)
        local w = math.max(1, bar.AbsoluteSize.X - THUMB)
        local a = clamp((x - bar.AbsolutePosition.X - THUMB / 2) / w, 0, 1)
        set(floor((min + a * (max - min)) * mult + 0.5) / mult)
        render()
    end
    connect(value.FocusLost, function()
        local n = tonumber(value.Text)
        if n then
            set(floor(clamp(n, min, max) * mult + 0.5) / mult)
        end
        render()
    end)
    connect(bar.InputBegan, function(input)
        if isPress(input) then
            local vp, vs = value.AbsolutePosition, value.AbsoluteSize
            local ix, iy = input.Position.X, input.Position.Y
            if ix >= vp.X and ix <= vp.X + vs.X and iy >= vp.Y and iy <= vp.Y + vs.Y then
                return
            end
            activeSlider = fromX
            if scroll then
                lockedScroll = scroll
                scroll.ScrollingEnabled = false
            end
            fromX(input.Position.X)
        end
    end)
    refreshers[#refreshers + 1] = render
    render()
end

function api.AddSlider(page, label, key, min, max, decimals, onChange)
    decimals = decimals or 0
    if Config[key] == nil then Config[key] = min end
    local r = panel(row(page, 38))
    text({
        Size = UDim2.new(0.5, -12, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextWrapped = true,
        TextSize = 12,
        Text = label,
    }, r)
    makeSlider(r, {
        Size = UDim2.new(0.5, -12, 1, -6),
        Position = UDim2.new(0.5, 2, 0, 3),
    }, min, max, decimals, function()
        return Config[key]
    end, function(v)
        Config[key] = v
        if onChange then task.spawn(onChange, v) end
    end, page.scroll)
end

function api.AddButton(page, label, callback)
    local r = row(page, 34)
    local b = button({
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = Theme.Button,
        Text = label,
    }, r)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
    stroke(b)
    hover(b, Theme.Button, Theme.ButtonHover)
    connect(b.Activated, function()
        if callback then task.spawn(callback) end
    end)
    return b
end

-- ปุ่มวนเลือกตัวเลือก (options = {"A","B","C"}, Config[key] = index)
function api.AddCycle(page, label, key, options, onChange)
    if Config[key] == nil then Config[key] = 1 end
    local r = row(page, 34)
    local b = button({
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = Theme.Button,
    }, r)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
    stroke(b)
    hover(b, Theme.Button, Theme.ButtonHover)
    local function render()
        local i = clamp(floor(tonumber(Config[key]) or 1), 1, #options)
        Config[key] = i
        b.Text = label .. ": " .. options[i]
    end
    render()
    refreshers[#refreshers + 1] = render
    connect(b.Activated, function()
        Config[key] = Config[key] % #options + 1
        render()
        if onChange then task.spawn(onChange, Config[key]) end
    end)
end

function api.AddTextInput(page, label, key, maxLen, pattern, onSet)
    if Config[key] == nil then Config[key] = "" end
    local r = row(page, 28)
    text({ Size = UDim2.new(0.35, 0, 1, 0), Text = label }, r)
    local box = make("TextBox", {
        Size = UDim2.new(0.65, 0, 0, 26),
        Position = UDim2.new(0.35, 0, 0, 1),
        BackgroundColor3 = Theme.FrameBg,
        BorderSizePixel = 0,
        Font = Enum.Font.Code,
        TextSize = 14,
        TextColor3 = Theme.Text,
        Text = tostring(Config[key]),
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, r)
    make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, box)
    make("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
    stroke(box)
    refreshers[#refreshers + 1] = function() box.Text = tostring(Config[key]) end
    connect(box.FocusLost, function()
        local s = box.Text
        if pattern then s = s:gsub(pattern, "") end
        s = s:sub(1, maxLen or 32)
        if s == "" then s = tostring(Config[key]) end
        Config[key] = s
        box.Text = s
        if onSet then task.spawn(onSet, s) end
    end)
    return box
end

----------------------------------------------------------------
-- Tabs
----------------------------------------------------------------
local tabs = {}
local currentTab = 0

local function selectTab(i)
    currentTab = i
    for j, t in ipairs(tabs) do
        local on = j == i
        t.page.scroll.Visible = on
        t.btn.BackgroundColor3 = Theme.Text
        t.btn.BackgroundTransparency = on and 0.93 or 1
        t.btn.TextTransparency = on and 0 or 0.3
        t.stroke.Transparency = on and 0.75 or 1
        t.bar.Visible = on
    end
end
api.SelectTab = selectTab

function api.AddTab(name)
    local page = newPage()
    local index = #tabs + 1
    local btn = button({
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Theme.Text,
        BackgroundTransparency = 1,
        TextTransparency = 0.3,
        TextSize = 12,
        Text = name,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = index,
    }, left)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, btn)
    make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 6) }, btn)
    local st = make("UIStroke", {
        Color = Theme.Text, Transparency = 1, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, btn)
    local bar = make("Frame", {
        Size = UDim2.fromOffset(3, 14),
        Position = UDim2.new(0, -10, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.Header,
        BorderSizePixel = 0,
        Visible = false,
    }, btn)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    connect(btn.MouseEnter, function()
        if currentTab ~= index then btn.BackgroundTransparency = 0.96 end
    end)
    connect(btn.MouseLeave, function()
        if currentTab ~= index then btn.BackgroundTransparency = 1 end
    end)
    connect(btn.Activated, function() selectTab(index) end)
    tabs[index] = { page = page, btn = btn, stroke = st, bar = bar }
    if index == 1 then selectTab(1) end
    return page
end

----------------------------------------------------------------
-- Show / Hide / Title / Unload
----------------------------------------------------------------
local function setShow(v)
    Config.Show = v and true or false
    window.Visible = Config.Show
end
api.SetShow = setShow

function api.SetTitle(name)
    Config.Title = name
    titleLbl.Text = name
end

local function Unload()
    Config.Unload = true
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    pcall(function() gui:Destroy() end)
    if env.GuiFramework == api then env.GuiFramework = nil end
end
api.Unload = Unload

connect(closeBtn.Activated, function() setShow(false) end)

----------------------------------------------------------------
-- Floating button (ปุ่มกลมด้านบนจอ ลากย้ายได้ ใช้เปิด/ปิดบนมือถือ)
----------------------------------------------------------------
fab = button({
    Size = UDim2.fromOffset(52, 32),
    Position = UDim2.fromOffset(floor(viewport.X / 2) - 26, 8),
    BackgroundColor3 = Theme.TitleActive,
    Text = "UI",
}, gui)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fab)
stroke(fab)
connect(fab.InputBegan, function(input)
    if isPress(input) then
        fabDrag = input.Position
        fabStart = fab.Position
        fabMoved = false
    end
end)
connect(fab.Activated, function()
    if not fabMoved then setShow(not Config.Show) end
end)

----------------------------------------------------------------
-- Global input
----------------------------------------------------------------
connect(UIS.InputChanged, function(input)
    if not isMove(input) then return end
    if activeSlider then
        activeSlider(input.Position.X, input.Position.Y)
    end
    if dragStart then
        local d = input.Position - dragStart
        window.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
    end
    if resizeStart then
        local d = input.Position - resizeStart
        local screen = gui.AbsoluteSize
        local maxW = screen.X - window.AbsolutePosition.X
        local maxH = screen.Y - window.AbsolutePosition.Y
        window.Size = UDim2.fromOffset(
            clamp(resizeSize.X + d.X, math.min(320, maxW), maxW),
            clamp(resizeSize.Y + d.Y, math.min(240, maxH), maxH)
        )
    end
    if fabDrag then
        local d = input.Position - fabDrag
        if d.Magnitude > 6 then fabMoved = true end
        if fabMoved then
            local screen = gui.AbsoluteSize
            fab.Position = UDim2.fromOffset(
                clamp(fabStart.X.Offset + d.X, 0, screen.X - 52),
                clamp(fabStart.Y.Offset + d.Y, 0, screen.Y - 32)
            )
        end
    end
end)

connect(UIS.InputEnded, function(input)
    if isPress(input) then
        activeSlider = nil
        dragStart = nil
        fabDrag = nil
        resizeStart = nil
        if lockedScroll then
            lockedScroll.ScrollingEnabled = true
            lockedScroll = nil
        end
    end
end)

connect(UIS.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Keyboard
        and not UIS:GetFocusedTextBox()
        and input.KeyCode.Name == Config.MenuKey then
        setShow(not Config.Show)
    end
end)

----------------------------------------------------------------
-- ตัวอย่างการใช้งาน (ลบทิ้งแล้วใส่ของคุณเอง)
----------------------------------------------------------------
local main = api.AddTab("Main")
api.AddText(main, "Example section")
api.AddCheckbox(main, "Example toggle", "ExampleToggle", function(v)
    print("ExampleToggle =", v)
end)
api.AddSlider(main, "Example slider", "ExampleSlider", 0, 100, 0)
api.AddCycle(main, "Mode", "ExampleMode", { "A", "B", "C" })
api.AddTextInput(main, "Name", "ExampleName", 16)
api.AddSeparator(main)
api.AddButton(main, "Example button", function()
    print("clicked")
end)

local misc = api.AddTab("Misc")
api.AddButton(misc, "Unload", Unload)

env.GuiFramework = api
return api
