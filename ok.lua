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

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
    return pcall(fn, ...)
end

local AVATAR_B64 = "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"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = workspace
local _vuOk, VirtualUser = safeCall(function() return game:GetService("VirtualUser") end)
if not _vuOk then VirtualUser = nil end
local TeleportService = game:GetService("TeleportService")

local LP = Players.LocalPlayer
local WAIT = task.wait
local SPAWN = task.spawn
local DELAY = task.delay

local CFG = {
    Base = "https://keycheater.site/noroot",
    GetKey = "http://keycheater.site/getkey/AntigravityHub",
    Secret = "TayCheater_v10_Ultra_E2EE_Handshake_2026_SecureCore",
    GameId = "noroot",
    Version = "1.0",
}

local PRESETS = {
    ["Dark Blue"] = {
        bg = Color3.fromRGB(0, 10, 15),
        panel = Color3.fromRGB(10, 15, 25),
        card = Color3.fromRGB(15, 22, 36),
        card2 = Color3.fromRGB(22, 31, 48),
        accent = Color3.fromRGB(0, 81, 255),
        accent2 = Color3.fromRGB(56, 189, 248),
        text = Color3.fromRGB(241, 245, 249),
        dim = Color3.fromRGB(148, 163, 184),
        ok = Color3.fromRGB(34, 197, 94),
        bad = Color3.fromRGB(239, 68, 68),
        warn = Color3.fromRGB(245, 158, 11),
    },
    ["Cyber Cyan"] = {
        bg = Color3.fromRGB(6, 12, 18),
        panel = Color3.fromRGB(9, 18, 28),
        card = Color3.fromRGB(13, 26, 40),
        card2 = Color3.fromRGB(18, 35, 54),
        accent = Color3.fromRGB(0, 184, 255),
        accent2 = Color3.fromRGB(34, 211, 238),
        text = Color3.fromRGB(236, 254, 255),
        dim = Color3.fromRGB(125, 165, 185),
        ok = Color3.fromRGB(16, 185, 129),
        bad = Color3.fromRGB(244, 63, 94),
        warn = Color3.fromRGB(250, 204, 21),
    },
    ["Violet Glass"] = {
        bg = Color3.fromRGB(10, 8, 18),
        panel = Color3.fromRGB(15, 12, 26),
        card = Color3.fromRGB(22, 18, 38),
        card2 = Color3.fromRGB(30, 25, 52),
        accent = Color3.fromRGB(124, 58, 237),
        accent2 = Color3.fromRGB(167, 139, 250),
        text = Color3.fromRGB(245, 243, 255),
        dim = Color3.fromRGB(156, 148, 184),
        ok = Color3.fromRGB(34, 197, 94),
        bad = Color3.fromRGB(239, 68, 68),
        warn = Color3.fromRGB(251, 146, 60),
    },
}

local THEME = {
    bg = PRESETS["Dark Blue"].bg,
    panel = PRESETS["Dark Blue"].panel,
    card = PRESETS["Dark Blue"].card,
    card2 = PRESETS["Dark Blue"].card2,
    accent = PRESETS["Dark Blue"].accent,
    accent2 = PRESETS["Dark Blue"].accent2,
    text = PRESETS["Dark Blue"].text,
    dim = PRESETS["Dark Blue"].dim,
    ok = PRESETS["Dark Blue"].ok,
    bad = PRESETS["Dark Blue"].bad,
    warn = PRESETS["Dark Blue"].warn,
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
    safeCall(function()
        if gethwid then candidates[#candidates + 1] = gethwid() end
    end)
    safeCall(function()
        if syn and syn.get_hwid then candidates[#candidates + 1] = syn.get_hwid() end
    end)
    safeCall(function()
        if get_hwid then candidates[#candidates + 1] = get_hwid() end
    end)
    safeCall(function()
        if syn and syn.get_user_id then candidates[#candidates + 1] = tostring(syn.get_user_id()) end
    end)
    for _, v in ipairs(candidates) do
        if type(v) == "string" and #v >= 8 then return v end
    end

    local file = "AntigravityHub.hwid"
    local ok, stored = safeCall(function()
        if isfile and readfile and isfile(file) then return readfile(file) end
    end)
    if ok and type(stored) == "string" and #stored >= 8 then return stored end

    local id = makeHexId(16)
    safeCall(function()
        if writefile then writefile(file, id) end
    end)
    return id
end

local function httpPost(url, body)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
        or (fluxus and fluxus.request) or (krnl and krnl.request) or (electrons and electrons.request)
    if type(req) ~= "function" then return nil, "NO_HTTP" end
    local headers = {
        ["Content-Type"] = "application/x-www-form-urlencoded",
        ["Accept"] = "application/json, text/plain",
        ["User-Agent"] = "GoogleAntigravity/Runtime-2.6",
    }
    local ok, res = safeCall(req, { Url = url, Method = "POST", Headers = headers, Body = body })
    if (not ok) or type(res) ~= "table" then
        ok, res = safeCall(req, url, "POST", headers, body)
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
    EspLine = false,
    EspBox = false,
    SilentAim = false,
    AimbotOnTouch = false,
    AimSmooth = 15,
    AimFov = 120,
    Fly = false,
    FlySpeed = 60,
    HitboxBuff = false,
    HitboxSize = 10,
    UiScale = 100,
    UiPreset = "Dark Blue",
    AntiAfk = true,
}

local touchActive = false
local flyBV = nil
local flyBG = nil
local originalHitboxSizes = {}
local espLines = {}
local espBoxes = {}
local fovCircle = nil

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
    local f = Workspace:FindFirstChild("Enemies")
    if f then return f end
    return nil
end

local function isAlive(model)
    local h = model:FindFirstChildOfClass("Humanoid")
    local r = model:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end

local function aliveTargets()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and isAlive(plr.Character) then
            list[#list + 1] = plr.Character
        end
    end
    local f = enemiesFolder()
    if f then
        for _, m in ipairs(f:GetChildren()) do
            if isAlive(m) then list[#list + 1] = m end
        end
    end
    return list
end

local function getBestScreenTarget(maxFov)
    local cam = Workspace.CurrentCamera
    if not cam then return nil, nil end
    local center = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
    local bestPart = nil
    local bestDist = maxFov or 120

    for _, char in ipairs(aliveTargets()) do
        local aimPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
        if aimPart then
            local screenPos, onScreen = cam:WorldToViewportPoint(aimPart.Position)
            if onScreen and screenPos.Z > 0 then
                local pt = Vector2.new(screenPos.X, screenPos.Y)
                local d = (pt - center).Magnitude
                if d <= bestDist then
                    bestDist = d
                    bestPart = aimPart
                end
            end
        end
    end

    return bestPart, bestDist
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
    local ok, hui = safeCall(function()
        return gethui and gethui()
    end)
    if ok and hui then return hui end
    local ok2, cg = safeCall(function()
        return game:GetService("CoreGui")
    end)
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
safeCall(function()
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
        safeCall(function()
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
        BackgroundColor3 = THEME.accent,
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
        local ok, err = safeCall(cb, on)
        if not ok and err then notify("Lỗi: " .. tostring(err), false) end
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
            local ok, err = safeCall(cb, math.floor(v + 0.5))
            if not ok and err then notify("Lỗi: " .. tostring(err), false) end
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
        local ok, err = safeCall(cb)
        if not ok and err then notify("Lỗi: " .. tostring(err), false) end
    end)
    return btn
end

HUBF = HUBF or {}

local Login = new("Frame", {
    Name = "Login",
    Size = UDim2.new(0, 390, 0, 340),
    Position = UDim2.new(0.5, -195, 0.5, -170),
    BackgroundColor3 = THEME.panel,
    BackgroundTransparency = 0.06,
    BorderSizePixel = 0,
    ClipsDescendants = false,
}, Screen)
corner(Login, 16)
stroke(Login, THEME.accent, 0.35, 1.4)
gradient(Login, Color3.fromRGB(14, 21, 36), Color3.fromRGB(6, 10, 18), 90)
makeDraggable(Login, Login)

local avatarHolder = new("Frame", {
    Size = UDim2.new(0, 76, 0, 76),
    Position = UDim2.new(0.5, -38, 0, 18),
    BackgroundColor3 = Color3.fromRGB(12, 24, 42),
    BorderSizePixel = 0,
}, Login)
corner(avatarHolder, 38)
stroke(avatarHolder, THEME.accent, 0.2, 2)

local avatarImage = new("ImageLabel", {
    Size = UDim2.new(1, -6, 1, -6),
    Position = UDim2.new(0, 3, 0, 3),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Crop,
    Image = "",
}, avatarHolder)
corner(avatarImage, 35)

new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 24),
    Position = UDim2.new(0, 0, 0, 104),
    BackgroundTransparency = 1,
    Font = FONTB,
    TextSize = 18,
    TextColor3 = THEME.text,
    Text = "ANTIGRAVITY HUB",
}, Login)

new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 16),
    Position = UDim2.new(0, 0, 0, 128),
    BackgroundTransparency = 1,
    Font = FONTM,
    TextSize = 11,
    TextColor3 = THEME.dim,
    Text = "GOOGLE ANTIGRAVITY  •  v" .. CFG.Version,
}, Login)

local KeyBox = new("TextBox", {
    Size = UDim2.new(1, -36, 0, 40),
    Position = UDim2.new(0, 18, 0, 156),
    BackgroundColor3 = THEME.bg,
    BorderSizePixel = 0,
    Font = FONTM,
    TextSize = 12.5,
    TextColor3 = THEME.text,
    PlaceholderText = "Nhập license key...",
    PlaceholderColor3 = THEME.dim,
    Text = "",
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Login)
corner(KeyBox, 10)
stroke(KeyBox, THEME.accent, 0.5, 1)
pad(KeyBox, nil, 12, 12, 0, 0)

local StatusLbl = new("TextLabel", {
    Size = UDim2.new(1, -36, 0, 16),
    Position = UDim2.new(0, 18, 0, 202),
    BackgroundTransparency = 1,
    Font = FONTM,
    TextSize = 11,
    TextColor3 = THEME.dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "",
}, Login)

local LoginBtn = new("TextButton", {
    Size = UDim2.new(1, -36, 0, 38),
    Position = UDim2.new(0, 18, 0, 224),
    BackgroundColor3 = THEME.accent,
    BorderSizePixel = 0,
    Font = FONTB,
    TextSize = 12.5,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "ĐĂNG NHẬP",
    AutoButtonColor = false,
}, Login)
corner(LoginBtn, 10)

local GetKeyBtn = new("TextButton", {
    Size = UDim2.new(1, -36, 0, 34),
    Position = UDim2.new(0, 18, 0, 272),
    BackgroundColor3 = THEME.card,
    BorderSizePixel = 0,
    Font = FONTM,
    TextSize = 11.5,
    TextColor3 = THEME.accent2,
    Text = "LẤY KEY TẠI KEYCHEATER.SITE",
}, Login)
corner(GetKeyBtn, 10)
stroke(GetKeyBtn, THEME.accent, 0.55, 1)

local loggingIn = false
local function setStatus(text, color)
    StatusLbl.Text = tostring(text)
    StatusLbl.TextColor3 = color or THEME.dim
end

local function doLogin()
    if loggingIn then return end
    loggingIn = true
    LoginBtn.Text = "ĐANG KIỂM TRA..."
    setStatus("Đang xác thực key...", THEME.warn)

    SPAWN(function()
        local ok, result = loginWithKey(KeyBox.Text)
        loggingIn = false
        LoginBtn.Text = "ĐĂNG NHẬP"
        if ok then
            setStatus("Thành công", THEME.ok)
            notify("Đăng nhập thành công", true)
            WAIT(0.25)
            Login.Visible = false
            if HUBF.open then HUBF.open(result) end
        else
            setStatus(tostring(result), THEME.bad)
            notify(tostring(result), false)
        end
    end)
end

LoginBtn.MouseButton1Click:Connect(doLogin)
KeyBox.FocusLost:Connect(function(enter)
    if enter then doLogin() end
end)
GetKeyBtn.MouseButton1Click:Connect(function()
    safeCall(function()
        if setclipboard then setclipboard(CFG.GetKey) end
    end)
    notify("Đã copy link: " .. CFG.GetKey, true)
end)

SPAWN(function()
    local ok, asset = safeCall(function()
        if not (writefile and getcustomasset and AVATAR_B64) then return nil end
        local name = "AntigravityHubAvatar.png"
        safeCall(function() writefile(name, b64decode(AVATAR_B64)) end)
        return getcustomasset(name)
    end)
    if ok and asset then
        avatarImage.Image = asset
    else
        new("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = FONTB,
            TextSize = 22,
            TextColor3 = THEME.accent2,
            Text = "AG",
        }, avatarHolder)
    end
end)

local HubFrame, Content, TabBar, FloatOpenBtn, UiScaleObj
local Pages = {}
local TabButtons = {}
local CurrentTab = "combat"
local HubReady = false

local function setHubVisible(visible)
    if not HubFrame then return end
    HubFrame.Visible = visible
    if FloatOpenBtn then
        FloatOpenBtn.Visible = not visible
    end
end

local function clearEspVisuals()
    for _, line in pairs(espLines) do
        safeCall(function() line:Remove() end)
    end
    for _, box in pairs(espBoxes) do
        safeCall(function()
            for _, l in ipairs(box) do l:Remove() end
        end)
    end
    table.clear(espLines)
    table.clear(espBoxes)
end

local function getDrawingLine()
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return nil end
    local ok, obj = safeCall(Drawing.new, "Line")
    if ok and obj then
        obj.Visible = false
        obj.Thickness = 1.5
        obj.Color = THEME.accent2
        return obj
    end
    return nil
end

local function updateEspVisuals()
    local hasEsp = State.EspLine or State.EspBox
    if not hasEsp then
        clearEspVisuals()
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local originBottom = Vector2.new(vp.X * 0.5, vp.Y)
    local targets = aliveTargets()
    local activeIds = {}

    for idx, char in ipairs(targets) do
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local head = char:FindFirstChild("Head")
        if hrp then
            local key = tostring(idx) .. "_" .. tostring(char)
            activeIds[key] = true
            local topPos, topVis = cam:WorldToViewportPoint((head and head.Position or hrp.Position) + Vector3.new(0, 1.2, 0))
            local botPos, botVis = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.0, 0))

            if State.EspLine then
                local line = espLines[key] or getDrawingLine()
                if line then
                    espLines[key] = line
                    if botVis and botPos.Z > 0 then
                        line.From = originBottom
                        line.To = Vector2.new(botPos.X, botPos.Y)
                        line.Color = THEME.accent2
                        line.Visible = true
                    else
                        line.Visible = false
                    end
                end
            elseif espLines[key] then
                espLines[key].Visible = false
            end

            if State.EspBox then
                local box = espBoxes[key]
                if not box then
                    local l1, l2, l3, l4 = getDrawingLine(), getDrawingLine(), getDrawingLine(), getDrawingLine()
                    if l1 and l2 and l3 and l4 then
                        box = { l1, l2, l3, l4 }
                        espBoxes[key] = box
                    end
                end
                if box and topVis and botVis and topPos.Z > 0 and botPos.Z > 0 then
                    local h = math.max(12, math.abs(botPos.Y - topPos.Y))
                    local w = math.max(8, h * 0.55)
                    local cx = (topPos.X + botPos.X) * 0.5
                    local tl = Vector2.new(cx - w * 0.5, topPos.Y)
                    local tr = Vector2.new(cx + w * 0.5, topPos.Y)
                    local bl = Vector2.new(cx - w * 0.5, topPos.Y + h)
                    local br = Vector2.new(cx + w * 0.5, topPos.Y + h)
                    box[1].From, box[1].To = tl, tr
                    box[2].From, box[2].To = tr, br
                    box[3].From, box[3].To = br, bl
                    box[4].From, box[4].To = bl, tl
                    for _, l in ipairs(box) do
                        l.Color = THEME.ok
                        l.Visible = true
                    end
                elseif box then
                    for _, l in ipairs(box) do l.Visible = false end
                end
            elseif espBoxes[key] then
                for _, l in ipairs(espBoxes[key]) do l.Visible = false end
            end
        end
    end

    for k, line in pairs(espLines) do
        if not activeIds[k] then
            safeCall(function() line:Remove() end)
            espLines[k] = nil
        end
    end
    for k, box in pairs(espBoxes) do
        if not activeIds[k] then
            safeCall(function()
                for _, l in ipairs(box) do l:Remove() end
            end)
            espBoxes[k] = nil
        end
    end
end

local function updateFovCircle()
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return end
    if not fovCircle then
        local ok, c = safeCall(Drawing.new, "Circle")
        if ok and c then
            c.NumSides = 48
            c.Thickness = 1.5
            c.Filled = false
            fovCircle = c
        end
    end
    if not fovCircle then return end
    local cam = Workspace.CurrentCamera
    local show = (State.AimbotOnTouch or State.SilentAim) and cam ~= nil
    fovCircle.Visible = show
    if show then
        local vp = cam.ViewportSize
        fovCircle.Position = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        fovCircle.Radius = State.AimFov
        fovCircle.Color = THEME.accent2
    end
end

local function applyAimbotOnTouch()
    if not State.AimbotOnTouch or not touchActive then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local targetPart = getBestScreenTarget(State.AimFov)
    if not targetPart then return end

    local currentCF = cam.CFrame
    local goalCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
    local alpha = math.clamp(1 / math.max(1, State.AimSmooth), 0.03, 1)
    cam.CFrame = currentCF:Lerp(goalCF, alpha)
end

local function applySilentAimStep()
    if not State.SilentAim then return end
    local cam = Workspace.CurrentCamera
    local hrp = getHRP()
    if not cam or not hrp then return end
    local targetPart = getBestScreenTarget(State.AimFov)
    if not targetPart then return end

    safeCall(function()
        local lookDir = (targetPart.Position - hrp.Position).Unit
        local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
        if flatLook.Magnitude > 0.001 then
            hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook.Unit)
        end
    end)
end

local function stopFly()
    if flyBV then safeCall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then safeCall(function() flyBG:Destroy() end); flyBG = nil end
    local hum = getHum()
    if hum then safeCall(function() hum.PlatformStand = false end) end
end

local function startFly()
    local hrp = getHRP()
    local hum = getHum()
    if not hrp or not hum then return end
    stopFly()
    hum.PlatformStand = true
    flyBV = new("BodyVelocity", {
        MaxForce = Vector3.new(1e5, 1e5, 1e5),
        Velocity = Vector3.zero,
        Parent = hrp,
    })
    flyBG = new("BodyGyro", {
        MaxTorque = Vector3.new(1e5, 1e5, 1e5),
        P = 9e4,
        CFrame = hrp.CFrame,
        Parent = hrp,
    })
end

local function updateFly()
    if not State.Fly then return end
    local hrp = getHRP()
    local hum = getHum()
    local cam = Workspace.CurrentCamera
    if not hrp or not hum or not cam or not flyBV or not flyBG then return end

    local moveDir = hum.MoveDirection
    local vel = Vector3.new(moveDir.X * State.FlySpeed, 0, moveDir.Z * State.FlySpeed)

    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        vel = vel + Vector3.new(0, State.FlySpeed, 0)
    elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        vel = vel - Vector3.new(0, State.FlySpeed, 0)
    elseif moveDir.Magnitude > 0.05 then
        local lookY = cam.CFrame.LookVector.Y
        vel = vel + Vector3.new(0, lookY * State.FlySpeed * 0.45, 0)
    end

    flyBV.Velocity = vel
    if moveDir.Magnitude > 0.05 then
        flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(moveDir.X, 0, moveDir.Z).Unit)
    else
        local camLook = cam.CFrame.LookVector
        flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(camLook.X, 0, camLook.Z).Unit)
    end
end

local function restoreHitbox()
    for part, origSize in pairs(originalHitboxSizes) do
        safeCall(function()
            if part and part.Parent then
                part.Size = origSize
                part.Transparency = 0
                part.CanCollide = true
            end
        end)
        originalHitboxSizes[part] = nil
    end
end

local function updateHitboxBuff()
    if not State.HitboxBuff then
        restoreHitbox()
        return
    end
    local sz = math.clamp(State.HitboxSize, 2, 1000)
    for _, char in ipairs(aliveTargets()) do
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            if not originalHitboxSizes[hrp] then
                originalHitboxSizes[hrp] = hrp.Size
            end
            safeCall(function()
                hrp.Size = Vector3.new(sz, sz, sz)
                hrp.Transparency = 0.75
                hrp.CanCollide = false
            end)
        end
    end
end

local function applyTheme(presetName)
    local p = PRESETS[presetName]
    if not p then return end
    State.UiPreset = presetName
    for k, v in pairs(p) do
        THEME[k] = v
    end
    if HubFrame then
        HubFrame.BackgroundColor3 = THEME.bg
    end
    if FloatOpenBtn then
        FloatOpenBtn.BackgroundColor3 = THEME.accent
    end
    notify("Đã đổi màu UI: " .. presetName, true)
end

local function applyUiScale(pct)
    State.UiScale = math.clamp(pct, 65, 130)
    if UiScaleObj then
        UiScaleObj.Scale = State.UiScale / 100
    end
end

local function buildHub(info)
    FloatOpenBtn = new("TextButton", {
        Name = "FloatOpen",
        Size = UDim2.new(0, 56, 0, 56),
        Position = UDim2.new(0, 20, 0.5, -28),
        BackgroundColor3 = THEME.accent,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "MỞ",
        Visible = false,
        ZIndex = 60,
    }, Screen)
    corner(FloatOpenBtn, 28)
    stroke(FloatOpenBtn, THEME.accent2, 0.2, 2)
    makeDraggableTapSafe(FloatOpenBtn, FloatOpenBtn, function()
        setHubVisible(true)
    end)

    HubFrame = new("Frame", {
        Name = "Main",
        Size = UDim2.new(0, 560, 0, 380),
        Position = UDim2.new(0.5, -280, 0.5, -190),
        BackgroundColor3 = THEME.bg,
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = true,
    }, Screen)
    corner(HubFrame, 16)
    stroke(HubFrame, THEME.accent, 0.35, 1.4)

    UiScaleObj = new("UIScale", {
        Scale = State.UiScale / 100,
    }, HubFrame)

    local Header = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
    }, HubFrame)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = THEME.accent,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
    }, Header)

    local dot = new("Frame", {
        Size = UDim2.new(0, 9, 0, 9),
        Position = UDim2.new(0, 16, 0.5, -4.5),
        BackgroundColor3 = THEME.ok,
        BorderSizePixel = 0,
    }, Header)
    corner(dot, 5)

    new("TextLabel", {
        Size = UDim2.new(0, 230, 1, 0),
        Position = UDim2.new(0, 32, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "ANTIGRAVITY HUB",
    }, Header)

    local MinBtn = new("TextButton", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, -66, 0.5, -14),
        BackgroundColor3 = THEME.card,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.text,
        Text = "—",
    }, Header)
    corner(MinBtn, 8)

    local CloseBtn = new("TextButton", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, -34, 0.5, -14),
        BackgroundColor3 = Color3.fromRGB(65, 18, 24),
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 13,
        TextColor3 = THEME.bad,
        Text = "✕",
    }, Header)
    corner(CloseBtn, 8)

    makeDraggable(HubFrame, Header)

    local Side = new("Frame", {
        Size = UDim2.new(0, 148, 1, -56),
        Position = UDim2.new(0, 8, 0, 50),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
    }, HubFrame)
    corner(Side, 12)
    stroke(Side, THEME.accent, 0.75, 1)

    TabBar = new("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -38),
        Position = UDim2.new(0, 6, 0, 8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = THEME.accent,
    }, Side)
    new("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, TabBar)

    new("TextLabel", {
        Size = UDim2.new(1, -12, 0, 22),
        Position = UDim2.new(0, 6, 1, -26),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 10,
        TextColor3 = THEME.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "EXP: " .. tostring(info and info.exp or "—"),
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Side)

    Content = new("ScrollingFrame", {
        Size = UDim2.new(1, -168, 1, -56),
        Position = UDim2.new(0, 162, 0, 50),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent,
    }, HubFrame)
    new("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, Content)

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
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            Font = FONTM,
            TextSize = 12,
            TextColor3 = THEME.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = "   " .. label,
            AutoButtonColor = false,
        }, TabBar)
        corner(btn, 10)
        local marker = new("Frame", {
            Size = UDim2.new(0, 3, 0, 16),
            Position = UDim2.new(0, 4, 0.5, -8),
            BackgroundColor3 = THEME.accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, btn)
        TabButtons[key] = { btn = btn, marker = marker }
        btn.MouseButton1Click:Connect(function()
            HUBF.switchTab(key)
        end)
    end

    local combatPage = makePage("combat")
    sectionLabel(combatPage, "Aim & Silent")
    addToggle(combatPage, "Aimbot (chạm màn hình mới aim)", State.AimbotOnTouch, function(on)
        State.AimbotOnTouch = on
        updateFovCircle()
    end)
    addToggle(combatPage, "Silent Aim", State.SilentAim, function(on)
        State.SilentAim = on
        updateFovCircle()
    end)
    addSlider(combatPage, "Aim Smooth", 1, 50, State.AimSmooth, function(v)
        State.AimSmooth = v
    end)
    addSlider(combatPage, "Aim FOV", 20, 400, State.AimFov, function(v)
        State.AimFov = v
        updateFovCircle()
    end)

    sectionLabel(combatPage, "Buff Hitbox")
    addToggle(combatPage, "Buff Hitbox", State.HitboxBuff, function(on)
        State.HitboxBuff = on
        updateHitboxBuff()
    end)
    addSlider(combatPage, "Kích thước Hitbox (Max 1000)", 2, 1000, State.HitboxSize, function(v)
        State.HitboxSize = v
        updateHitboxBuff()
    end)

    local visualPage = makePage("visual")
    sectionLabel(visualPage, "ESP Line & Box")
    addToggle(visualPage, "ESP Line", State.EspLine, function(on)
        State.EspLine = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Box", State.EspBox, function(on)
        State.EspBox = on
        updateEspVisuals()
    end)

    local movePage = makePage("move")
    sectionLabel(movePage, "Fly (Không khoá cứng WASD)")
    addToggle(movePage, "Bật Fly", State.Fly, function(on)
        State.Fly = on
        if on then startFly() else stopFly() end
    end)
    addSlider(movePage, "Tốc độ Fly", 15, 250, State.FlySpeed, function(v)
        State.FlySpeed = v
    end)
    addToggle(movePage, "Anti AFK", State.AntiAfk, function(on)
        State.AntiAfk = on
    end)

    local uiPage = makePage("ui")
    sectionLabel(uiPage, "Kích thước & Màu UI")
    addSlider(uiPage, "Kích thước UI (%)", 65, 130, State.UiScale, function(v)
        applyUiScale(v)
    end)
    addButton(uiPage, "Màu: Dark Blue", function() applyTheme("Dark Blue") end)
    addButton(uiPage, "Màu: Cyber Cyan", function() applyTheme("Cyber Cyan") end)
    addButton(uiPage, "Màu: Violet Glass", function() applyTheme("Violet Glass") end)

    addTab("combat", "AIM / HITBOX")
    addTab("visual", "ESP")
    addTab("move", "FLY")
    addTab("ui", "UI")

    HUBF.switchTab("combat")

    MinBtn.MouseButton1Click:Connect(function()
        setHubVisible(false)
        notify("Đã thu nhỏ — bấm nút tròn MỞ để mở lại", true)
    end)

    CloseBtn.MouseButton1Click:Connect(function()
        State.Fly = false
        State.HitboxBuff = false
        State.EspLine = false
        State.EspBox = false
        stopFly()
        restoreHitbox()
        clearEspVisuals()
        if fovCircle then safeCall(function() fovCircle:Remove() end); fovCircle = nil end
        safeCall(function() Screen:Destroy() end)
    end)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            setHubVisible(not HubFrame.Visible)
        end
    end)

    HubReady = true
    notify("Antigravity Hub đã sẵn sàng", true)
end

function HUBF.switchTab(key)
    if not Pages[key] then return end
    CurrentTab = key
    for k, page in pairs(Pages) do
        page.Visible = (k == key)
    end
    for k, data in pairs(TabButtons) do
        local active = (k == key)
        TweenService:Create(data.btn, TweenInfo.new(0.15), {
            BackgroundTransparency = active and 0.05 or 0.5,
            TextColor3 = active and THEME.text or THEME.dim,
        }):Play()
        TweenService:Create(data.marker, TweenInfo.new(0.15), {
            BackgroundTransparency = active and 0 or 1,
        }):Play()
    end
end

function HUBF.open(info)
    if HubReady and HubFrame then
        setHubVisible(true)
        return
    end
    local ok, err = safeCall(buildHub, info)
    if not ok then
        warn("[AntigravityHub] build loi: " .. tostring(err))
        notify("Lỗi dựng giao diện: " .. tostring(err), false)
    end
end

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        touchActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        touchActive = false
    end
end)

RunService.RenderStepped:Connect(function()
    safeCall(updateFly)
    safeCall(applyAimbotOnTouch)
    safeCall(applySilentAimStep)
    safeCall(updateFovCircle)
    safeCall(updateEspVisuals)
end)

SPAWN(function()
    while WAIT(0.45) do
        if State.HitboxBuff then
            safeCall(updateHitboxBuff)
        end
    end
end)

LP.Idled:Connect(function()
    if not State.AntiAfk then return end
    safeCall(function()
        if VirtualUser then
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end
    end)
end)

LP.CharacterAdded:Connect(function()
    WAIT(0.5)
    if State.Fly then
        safeCall(startFly)
    end
end)

notify("Antigravity Hub đã load — nhập key để vào", true)
