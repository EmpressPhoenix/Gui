--local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/EmpressPhoenix/Gui/main/gui_framework.lua"))()

local CHARSET = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local function randomName(len)
    len = len or math.random(8, 12)
    local t = table.create(len)
    for i = 1, len do
        local n = math.random(1, #CHARSET)
        t[i] = CHARSET:sub(n, n)
    end
    return table.concat(t)
end

local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.GuiFramework and env.GuiFramework.Unload then
    pcall(env.GuiFramework.Unload)
end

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
    AutoSave = true,
}

local api = { Config = Config, Theme = Theme }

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

local TweenService = game:GetService("TweenService")
local EASE_OUT, EASE_IN = Enum.EasingDirection.Out, Enum.EasingDirection.In

local function tw(obj, props, t, style, dir)
    local tween = TweenService:Create(
        obj,
        TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quint, dir or EASE_OUT),
        props
    )
    tween:Play()
    return tween
end

local function apply(obj, props, anim, t)
    if anim then
        tw(obj, props, t or 0.15)
    else
        for k, v in pairs(props) do obj[k] = v end
    end
end

local function hover(obj, normal, over)
    connect(obj.MouseEnter, function() tw(obj, { BackgroundColor3 = over }, 0.15) end)
    connect(obj.MouseLeave, function() tw(obj, { BackgroundColor3 = normal }, 0.15) end)
end

local function pressable(obj, scale)
    local sc = make("UIScale", {}, obj)
    local function up() tw(sc, { Scale = 1 }, 0.25, Enum.EasingStyle.Back) end
    connect(obj.MouseButton1Down, function() tw(sc, { Scale = scale or 0.96 }, 0.1) end)
    connect(obj.MouseButton1Up, up)
    connect(obj.MouseLeave, up)
    return sc
end

local function isPress(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function isMove(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch
end

local HttpService = game:GetService("HttpService")
local CFG_DIR, CFG_FILE = "ZhenfeiGUI", "ZhenfeiGUI/config.json"
local SAVE_SKIP = { Show = true, Unload = true }
local fsOk = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local saved, specs, handlers, colorKeys = {}, {}, {}, {}
local lastSig, statusLabel, onLoaded

local function setStatus(msg)
    if statusLabel then
        statusLabel.Text = msg
    end
end

local function readSaved()
    if not fsOk then
        return false
    end
    local okExist, exists = pcall(isfile, CFG_FILE)
    if not (okExist and exists) then
        return false
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(CFG_FILE))
    end)
    if not ok or type(data) ~= "table" then
        return false
    end
    saved = data
    return true
end

local function applyKey(key, fire)
    local spec, sv = specs[key], saved[key]
    if not spec or sv == nil then
        return
    end
    local nv = spec(sv)
    if nv == nil then
        return
    end
    local old = Config[key]
    Config[key] = nv
    local h = handlers[key]
    if fire and h and nv ~= old then
        task.defer(h, nv)
    end
end

local function register(key, default, spec, onChange)
    specs[key] = spec
    handlers[key] = onChange
    if Config[key] == nil then
        Config[key] = default
    end
    applyKey(key, true)
end

local function toBool(v)
    if type(v) == "boolean" then
        return v
    end
end

specs.AutoSave = toBool
specs.MenuKey = function(v)
    if type(v) == "string" and v ~= "" then
        return v
    end
end
specs.Title = function(v)
    if type(v) == "string" then
        return v:sub(1, 64)
    end
end

local loadedAtStart = readSaved()
applyKey("AutoSave")
applyKey("MenuKey")
applyKey("Title")

local function isRGBA(v)
    return type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" and type(v[3]) == "number"
end

local function snapshot()
    local out = {}
    for k, v in pairs(saved) do
        local t = type(v)
        if not SAVE_SKIP[k] then
            if t == "number" or t == "boolean" or t == "string" then
                out[k] = v
            elseif isRGBA(v) then
                out[k] = { v[1], v[2], v[3], v[4] }
            end
        end
    end
    for k, v in pairs(Config) do
        local t = type(v)
        if not SAVE_SKIP[k] then
            if t == "number" or t == "boolean" or t == "string" then
                out[k] = v
            elseif colorKeys[k] and isRGBA(v) then
                out[k] = { v[1], v[2], v[3], v[4] }
            end
        end
    end
    return out
end

local function signature(snap)
    local keys = {}
    for k in pairs(snap) do
        keys[#keys + 1] = k
    end
    table.sort(keys)
    local parts = {}
    for i, k in ipairs(keys) do
        local v = snap[k]
        parts[i] = k .. "=" .. (type(v) == "table" and table.concat(v, ",") or tostring(v))
    end
    return table.concat(parts, ";")
end

local function saveConfig(force)
    if not fsOk then
        return false
    end
    local snap = snapshot()
    local sig = signature(snap)
    if not force and sig == lastSig then
        return true
    end
    local ok = pcall(function()
        if makefolder and isfolder and not isfolder(CFG_DIR) then
            makefolder(CFG_DIR)
        end
        local merged = {}
        if isfile(CFG_FILE) then
            local raw = readfile(CFG_FILE)
            local okd, disk = pcall(HttpService.JSONDecode, HttpService, raw)
            if okd and type(disk) == "table" then
                merged = disk
            elseif raw ~= "" then
                pcall(writefile, CFG_DIR .. "/config.bak.json", raw)
            end
        end
        for k, v in pairs(snap) do
            merged[k] = v
        end
        writefile(CFG_FILE, HttpService:JSONEncode(merged))
    end)
    if ok then
        lastSig = sig
        setStatus("Saved " .. os.date("%H:%M:%S"))
    else
        setStatus("Save failed")
    end
    return ok
end

local function loadConfig()
    if not readSaved() then
        return false
    end
    for k in pairs(specs) do
        applyKey(k, true)
    end
    lastSig = signature(snapshot())
    if onLoaded then
        onLoaded()
    end
    return true
end

api.SaveConfig = saveConfig
api.LoadConfig = loadConfig

function api.DeleteConfig()
    pcall(function()
        if delfile and isfile(CFG_FILE) then
            delfile(CFG_FILE)
        end
    end)
    saved = {}
    lastSig = signature(snapshot())
    setStatus("Config file deleted")
end

function api.SetConfigDir(dir)
    CFG_DIR, CFG_FILE = dir, dir .. "/config.json"
    saved, lastSig = {}, nil
    loadedAtStart = readSaved()
    for k in pairs(specs) do
        applyKey(k, true)
    end
    if onLoaded then
        onLoaded()
    end
    return loadedAtStart
end

task.spawn(function()
    while not Config.Unload do
        task.wait(2)
        if Config.AutoSave and not Config.Unload then
            pcall(saveConfig)
        end
    end
end)

local gui
do
local _hideEnv = (type(getgenv) == "function" and getgenv()) or _G
local _hideCap = {}
for _, f in next, {
    "gethui", "protectgui", "markascoregui",
    "hookfunction", "newcclosure", "cloneref",
    "hookmetamethod", "getnamecallmethod", "checkcaller",
    "sethiddenproperty", "setidentity", "setthreadidentity",
} do
    _hideCap[f] = (type(_G[f]) == "function") or (type(_hideEnv[f]) == "function")
end

local _rawSyn = rawget(_G, "syn") or rawget(_hideEnv, "syn")
_hideCap.syn = type(_rawSyn) == "table" and type((_rawSyn or {}).protect_gui) == "function"

local _hidegethui = _G.gethui or _hideEnv.gethui
local _protectgui = _G.protectgui or _hideEnv.protectgui
local _markascoregui = _G.markascoregui or _hideEnv.markascoregui
local _hidehookfunction = _G.hookfunction or _hideEnv.hookfunction
local _hidenewcclosure = _G.newcclosure or _hideEnv.newcclosure
local _hidecloneref = _G.cloneref or _hideEnv.cloneref
local _hidehookmetamethod = _G.hookmetamethod or _hideEnv.hookmetamethod
local _hidegetnamecallmethod = _G.getnamecallmethod or _hideEnv.getnamecallmethod
local _hidecheckcaller = _G.checkcaller or _hideEnv.checkcaller
local _hidesethiddenproperty = _G.sethiddenproperty or _hideEnv.sethiddenproperty
local _hidesetidentity = _G.setidentity or _hideEnv.setidentity or _hideEnv.setthreadidentity

local _hideIsExploit = _hideCap.checkcaller and _hidecheckcaller or function()
    return true
end

local _hideWrap = function(fn)
    return _hideCap.newcclosure and _hidenewcclosure(fn) or fn
end

local function _hideSvc(n)
    if _hideCap.cloneref then
        local ok, r = pcall(_hidecloneref, game:GetService(n))
        if ok and r then
            return r
        end
    end
    return game:GetService(n)
end

local _hideCoreGui = _hideSvc("CoreGui")
local _hideContentProvider = _hideSvc("ContentProvider")
local _hideGuiService = _hideSvc("GuiService")
local _hideUIS = _hideSvc("UserInputService")

local function _hideAcquireRoot()
    if _hideCap.gethui then
        local ok, r = pcall(_hidegethui)
        if ok and r then
            if _hideCap.cloneref then
                local cok, cr = pcall(_hidecloneref, r)
                if cok and cr then
                    return cr
                end
            end
            return r
        end
    end
    return _hideCoreGui
end

local _hideRoot = _hideAcquireRoot()
local _hideSet = setmetatable({}, { __mode = "k" })

local function _hideElevate(fn)
    if _hideCap.setidentity or _hidesetidentity then
        local prev = 8
        local getter = getthreadidentity or getidentity or get_thread_identity
            or _hideEnv.getthreadidentity or _hideEnv.getidentity or _hideEnv.get_thread_identity
        if type(getter) == "function" then
            local ok, id = pcall(getter)
            if ok and type(id) == "number" then
                prev = id
            end
        end
        pcall(_hidesetidentity, 8)
        pcall(fn)
        pcall(_hidesetidentity, prev)
    else
        pcall(fn)
    end
end

local function hideProtectGui(g)
    if not g then
        return
    end
    _hideElevate(function()
        if g:IsA("ScreenGui") then
            if _hideCap.protectgui then
                pcall(_protectgui, g)
            end
            if _hideCap.syn then
                pcall(_rawSyn.protect_gui, g)
            end
            if _hideCap.markascoregui then
                pcall(_markascoregui, g)
            end
        end
        pcall(function()
            g.Archivable = false
        end)
        if _hideCap.sethiddenproperty then
            pcall(_hidesethiddenproperty, g, "archivable", false)
            pcall(_hidesethiddenproperty, g, "Archivable", false)
        end
    end)
end

local function _hideDeepRegister(g)
    _hideSet[g] = true
    pcall(function()
        local function watch(inst)
            inst.ChildAdded:Connect(function(c)
                pcall(function()
                    _hideSet[c] = true
                    pcall(function()
                        c.Archivable = false
                    end)
                    watch(c)
                end)
            end)
            for _, c in ipairs(inst:GetChildren()) do
                _hideSet[c] = true
                pcall(function()
                    c.Archivable = false
                end)
                watch(c)
            end
        end
        watch(g)
    end)
end

local function hideLockGui(g)
    if not g then
        return
    end
    _hideDeepRegister(g)
    local busy = false
    g:GetPropertyChangedSignal("Parent"):Connect(function()
        pcall(function()
            if busy then
                return
            end
            task.defer(function()
                pcall(function()
                    local ok, p = pcall(function()
                        return g.Parent
                    end)
                    if ok and p ~= nil and p ~= _hideRoot then
                        busy = true
                        pcall(function()
                            hideProtectGui(g)
                            g.Parent = _hideRoot
                        end)
                        task.wait()
                        busy = false
                    end
                end)
            end)
        end)
    end)
end

local function _hideFilter(res)
    if type(res) ~= "table" then
        return res
    end
    local out = table.create(#res)
    for _, v in ipairs(res) do
        if not _hideSet[v] then
            out[#out + 1] = v
        end
    end
    return out
end

local _hideNcRef, _hideIdxRef
local _hideNcRelevant = {
    Destroy = true,
    Remove = true,
    ClearAllChildren = true,
    GetChildren = true,
    GetDescendants = true,
    GetGuiObjectsAtPosition = true,
    FindFirstChild = true,
    FindFirstChildOfClass = true,
    FindFirstChildWhichIsA = true,
    WaitForChild = true,
    FindFirstAncestor = true,
    FindFirstAncestorOfClass = true,
    FindFirstAncestorWhichIsA = true,
    IsDescendantOf = true,
    IsAncestorOf = true,
    PreloadAsync = true,
    GetFocusedTextBox = true,
}

local function hideInstallHooks()
    if not (_hideCap.hookmetamethod and _hideCap.getnamecallmethod) then
        return
    end
    pcall(function()
        _hideNcRef = _hidehookmetamethod(game, "__namecall", _hideWrap(function(self, ...)
            local m = _hidegetnamecallmethod()
            if not _hideNcRelevant[m] or _hideIsExploit() then
                return _hideNcRef(self, ...)
            end
            if m == "Destroy" or m == "Remove" or m == "ClearAllChildren" then
                if _hideSet[self] then
                    return
                end
            end
            if m == "GetChildren" or m == "GetDescendants" or m == "GetGuiObjectsAtPosition" then
                local ok, res = pcall(_hideNcRef, self, ...)
                if not ok then
                    return _hideNcRef(self, ...)
                end
                return _hideFilter(res)
            elseif m == "FindFirstChild"
                or m == "FindFirstChildOfClass"
                or m == "FindFirstChildWhichIsA"
                or m == "WaitForChild"
                or m == "FindFirstAncestor"
                or m == "FindFirstAncestorOfClass"
                or m == "FindFirstAncestorWhichIsA"
            then
                local ok, res = pcall(_hideNcRef, self, ...)
                if ok and res and _hideSet[res] then
                    return nil
                end
                if ok then
                    return res
                end
            elseif m == "IsDescendantOf" or m == "IsAncestorOf" then
                local arg1 = ...
                if _hideSet[self] or (arg1 and _hideSet[arg1]) then
                    return false
                end
            elseif self == _hideContentProvider and m == "PreloadAsync" then
                local list, cb = ...
                local cleanList = type(list) == "table" and _hideFilter(list) or list
                if type(cb) == "function" then
                    return _hideNcRef(self, cleanList, cb)
                end
                return _hideNcRef(self, cleanList)
            elseif self == _hideUIS and m == "GetFocusedTextBox" then
                local ok, res = pcall(_hideNcRef, self, ...)
                if ok and res and _hideSet[res] then
                    return nil
                end
                if ok then
                    return res
                end
            end
            return _hideNcRef(self, ...)
        end))
    end)

    pcall(function()
        _hideIdxRef = _hidehookmetamethod(game, "__index", _hideWrap(function(self, k)
            if not _hideIsExploit() then
                if self == _hideGuiService and (k == "SelectedObject" or k == "SelectedCoreObject") then
                    local ok, res = pcall(_hideIdxRef, self, k)
                    if ok and res and _hideSet[res] then
                        return nil
                    end
                    if ok then
                        return res
                    end
                end
                if self == _hideCoreGui or self == _hideRoot then
                    local ok, res = pcall(_hideIdxRef, self, k)
                    if ok and typeof(res) == "Instance" and _hideSet[res] then
                        return nil
                    end
                    if ok then
                        return res
                    end
                end
            end
            return _hideIdxRef(self, k)
        end))
    end)
end

if _hideCap.hookmetamethod and _hideCap.getnamecallmethod then
    hideInstallHooks()
end

task.spawn(function()
    pcall(function()
        while not Config.Unload and task.wait(2) do
            if not pcall(function()
                local _ = _hideRoot.ClassName
            end) then
                _hideRoot = _hideAcquireRoot()
            end
        end
    end)
end)

gui = make("ScreenGui", {
    Name = "PerfOverlayNote",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
}, nil)
local okParent = pcall(function()
    gui.Parent = _hideRoot
end)
if not okParent or not gui.Parent then
    _hideRoot = LocalPlayer:WaitForChild("PlayerGui")
    gui.Parent = _hideRoot
end
hideProtectGui(gui)
hideLockGui(gui)
end

local viewport = workspace.CurrentCamera.ViewportSize
local winW = math.min(420, viewport.X - 16)
local winH = math.min(300, viewport.Y - 16)
local TOP = 40

local window = make("CanvasGroup", {
    Size = UDim2.fromOffset(winW, winH),
    Position = UDim2.fromOffset(floor((viewport.X - winW) / 2), floor((viewport.Y - winH) / 2)),
    BackgroundColor3 = Theme.WindowBg,
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 16) }, window)
stroke(window)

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

local closeBtn = button({
    Size = UDim2.fromOffset(24, 24),
    Position = UDim2.new(1, -12, 0.5, 0),
    AnchorPoint = Vector2.new(1, 0.5),
    BackgroundTransparency = 1,
}, titleBar)
local closeLines = {}
for _, rot in ipairs({ 45, -45 }) do
    local line = make("Frame", {
        Size = UDim2.fromOffset(13, 2),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Rotation = rot,
        BackgroundColor3 = Theme.Text,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
    }, closeBtn)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
    closeLines[#closeLines + 1] = line
end
connect(closeBtn.MouseEnter, function()
    for _, l in ipairs(closeLines) do tw(l, { BackgroundTransparency = 0 }, 0.15) end
end)
connect(closeBtn.MouseLeave, function()
    for _, l in ipairs(closeLines) do tw(l, { BackgroundTransparency = 0.25 }, 0.15) end
end)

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

local activeSlider, lockedScroll, sliderRelease
local dragStart, startPos
local resizeStart, resizeSize
local fab, fabDrag, fabStart, fabMoved = nil, nil, nil, false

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

local refreshers = {}
local function refreshUI()
    for _, f in ipairs(refreshers) do pcall(f) end
end
api.Refresh = refreshUI

local function newPage()
    local holder = make("CanvasGroup", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
    }, right)
    local scroll = make("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.SliderGrab,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, holder)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12),
    }, scroll)
    local page = { scroll = scroll, holder = holder, order = 0 }
    function page:Dropdown(cfg) return api.Dropdown(self, cfg) end
    function page:Input(cfg) return api.Input(self, cfg) end
    function page:Section(cfg) return api.Section(self, cfg) end
    function page:Toggle(cfg) return api.Toggle(self, cfg) end
    function page:Button(cfg) return api.Button(self, cfg) end
    function page:Slider(cfg) return api.Slider(self, cfg) end
    function page:Keybind(cfg) return api.Keybind(self, cfg) end
    function page:Colorpicker(cfg) return api.Colorpicker(self, cfg) end
    function page:Paragraph(cfg) return api.Paragraph(self, cfg) end
    return page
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

local function attach(h, r, titleLbl, inset)
    inset = inset or 0
    local function m(fn)
        return function(a, ...)
            if a == h then return fn(...) end
            return fn(a, ...)
        end
    end
    for _, name in ipairs({ "Get", "Set", "SetOptions", "SetTitle" }) do
        if h[name] then h[name] = m(h[name]) end
    end
    h.Row = r
    h.Locked = false
    h.Destroyed = false
    local shield
    if not h.SetTitle then
        h.SetTitle = m(function(t)
            if titleLbl then titleLbl.Text = tostring(t) end
        end)
    end
    h.Lock = m(function(reason)
        h.Locked = true
        if not shield then
            shield = button({
                Size = UDim2.new(1, 0, 1, -inset * 2),
                Position = UDim2.fromOffset(0, inset),
                BackgroundColor3 = Theme.WindowBg,
                BackgroundTransparency = 1,
                TextSize = 11,
                TextTransparency = 1,
                ZIndex = 20,
            }, r)
            make("UICorner", { CornerRadius = UDim.new(0, 10) }, shield)
        end
        shield.Text = reason and tostring(reason) or ""
        shield.Visible = true
        tw(shield, { BackgroundTransparency = 0.35, TextTransparency = 0.3 }, 0.2)
    end)
    h.Unlock = m(function()
        h.Locked = false
        if shield then
            local sh = shield
            local t = tw(sh, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.2)
            t.Completed:Connect(function()
                if not h.Locked then sh.Visible = false end
            end)
        end
    end)
    h.SetVisible = m(function(v)
        r.Visible = v and true or false
    end)
    h.Destroy = m(function()
        h.Destroyed = true
        pcall(function() r:Destroy() end)
    end)
    return h
end

function api.AddText(page, label)
    local r = row(page, 18)
    local lbl = text({ Size = UDim2.fromScale(1, 1), Text = label }, r)
    local h = {}
    function h.Get() return lbl.Text end
    function h.Set(v) lbl.Text = tostring(v) end
    return attach(h, r, lbl)
end

function api.AddSeparator(page)
    local r = row(page, 8)
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = Theme.Separator,
        BorderSizePixel = 0,
    }, r)
    return attach({}, r)
end

function api.Section(page, cfg)
    if type(cfg) ~= "table" then cfg = { Title = cfg } end
    local desc = cfg.Desc ~= nil and tostring(cfg.Desc) or ""
    local hasDesc = desc ~= ""
    local align = Enum.TextXAlignment.Left
    if type(cfg.TextXAlignment) == "string" then
        local ok, v = pcall(function() return Enum.TextXAlignment[cfg.TextXAlignment] end)
        if ok and v then align = v end
    end
    local r = row(page, hasDesc and 44 or 30)
    local lbl = text({
        Size = UDim2.new(1, 0, 0, 18),
        Position = UDim2.fromOffset(0, 6),
        TextSize = cfg.TextSize or 14,
        TextXAlignment = align,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = tostring(cfg.Title or "Section"),
    }, r)
    lbl.Font = Enum.Font.GothamBold
    if hasDesc then
        text({
            Size = UDim2.new(1, 0, 0, 14),
            Position = UDim2.fromOffset(0, 24),
            TextSize = 11,
            TextTransparency = 0.4,
            TextXAlignment = align,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = desc,
        }, r)
    end
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -3),
        BackgroundColor3 = Theme.Separator,
        BorderSizePixel = 0,
    }, r)
    local h = {}
    function h.Get() return lbl.Text end
    function h.Set(v) lbl.Text = tostring(v) end
    return attach(h, r, lbl)
end

function api.AddSpacing(page)
    return attach({}, row(page, 6))
end

local CP_CHECKER = "rbxassetid://14204231522"
local CP_SV = "rbxassetid://4155801252"
local colorCallbacks = {}

local function normColor(v)
    if typeof(v) == "Color3" then
        return { v.R, v.G, v.B, 1 }
    end
    if type(v) == "table" then
        local out = {}
        for i = 1, 3 do
            local n = v[i]
            if type(n) ~= "number" or n ~= n then return nil end
            out[i] = clamp(n, 0, 1)
        end
        local a = v[4]
        out[4] = (type(a) == "number" and a == a) and clamp(a, 0, 1) or 1
        return out
    end
    return nil
end

local function registerColor(key, default, onChange)
    if type(Config[key]) ~= "table" then
        Config[key] = normColor(Config[key]) or normColor(default) or { 1, 1, 1, 1 }
    end
    colorKeys[key] = true
    if onChange then colorCallbacks[key] = onChange end
    specs[key] = function(v)
        local nc = normColor(v)
        if not nc then return nil end
        local cur = Config[key]
        local changed = false
        for i = 1, 4 do
            if cur[i] ~= nc[i] then
                cur[i] = nc[i]
                changed = true
            end
        end
        local cb = colorCallbacks[key]
        if changed and cb then
            task.defer(cb, Color3.new(cur[1], cur[2], cur[3]), cur[4])
        end
        return cur
    end
    applyKey(key, false)
end
api.RegisterColor = registerColor

function api.GetColor(key)
    local c = Config[key]
    if type(c) ~= "table" then return nil end
    return Color3.new(c[1], c[2], c[3]), c[4] or 1
end

local function openPopup(anchor, w, h, build, onClose)
    local overlay = button({
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 100,
    }, gui)
    local screen = gui.AbsoluteSize
    local x = math.max(4, math.min(anchor.AbsolutePosition.X, screen.X - w - 4))
    local y = anchor.AbsolutePosition.Y + anchor.AbsoluteSize.Y + 2
    if y + h > screen.Y - 4 then
        y = math.max(4, anchor.AbsolutePosition.Y - h - 2)
    end
    local below = y >= anchor.AbsolutePosition.Y
    local slide = below and -8 or 8
    local popup = make("CanvasGroup", {
        Position = UDim2.fromOffset(x, y + slide),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = Theme.PopupBg,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 101,
        GroupTransparency = 1,
    }, gui)
    make("UICorner", { CornerRadius = UDim.new(0, 12) }, popup)
    stroke(popup)
    tw(popup, { GroupTransparency = 0, Position = UDim2.fromOffset(x, y) }, 0.22)
    local closed = false
    local function close()
        if closed then return end
        closed = true
        overlay:Destroy()
        if onClose then onClose() end
        local t = tw(popup, { GroupTransparency = 1, Position = UDim2.fromOffset(x, y + slide) }, 0.14, Enum.EasingStyle.Quad, EASE_IN)
        t.Completed:Connect(function() popup:Destroy() end)
        task.delay(0.5, function() pcall(function() popup:Destroy() end) end)
    end
    connect(overlay.Activated, close)
    build(popup, close)
end

local function colorSwatch(parent, key, rightOff)
    local c = Config[key]
    local swatch = button({
        Size = UDim2.fromOffset(44, 20),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, rightOff or -10, 0.5, 0),
        BackgroundColor3 = Color3.new(c[1], c[2], c[3]),
    }, parent)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, swatch)
    stroke(swatch)
    refreshers[#refreshers + 1] = function()
        swatch.BackgroundColor3 = Color3.new(c[1], c[2], c[3])
    end
    local function fire()
        local cb = colorCallbacks[key]
        if cb then task.spawn(cb, Color3.new(c[1], c[2], c[3]), c[4] or 1) end
    end
    connect(swatch.Activated, function()
        openPopup(swatch, 244, 260, function(panelF, close)
            local h, s, v = Color3.toHSV(Color3.new(c[1], c[2], c[3]))
            local a = c[4] or 1
            local orig = { c[1], c[2], c[3], c[4] }

            local function checker(props, round)
                local f = make("ImageLabel", {
                    Size = props.Size,
                    Position = props.Position,
                    Image = CP_CHECKER,
                    ImageTransparency = 0.45,
                    ScaleType = Enum.ScaleType.Tile,
                    TileSize = UDim2.fromOffset(16, 16),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                }, panelF)
                make("UICorner", { CornerRadius = UDim.new(0, round) }, f)
                return f
            end

            local function knob(p)
                local k = make("Frame", {
                    Size = UDim2.fromOffset(14, 14),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BorderSizePixel = 0,
                }, p)
                make("UICorner", { CornerRadius = UDim.new(1, 0) }, k)
                make("UIStroke", { Color = Theme.Text, Thickness = 2, Transparency = 0.1 }, k)
                return k
            end

            local sv = make("ImageLabel", {
                Size = UDim2.fromOffset(190, 140),
                Position = UDim2.fromOffset(8, 8),
                Image = CP_SV,
                BorderSizePixel = 0,
            }, panelF)
            make("UICorner", { CornerRadius = UDim.new(0, 8) }, sv)
            local svKnob = knob(sv)

            local keys = {}
            for i = 0, 6 do
                keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
            end
            local hue = make("Frame", {
                Size = UDim2.fromOffset(12, 140),
                Position = UDim2.fromOffset(206, 8),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
            }, panelF)
            make("UICorner", { CornerRadius = UDim.new(0, 6) }, hue)
            make("UIGradient", { Color = ColorSequence.new(keys), Rotation = 90 }, hue)
            local hueKnob = knob(hue)

            local alphaBg = checker({ Size = UDim2.fromOffset(12, 140), Position = UDim2.fromOffset(224, 8) }, 6)
            local alphaFill = make("Frame", {
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
            }, alphaBg)
            make("UICorner", { CornerRadius = UDim.new(0, 6) }, alphaFill)
            make("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Rotation = 90,
            }, alphaFill)
            local alphaKnob = knob(alphaBg)

            local oldBg = checker({ Size = UDim2.fromOffset(111, 22), Position = UDim2.fromOffset(8, 152) }, 6)
            local oldFill = make("Frame", {
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
                BackgroundColor3 = Color3.new(orig[1], orig[2], orig[3]),
                BackgroundTransparency = 1 - (orig[4] or 1),
            }, oldBg)
            make("UICorner", { CornerRadius = UDim.new(0, 6) }, oldFill)
            local newBg = checker({ Size = UDim2.fromOffset(111, 22), Position = UDim2.fromOffset(125, 152) }, 6)
            local newFill = make("Frame", {
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
            }, newBg)
            make("UICorner", { CornerRadius = UDim.new(0, 6) }, newFill)

            local function field(x, w, label)
                text({
                    Size = UDim2.fromOffset(w, 12),
                    Position = UDim2.fromOffset(x, 179),
                    Text = label,
                    TextSize = 10,
                    TextTransparency = 0.4,
                    TextXAlignment = Enum.TextXAlignment.Center,
                }, panelF)
                local box = make("TextBox", {
                    Size = UDim2.fromOffset(w, 22),
                    Position = UDim2.fromOffset(x, 192),
                    BackgroundColor3 = Theme.FrameBg,
                    BorderSizePixel = 0,
                    Font = Enum.Font.Code,
                    TextSize = 12,
                    TextColor3 = Theme.Text,
                    ClearTextOnFocus = false,
                    Text = "",
                }, panelF)
                make("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
                stroke(box)
                return box
            end
            local hexBox = field(8, 66, "Hex")
            local rBox = field(78, 34, "Red")
            local gBox = field(116, 34, "Green")
            local bBox = field(154, 34, "Blue")
            local aBox = field(192, 44, "Alpha")

            local function render()
                local col = Color3.fromHSV(h, s, v)
                local pure = Color3.fromHSV(h, 1, 1)
                sv.BackgroundColor3 = pure
                svKnob.Position = UDim2.new(s, 0, 1 - v, 0)
                svKnob.BackgroundColor3 = col
                hueKnob.Position = UDim2.new(0.5, 0, h, 0)
                hueKnob.BackgroundColor3 = pure
                alphaFill.BackgroundColor3 = col
                alphaKnob.Position = UDim2.new(0.5, 0, 1 - a, 0)
                alphaKnob.BackgroundColor3 = col
                alphaKnob.BackgroundTransparency = 1 - a
                newFill.BackgroundColor3 = col
                newFill.BackgroundTransparency = 1 - a
                hexBox.Text = "#" .. col:ToHex()
                rBox.Text = tostring(floor(col.R * 255 + 0.5))
                gBox.Text = tostring(floor(col.G * 255 + 0.5))
                bBox.Text = tostring(floor(col.B * 255 + 0.5))
                aBox.Text = floor(a * 100 + 0.5) .. "%"
            end

            local function commit()
                local col = Color3.fromHSV(h, s, v)
                c[1], c[2], c[3], c[4] = col.R, col.G, col.B, a
                swatch.BackgroundColor3 = col
                render()
                fire()
            end

            local function setRGB(col)
                local nh, ns, nv = Color3.toHSV(col)
                if ns > 0 and nv > 0 then
                    h = nh
                end
                s, v = ns, nv
            end

            local function bindDrag(obj, fn)
                connect(obj.InputBegan, function(input)
                    if isPress(input) then
                        activeSlider = fn
                        fn(input.Position.X, input.Position.Y)
                    end
                end)
            end

            bindDrag(sv, function(x, y)
                local p, sz = sv.AbsolutePosition, sv.AbsoluteSize
                s = clamp((x - p.X) / sz.X, 0, 1)
                v = 1 - clamp((y - p.Y) / sz.Y, 0, 1)
                commit()
            end)
            bindDrag(hue, function(_, y)
                local p, sz = hue.AbsolutePosition, hue.AbsoluteSize
                h = clamp((y - p.Y) / sz.Y, 0, 1)
                commit()
            end)
            bindDrag(alphaBg, function(_, y)
                local p, sz = alphaBg.AbsolutePosition, alphaBg.AbsoluteSize
                a = 1 - clamp((y - p.Y) / sz.Y, 0, 1)
                commit()
            end)

            connect(hexBox.FocusLost, function()
                local t = hexBox.Text:gsub("[#%s]", "")
                local ok, col = pcall(Color3.fromHex, t)
                if ok and typeof(col) == "Color3" then
                    setRGB(col)
                    commit()
                else
                    render()
                end
            end)
            local function rgbField(box, idx)
                connect(box.FocusLost, function()
                    local n = floor(clamp(tonumber(box.Text) or 0, 0, 255))
                    local col = Color3.fromHSV(h, s, v)
                    local t = { floor(col.R * 255 + 0.5), floor(col.G * 255 + 0.5), floor(col.B * 255 + 0.5) }
                    t[idx] = n
                    setRGB(Color3.fromRGB(t[1], t[2], t[3]))
                    commit()
                end)
            end
            rgbField(rBox, 1)
            rgbField(gBox, 2)
            rgbField(bBox, 3)
            connect(aBox.FocusLost, function()
                local t = aBox.Text:gsub("%%", "")
                a = clamp(tonumber(t) or a * 100, 0, 100) / 100
                commit()
            end)

            local function footer(x, label, primary, cb)
                local b = button({
                    Size = UDim2.fromOffset(111, 28),
                    Position = UDim2.fromOffset(x, 224),
                    BackgroundColor3 = primary and Theme.Header or Theme.Button,
                    TextColor3 = Theme.Text,
                    TextSize = 13,
                    Text = label,
                }, panelF)
                make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
                hover(b, primary and Theme.Header or Theme.Button, primary and Color3.fromRGB(255, 80, 90) or Theme.ButtonHover)
                pressable(b)
                connect(b.Activated, cb)
            end
            footer(8, "Cancel", false, function()
                c[1], c[2], c[3], c[4] = orig[1], orig[2], orig[3], orig[4]
                swatch.BackgroundColor3 = Color3.new(orig[1], orig[2], orig[3])
                fire()
                close()
            end)
            footer(125, "Apply", true, close)

            render()
        end)
    end)
    return swatch
end

function api.AddColor(page, label, key, default, onChange)
    registerColor(key, default, onChange)
    local r = panel(row(page, 32))
    local lbl = text({
        Size = UDim2.new(1, -74, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = label,
    }, r)
    local swatch = colorSwatch(r, key)
    local h = {}
    function h.Get() return api.GetColor(key) end
    function h.Set(c, a)
        local cur = Config[key]
        if typeof(c) == "Color3" then
            cur[1], cur[2], cur[3] = c.R, c.G, c.B
        elseif isRGBA(c) then
            cur[1], cur[2], cur[3] = c[1], c[2], c[3]
            if c[4] then cur[4] = c[4] end
        else
            return
        end
        if type(a) == "number" then cur[4] = clamp(a, 0, 1) end
        swatch.BackgroundColor3 = Color3.new(cur[1], cur[2], cur[3])
        local cb = colorCallbacks[key]
        if cb then task.spawn(cb, Color3.new(cur[1], cur[2], cur[3]), cur[4] or 1) end
    end
    return attach(h, r, lbl)
end

function api.AddCheckbox(page, label, key, onChange, colorKey, colorDefault)
    register(key, false, toBool, onChange)
    if colorKey then registerColor(colorKey, colorDefault) end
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
    local rightPad = 10 + W + 8 + (colorKey and 50 or 0)
    local lbl = text({
        Size = UDim2.new(1, -rightPad - 10, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = label,
    }, hit)
    local pressed = false
    local function render(anim)
        local on = Config[key] and true or false
        local kw = pressed and (H - 6 + 6) or (H - 6)
        local px = on and (W - 3 - kw) or 3
        apply(sw, { BackgroundColor3 = on and Theme.CheckMark or Theme.FrameBg }, anim == true, 0.2)
        apply(knob, { Position = UDim2.new(0, px, 0.5, 0), Size = UDim2.fromOffset(kw, H - 6) }, anim == true, 0.22)
    end
    render()
    connect(hit.MouseEnter, function() tw(r, { BackgroundTransparency = 0.92 }, 0.15) end)
    connect(hit.MouseLeave, function()
        tw(r, { BackgroundTransparency = 0.95 }, 0.15)
        if pressed then pressed = false render(true) end
    end)
    connect(hit.MouseButton1Down, function() pressed = true render(true) end)
    connect(hit.MouseButton1Up, function() pressed = false render(true) end)
    refreshers[#refreshers + 1] = function() render(true) end
    connect(hit.Activated, function()
        Config[key] = not Config[key]
        pressed = false
        render(true)
        if onChange then task.spawn(onChange, Config[key]) end
    end)
    if colorKey then
        colorSwatch(r, colorKey, -(10 + W + 8))
    end
    local h = {}
    function h.Get() return Config[key] and true or false end
    function h.Set(v)
        v = toBool(v)
        if v == nil then return end
        Config[key] = v
        render(true)
        if onChange then task.spawn(onChange, v) end
    end
    return attach(h, r, lbl)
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
    local grabScale = make("UIScale", {}, grab)
    local function render(anim)
        local v = get()
        local a = clamp((v - min) / (max - min), 0, 1)
        if anim == true then
            tw(fill, { Size = UDim2.new(a, 0, 1, 0) }, 0.1, Enum.EasingStyle.Quad)
            tw(grab, { Position = UDim2.new(a, -a * THUMB, 1, -7) }, 0.1, Enum.EasingStyle.Quad)
        else
            fill.Size = UDim2.new(a, 0, 1, 0)
            grab.Position = UDim2.new(a, -a * THUMB, 1, -7)
        end
        if not value:IsFocused() then
            value.Text = string.format(fmt, v)
        end
    end
    local function fromX(x)
        local w = math.max(1, bar.AbsoluteSize.X - THUMB)
        local a = clamp((x - bar.AbsolutePosition.X - THUMB / 2) / w, 0, 1)
        set(floor((min + a * (max - min)) * mult + 0.5) / mult)
        render(true)
    end
    connect(value.FocusLost, function()
        local n = tonumber(value.Text)
        if n then
            set(floor(clamp(n, min, max) * mult + 0.5) / mult)
        end
        render(true)
    end)
    connect(bar.InputBegan, function(input)
        if isPress(input) then
            local vp, vs = value.AbsolutePosition, value.AbsoluteSize
            local ix, iy = input.Position.X, input.Position.Y
            if ix >= vp.X and ix <= vp.X + vs.X and iy >= vp.Y and iy <= vp.Y + vs.Y then
                return
            end
            activeSlider = fromX
            tw(grabScale, { Scale = 1.3 }, 0.15, Enum.EasingStyle.Back)
            sliderRelease = function()
                tw(grabScale, { Scale = 1 }, 0.2, Enum.EasingStyle.Back)
            end
            if scroll then
                lockedScroll = scroll
                scroll.ScrollingEnabled = false
            end
            fromX(input.Position.X)
        end
    end)
    refreshers[#refreshers + 1] = function() render(true) end
    render()
    return render
end

function api.AddSlider(page, label, key, min, max, decimals, onChange)
    decimals = decimals or 0
    local mult = 10 ^ decimals
    register(key, min, function(v)
        if type(v) == "number" and v == v then
            return floor(clamp(v, min, max) * mult + 0.5) / mult
        end
    end, onChange)
    local r = panel(row(page, 38))
    local lbl = text({
        Size = UDim2.new(0.5, -12, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextWrapped = true,
        TextSize = 12,
        Text = label,
    }, r)
    local renderSlider = makeSlider(r, {
        Size = UDim2.new(0.5, -12, 1, -6),
        Position = UDim2.new(0.5, 2, 0, 3),
    }, min, max, decimals, function()
        return Config[key]
    end, function(v)
        Config[key] = v
        if onChange then task.spawn(onChange, v) end
    end, page.scroll)
    local h = {}
    function h.Get() return Config[key] end
    function h.Set(v)
        if type(v) ~= "number" or v ~= v then return end
        v = floor(clamp(v, min, max) * mult + 0.5) / mult
        Config[key] = v
        renderSlider(true)
        if onChange then task.spawn(onChange, v) end
    end
    return attach(h, r, lbl)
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
    pressable(b)
    connect(b.Activated, function()
        if callback then task.spawn(callback) end
    end)
    local h = { Instance = b }
    function h.SetTitle(t) b.Text = tostring(t) end
    function h.Click()
        if callback then task.spawn(callback) end
    end
    return attach(h, r, nil, 2)
end

function api.AddCycle(page, label, key, options, onChange)
    register(key, 1, function(v)
        if type(v) == "number" and v == v then
            return clamp(floor(v), 1, #options)
        end
    end, onChange)
    local r = row(page, 34)
    local b = button({
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = Theme.Button,
    }, r)
    make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
    stroke(b)
    hover(b, Theme.Button, Theme.ButtonHover)
    pressable(b)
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
    local h = {}
    function h.Get() return Config[key], options[Config[key]] end
    function h.Set(v)
        local i = type(v) == "number" and floor(v) or (v ~= nil and table.find(options, v))
        if not i then return end
        Config[key] = clamp(i, 1, #options)
        render()
        if onChange then task.spawn(onChange, Config[key]) end
    end
    function h.SetTitle(t)
        label = tostring(t)
        render()
    end
    return attach(h, r, nil, 2)
end

do
    local MOUSE_NAMES = { MouseRight = true, MouseMiddle = true }
    local binds = {}

    local function normKey(v)
        if type(v) ~= "string" then return nil end
        if v == "None" or MOUSE_NAMES[v] then return v end
        local ok, kc = pcall(function() return Enum.KeyCode[v] end)
        if ok and kc then return v end
    end

    connect(UIS.InputBegan, function(input, processed)
        if api.KeyPicking or UIS:GetFocusedTextBox() then return end
        local t = input.UserInputType
        local name
        if t == Enum.UserInputType.Keyboard then
            name = input.KeyCode.Name
        elseif processed then
            return
        elseif t == Enum.UserInputType.MouseButton2 then
            name = "MouseRight"
        elseif t == Enum.UserInputType.MouseButton3 then
            name = "MouseMiddle"
        end
        if not name then return end
        for _, b in ipairs(binds) do
            if b.callback and b.obj and not (b.obj.Locked or b.obj.Destroyed) and Config[b.key] == name then
                task.spawn(b.callback, name)
            end
        end
    end)

    function api.AddKeybind(page, label, key, default, callback, onChange)
        register(key, normKey(default) or "None", normKey, onChange)
        local bind = { key = key, callback = callback }
        binds[#binds + 1] = bind

        local r = panel(row(page, 32))
        local lbl = text({
            Size = UDim2.new(1, -140, 1, 0),
            Position = UDim2.fromOffset(10, 0),
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = label,
        }, r)

        local btn = button({
            Size = UDim2.fromOffset(56, 24),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            BackgroundColor3 = Theme.FrameBg,
            TextSize = 12,
        }, r)
        make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
        local btnStroke = stroke(btn)
        hover(btn, Theme.FrameBg, Theme.Button)

        local picking, conn, cancelStamp = false, nil, 0
        local obj = { Button = btn }
        bind.obj = obj

        local function fit()
            btn.Size = UDim2.fromOffset(math.max(56, btn.TextBounds.X + 22), 24)
        end
        connect(btn:GetPropertyChangedSignal("TextBounds"), fit)

        local function render()
            btn.Text = picking and "..." or tostring(Config[key])
            tw(btnStroke, { Color = picking and Theme.CheckMark or Theme.Border }, 0.15)
            fit()
        end
        render()
        refreshers[#refreshers + 1] = render

        local function finish(newName)
            if not picking then return end
            picking = false
            if conn then
                conn:Disconnect()
                conn = nil
            end
            task.defer(function() api.KeyPicking = false end)
            if newName and normKey(newName) then
                Config[key] = newName
                if onChange then task.spawn(onChange, newName) end
            end
            render()
        end

        local function startPick()
            if picking then return end
            picking = true
            api.KeyPicking = true
            render()
            conn = UIS.InputBegan:Connect(function(input)
                if Config.Unload then
                    finish()
                    return
                end
                local t = input.UserInputType
                if t == Enum.UserInputType.Keyboard then
                    local n = input.KeyCode.Name
                    if n == "Escape" then
                        finish()
                    elseif n == "Backspace" then
                        finish("None")
                    elseif n ~= "Unknown" then
                        finish(n)
                    end
                elseif t == Enum.UserInputType.MouseButton2 then
                    finish("MouseRight")
                elseif t == Enum.UserInputType.MouseButton3 then
                    finish("MouseMiddle")
                elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                    cancelStamp = os.clock()
                    finish()
                end
            end)
        end

        connect(btn.Activated, function()
            if picking or os.clock() - cancelStamp < 0.3 then return end
            startPick()
        end)

        function obj.Get() return Config[key] end
        function obj.Set(v)
            local nv = normKey(v)
            if not nv then return end
            Config[key] = nv
            render()
            if onChange then task.spawn(onChange, nv) end
        end

        return attach(obj, r, lbl)
    end
end

local DD_SEP = "\n"
local dropdowns = {}

local function ddSplit(s)
    if type(s) ~= "string" or s == "" then
        return {}
    end
    local out = {}
    for _, p in ipairs(s:split(DD_SEP)) do
        if p ~= "" then out[#out + 1] = p end
    end
    return out
end

function api.GetDropdown(key)
    local d = dropdowns[key]
    if d and d.multi then
        return ddSplit(Config[key])
    end
    return Config[key]
end

local GameDb = { tried = false, lists = {}, cat = {}, groupIds = {
    "GUN", "AMMO", "THROW", "MED", "ARMOR", "FOOD", "SURV", "EQUIP", "ATT", "OTHER",
} }
for _, c in ipairs({ 20, 21, 22, 23, 24, 25, 26 }) do GameDb.cat[c] = "GUN" end
GameDb.cat[27] = "THROW"
GameDb.cat[29] = "THROW"
GameDb.cat[28] = "MED"
for _, c in ipairs({ 11, 12, 13 }) do GameDb.cat[c] = "ARMOR" end
for _, c in ipairs({ 30, 32, 33 }) do GameDb.cat[c] = "FOOD" end
for _, c in ipairs({ 53, 36, 8, 9, 50, 51 }) do GameDb.cat[c] = "SURV" end
GameDb.cat[19] = "EQUIP"

local function gameIcon(ent)
    local ok, res = pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        if not GameDb.atlas then
            GameDb.atlas = require(rs.Config.UiAtlas)
        end
        local icons = GameDb.atlas.Icons
        if not icons then return nil end
        for _, id in ipairs(ent.ids) do
            local e = icons[id]
            if e then
                local img = rs:GetAttribute("UiImage_Icons" .. e[1])
                if type(img) == "string" and img ~= "" then
                    return { img, Vector2.new(e[2], e[3]), Vector2.new(e[4], e[5]) }
                end
            end
        end
    end)
    return ok and res or nil
end

function GameDb.build()
    if GameDb.tried then return end
    GameDb.tried = true
    local seen = {}
    for _, g in ipairs(GameDb.groupIds) do
        GameDb.lists[g] = {}
        seen[g] = {}
    end
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local items = rs:WaitForChild("Config", 3):WaitForChild("Items", 3)
        for _, folderName in ipairs({ "Weapons", "Attachments", "Gear", "Generic" }) do
            local mod = items:FindFirstChild(folderName)
            if mod then
                local okReq, defs = pcall(require, mod)
                if okReq and type(defs) == "table" then
                    for id, def in pairs(defs) do
                        if type(id) == "number" and type(def) == "table" and type(def.name) == "string"
                            and def.name ~= "" and def.kind ~= "Vehicle" then
                            local gid
                            if folderName == "Attachments" then
                                gid = (def.clipSize or 0) > 0 and "AMMO" or "ATT"
                            else
                                gid = GameDb.cat[def.category or 0] or "OTHER"
                            end
                            local ent = seen[gid][def.name]
                            if not ent then
                                ent = { Name = def.name, ids = {}, Icon = gameIcon }
                                seen[gid][def.name] = ent
                                local list = GameDb.lists[gid]
                                list[#list + 1] = ent
                            end
                            ent.ids[#ent.ids + 1] = id
                        end
                    end
                end
            end
        end
    end)
    for _, list in pairs(GameDb.lists) do
        table.sort(list, function(a, b) return a.Name < b.Name end)
    end
end

function api.GameItems(group)
    GameDb.build()
    return GameDb.lists[group] or {}
end

local function ddNormalize(list)
    local names, ents, seen = {}, {}, {}
    for _, v in ipairs(list or {}) do
        local e = type(v) == "table" and v or { Name = v }
        if e.Name == nil then e.Name = e.Title or e.name or e[1] end
        local n = tostring(e.Name or "")
        e.Name = n
        if n ~= "" and not seen[n] then
            seen[n] = true
            names[#names + 1] = n
            ents[n] = e
        end
    end
    return names, ents
end

local function ddIcon(e)
    if not e then return nil end
    if e.iconCache then return e.iconCache end
    local ic = e.Icon
    if type(ic) == "function" then
        local ok, r = pcall(ic, e)
        ic = ok and r or nil
    end
    if type(ic) == "number" then ic = "rbxassetid://" .. ic end
    if type(ic) == "string" and ic ~= "" then ic = { ic } end
    if type(ic) ~= "table" or type(ic[1]) ~= "string" then return nil end
    e.iconCache = ic
    return ic
end

local function ddSetIcon(img, ic)
    img.Image = ic[1]
    img.ImageRectOffset = ic[2] or Vector2.zero
    img.ImageRectSize = ic[3] or Vector2.zero
end

function api.AddDropdown(page, label, key, options, onChange, multi, default)
    local d = { multi = multi and true or false }
    d.options, d.entries = ddNormalize(options)
    dropdowns[key] = d

    local function norm(v)
        if type(v) ~= "string" then return nil end
        if d.multi then
            local set, out = {}, {}
            for _, p in ipairs(ddSplit(v)) do set[p] = true end
            for _, o in ipairs(d.options) do
                if set[o] then out[#out + 1] = o end
            end
            return table.concat(out, DD_SEP)
        end
        for _, o in ipairs(d.options) do
            if o == v then return v end
        end
    end

    local function payload(nv)
        if d.multi then
            local names, ents = ddSplit(nv), {}
            for i, n in ipairs(names) do ents[i] = d.entries[n] end
            return names, ents
        end
        return nv, d.entries[nv]
    end

    local defStr
    if type(default) == "table" then
        defStr = table.concat(default, DD_SEP)
    elseif default ~= nil then
        defStr = tostring(default)
    end
    register(key, norm(defStr) or (d.multi and "" or (d.options[1] or "")), norm, function(nv)
        if onChange then onChange(payload(nv)) end
    end)

    local r = panel(row(page, 32))
    local lbl = text({
        Size = UDim2.new(0.5, -12, 1, 0),
        Position = UDim2.fromOffset(10, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextSize = 12,
        Text = label,
    }, r)

    local btn = button({
        Size = UDim2.new(0.5, -4, 0, 24),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        BackgroundColor3 = Theme.FrameBg,
    }, r)
    make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
    stroke(btn)
    hover(btn, Theme.FrameBg, Theme.Button)

    local ico = make("ImageLabel", {
        Size = UDim2.fromOffset(26, 18),
        Position = UDim2.fromOffset(6, 3),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
    }, btn)
    local val = text({
        Size = UDim2.new(1, -32, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, btn)

    local arrow = make("Frame", {
        Size = UDim2.fromOffset(12, 12),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0),
        BackgroundTransparency = 1,
    }, btn)
    for _, sgn in ipairs({ 1, -1 }) do
        local line = make("Frame", {
            Size = UDim2.fromOffset(7, 2),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, -sgn * 2, 0.5, 0),
            Rotation = sgn * 45,
            BackgroundColor3 = Theme.Text,
            BorderSizePixel = 0,
        }, arrow)
        make("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
    end
    local function setOpen(o)
        TweenService:Create(arrow, TweenInfo.new(0.15), { Rotation = o and 180 or 0 }):Play()
    end

    local function render()
        local v = Config[key]
        local ic
        if d.multi then
            local list = ddSplit(v)
            val.Text = #list == 0 and "None" or table.concat(list, ", ")
        else
            val.Text = (v ~= nil and v ~= "") and v or "None"
            ic = ddIcon(d.entries[v])
        end
        local x = ic and 38 or 8
        if ic then ddSetIcon(ico, ic) end
        ico.Visible = ic ~= nil
        val.Position = UDim2.fromOffset(x, 0)
        val.Size = UDim2.new(1, -(x + 24), 1, 0)
    end
    render()
    refreshers[#refreshers + 1] = render

    local function isSelected(o)
        if d.multi then
            for _, p in ipairs(ddSplit(Config[key])) do
                if p == o then return true end
            end
            return false
        end
        return Config[key] == o
    end

    connect(btn.Activated, function()
        local n = #d.options
        local hasIcons = false
        for _, o in ipairs(d.options) do
            if ddIcon(d.entries[o]) then
                hasIcons = true
                break
            end
        end
        local itemH = hasIcons and 30 or 26
        local searchH = n > 6 and 30 or 0
        local h = searchH + math.max(1, math.min(n, 6)) * (itemH + 2) + 8
        local w = math.max(btn.AbsoluteSize.X, hasIcons and 190 or 150)
        setOpen(true)
        openPopup(btn, w, h, function(popup, close)
            local items = {}

            local list = make("ScrollingFrame", {
                Position = UDim2.fromOffset(4, searchH + 4),
                Size = UDim2.new(1, -8, 1, -(searchH + 8)),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = Theme.SliderGrab,
                CanvasSize = UDim2.new(),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, popup)
            make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
            make("UIPadding", { PaddingRight = UDim.new(0, 4) }, list)

            if n == 0 then
                text({
                    Size = UDim2.new(1, 0, 0, 26),
                    TextSize = 12,
                    TextTransparency = 0.4,
                    Text = "No options",
                }, list)
                return
            end

            local function paint(o, anim)
                local it = items[o]
                local on = isSelected(o)
                apply(it.btn, {
                    BackgroundColor3 = on and Theme.Header or Theme.Text,
                    BackgroundTransparency = on and 0.85 or 1,
                }, anim, 0.15)
                apply(it.bar, { Size = UDim2.fromOffset(3, on and 12 or 0) }, anim, 0.2)
                if it.box then
                    apply(it.box, { BackgroundColor3 = on and Theme.CheckMark or Theme.FrameBg }, anim, 0.15)
                end
            end
            local function paintAll(anim)
                for o in pairs(items) do paint(o, anim) end
            end

            for i, o in ipairs(d.options) do
                local ic = ddIcon(d.entries[o])
                local b = button({
                    Size = UDim2.new(1, 0, 0, itemH),
                    BackgroundColor3 = Theme.Text,
                    BackgroundTransparency = 1,
                    LayoutOrder = i,
                }, list)
                make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
                local bar = make("Frame", {
                    Size = UDim2.fromOffset(3, 0),
                    Position = UDim2.new(0, 3, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = Theme.Header,
                    BorderSizePixel = 0,
                }, b)
                make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
                local tx = 12
                if hasIcons then
                    tx = 52
                    if ic then
                        local img = make("ImageLabel", {
                            Size = UDim2.fromOffset(38, itemH - 8),
                            Position = UDim2.fromOffset(10, 4),
                            BackgroundTransparency = 1,
                            ScaleType = Enum.ScaleType.Fit,
                        }, b)
                        ddSetIcon(img, ic)
                    end
                end
                text({
                    Size = UDim2.new(1, -(tx + (d.multi and 30 or 8)), 1, 0),
                    Position = UDim2.fromOffset(tx, 0),
                    TextSize = 12,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = o,
                }, b)
                local box
                if d.multi then
                    box = make("Frame", {
                        Size = UDim2.fromOffset(14, 14),
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -8, 0.5, 0),
                        BackgroundColor3 = Theme.FrameBg,
                        BorderSizePixel = 0,
                    }, b)
                    make("UICorner", { CornerRadius = UDim.new(0, 4) }, box)
                    stroke(box)
                end
                items[o] = { btn = b, bar = bar, box = box }

                connect(b.MouseEnter, function()
                    if not isSelected(o) then
                        b.BackgroundColor3 = Theme.Text
                        tw(b, { BackgroundTransparency = 0.92 }, 0.12)
                    end
                end)
                connect(b.MouseLeave, function() paint(o, true) end)
                connect(b.Activated, function()
                    if d.multi then
                        local set = {}
                        for _, p in ipairs(ddSplit(Config[key])) do set[p] = true end
                        set[o] = (not set[o]) or nil
                        local out = {}
                        for _, opt in ipairs(d.options) do
                            if set[opt] then out[#out + 1] = opt end
                        end
                        Config[key] = table.concat(out, DD_SEP)
                        paintAll(true)
                        render()
                        if onChange then task.spawn(onChange, payload(Config[key])) end
                    else
                        local changed = Config[key] ~= o
                        Config[key] = o
                        render()
                        close()
                        if changed and onChange then task.spawn(onChange, payload(o)) end
                    end
                end)
            end
            paintAll()

            if searchH > 0 then
                local box = make("TextBox", {
                    Size = UDim2.new(1, -8, 0, 24),
                    Position = UDim2.fromOffset(4, 4),
                    BackgroundColor3 = Theme.FrameBg,
                    BorderSizePixel = 0,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = Theme.Text,
                    PlaceholderText = "Search...",
                    PlaceholderColor3 = Color3.fromRGB(140, 130, 132),
                    ClearTextOnFocus = false,
                    Text = "",
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, popup)
                make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, box)
                make("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
                stroke(box)
                connect(box:GetPropertyChangedSignal("Text"), function()
                    local q = box.Text:lower()
                    for o, it in pairs(items) do
                        it.btn.Visible = q == "" or o:lower():find(q, 1, true) ~= nil
                    end
                end)
            end
        end, function() setOpen(false) end)
    end)

    local obj = {}
    function obj.Get() return api.GetDropdown(key) end
    function obj.Set(v)
        local s = type(v) == "table" and table.concat(v, DD_SEP) or v
        local nv = norm(s)
        if nv == nil then return end
        Config[key] = nv
        render()
        if onChange then task.spawn(onChange, payload(nv)) end
    end
    function obj.SetOptions(list)
        d.options, d.entries = ddNormalize(list)
        local nv = norm(Config[key])
        if nv == nil then nv = d.multi and "" or (d.options[1] or "") end
        Config[key] = nv
        render()
    end
    return attach(obj, r, lbl)
end

function api.Dropdown(page, cfg)
    cfg = cfg or {}
    local title = tostring(cfg.Title or "Dropdown")
    local values = cfg.Values
    if type(values) == "string" then values = api.GameItems(values) end
    return api.AddDropdown(page, title, cfg.Flag or ("DD_" .. title), values, cfg.Callback, cfg.Multi, cfg.Default)
end

function api.AddTextInput(page, label, key, maxLen, pattern, onSet, opts)
    opts = opts or {}
    local allowEmpty = opts.AllowEmpty == true
    local function clean(v)
        v = tostring(v)
        if pattern then v = (v:gsub(pattern, "")) end
        return v:sub(1, maxLen or 32)
    end
    register(key, opts.Default ~= nil and clean(opts.Default) or "", function(v)
        if type(v) ~= "string" then
            return nil
        end
        v = clean(v)
        if v ~= "" or allowEmpty then
            return v
        end
    end, onSet)
    local r = row(page, 28)
    local lbl = text({
        Size = UDim2.new(0.35, 0, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = label,
    }, r)
    local box = make("TextBox", {
        Size = UDim2.new(0.65, 0, 0, 26),
        Position = UDim2.new(0.35, 0, 0, 1),
        BackgroundColor3 = Theme.FrameBg,
        BorderSizePixel = 0,
        Font = Enum.Font.Code,
        TextSize = 14,
        TextColor3 = Theme.Text,
        Text = tostring(Config[key]),
        PlaceholderText = opts.Placeholder or "",
        PlaceholderColor3 = Color3.fromRGB(140, 130, 132),
        ClearTextOnFocus = opts.ClearTextOnFocus == true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, r)
    make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
    make("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
    local boxStroke = stroke(box)
    connect(box.Focused, function() tw(boxStroke, { Color = Theme.CheckMark }, 0.2) end)
    connect(box.FocusLost, function() tw(boxStroke, { Color = Theme.Border }, 0.2) end)
    refreshers[#refreshers + 1] = function() box.Text = tostring(Config[key]) end
    local function commit(s)
        s = clean(s)
        if s == "" and not allowEmpty then s = tostring(Config[key]) end
        Config[key] = s
        box.Text = s
        if onSet then task.spawn(onSet, s) end
    end
    connect(box.FocusLost, function() commit(box.Text) end)
    local h = { Instance = box }
    function h.Get() return Config[key] end
    function h.Set(v) commit(v) end
    return attach(h, r, lbl, 1)
end

function api.Input(page, cfg)
    cfg = cfg or {}
    local title = tostring(cfg.Title or "Input")
    local pattern = cfg.Pattern
    if cfg.Numeric and not pattern then pattern = "[^%d%.%-]" end
    local default = cfg.Default
    if default == nil then default = cfg.Value end
    return api.AddTextInput(page, title, cfg.Flag or ("IN_" .. title), cfg.MaxLength or 64, pattern, cfg.Callback, {
        Placeholder = cfg.Placeholder,
        Default = default,
        AllowEmpty = true,
        ClearTextOnFocus = cfg.ClearTextOnFocus,
    })
end

local function cfgOf(v, field)
    if type(v) == "table" then return v end
    return { [field or "Title"] = v }
end

local function flagOf(cfg, prefix)
    return cfg.Flag or (prefix .. tostring(cfg.Title or ""))
end

local function preset(key, v)
    if Config[key] == nil and v ~= nil then Config[key] = v end
end

function api.Toggle(page, cfg)
    cfg = cfgOf(cfg)
    local key = flagOf(cfg, "TG_")
    local def = cfg.Default
    if def == nil then def = cfg.Value end
    if def ~= nil then preset(key, def and true or false) end
    return api.AddCheckbox(page, tostring(cfg.Title or "Toggle"), key, cfg.Callback, cfg.ColorFlag, cfg.ColorDefault)
end

function api.Button(page, cfg)
    cfg = cfgOf(cfg)
    return api.AddButton(page, tostring(cfg.Title or "Button"), cfg.Callback)
end

function api.Slider(page, cfg)
    cfg = cfgOf(cfg)
    local v = type(cfg.Value) == "table" and cfg.Value or {}
    local min = v.Min or cfg.Min or 0
    local max = v.Max or cfg.Max or 100
    local def = v.Default or (type(cfg.Value) == "number" and cfg.Value) or cfg.Default or min
    local step = cfg.Step or 1
    local decimals = cfg.Decimals or 0
    if not cfg.Decimals then
        while decimals < 4 and math.abs(step * 10 ^ decimals - floor(step * 10 ^ decimals + 0.5)) > 1e-9 do
            decimals = decimals + 1
        end
    end
    local key = flagOf(cfg, "SL_")
    preset(key, clamp(def, min, max))
    return api.AddSlider(page, tostring(cfg.Title or "Slider"), key, min, max, decimals, cfg.Callback)
end

function api.Keybind(page, cfg)
    cfg = cfgOf(cfg)
    local def = cfg.Default
    if def == nil then def = cfg.Value end
    return api.AddKeybind(page, tostring(cfg.Title or "Keybind"), flagOf(cfg, "KB_"), def, cfg.Callback)
end

function api.Colorpicker(page, cfg)
    cfg = cfgOf(cfg)
    local def = cfg.Default
    if def == nil then def = cfg.Value end
    return api.AddColor(page, tostring(cfg.Title or "Color"), flagOf(cfg, "CP_"), def or Color3.new(1, 1, 1), cfg.Callback)
end

function api.Paragraph(page, cfg)
    cfg = cfgOf(cfg)
    local r = panel(row(page, 0))
    r.AutomaticSize = Enum.AutomaticSize.Y
    make("UIPadding", {
        PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
    }, r)
    make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, r)
    local lbl = text({
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextSize = 13,
        TextWrapped = true,
        RichText = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        Text = tostring(cfg.Title or ""),
        LayoutOrder = 1,
    }, r)
    lbl.Font = Enum.Font.GothamBold
    local desc
    if cfg.Desc ~= nil and tostring(cfg.Desc) ~= "" then
        desc = text({
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextSize = 12,
            TextWrapped = true,
            RichText = true,
            TextTransparency = 0.4,
            TextYAlignment = Enum.TextYAlignment.Top,
            Text = tostring(cfg.Desc),
            LayoutOrder = 2,
        }, r)
    end
    local h = {}
    function h.Get() return lbl.Text end
    function h.Set(v) lbl.Text = tostring(v) end
    function h.SetDesc(v)
        if desc then desc.Text = tostring(v) end
    end
    return attach(h, r, lbl)
end

onLoaded = function()
    titleLbl.Text = Config.Title
    refreshUI()
end

function api.AddConfigSection(page)
    api.AddText(page, "Config")
    api.AddSeparator(page)
    if not fsOk then
        api.AddText(page, "File API not supported")
        return
    end
    api.AddCheckbox(page, "Auto save config", "AutoSave")
    api.AddButton(page, "Save config now", function()
        saveConfig(true)
    end)
    api.AddButton(page, "Load config", function()
        if loadConfig() then
            setStatus("Loaded " .. os.date("%H:%M:%S"))
        else
            setStatus("No config file")
        end
    end)
    api.AddButton(page, "Delete config file", api.DeleteConfig)
    statusLabel = text({
        Size = UDim2.fromScale(1, 1),
        TextSize = 12,
        TextColor3 = Color3.fromRGB(140, 150, 170),
        Text = loadedAtStart and "Loaded saved config" or "No saved config yet",
    }, row(page, 18))
end

local tabs = {}
local currentTab = 0

local function selectTab(i)
    local changed = currentTab ~= i
    currentTab = i
    for j, t in ipairs(tabs) do
        local on = j == i
        apply(t.btn, {
            BackgroundTransparency = on and 0.93 or 1,
            TextTransparency = on and 0 or 0.3,
        }, changed, 0.2)
        apply(t.stroke, { Transparency = on and 0.75 or 1 }, changed, 0.2)
        apply(t.bar, { Size = UDim2.fromOffset(3, on and 14 or 0) }, changed, 0.25)
        local h = t.page.holder
        if on then
            h.Visible = true
            if changed then
                h.GroupTransparency = 1
                h.Position = UDim2.fromOffset(0, 14)
                tw(h, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.3)
            end
        else
            h.Visible = false
        end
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
        Size = UDim2.fromOffset(3, 0),
        Position = UDim2.new(0, -10, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.Header,
        BorderSizePixel = 0,
    }, btn)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    connect(btn.MouseEnter, function()
        if currentTab ~= index then tw(btn, { BackgroundTransparency = 0.96, TextTransparency = 0.1 }, 0.15) end
    end)
    connect(btn.MouseLeave, function()
        if currentTab ~= index then tw(btn, { BackgroundTransparency = 1, TextTransparency = 0.3 }, 0.15) end
    end)
    connect(btn.Activated, function() selectTab(index) end)
    tabs[index] = { page = page, btn = btn, stroke = st, bar = bar }
    if index == 1 then selectTab(1) end
    return page
end

local fullSize = window.Size
local showToken = 0
local function setShow(v)
    v = v and true or false
    Config.Show = v
    showToken = showToken + 1
    local token = showToken
    local folded = UDim2.new(fullSize.X.Scale, fullSize.X.Offset, 0, 0)
    if v then
        if not window.Visible then
            window.Size = folded
            window.GroupTransparency = 1
        end
        window.Visible = true
        tw(window, { Size = fullSize }, 0.4, Enum.EasingStyle.Quint)
        tw(window, { GroupTransparency = 0 }, 0.25, Enum.EasingStyle.Quad)
    else
        tw(window, { Size = folded }, 0.3, Enum.EasingStyle.Quint, EASE_IN)
        local t = tw(window, { GroupTransparency = 1 }, 0.3, Enum.EasingStyle.Quad, EASE_IN)
        local function finish()
            if token == showToken and not Config.Show then
                window.Visible = false
            end
        end
        t.Completed:Connect(finish)
        task.delay(0.45, finish)
    end
end
api.SetShow = setShow

function api.SetTitle(name)
    Config.Title = name
    titleLbl.Text = name
end

do
    local PAD, RADIUS = 14, 18
    local notifyW = math.min(300, viewport.X - 24)

    local holder = make("Frame", {
        Name = randomName(),
        Position = UDim2.new(1, -29, 0, 56),
        AnchorPoint = Vector2.new(1, 0),
        Size = UDim2.new(0, notifyW, 1, -156),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, gui)
    make("UIListLayout", {
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 8),
    }, holder)
    make("UIPadding", { PaddingBottom = UDim.new(0, 29) }, holder)

    function api.SetNotificationLower(lower)
        holder.Size = UDim2.new(0, notifyW, 1, lower and -56 or -156)
    end

    function api.Notify(opts)
        opts = opts or {}
        if Config.Unload then return end

        local title = tostring(opts.Title or "Notification")
        local content = opts.Content ~= nil and tostring(opts.Content) or nil
        local duration = opts.Duration
        if duration == nil then duration = 5 end
        local canClose = opts.CanClose ~= false
        local icon = opts.Icon
        if type(icon) == "number" then icon = "rbxassetid://" .. icon end

        local obj = { Closed = false }

        local slot = make("Frame", {
            Name = randomName(),
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, holder)

        local card = make("CanvasGroup", {
            Name = randomName(),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(2, 0, 1, 0),
            BackgroundColor3 = Theme.WindowBg,
            BackgroundTransparency = 0.04,
            BorderSizePixel = 0,
        }, slot)
        make("UICorner", { CornerRadius = UDim.new(0, RADIUS) }, card)
        stroke(card)

        make("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Theme.FrameBg,
            BackgroundTransparency = 0.6,
            BorderSizePixel = 0,
        }, card)

        local durClip = make("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, card)
        make("Frame", {
            Size = UDim2.new(0, notifyW, 1, 0),
            BackgroundColor3 = Theme.Header,
            BackgroundTransparency = 0.85,
            BorderSizePixel = 0,
        }, durClip)

        local body = make("Frame", {
            Size = UDim2.new(1, icon and (-28 - PAD) or 0, 0, 0),
            Position = UDim2.fromScale(1, 0),
            AnchorPoint = Vector2.new(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, card)
        make("UIPadding", {
            PaddingTop = UDim.new(0, PAD),
            PaddingBottom = UDim.new(0, PAD),
            PaddingLeft = UDim.new(0, PAD),
            PaddingRight = UDim.new(0, PAD),
        }, body)
        make("UIListLayout", { Padding = UDim.new(0, PAD / 3), SortOrder = Enum.SortOrder.LayoutOrder }, body)

        local titleLbl = text({
            Size = UDim2.new(1, -30 - PAD, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextSize = 18,
            TextWrapped = true,
            RichText = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            Text = title,
            LayoutOrder = 1,
        }, body)
        titleLbl.Font = Enum.Font.GothamBold

        if content then
            text({
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextSize = 15,
                TextWrapped = true,
                RichText = true,
                TextTransparency = 0.4,
                TextYAlignment = Enum.TextYAlignment.Top,
                Text = content,
                LayoutOrder = 2,
            }, body)
        end

        if icon then
            make("ImageLabel", {
                Size = UDim2.fromOffset(26, 26),
                Position = UDim2.fromOffset(PAD, PAD),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Image = tostring(icon),
                ScaleType = Enum.ScaleType.Fit,
            }, card)
        end

        function obj.Close()
            if obj.Closed then return end
            obj.Closed = true
            pcall(function()
                tw(slot, { Size = UDim2.new(1, 0, 0, -8) }, 0.45)
                tw(card, { Position = UDim2.new(2, 0, 1, 0) }, 0.55)
            end)
            task.wait(0.45)
            pcall(function() slot:Destroy() end)
        end

        if canClose then
            local closeX = button({
                Size = UDim2.fromOffset(20, 20),
                Position = UDim2.new(1, -(PAD - 2), 0, PAD - 2),
                AnchorPoint = Vector2.new(1, 0),
                BackgroundTransparency = 1,
                ZIndex = 3,
            }, card)
            local lines = {}
            for _, rot in ipairs({ 45, -45 }) do
                lines[#lines + 1] = make("Frame", {
                    Size = UDim2.fromOffset(12, 2),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Rotation = rot,
                    BackgroundColor3 = Theme.Text,
                    BackgroundTransparency = 0.4,
                    BorderSizePixel = 0,
                }, closeX)
            end
            connect(closeX.MouseEnter, function()
                for _, l in ipairs(lines) do tw(l, { BackgroundTransparency = 0 }, 0.15) end
            end)
            connect(closeX.MouseLeave, function()
                for _, l in ipairs(lines) do tw(l, { BackgroundTransparency = 0.4 }, 0.15) end
            end)
            connect(closeX.Activated, function() task.spawn(obj.Close) end)
        end

        task.spawn(function()
            task.wait()
            if obj.Closed or Config.Unload then return end
            pcall(function()
                tw(slot, { Size = UDim2.new(1, 0, 0, card.AbsoluteSize.Y) }, 0.45)
                tw(card, { Position = UDim2.new(0, 0, 1, 0) }, 0.45)
            end)
            if duration and duration > 0 then
                pcall(function()
                    tw(durClip, { Size = UDim2.new(0, 0, 1, 0) }, duration, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
                end)
                task.wait(duration)
                obj.Close()
            end
        end)

        return obj
    end
end

local function Unload()
    if Config.AutoSave then pcall(saveConfig) end
    Config.Unload = true
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    pcall(function() gui:Destroy() end)
    if env.GuiFramework == api then env.GuiFramework = nil end
end
api.Unload = Unload

connect(closeBtn.Activated, function() setShow(false) end)

fab = button({
    Size = UDim2.fromOffset(52, 32),
    Position = UDim2.fromOffset(floor(viewport.X / 2) - 26, 8),
    BackgroundColor3 = Theme.TitleActive,
    Text = "UI",
}, gui)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fab)
stroke(fab)
hover(fab, Theme.TitleActive, Theme.ButtonHover)
pressable(fab, 0.9)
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
        fullSize = window.Size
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
        if sliderRelease then
            sliderRelease()
            sliderRelease = nil
        end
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
        and not api.KeyPicking
        and input.KeyCode.Name == Config.MenuKey then
        setShow(not Config.Show)
    end
end)

local Window = {}

function Window:Tab(cfg)
    cfg = cfgOf(cfg)
    return api.AddTab(tostring(cfg.Title or "Tab"))
end

function Window:MiscTab(title)
    local misc = api.AddTab(tostring(title or "Misc"))
    api.AddKeybind(misc, "Menu key", "MenuKey", "RightControl")
    api.AddSpacing(misc)
    api.AddConfigSection(misc)
    api.AddSpacing(misc)
    api.AddButton(misc, "Unload", Unload)
    return misc
end

function Window:SetTitle(t) api.SetTitle(tostring(t)) end
function Window:SelectTab(i) selectTab(i) end
function Window:Show() setShow(true) end
function Window:Hide() setShow(false) end
function Window:Toggle() setShow(not Config.Show) end
function Window:Notify(opts) return api.Notify(opts) end
function Window:Unload() Unload() end
Window.Destroy = Window.Unload

api.Window = Window

function api.CreateWindow(a, b)
    local cfg = (a == api) and b or a
    if type(cfg) == "table" and cfg.Title ~= nil then
        api.SetTitle(tostring(cfg.Title))
    end
    return Window
end

function api.Tab(a, b)
    return Window:Tab((a == api) and b or a)
end

if Config.Show then
    window.Visible = false
    setShow(true)
end

env.GuiFramework = api
return api
