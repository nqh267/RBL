local bitlib = bit32 or bit
local band = bitlib.band
local bor = bitlib.bor
local bxor = bitlib.bxor
local bnot = bitlib.bnot
local lrotate = bitlib.lrotate

local B64CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64LOOKUP = {}
for i = 1, #B64CHARS do
    B64LOOKUP[string.byte(B64CHARS, i)] = i - 1
end

local function b64encode(data)
    data = tostring(data)
    local out = {}
    local n = #data
    local i = 1
    while i <= n do
        local a = string.byte(data, i)
        local b = string.byte(data, i + 1)
        local c = string.byte(data, i + 2)
        local x1 = math.floor(a / 4)
        local x2 = (a % 4) * 16 + (b and math.floor(b / 16) or 0)
        local x3
        local x4
        if b then
            x3 = (b % 16) * 4 + (c and math.floor(c / 64) or 0)
        else
            x3 = 64
        end
        if c then
            x4 = c % 64
        else
            x4 = 64
        end
        out[#out + 1] = string.sub(B64CHARS, x1 + 1, x1 + 1)
        out[#out + 1] = string.sub(B64CHARS, x2 + 1, x2 + 1)
        if x3 == 64 then out[#out + 1] = "=" else out[#out + 1] = string.sub(B64CHARS, x3 + 1, x3 + 1) end
        if x4 == 64 then out[#out + 1] = "=" else out[#out + 1] = string.sub(B64CHARS, x4 + 1, x4 + 1) end
        i = i + 3
    end
    return table.concat(out)
end

local function b64decode(s)
    s = tostring(s):gsub("%s", "")
    local out = {}
    local buf = 0
    local bits = 0
    for i = 1, #s do
        local ch = string.sub(s, i, i)
        if ch ~= "=" then
            local v = B64LOOKUP[string.byte(ch)]
            if v then
                buf = buf * 64 + v
                bits = bits + 6
                while bits >= 8 do
                    bits = bits - 8
                    local divisor = 2 ^ bits
                    out[#out + 1] = string.char(math.floor(buf / divisor) % 256)
                    buf = buf % divisor
                end
            end
        end
    end
    return table.concat(out)
end

local function xorString(data, key)
    local out = {}
    for i = 1, #data do
        out[i] = string.char(bxor(string.byte(data, i), key))
    end
    return table.concat(out)
end

local function urlencode(s)
    s = tostring(s)
    return (string.gsub(s, "[^%w%-%._~]", function(c)
        return string.format("%%%02X", string.byte(c))
    end))
end

local MD5_SHIFT = {
    7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
    5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
    4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
    6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
}
local MD5_K = {}
for i = 1, 64 do
    local v = math.floor(math.abs(math.sin(i)) * 4294967296)
    if v >= 4294967296 then v = v - 4294967296 end
    MD5_K[i] = v
end

local function md5(message)
    local msg = tostring(message)
    local len = #msg
    local bitLen = len * 8
    local pad = (55 - len) % 64
    local data = msg .. "\128" .. string.rep("\0", pad) .. string.char(
        bitLen % 256,
        math.floor(bitLen / 256) % 256,
        math.floor(bitLen / 65536) % 256,
        math.floor(bitLen / 16777216) % 256,
        0, 0, 0, 0)

    local a0 = 0x67452301
    local b0 = 0xefcdab89
    local c0 = 0x98badcfe
    local d0 = 0x10325476
    local a, b, c, d = a0, b0, c0, d0
    local blocks = math.floor(#data / 64)

    for blk = 0, blocks - 1 do
        local base = blk * 64
        local M = {}
        for i = 0, 15 do
            local o = base + i * 4 + 1
            local b1, b2, b3, b4 = string.byte(data, o, o + 3)
            M[i] = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
        end
        a, b, c, d = a0, b0, c0, d0
        for j = 1, 64 do
            local idx = j - 1
            local f, g
            if idx < 16 then
                f = bor(band(b, c), band(bnot(b), d))
                g = idx
            elseif idx < 32 then
                f = bor(band(d, b), band(bnot(d), c))
                g = (5 * idx + 1) % 16
            elseif idx < 48 then
                f = bxor(bxor(b, c), d)
                g = (3 * idx + 5) % 16
            else
                f = bxor(c, bor(b, bnot(d)))
                g = (7 * idx) % 16
            end
            f = (f + a + MD5_K[j] + M[g]) % 4294967296
            local tmp = d
            d = c
            c = b
            b = (b + lrotate(f, MD5_SHIFT[j])) % 4294967296
            a = tmp
        end
        a0 = (a0 + a) % 4294967296
        b0 = (b0 + b) % 4294967296
        c0 = (c0 + c) % 4294967296
        d0 = (d0 + d) % 4294967296
    end

    local function hexword(x)
        local parts = {}
        for i = 0, 3 do
            parts[#parts + 1] = string.format("%02x", math.floor(x / (2 ^ (i * 8))) % 256)
        end
        return table.concat(parts)
    end

    return hexword(a0) .. hexword(b0) .. hexword(c0) .. hexword(d0)
end

local function jsonString(src, field)
    if not src then return nil end
    local v = string.match(src, '"' .. field .. '"%s*:%s*"([^"]*)"')
    return v
end

local function jsonNumber(src, field)
    if not src then return nil end
    local v = string.match(src, '"' .. field .. '"%s*:%s*(-?%d+%.?%d*)')
    return v and tonumber(v) or nil
end

local function jsonTruthy(src, field)
    if not src then return false end
    local v = string.match(src, '"' .. field .. '"%s*:%s*([%w"]+)')
    if not v then return false end
    v = string.lower(v):gsub('"', "")
    return v == "true" or v == "1" or v == "ok" or v == "success"
end

local function decryptServerPackage(base64Input)
    local raw = b64decode(base64Input)
    if #raw == 0 then return "" end
    local out = {}
    for i = 1, #raw do
        local c = string.byte(raw, i)
        local v = bxor(bxor(bxor(c, 0x4A), math.fmod(i - 1 + 13, 256)), 0xB4)
        out[#out + 1] = string.char(v)
    end
    return table.concat(out)
end

local function encryptClientParam(text)
    return b64encode(xorString(tostring(text), 0x3F))
end

local AVATAR_B64 = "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"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local _vuOk, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)
if not _vuOk then VirtualUser = nil end
local TeleportService = game:GetService("TeleportService")

local LP = Players.LocalPlayer
local Cam = workspace.CurrentCamera
local WAIT = task.wait
local SPAWN = task.spawn
local DELAY = task.delay

local cloneref = cloneref or function(o) return o end

local CFG = {
    Base = "https://keycheater.site/noroot",
    GetKey = "http://keycheater.site/getkey/AntigravityHub",
    Secret = "TayCheater_v10_Ultra_E2EE_Handshake_2026_SecureCore",
    GameId = "noroot",
    Version = "1.0",
}

local PRESETS = {
    {
        name = "Antigravity Blue",
        bg = Color3.fromRGB(9, 13, 22),
        panel = Color3.fromRGB(13, 18, 30),
        card = Color3.fromRGB(19, 27, 44),
        card2 = Color3.fromRGB(25, 35, 56),
        accent = Color3.fromRGB(66, 133, 244),
        accent2 = Color3.fromRGB(129, 180, 255),
        purple = Color3.fromRGB(155, 114, 239),
    },
    {
        name = "Quantum Violet",
        bg = Color3.fromRGB(12, 10, 24),
        panel = Color3.fromRGB(18, 15, 34),
        card = Color3.fromRGB(27, 22, 48),
        card2 = Color3.fromRGB(36, 30, 62),
        accent = Color3.fromRGB(139, 92, 246),
        accent2 = Color3.fromRGB(196, 181, 253),
        purple = Color3.fromRGB(56, 189, 248),
    },
    {
        name = "Emerald Core",
        bg = Color3.fromRGB(7, 16, 18),
        panel = Color3.fromRGB(10, 23, 26),
        card = Color3.fromRGB(15, 33, 37),
        card2 = Color3.fromRGB(21, 44, 49),
        accent = Color3.fromRGB(16, 185, 129),
        accent2 = Color3.fromRGB(110, 231, 183),
        purple = Color3.fromRGB(59, 130, 246),
    },
    {
        name = "Crimson Pulse",
        bg = Color3.fromRGB(20, 9, 14),
        panel = Color3.fromRGB(28, 13, 20),
        card = Color3.fromRGB(40, 19, 29),
        card2 = Color3.fromRGB(52, 25, 38),
        accent = Color3.fromRGB(239, 68, 68),
        accent2 = Color3.fromRGB(252, 165, 165),
        purple = Color3.fromRGB(251, 146, 60),
    },
}

local THEME = {
    bg = PRESETS[1].bg,
    panel = PRESETS[1].panel,
    card = PRESETS[1].card,
    card2 = PRESETS[1].card2,
    accent = PRESETS[1].accent,
    accent2 = PRESETS[1].accent2,
    purple = PRESETS[1].purple,
    text = Color3.fromRGB(238, 243, 252),
    dim = Color3.fromRGB(142, 157, 184),
    ok = Color3.fromRGB(52, 211, 153),
    bad = Color3.fromRGB(248, 113, 113),
    warn = Color3.fromRGB(251, 191, 36),
}

local function makeHexId(nbytes)
    local chars = "0123456789abcdef"
    local out = {}
    for _ = 1, nbytes do
        local r = math.random(1, 16)
        out[#out + 1] = string.sub(chars, r, r)
    end
    return table.concat(out)
end

local function getHWID()
    local candidates = {}
    local ok
    ok, _ = pcall(function()
        if gethwid then candidates[#candidates + 1] = gethwid() end
    end)
    ok, _ = pcall(function()
        if syn and syn.get_hwid then candidates[#candidates + 1] = syn.get_hwid() end
    end)
    ok, _ = pcall(function()
        if get_hwid then candidates[#candidates + 1] = get_hwid() end
    end)
    ok, _ = pcall(function()
        if syn and syn.get_user_id then candidates[#candidates + 1] = tostring(syn.get_user_id()) end
    end)
    for _, v in ipairs(candidates) do
        if type(v) == "string" and #v >= 8 then return v end
    end

    local file = "AntigravityHub.hwid"
    local stored
    ok, stored = pcall(function()
        if isfile and readfile and isfile(file) then return readfile(file) end
    end)
    if ok and type(stored) == "string" and #stored >= 8 then return stored end

    local id = makeHexId(16)
    pcall(function()
        if writefile then writefile(file, id) end
    end)
    return id
end

local function httpPost(url, body)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
        or (fluxus and fluxus.request) or (krnl and krnl.request) or (electrons and electrons.request)
    if not req then return nil, "NO_HTTP" end
    local headers = {
        ["Content-Type"] = "application/x-www-form-urlencoded",
        ["Accept"] = "application/json, text/plain",
        ["User-Agent"] = "GoogleAntigravity/Runtime-2.6",
    }
    local ok, res = pcall(req, { Url = url, Method = "POST", Headers = headers, Body = body })
    if (not ok) or type(res) ~= "table" then
        ok, res = pcall(req, url, "POST", headers, body)
    end
    if (not ok) or type(res) ~= "table" then return nil, "REQ_FAIL" end
    local out = res.Body or res.body
    if type(out) ~= "string" then return nil, "EMPTY" end
    return out, res
end

local function loginWithKey(rawKey)
    local key = tostring(rawKey or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if key == "" then return false, "Bạn chưa nhập key" end

    local uuid = getHWID()
    local body = "g_id=" .. urlencode(encryptClientParam(CFG.GameId))
        .. "&k_val=" .. urlencode(encryptClientParam(key))
        .. "&u_hwid=" .. urlencode(encryptClientParam(uuid))

    local respBody, err = httpPost(CFG.Base, body)
    if not respBody then
        return false, "Không kết nối được server key (" .. tostring(err) .. ")"
    end

    local plain = decryptServerPackage(respBody)
    if plain == "" then return false, "Server trả về dữ liệu rỗng" end

    if not jsonTruthy(plain, "status") then
        local reason = jsonString(plain, "reason") or "KEY SAI / HẾT HẠN"
        return false, tostring(reason)
    end

    local token = jsonString(plain, "token")
    local rng = jsonNumber(plain, "rng")
    local exp = jsonString(plain, "EXP")
    if not exp then
        local n = jsonNumber(plain, "EXP")
        if n then exp = tostring(n) end
    end

    if not token or #token == 0 then return false, "Thiếu token" end
    if not rng then return false, "Thiếu rng" end
    if rng + 30 <= os.time() then return false, "Lệch thời gian máy, chỉnh lại giờ đi" end

    local auth = uuid .. "#" .. CFG.Secret .. "#" .. key .. "#" .. CFG.GameId
    local myToken = md5(auth)
    if string.lower(myToken) ~= string.lower(token) then
        return false, "Handshake sai (token mismatch)"
    end

    return true, { key = key, token = token, exp = exp or "—", hwid = uuid }
end

local State = {
    Farm = false,
    BringMob = false,
    AutoAttack = false,
    AutoChest = false,
    AutoFruit = false,
    FastAttack = false,
    KillAuraFx = false,
    ESPPlayer = false,
    ESPFruit = false,
    ESPChest = false,
    ESPMob = false,
    ShowLine = false,
    ShowBox = false,
    ShowHealth = false,
    Hitbox = false,
    HitboxSize = 15,
    Aimbot = false,
    AimSilent = false,
    AimFOV = 160,
    AimSmooth = 15,
    Fly = false,
    Noclip = false,
    InfJump = false,
    AntiAfk = false,
    AutoRejoin = false,
    WalkSpeed = 16,
    JumpPower = 50,
    FlySpeed = 60,
    MenuWidth = 620,
    MenuHeight = 430,
    PresetIndex = 1,
}

local function getHRP()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end

local function enemiesFolder()
    local f = workspace:FindFirstChild("Enemies")
    if f then return f end
    return nil
end

local function isAlive(model)
    local h = model:FindFirstChildOfClass("Humanoid")
    local r = model:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end

local function aliveMobs()
    local list = {}
    local f = enemiesFolder()
    if not f then return list end
    for _, m in ipairs(f:GetChildren()) do
        if isAlive(m) then list[#list + 1] = m end
    end
    return list
end

local function nearestFrom(list, origin)
    local best, bestDist
    for _, m in ipairs(list) do
        local r = m:FindFirstChild("HumanoidRootPart")
        if r then
            local d = (r.Position - origin).Magnitude
            if not bestDist or d < bestDist then best, bestDist = m, d end
        end
    end
    return best, bestDist
end

local FONT = Enum.Font.Gotham
local FONTB = Enum.Font.GothamBold
local FONTM = Enum.Font.GothamMedium

local function new(class, props, parent)
    local inst = Instance.new(class)
    local targetParent = parent
    for k, v in pairs(props) do
        if k ~= "Parent" then inst[k] = v end
    end
    if props.Parent ~= nil then targetParent = props.Parent end
    if targetParent then inst.Parent = targetParent end
    return inst
end

local function corner(inst, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end

local function stroke(inst, color, transparency, thickness)
    return new("UIStroke", {
        Color = color or THEME.accent,
        Transparency = transparency or 0.5,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, inst)
end

local function pad(inst, all, left, right, top, bottom)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, left or all or 0),
        PaddingRight = UDim.new(0, right or all or 0),
        PaddingTop = UDim.new(0, top or all or 0),
        PaddingBottom = UDim.new(0, bottom or all or 0),
    }, inst)
end

local function gradient(inst, c1, c2, rot)
    return new("UIGradient", {
        Color = ColorSequence.new(c1, c2),
        Rotation = rot or 90,
    }, inst)
end

local function guiParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local Screen = new("ScreenGui", {
    Name = "AntigravityHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999999,
}, guiParent())
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(Screen) end
end)

local ToastHolder = new("Frame", {
    Name = "Toasts",
    Size = UDim2.new(0, 300, 1, -40),
    Position = UDim2.new(1, -318, 0, 20),
    BackgroundTransparency = 1,
    ZIndex = 50,
}, Screen)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, ToastHolder)

local function notify(text, good)
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        ZIndex = 51,
    }, ToastHolder)
    corner(holder, 10)
    stroke(holder, good and THEME.ok or THEME.bad, 0.35, 1)
    new("Frame", {
        Size = UDim2.new(0, 3, 1, -12),
        Position = UDim2.new(0, 8, 0, 6),
        BackgroundColor3 = good and THEME.ok or THEME.bad,
        BorderSizePixel = 0,
    }, holder)
    new("TextLabel", {
        Size = UDim2.new(1, -30, 1, 0),
        Position = UDim2.new(0, 20, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Text = tostring(text),
    }, holder)
    DELAY(3.2, function()
        pcall(function()
            TweenService:Create(holder, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
            WAIT(0.28)
            holder:Destroy()
        end)
    end)
end

local function makeDraggableTapSafe(frame, handle, onTap)
    local dragging = false
    local moved = false
    local startPos, startInput
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            startInput = input.Position
            startPos = frame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startInput
            if delta.Magnitude > 6 then
                moved = true
            end
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved and onTap then
                onTap()
            end
            dragging = false
            moved = false
        end
    end)
end

local function makeDraggable(frame, handle)
    makeDraggableTapSafe(frame, handle, nil)
end

local function sectionLabel(parent, text)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
    }, parent)
    new("Frame", {
        Size = UDim2.new(0, 3, 0, 12),
        Position = UDim2.new(0, 0, 0.5, -6),
        BackgroundColor3 = THEME.purple,
        BorderSizePixel = 0,
    }, row)
    new("TextLabel", {
        Size = UDim2.new(1, -14, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = string.upper(tostring(text)),
    }, row)
    return row
end

local function addToggle(parent, text, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)
    stroke(row, THEME.accent2, 0.85, 1)
    new("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = tostring(text),
    }, row)

    local track = new("Frame", {
        Size = UDim2.new(0, 38, 0, 20),
        Position = UDim2.new(1, -50, 0.5, -10),
        BackgroundColor3 = THEME.dim,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
    }, row)
    corner(track, 10)
    local knob = new("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(0, 2, 0, 2),
        BackgroundColor3 = Color3.fromRGB(240, 246, 255),
        BorderSizePixel = 0,
    }, track)
    corner(knob, 8)

    local on = default and true or false
    local function paint()
        TweenService:Create(track, TweenInfo.new(0.16), {
            BackgroundColor3 = on and THEME.accent or THEME.dim,
            BackgroundTransparency = on and 0.05 or 0.55,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.16), {
            Position = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2),
        }):Play()
    end
    paint()

    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
    }, row)
    hit.MouseButton1Click:Connect(function()
        on = not on
        paint()
        local ok, err = pcall(cb, on)
        if not ok then notify("Lỗi: " .. tostring(err), false) end
    end)
    return row
end

local function addSlider(parent, text, minV, maxV, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)
    stroke(row, THEME.accent2, 0.85, 1)

    new("TextLabel", {
        Size = UDim2.new(1, -70, 0, 22),
        Position = UDim2.new(0, 12, 0, 6),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = tostring(text),
    }, row)

    local valueLabel = new("TextLabel", {
        Size = UDim2.new(0, 60, 0, 22),
        Position = UDim2.new(1, -72, 0, 6),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = tostring(default),
    }, row)

    local bar = new("Frame", {
        Size = UDim2.new(1, -24, 0, 6),
        Position = UDim2.new(0, 12, 1, -14),
        BackgroundColor3 = Color3.fromRGB(32, 44, 68),
        BorderSizePixel = 0,
    }, row)
    corner(bar, 3)
    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = THEME.accent,
        BorderSizePixel = 0,
    }, bar)
    corner(fill, 3)
    local knob = new("Frame", {
        Size = UDim2.new(0, 12, 0, 12),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.fromRGB(245, 249, 255),
        BorderSizePixel = 0,
    }, bar)
    corner(knob, 6)

    local dragging = false
    local function apply(v, fire)
        v = math.clamp(tonumber(v) or minV, minV, maxV)
        local ratio = 0
        if maxV > minV then ratio = (v - minV) / (maxV - minV) end
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        valueLabel.Text = tostring(math.floor(v + 0.5))
        if fire then
            local ok, err = pcall(cb, math.floor(v + 0.5))
            if not ok then notify("Lỗi: " .. tostring(err), false) end
        end
    end
    apply(default, false)

    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
    }, bar)
    local function fromX(x)
        local abs = bar.AbsolutePosition.X
        local w = bar.AbsoluteSize.X
        if w <= 0 then return minV end
        local ratio = math.clamp((x - abs) / w, 0, 1)
        return minV + ratio * (maxV - minV)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            apply(fromX(input.Position.X), true)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            apply(fromX(input.Position.X), true)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    return row
end

local function addButton(parent, text, cb, height)
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, height or 38),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.text,
        Text = tostring(text),
    }, parent)
    corner(btn, 10)
    local st = stroke(btn, THEME.accent2, 0.75, 1)
    gradient(btn, THEME.card2, Color3.fromRGB(16, 26, 46), 90)
    btn.MouseEnter:Connect(function()
        TweenService:Create(st, TweenInfo.new(0.15), { Transparency = 0.25 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(st, TweenInfo.new(0.15), { Transparency = 0.75 }):Play()
    end)
    btn.MouseButton1Click:Connect(function()
        local ok, err = pcall(cb)
        if not ok then notify("Lỗi: " .. tostring(err), false) end
    end)
    return btn
end

local function addWide(parent, text, cb)
    local btn = addButton(parent, text, cb, 38)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(THEME.accent, THEME.purple)
    g.Rotation = 0
    g.Parent = btn
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    return btn
end

HUBF = HUBF or {}

local Login = new("Frame", {
    Name = "Login",
    Size = UDim2.new(0, 404, 0, 360),
    Position = UDim2.new(0.5, -202, 0.5, -180),
    BackgroundColor3 = THEME.panel,
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    ClipsDescendants = false,
}, Screen)
corner(Login, 20)
stroke(Login, THEME.accent2, 0.55, 1.5)
gradient(Login, Color3.fromRGB(17, 24, 40), Color3.fromRGB(9, 13, 22), 135)

local glow = new("Frame", {
    Size = UDim2.new(1, -40, 0, 120),
    Position = UDim2.new(0, 20, 1, -90),
    BackgroundColor3 = THEME.purple,
    BackgroundTransparency = 0.9,
    BorderSizePixel = 0,
}, Login)
corner(glow, 80)

makeDraggable(Login, Login)

local avatarHolder = new("Frame", {
    Size = UDim2.new(0, 84, 0, 84),
    Position = UDim2.new(0.5, -42, 0, 22),
    BackgroundColor3 = Color3.fromRGB(15, 24, 42),
    BorderSizePixel = 0,
}, Login)
corner(avatarHolder, 42)
stroke(avatarHolder, THEME.accent2, 0.2, 2)

local avatarImage = new("ImageLabel", {
    Size = UDim2.new(1, -6, 1, -6),
    Position = UDim2.new(0, 3, 0, 3),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop,
    Image = "",
}, avatarHolder)
corner(avatarImage, 40)

local loginTitle = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 26),
    Position = UDim2.new(0, 0, 0, 116),
    BackgroundTransparency = 1,
    Font = FONTB,
    TextSize = 19,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "Google Antigravity",
}, Login)
local titleGrad = Instance.new("UIGradient")
titleGrad.Color = ColorSequence.new(THEME.accent2, THEME.purple)
titleGrad.Rotation = 0
titleGrad.Parent = loginTitle

new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 18),
    Position = UDim2.new(0, 0, 0, 142),
    BackgroundTransparency = 1,
    Font = FONTM,
    TextSize = 11,
    TextColor3 = THEME.dim,
    Text = "ANTIGRAVITY HUB  •  AGENTIC RUNTIME  •  v" .. CFG.Version,
}, Login)

local KeyBox = new("TextBox", {
    Size = UDim2.new(1, -40, 0, 42),
    Position = UDim2.new(0, 20, 0, 172),
    BackgroundColor3 = Color3.fromRGB(9, 14, 24),
    BorderSizePixel = 0,
    Font = FONTM,
    TextSize = 13,
    TextColor3 = THEME.text,
    PlaceholderText = "Nhập Antigravity key của bạn...",
    PlaceholderColor3 = Color3.fromRGB(100, 116, 145),
    Text = "",
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Login)
corner(KeyBox, 12)
stroke(KeyBox, THEME.accent2, 0.7, 1)
pad(KeyBox, nil, 14, 14, 0, 0)

local StatusLbl = new("TextLabel", {
    Size = UDim2.new(1, -40, 0, 16),
    Position = UDim2.new(0, 20, 0, 220),
    BackgroundTransparency = 1,
    Font = FONTM,
    TextSize = 11,
    TextColor3 = THEME.dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "",
}, Login)

local LoginBtn = new("TextButton", {
    Size = UDim2.new(1, -40, 0, 40),
    Position = UDim2.new(0, 20, 0, 242),
    BackgroundColor3 = THEME.accent,
    BorderSizePixel = 0,
    Font = FONTB,
    TextSize = 13,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "LAUNCH ANTIGRAVITY",
    AutoButtonColor = false,
}, Login)
corner(LoginBtn, 12)
gradient(LoginBtn, THEME.accent, THEME.purple, 0)

local GetKeyBtn = new("TextButton", {
    Size = UDim2.new(1, -40, 0, 34),
    Position = UDim2.new(0, 20, 0, 292),
    BackgroundColor3 = THEME.card,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Font = FONTM,
    TextSize = 12,
    TextColor3 = THEME.accent2,
    Text = "LẤY KEY TẠI KEYCHEATER.SITE",
}, Login)
corner(GetKeyBtn, 10)
stroke(GetKeyBtn, THEME.accent2, 0.65, 1)

local loggingIn = false
local function setStatus(text, color)
    StatusLbl.Text = tostring(text)
    StatusLbl.TextColor3 = color or THEME.dim
end

local function doLogin()
    if loggingIn then return end
    loggingIn = true
    LoginBtn.Text = "INITIALIZING..."
    setStatus("Đang kết nối Antigravity auth server...", THEME.warn)

    SPAWN(function()
        local ok, result = loginWithKey(KeyBox.Text)
        loggingIn = false
        LoginBtn.Text = "LAUNCH ANTIGRAVITY"
        if ok then
            setStatus("Xác thực thành công", THEME.ok)
            notify("Key hợp lệ — mở Antigravity Hub", true)
            WAIT(0.4)
            pcall(function()
                TweenService:Create(Login, TweenInfo.new(0.3), {
                    BackgroundTransparency = 1,
                }):Play()
            end)
            WAIT(0.3)
            Login.Visible = false
            if HUBF.open then HUBF.open(result) end
        else
            setStatus(tostring(result), THEME.bad)
            notify(tostring(result), false)
            pcall(function()
                local orig = KeyBox.Position
                for _ = 1, 3 do
                    KeyBox.Position = orig + UDim2.new(0, 6, 0, 0)
                    WAIT(0.05)
                    KeyBox.Position = orig - UDim2.new(0, 6, 0, 0)
                    WAIT(0.05)
                end
                KeyBox.Position = orig
            end)
        end
    end)
end

LoginBtn.MouseButton1Click:Connect(doLogin)
KeyBox.FocusLost:Connect(function(enter)
    if enter then doLogin() end
end)

GetKeyBtn.MouseButton1Click:Connect(function()
    pcall(function()
        if setclipboard then setclipboard(CFG.GetKey) end
    end)
    notify("Đã copy link lấy key: " .. CFG.GetKey, true)
    setStatus("Link: " .. CFG.GetKey, THEME.accent2)
end)

SPAWN(function()
    local ok, asset = pcall(function()
        if not (writefile and getcustomasset and AVATAR_B64) then return nil end
        local name = "AntigravityHubAvatar.png"
        pcall(function() writefile(name, b64decode(AVATAR_B64)) end)
        return getcustomasset(name)
    end)
    if ok and asset then
        avatarImage.Image = asset
    else
        avatarImage.Image = ""
        local ph = new("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = FONTB,
            TextSize = 24,
            TextColor3 = THEME.accent2,
            Text = "AG",
        }, avatarHolder)
        ph.Name = "Fallback"
    end
end)

local HubFrame, Content, TabBar, FloatOpenBtn
local Pages = {}
local TabButtons = {}
local CurrentTab = "farm"
local HubReady = false
local AttackDelay = 0.12
local SpawnCF = nil

local function setHubVisible(visible)
    if not HubFrame then return end
    HubFrame.Visible = visible
    if FloatOpenBtn then
        FloatOpenBtn.Visible = not visible
    end
end

local function nameHas(inst, sub)
    return string.find(string.lower(tostring(inst.Name)), sub, 1, true) ~= nil
end

local function collectByName(root, sub, limit)
    local out = {}
    local n = 0
    for _, v in ipairs(root:GetChildren()) do
        if nameHas(v, sub) then
            out[#out + 1] = v
            n = n + 1
            if limit and n >= limit then break end
        end
    end
    return out
end

local function findFruits()
    return collectByName(workspace, "fruit", 60)
end

local function findChests()
    local out = {}
    for _, v in ipairs(collectByName(workspace, "chest", 60)) do
        out[#out + 1] = v
    end
    local folder = workspace:FindFirstChild("Chests")
    if folder then
        for _, v in ipairs(folder:GetChildren()) do
            out[#out + 1] = v
        end
    end
    return out
end

local function partOf(inst)
    if inst:IsA("BasePart") then return inst end
    return inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")
        or inst:FindFirstChildWhichIsA("BasePart", true)
end

-- ---------------- DRAWING ESP & FOV ----------------
local HasDrawing = pcall(function() return Drawing and Drawing.new end)
local ESP_Store = {}

local function GetESP(plr)
    if not HasDrawing then return nil end
    if not ESP_Store[plr] then
        local ok, entry = pcall(function()
            return {
                Box = Drawing.new("Square"),
                Line = Drawing.new("Line"),
                Health = Drawing.new("Square"),
            }
        end)
        if ok and entry then
            entry.Box.Filled = false
            entry.Box.Thickness = 1
            entry.Line.Thickness = 1
            entry.Health.Filled = true
            entry.Box.Visible = false
            entry.Line.Visible = false
            entry.Health.Visible = false
            ESP_Store[plr] = entry
        end
    end
    return ESP_Store[plr]
end

local function ClearESP(plr)
    local e = ESP_Store[plr]
    if not e then return end
    for _, obj in pairs(e) do
        pcall(function() obj.Visible = false end)
    end
end

local FOVCircle = nil
if HasDrawing then
    pcall(function()
        FOVCircle = Drawing.new("Circle")
        FOVCircle.Thickness = 1
        FOVCircle.Color = Color3.fromRGB(129, 180, 255)
        FOVCircle.Transparency = 1
        FOVCircle.Filled = false
        FOVCircle.Visible = false
    end)
end

-- ---------------- AIM / TRIGGER / SILENT / HITBOX ----------------
local isTriggerActive = false

UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isTriggerActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isTriggerActive = false
    end
end)

local function isPlayerAttacking()
    if isTriggerActive then return true end
    local char = LP.Character
    if not char then return false end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        local ok, active = pcall(function()
            return tool:GetAttribute("Active") or tool:GetAttribute("IsAttacking")
        end)
        if ok and active then return true end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and #hum:GetPlayingAnimationTracks() > 0 then
            for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
                local n = string.lower(track.Name or "")
                if n:find("attack") or n:find("slash") or n:find("punch") or n:find("swing") or n:find("shoot") or n:find("fire") then
                    return true
                end
            end
        end
    end
    return false
end

local function GetClosestPlayer(fovLimit)
    local targetPart = nil
    local shortestDistance = (fovLimit and fovLimit > 0) and fovLimit or math.huge
    local centerPos = Vector2.new(Cam.ViewportSize.X / 2, Cam.ViewportSize.Y / 2)

    for _, v in ipairs(Players:GetPlayers()) do
        if v ~= LP and v.Character then
            local hrp = v.Character:FindFirstChild("HumanoidRootPart")
            local head = v.Character:FindFirstChild("Head")
            local hum = v.Character:FindFirstChildOfClass("Humanoid")
            local aimPart = head or hrp
            if aimPart and hum and hum.Health > 0 then
                local pos, onScreen = Cam:WorldToViewportPoint(aimPart.Position)
                if onScreen and pos.Z > 0 then
                    local dist = (Vector2.new(pos.X, pos.Y) - centerPos).Magnitude
                    if dist <= shortestDistance then
                        shortestDistance = dist
                        targetPart = aimPart
                    end
                end
            end
        end
    end
    return targetPart
end

local function getMoveVector()
    local hum = getHum()
    if hum then
        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            return md.Unit
        end
    end
    local dir = Vector3.new(0, 0, 0)
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + Cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - Cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - Cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + Cam.CFrame.RightVector end
    if dir.Magnitude > 0 then
        return dir.Unit
    end
    return Vector3.new(0, 0, 0)
end

local OriginalSizes = {}
local function updateHitboxes()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp and hrp:IsA("BasePart") then
                if not OriginalSizes[hrp] then
                    OriginalSizes[hrp] = {
                        Size = hrp.Size,
                        Transparency = hrp.Transparency,
                        CanCollide = hrp.CanCollide,
                    }
                end
                if State.Hitbox then
                    local sz = math.clamp(State.HitboxSize, 2, 1000)
                    pcall(function()
                        hrp.Size = Vector3.new(sz, sz, sz)
                        hrp.Transparency = 0.7
                        hrp.CanCollide = false
                    end)
                else
                    local orig = OriginalSizes[hrp]
                    if orig then
                        pcall(function()
                            hrp.Size = orig.Size
                            hrp.Transparency = orig.Transparency
                            hrp.CanCollide = orig.CanCollide
                        end)
                    end
                end
            end
        end
    end
end

local function stepDrawingESP()
    local currentCount = 0
    local anyEspOn = (State.ShowLine or State.ShowBox or State.ShowHealth or State.ESPPlayer)

    for _, plr in ipairs(Players:GetPlayers()) do
        local esp = GetESP(plr)
        if plr ~= LP and plr.Character then
            local p_hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local p_hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local head = plr.Character:FindFirstChild("Head")
            if p_hrp and p_hum and p_hum.Health > 0 and esp then
                local pos, onScreen = Cam:WorldToViewportPoint(p_hrp.Position)
                if onScreen and pos.Z > 0 and anyEspOn then
                    currentCount = currentCount + 1
                    local topWorld = head and (head.Position + Vector3.new(0, 0.5, 0)) or (p_hrp.Position + Vector3.new(0, 2.5, 0))
                    local botWorld = p_hrp.Position - Vector3.new(0, 3, 0)
                    local headP = Cam:WorldToViewportPoint(topWorld)
                    local legP = Cam:WorldToViewportPoint(botWorld)
                    local h = math.max(8, math.abs(legP.Y - headP.Y))
                    local w = h / 2
                    local boxX = pos.X - w / 2
                    local boxY = math.min(headP.Y, legP.Y)

                    esp.Box.Visible = State.ShowBox
                    if State.ShowBox then
                        esp.Box.Size = Vector2.new(w, h)
                        esp.Box.Position = Vector2.new(boxX, boxY)
                        esp.Box.Color = THEME.accent2
                        esp.Box.Thickness = 1.2
                    end

                    esp.Line.Visible = State.ShowLine
                    if State.ShowLine then
                        esp.Line.From = Vector2.new(Cam.ViewportSize.X / 2, 0)
                        esp.Line.To = Vector2.new(pos.X, boxY)
                        esp.Line.Color = THEME.text
                        esp.Line.Thickness = 1.2
                    end

                    esp.Health.Visible = State.ShowHealth
                    if State.ShowHealth then
                        local ratio = math.clamp(p_hum.Health / math.max(1, p_hum.MaxHealth), 0, 1)
                        local barH = math.max(2, h * ratio)
                        esp.Health.Size = Vector2.new(3, barH)
                        esp.Health.Position = Vector2.new(boxX - 6, boxY + (h - barH))
                        esp.Health.Color = Color3.fromRGB(255 * (1 - ratio), 255 * ratio, 80)
                    end
                else
                    ClearESP(plr)
                end
            else
                ClearESP(plr)
            end
        else
            ClearESP(plr)
        end
    end
    return currentCount
end

local EspStore = {}
local EspStamp = 0

local function espClear(key)
    local e = EspStore[key]
    if not e then return end
    if e.hl then pcall(function() e.hl:Destroy() end) end
    if e.bb then pcall(function() e.bb:Destroy() end) end
    EspStore[key] = nil
end

local function espEntry(key, part, color, text, height)
    local e = EspStore[key]
    if e and e.bb and e.bb.Parent and e.bb.Parent == part then
        return e
    end
    if e then espClear(key) end
    local bb = new("BillboardGui", {
        Size = UDim2.new(0, 150, 0, 24),
        StudsOffset = Vector3.new(0, height or 3, 0),
        AlwaysOnTop = true,
        MaxDistance = 800,
        Parent = part,
    })
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = color,
        TextStrokeTransparency = 0.4,
        Text = text,
    }, bb)
    e = { bb = bb, lbl = lbl }
    EspStore[key] = e
    return e
end

local function espPlayerHighlight(plr, root)
    local e = EspStore[plr]
    if e and e.hl and e.hl.Parent then return e.hl end
    local hl = new("Highlight", {
        FillColor = THEME.accent,
        FillTransparency = 0.82,
        OutlineColor = THEME.accent2,
        OutlineTransparency = 0.1,
        Parent = root,
    })
    if EspStore[plr] then EspStore[plr].hl = hl end
    return hl
end

local function updateEsp()
    EspStamp = EspStamp + 1
    local stamp = EspStamp
    local myHrp = getHRP()

    local function touch(key, part, color, text, height)
        local e = espEntry(key, part, color, text, height)
        if e then e.stamp = stamp end
        return e
    end

    if State.ESPPlayer then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    local e = touch(plr, hrp, THEME.accent2, plr.Name, 3.6)
                    if e then
                        espPlayerHighlight(plr, plr.Character)
                        local dist = myHrp and math.floor((myHrp.Position - hrp.Position).Magnitude) or 0
                        e.lbl.Text = string.format("%s  %d/%d  %dm", plr.Name,
                            math.floor(hum.Health), math.floor(hum.MaxHealth), dist)
                    end
                end
            end
        end
    end

    if State.ESPMob then
        for _, m in ipairs(aliveMobs()) do
            local hrp = m:FindFirstChild("HumanoidRootPart")
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hrp and hum then
                local e = touch(m, hrp, Color3.fromRGB(255, 140, 150), m.Name, 2.8)
                if e then
                    local dist = myHrp and math.floor((myHrp.Position - hrp.Position).Magnitude) or 0
                    e.lbl.Text = string.format("%s  %d/%d  %dm", m.Name,
                        math.floor(hum.Health), math.floor(hum.MaxHealth), dist)
                end
            end
        end
    end

    if State.ESPFruit then
        for _, f in ipairs(findFruits()) do
            local part = partOf(f)
            if part then
                touch(f, part, Color3.fromRGB(170, 255, 120), f.Name, 4)
            end
        end
    end

    if State.ESPChest then
        for _, c in ipairs(findChests()) do
            local part = partOf(c)
            if part then
                touch(c, part, Color3.fromRGB(255, 220, 120), "Chest", 3)
            end
        end
    end

    for k, e in pairs(EspStore) do
        if e.stamp ~= stamp then espClear(k) end
    end
end

local flyBV = nil

local function setFly(on)
    local hrp = getHRP()
    local hum = getHum()
    if on then
        if not hrp or not hum then return end
        if flyBV then flyBV:Destroy() end
        flyBV = new("BodyVelocity", {
            MaxForce = Vector3.new(1e5, 1e5, 1e5),
            Velocity = Vector3.new(0, 0, 0),
            Parent = hrp,
        })
    else
        if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    end
end

local function applySpeed(v)
    local hum = getHum()
    if hum then hum.WalkSpeed = v end
end

local function applyJump(v)
    local hum = getHum()
    if hum then
        pcall(function() hum.UseJumpPower = true end)
        hum.JumpPower = v
    end
end

local function teleportNearestMob()
    local p = getHRP()
    if not p then return false, "Chưa có nhân vật" end
    local mob = nearestFrom(aliveMobs(), p.Position)
    if not mob then return false, "Không thấy mob nào quanh đây" end
    local r = mob:FindFirstChild("HumanoidRootPart")
    if r then
        p.CFrame = r.CFrame * CFrame.new(0, 6, 6)
        return true
    end
    return false, "Mob không có HRP"
end

local function serverHop()
    local ok = pcall(function()
        local req = (syn and syn.request) or (http and http.request) or http_request or request
        if not req then error("no http") end
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
        local res = req({ Url = url, Method = "GET" })
        local body = res.Body or res.body
        local ids = {}
        for id in string.gmatch(body or "", '"id":"([%w%-]+)"') do
            ids[#ids + 1] = id
        end
        if #ids == 0 then error("no server") end
        local jobId = ids[math.random(1, #ids)]
        TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LP)
    end)
    if not ok then notify("Đổi server thất bại, thử lại sau", false) end
end

-- ---------------- DYNAMIC THEME & SIZE ----------------
local DynamicStrokes = {}
local DynamicGradients = {}
local DynamicAccents = {}
local DynamicAccent2s = {}
local DynamicPurples = {}
local DynamicPanels = {}
local DynamicCards = {}
local DynamicCard2s = {}

local function trackStroke(inst, kind)
    table.insert(DynamicStrokes, { inst = inst, kind = kind or "accent2" })
    return inst
end

local function applyThemeAndSize()
    if HubFrame then
        HubFrame.Size = UDim2.new(0, State.MenuWidth, 0, State.MenuHeight)
        HubFrame.Position = UDim2.new(0.5, -math.floor(State.MenuWidth / 2), 0.5, -math.floor(State.MenuHeight / 2))
        HubFrame.BackgroundColor3 = THEME.bg
    end
    for _, f in ipairs(DynamicPanels) do
        if f and f.Parent then f.BackgroundColor3 = THEME.panel end
    end
    for _, f in ipairs(DynamicCards) do
        if f and f.Parent then f.BackgroundColor3 = THEME.card end
    end
    for _, f in ipairs(DynamicCard2s) do
        if f and f.Parent then f.BackgroundColor3 = THEME.card2 end
    end
    for _, l in ipairs(DynamicAccents) do
        if l and l.Parent then
            if l:IsA("TextLabel") or l:IsA("TextButton") then
                l.TextColor3 = THEME.accent
            else
                l.BackgroundColor3 = THEME.accent
            end
        end
    end
    for _, l in ipairs(DynamicAccent2s) do
        if l and l.Parent then
            if l:IsA("TextLabel") or l:IsA("TextButton") then
                l.TextColor3 = THEME.accent2
            else
                l.BackgroundColor3 = THEME.accent2
            end
        end
    end
    for _, l in ipairs(DynamicPurples) do
        if l and l.Parent then
            if l:IsA("TextLabel") or l:IsA("TextButton") then
                l.TextColor3 = THEME.purple
            else
                l.BackgroundColor3 = THEME.purple
            end
        end
    end
    for _, entry in ipairs(DynamicStrokes) do
        if entry.inst and entry.inst.Parent then
            entry.inst.Color = (entry.kind == "purple") and THEME.purple
                or (entry.kind == "accent") and THEME.accent or THEME.accent2
        end
    end
    for _, g in ipairs(DynamicGradients) do
        if g and g.Parent and g.c1 and g.c2 then
            g.grad.Color = ColorSequence.new(g.c1(), g.c2())
        end
    end
    if FOVCircle then
        pcall(function()
            FOVCircle.Color = THEME.accent2
            FOVCircle.Radius = State.AimFOV
            FOVCircle.Visible = (State.Aimbot or State.AimSilent)
        end)
    end
end

local function buildHub(info)
    local parent = Screen
    DynamicStrokes = {}
    DynamicGradients = {}
    DynamicAccents = {}
    DynamicAccent2s = {}
    DynamicPurples = {}
    DynamicPanels = {}
    DynamicCards = {}
    DynamicCard2s = {}

    FloatOpenBtn = new("TextButton", {
        Name = "FloatOpen",
        Size = UDim2.new(0, 56, 0, 56),
        Position = UDim2.new(0, 24, 0.5, -28),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "MỞ",
        Visible = false,
        ZIndex = 60,
    }, parent)
    corner(FloatOpenBtn, 28)
    trackStroke(stroke(FloatOpenBtn, THEME.accent2, 0.2, 2), "accent2")
    local fGrad = gradient(FloatOpenBtn, THEME.accent, THEME.purple, 135)
    table.insert(DynamicGradients, { grad = fGrad, c1 = function() return THEME.accent end, c2 = function() return THEME.purple end })
    makeDraggableTapSafe(FloatOpenBtn, FloatOpenBtn, function()
        setHubVisible(true)
    end)

    HubFrame = new("Frame", {
        Name = "Main",
        Size = UDim2.new(0, State.MenuWidth, 0, State.MenuHeight),
        Position = UDim2.new(0.5, -math.floor(State.MenuWidth / 2), 0.5, -math.floor(State.MenuHeight / 2)),
        BackgroundColor3 = THEME.bg,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = true,
    }, parent)
    corner(HubFrame, 18)
    trackStroke(stroke(HubFrame, THEME.accent2, 0.55, 1.4), "accent2")
    local hBgGrad = gradient(HubFrame, Color3.fromRGB(15, 22, 36), Color3.fromRGB(8, 12, 20), 135)
    table.insert(DynamicGradients, {
        grad = hBgGrad,
        c1 = function() return THEME.panel end,
        c2 = function() return THEME.bg end,
    })

    local Header = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0,
    }, HubFrame)
    table.insert(DynamicPanels, Header)
    local topLine = new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = THEME.accent2,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
    }, Header)
    table.insert(DynamicAccent2s, topLine)

    local dot = new("Frame", {
        Size = UDim2.new(0, 8, 0, 8),
        Position = UDim2.new(0, 18, 0.5, -4),
        BackgroundColor3 = THEME.purple,
        BorderSizePixel = 0,
    }, Header)
    corner(dot, 4)
    table.insert(DynamicPurples, dot)

    new("TextLabel", {
        Size = UDim2.new(0, 220, 1, 0),
        Position = UDim2.new(0, 34, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "ANTIGRAVITY HUB",
    }, Header)

    local badge = new("TextLabel", {
        Size = UDim2.new(0, 92, 0, 20),
        Position = UDim2.new(0, 178, 0.5, -10),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Font = FONTM,
        TextSize = 10,
        TextColor3 = THEME.accent2,
        Text = "GOOGLE AI CORE",
    }, Header)
    corner(badge, 8)
    table.insert(DynamicCard2s, badge)
    table.insert(DynamicAccent2s, badge)

    local MinBtn = new("TextButton", {
        Size = UDim2.new(0, 26, 0, 26),
        Position = UDim2.new(1, -64, 0.5, -13),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.dim,
        Text = "—",
    }, Header)
    corner(MinBtn, 8)
    table.insert(DynamicCards, MinBtn)

    local CloseBtn = new("TextButton", {
        Size = UDim2.new(0, 26, 0, 26),
        Position = UDim2.new(1, -32, 0.5, -13),
        BackgroundColor3 = Color3.fromRGB(60, 18, 28),
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.bad,
        Text = "X",
    }, Header)
    corner(CloseBtn, 8)

    makeDraggable(HubFrame, Header)

    local Side = new("Frame", {
        Size = UDim2.new(0, 168, 1, -58),
        Position = UDim2.new(0, 10, 0, 52),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
    }, HubFrame)
    corner(Side, 14)
    trackStroke(stroke(Side, THEME.accent2, 0.8, 1), "accent2")
    table.insert(DynamicPanels, Side)

    local sideAvatar = new("ImageLabel", {
        Size = UDim2.new(0, 44, 0, 44),
        Position = UDim2.new(0, 14, 0, 14),
        BackgroundColor3 = THEME.card,
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Crop,
        Image = "",
    }, Side)
    corner(sideAvatar, 12)
    trackStroke(stroke(sideAvatar, THEME.accent2, 0.35, 1.4), "accent2")
    table.insert(DynamicCards, sideAvatar)

    new("TextLabel", {
        Size = UDim2.new(1, -70, 0, 18),
        Position = UDim2.new(0, 66, 0, 16),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "ANTIGRAVITY",
    }, Side)
    new("TextLabel", {
        Size = UDim2.new(1, -70, 0, 14),
        Position = UDim2.new(0, 66, 0, 34),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 10,
        TextColor3 = THEME.ok,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "● ACTIVE AGENT",
    }, Side)

    TabBar = new("ScrollingFrame", {
        Size = UDim2.new(1, -20, 1, -112),
        Position = UDim2.new(0, 10, 0, 70),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = THEME.accent2,
    }, Side)
    new("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, TabBar)
    table.insert(DynamicAccent2s, TabBar)

    new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 26),
        Position = UDim2.new(0, 10, 1, -34),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 10,
        TextColor3 = THEME.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "key: " .. tostring(info and info.key or "—") .. "  •  EXP: " .. tostring(info and info.exp or "—"),
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Side)

    Content = new("ScrollingFrame", {
        Size = UDim2.new(1, -188, 1, -58),
        Position = UDim2.new(0, 178, 0, 52),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent2,
    }, HubFrame)
    new("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, Content)
    table.insert(DynamicAccent2s, Content)

    local function makePage(key)
        local page = new("Frame", {
            Name = key,
            Size = UDim2.new(1, -4, 0, 0),
            BackgroundTransparency = 1,
            Visible = false,
            AutomaticSize = Enum.AutomaticSize.Y,
        }, Content)
        new("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, page)
        Pages[key] = page
        return page
    end

    local function addTab(key, label)
        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = THEME.card,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            Font = FONTM,
            TextSize = 12,
            TextColor3 = THEME.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = "   " .. label,
            AutoButtonColor = false,
        }, TabBar)
        corner(btn, 10)
        table.insert(DynamicCards, btn)
        local marker = new("Frame", {
            Size = UDim2.new(0, 3, 0, 16),
            Position = UDim2.new(0, 4, 0.5, -8),
            BackgroundColor3 = THEME.purple,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, btn)
        table.insert(DynamicPurples, marker)
        TabButtons[key] = { btn = btn, marker = marker }
        btn.MouseButton1Click:Connect(function()
            HUBF.switchTab(key)
        end)
        return btn
    end

    -- TAB FARM
    local farm = makePage("farm")
    sectionLabel(farm, "Nông trại tự động")
    addToggle(farm, "Auto Farm — đánh mob gần nhất", false, function(on) State.Farm = on end)
    addToggle(farm, "Hút quái (Bring Mob)", false, function(on) State.BringMob = on end)
    addToggle(farm, "Auto Attack (tự vung vũ khí)", true, function(on) State.AutoAttack = on end)
    addToggle(farm, "Auto Farm Chest", false, function(on)
        State.AutoChest = on
        if on then notify("Đang farm chest — đứng yên nhé", true) end
    end)
    addToggle(farm, "Auto lượm trái (Fruit)", false, function(on)
        State.AutoFruit = on
        if on then notify("Bật auto lượm trái", true) end
    end)
    addToggle(farm, "Auto Rejoin khi chết", false, function(on) State.AutoRejoin = on end)
    addWide(farm, "TỚI MOB GẦN NHẤT", function()
        local ok, err = teleportNearestMob()
        if ok then notify("Đã bay tới mob", true) else notify(err or "Không tới được", false) end
    end)

    -- TAB COMBAT + AIMBOT + SILENT + HITBOX
    local combat = makePage("combat")
    sectionLabel(combat, "Aimbot & Silent Aim")
    addToggle(combat, "Aimbot (chạm/đánh/bắn mới aim)", false, function(on)
        State.Aimbot = on
        if FOVCircle then
            pcall(function() FOVCircle.Visible = (on or State.AimSilent) end)
        end
    end)
    addToggle(combat, "Aim Silent (bẻ hướng khi chạm/đánh)", false, function(on)
        State.AimSilent = on
        if FOVCircle then
            pcall(function() FOVCircle.Visible = (on or State.Aimbot) end)
        end
    end)
    addSlider(combat, "Aim FOV", 10, 800, State.AimFOV, function(v)
        State.AimFOV = v
        if FOVCircle then pcall(function() FOVCircle.Radius = v end) end
    end)
    addSlider(combat, "Aim Smooth (1 = gắt, 100 = mượt)", 1, 100, State.AimSmooth, function(v)
        State.AimSmooth = v
    end)

    sectionLabel(combat, "Hitbox & Đánh")
    addToggle(combat, "Buff Hitbox", false, function(on)
        State.Hitbox = on
        updateHitboxes()
    end)
    addSlider(combat, "Kích thước Hitbox (Max 1000)", 2, 1000, State.HitboxSize, function(v)
        State.HitboxSize = v
        if State.Hitbox then updateHitboxes() end
    end)
    addToggle(combat, "Fast Attack — spam đánh liên tục", false, function(on)
        State.FastAttack = on
        if on then notify("Fast attack bật", true) end
    end)
    addSlider(combat, "Tốc độ đánh (giây)", 5, 50, 12, function(v)
        AttackDelay = v / 100
    end)
    addToggle(combat, "Kill Aura (vòng sáng quanh người)", false, function(on)
        State.KillAuraFx = on
    end)
    addButton(combat, "Mua / bật Busoshoku Haki", function()
        local ok = pcall(function()
            ReplicatedStorage.Remotes.CommF_:InvokeServer("BuyHaki", "Buso")
        end)
        notify(ok and "Đã gửi lệnh mua Buso" or "Không gọi được server game", ok)
    end)
    addButton(combat, "Mua / bật Ken Haki (Observation)", function()
        local ok = pcall(function()
            ReplicatedStorage.Remotes.CommF_:InvokeServer("BuyHaki", "Geppo")
        end)
        notify(ok and "Đã gửi lệnh" or "Không gọi được server game", ok)
    end)

    -- TAB VISUAL + ESP LINE / BOX / HP
    local visual = makePage("visual")
    sectionLabel(visual, "ESP Line / Box / HP")
    addToggle(visual, "ESP Line", false, function(on) State.ShowLine = on end)
    addToggle(visual, "ESP Box", false, function(on) State.ShowBox = on end)
    addToggle(visual, "ESP HP", false, function(on) State.ShowHealth = on end)
    addToggle(visual, "ESP Người chơi (3D Tag)", false, function(on) State.ESPPlayer = on end)
    addToggle(visual, "ESP Quái", false, function(on) State.ESPMob = on end)
    addToggle(visual, "ESP Trái ác quỷ", false, function(on) State.ESPFruit = on end)
    addToggle(visual, "ESP Rương (Chest)", false, function(on) State.ESPChest = on end)
    addButton(visual, "Fullbright — sáng toàn map", function()
        local ok = pcall(function()
            local lighting = game:GetService("Lighting")
            lighting.Brightness = 3
            lighting.ClockTime = 14
            lighting.FogEnd = 100000
            lighting.GlobalShadows = false
            lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
        end)
        notify(ok and "Đã bật fullbright" or "Không chỉnh được ánh sáng", ok)
    end)

    -- TAB PLAYER
    local player = makePage("player")
    sectionLabel(player, "Nhân vật")
    addSlider(player, "Tốc độ chạy (WalkSpeed)", 16, 300, 16, function(v)
        State.WalkSpeed = v
        applySpeed(v)
    end)
    addSlider(player, "Lực nhảy (JumpPower)", 50, 500, 50, function(v)
        State.JumpPower = v
        applyJump(v)
    end)
    addToggle(player, "Bay (Fly)", false, function(on)
        State.Fly = on
        setFly(on)
        if on then notify("Fly bật: dùng nút di chuyển / WASD, Space lên, Ctrl xuống", true) end
    end)
    addSlider(player, "Tốc độ bay", 20, 300, 60, function(v)
        State.FlySpeed = v
    end)
    addToggle(player, "Xuyên vật thể (Noclip)", false, function(on) State.Noclip = on end)
    addToggle(player, "Nhảy vô hạn (Infinite Jump)", false, function(on) State.InfJump = on end)

    -- TAB TELEPORT
    local tp = makePage("teleport")
    sectionLabel(tp, "Dịch chuyển")
    local mobList = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 150),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent2,
    }, tp)
    corner(mobList, 10)
    trackStroke(stroke(mobList, THEME.accent2, 0.8, 1), "accent2")
    pad(mobList, 5)
    new("UIListLayout", {
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, mobList)

    local function refreshMobs()
        for _, c in ipairs(mobList:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local myHrp = getHRP()
        local list = aliveMobs()
        if #list == 0 then
            new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                Font = FONTM,
                TextSize = 11,
                TextColor3 = THEME.dim,
                Text = "Không có mob trong map này",
            }, mobList)
            return
        end
        local shown = 0
        for _, m in ipairs(list) do
            local r = m:FindFirstChild("HumanoidRootPart")
            if r and shown < 40 then
                shown = shown + 1
                local dist = myHrp and math.floor((r.Position - myHrp.Position).Magnitude) or 0
                local b = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = THEME.card2,
                    BackgroundTransparency = 0.25,
                    BorderSizePixel = 0,
                    Font = FONTM,
                    TextSize = 11,
                    TextColor3 = THEME.text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Text = "  " .. m.Name .. "   (" .. dist .. "m)",
                }, mobList)
                corner(b, 8)
                b.MouseButton1Click:Connect(function()
                    local hrp = getHRP()
                    if hrp and r.Parent then
                        hrp.CFrame = r.CFrame * CFrame.new(0, 5, 5)
                    end
                end)
            end
        end
    end
    refreshMobs()

    addButton(tp, "LÀM MỚI DANH SÁCH MOB", refreshMobs)
    addButton(tp, "TỚI CHEST GẦN NHẤT", function()
        local p = getHRP()
        if not p then return end
        local best, bd
        for _, c in ipairs(findChests()) do
            local part = partOf(c)
            if part then
                local d = (part.Position - p.Position).Magnitude
                if not bd or d < bd then best, bd = part, d end
            end
        end
        if best then
            p.CFrame = CFrame.new(best.Position + Vector3.new(0, 4, 0))
            notify("Đã tới chest gần nhất", true)
        else
            notify("Map này không có chest quanh đây", false)
        end
    end)
    addButton(tp, "TỚI TRÁI GẦN NHẤT", function()
        local p = getHRP()
        if not p then return end
        local best, bd
        for _, f in ipairs(findFruits()) do
            local part = partOf(f)
            if part then
                local d = (part.Position - p.Position).Magnitude
                if not bd or d < bd then best, bd = part, d end
            end
        end
        if best then
            p.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0))
            notify("Đã tới trái gần nhất", true)
        else
            notify("Không thấy trái nào", false)
        end
    end)
    addButton(tp, "VỀ ĐIỂM SPAWN", function()
        if SpawnCF then
            local p = getHRP()
            if p then p.CFrame = SpawnCF end
            notify("Đã về spawn", true)
        else
            notify("Chưa lưu được điểm spawn", false)
        end
    end)

    -- TAB UI (MÀU + KÍCH THƯỚC MENU)
    local uiPage = makePage("ui")
    sectionLabel(uiPage, "Chỉnh màu giao diện")
    for idx, preset in ipairs(PRESETS) do
        addButton(uiPage, "Màu: " .. preset.name, function()
            State.PresetIndex = idx
            THEME.bg = preset.bg
            THEME.panel = preset.panel
            THEME.card = preset.card
            THEME.card2 = preset.card2
            THEME.accent = preset.accent
            THEME.accent2 = preset.accent2
            THEME.purple = preset.purple
            applyThemeAndSize()
            notify("Đã đổi màu: " .. preset.name, true)
        end)
    end
    sectionLabel(uiPage, "Kích thước menu")
    addSlider(uiPage, "Chiều rộng Menu (Width)", 460, 820, State.MenuWidth, function(v)
        State.MenuWidth = v
        applyThemeAndSize()
    end)
    addSlider(uiPage, "Chiều cao Menu (Height)", 320, 560, State.MenuHeight, function(v)
        State.MenuHeight = v
        applyThemeAndSize()
    end)

    -- TAB MISC
    local misc = makePage("misc")
    sectionLabel(misc, "Khác")
    addToggle(misc, "Anti AFK (không bị kick)", true, function(on) State.AntiAfk = on end)
    addButton(misc, "ĐỔI SERVER (HOP)", serverHop)
    addButton(misc, "REJOIN SERVER NÀY", function()
        TeleportService:Teleport(game.PlaceId, LP)
    end)
    addButton(misc, "COPY JOB ID", function()
        pcall(function()
            if setclipboard then setclipboard(game.JobId) end
        end)
        notify("Đã copy Job ID", true)
    end)
    addButton(misc, "TẮT / GỠ HUB", function()
        State.Farm = false
        State.AutoChest = false
        State.AutoFruit = false
        State.ESPMob = false
        State.ESPFruit = false
        State.ESPChest = false
        State.ESPPlayer = false
        State.ShowLine = false
        State.ShowBox = false
        State.ShowHealth = false
        State.Hitbox = false
        State.Aimbot = false
        State.AimSilent = false
        updateHitboxes()
        if FOVCircle then pcall(function() FOVCircle.Visible = false end) end
        for k in pairs(EspStore) do espClear(k) end
        for plr in pairs(ESP_Store) do ClearESP(plr) end
        pcall(function() setFly(false) end)
        pcall(function() Screen:Destroy() end)
    end)

    addTab("farm", "FARM")
    addTab("combat", "COMBAT")
    addTab("visual", "VISUAL")
    addTab("player", "PLAYER")
    addTab("teleport", "TELEPORT")
    addTab("ui", "UI & SIZE")
    addTab("misc", "MISC")

    HUBF.switchTab("farm")

    pcall(function()
        local asset = nil
        if writefile and getcustomasset then
            pcall(function() writefile("AntigravityHubAvatar.png", b64decode
