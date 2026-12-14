--local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/EmpressPhoenix/Gui/main/gui_framework.lua"))()
-- GUI Framework (โครงสร้าง GUI อย่างเดียว ไม่มีฟังก์ชันเกม)
-- โหลดผ่านเว็บ: loadstring(game:HttpGet("URL"))()
-- ใช้งาน: local UI = loadstring(game:HttpGet("URL"))()
--         local tab = UI.AddTab("Main")
--         UI.AddCheckbox(tab, "Example", "Example")  -- ผูกกับ UI.Config.Example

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
    AutoSave = true,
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
-- Auto Config (save / load / auto-save)
----------------------------------------------------------------
local HttpService = game:GetService("HttpService")
local CFG_DIR, CFG_FILE = "ZhenfeiGUI", "ZhenfeiGUI/config.json"
local SAVE_SKIP = { Show = true, Unload = true }
local fsOk = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local saved, specs, handlers = {}, {}, {}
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

-- ใส่ค่าที่เซฟไว้ลง Config (spec = ตัวตรวจ/แปลงค่า, ถ้า fire จะเรียก onChange เมื่อค่าเปลี่ยน)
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

-- เรียกตอนสร้างคอมโพเนนต์: ตั้งค่า default แล้วทับด้วยค่าที่เซฟไว้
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

local function snapshot()
    local out = {}
    -- เก็บค่าที่เซฟไว้ของ key ที่ยังไม่ถูกสร้าง จะได้ไม่หาย
    for k, v in pairs(saved) do
        local t = type(v)
        if not SAVE_SKIP[k] and (t == "number" or t == "boolean" or t == "string") then
            out[k] = v
        end
    end
    for k, v in pairs(Config) do
        local t = type(v)
        if not SAVE_SKIP[k] and (t == "number" or t == "boolean" or t == "string") then
            out[k] = v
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
        parts[i] = k .. "=" .. tostring(snap[k])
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
        -- รวมกับไฟล์เก่าบนดิสก์ : ไม่ลบ key เก่า แค่อัปเดต/เพิ่ม key ใหม่เข้าไป
        local merged = {}
        if isfile(CFG_FILE) then
            local raw = readfile(CFG_FILE)
            local okd, disk = pcall(HttpService.JSONDecode, HttpService, raw)
            if okd and type(disk) == "table" then
                merged = disk
            elseif raw ~= "" then
                -- ไฟล์เก่าอ่านไม่ได้ (เสีย) : สำรองไว้ก่อนเขียนทับ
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
    lastSig = nil
    setStatus("Config file deleted")
end

-- เปลี่ยนโฟลเดอร์เก็บ config (เรียกก่อนสร้าง UI เพื่อแยก config แต่ละสคริปต์)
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

-- Auto save ทุก 2 วินาที (เซฟเฉพาะตอนค่าเปลี่ยน)
task.spawn(function()
    while not Config.Unload do
        task.wait(2)
        if Config.AutoSave and not Config.Unload then
            pcall(saveConfig)
        end
    end
end)

----------------------------------------------------------------
-- ScreenGui
----------------------------------------------------------------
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
    register(key, false, toBool, onChange)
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
    local mult = 10 ^ decimals
    register(key, min, function(v)
        if type(v) == "number" and v == v then
            return floor(clamp(v, min, max) * mult + 0.5) / mult
        end
    end, onChange)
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
    register(key, "", function(v)
        if type(v) ~= "string" then
            return nil
        end
        if pattern then v = (v:gsub(pattern, "")) end
        v = v:sub(1, maxLen or 32)
        if v ~= "" then
            return v
        end
    end, onSet)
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

-- ส่วน Config (Auto save / Save now / Load / Delete + สถานะ) ใส่ในหน้าไหนก็ได้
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
    if Config.AutoSave then pcall(saveConfig, true) end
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
api.AddConfigSection(misc)
api.AddSpacing(misc)
api.AddButton(misc, "Unload", Unload)

env.GuiFramework = api
return api
