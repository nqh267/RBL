-- Lua 5.1 (Luau), AntigravityHub_Fixed_7.lua, Roblox Client Executor, Blox Fruits / Universal
local bitlib = bit32 or bit
local band = bitlib.band
local bor = bitlib.bor
local bxor = bitlib.bxor
local bnot = bitlib.bnot
local lrotate = bitlib.lrotate
​local B64CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64LOOKUP = {}
for i = 1, #B64CHARS do
B64LOOKUP[string.byte(B64CHARS, i)] = i - 1
end
​local function b64encode(data)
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
local x3, x4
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
out[#out + 1] = (x3 == 64) and "=" or string.sub(B64CHARS, x3 + 1, x3 + 1)
out[#out + 1] = (x4 == 64) and "=" or string.sub(B64CHARS, x4 + 1, x4 + 1)
i = i + 3
end
return table.concat(out)
end
​local function b64decode(s)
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
​local function xorString(data, key)
local out = {}
for i = 1, #data do
out[i] = string.char(bxor(string.byte(data, i), key))
end
return table.concat(out)
end
​local function urlencode(s)
s = tostring(s)
return (string.gsub(s, "[^%w%-%._~]", function(c)
return string.format("%%%02X", string.byte(c))
end))
end
​local MD5_SHIFT = {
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
​local function md5(message)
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
​local a0 = 0x67452301
local b0 = 0xefcdab89
local c0 = 0x98badcfe
local d0 = 0x10325476
local a, b, c, d = a0, b0, c0, d0
local blocks = math.floor(#data / 64)
​for blk = 0, blocks - 1 do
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
​local function hexword(x)
local parts = {}
for i = 0, 3 do
parts[#parts + 1] = string.format("%02x", math.floor(x / (2 ^ (i * 8))) % 256)
end
return table.concat(parts)
end
​return hexword(a0) .. hexword(b0) .. hexword(c0) .. hexword(d0)
end
​local function jsonString(src, field)
if not src then return nil end
return string.match(src, '"' .. field .. '"%s*:%s*"([^"]*)"')
end
​local function jsonNumber(src, field)
if not src then return nil end
local v = string.match(src, '"' .. field .. '"%s*:%s*(-?%d+%.?%d*)')
return v and tonumber(v) or nil
end
​local function jsonTruthy(src, field)
if not src then return false end
local v = string.match(src, '"' .. field .. '"%s*:%s*([%w"]+)')
if not v then return false end
v = string.lower(v):gsub('"', "")
return v == "true" or v == "1" or v == "ok" or v == "success"
end
​local function decryptServerPackage(base64Input)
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
​local function encryptClientParam(text)
return b64encode(xorString(tostring(text), 0x3F))
end
​local function safeCall(fn, ...)
if type(fn) ~= "function" then
return false, nil
end
return pcall(fn, ...)
end
​local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = workspace
local _vuOk, VirtualUser = safeCall(function() return game:GetService("VirtualUser") end)
if not _vuOk then VirtualUser = nil end
local TeleportService = game:GetService("TeleportService")
​local LP = Players.LocalPlayer
local WAIT = task.wait
local SPAWN = task.spawn
local DELAY = task.delay
​local CFG = {
Base = "https://keycheater.site/noroot",
GetKey = "http://keycheater.site/getkey/AntigravityHub",
Secret = "TayCheater_v10_Ultra_E2EE_Handshake_2026_SecureCore",
GameId = "noroot",
Version = "1.3",
}
​local THEME = {
bg = Color3.fromRGB(7, 10, 16),
panel = Color3.fromRGB(13, 18, 28),
card = Color3.fromRGB(19, 26, 40),
card2 = Color3.fromRGB(27, 37, 56),
accent = Color3.fromRGB(14, 165, 233),
accent2 = Color3.fromRGB(94, 234, 212),
text = Color3.fromRGB(248, 250, 252),
dim = Color3.fromRGB(148, 163, 184),
ok = Color3.fromRGB(34, 197, 94),
bad = Color3.fromRGB(244, 63, 94),
warn = Color3.fromRGB(251, 191, 36),
}
​local function makeHexId(nbytes)
local chars = "0123456789abcdef"
local out = {}
for _ = 1, nbytes do
local r = math.random(1, 16)
out[#out + 1] = string.sub(chars, r, r)
end
return table.concat(out)
end
​local function getHWID()
local candidates = {}
safeCall(function() if gethwid then candidates[#candidates + 1] = gethwid() end end)
safeCall(function() if syn and syn.get_hwid then candidates[#candidates + 1] = syn.get_hwid() end end)
safeCall(function() if get_hwid then candidates[#candidates + 1] = get_hwid() end end)
safeCall(function() if syn and syn.get_user_id then candidates[#candidates + 1] = tostring(syn.get_user_id()) end end)
for _, v in ipairs(candidates) do
if type(v) == "string" and #v >= 8 then return v end
end
​local file = "AntigravityHub.hwid"
local ok, stored = safeCall(function()
if isfile and readfile and isfile(file) then return readfile(file) end
end)
if ok and type(stored) == "string" and #stored >= 8 then return stored end
​local id = makeHexId(16)
safeCall(function() if writefile then writefile(file, id) end end)
return id
end
​local function httpPost(url, body)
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
​local KEY_PATHS = {
"AntigravityHub_Key.txt",
"AntigravityHub.key",
"workspace/AntigravityHub.key",
}
​local function trimKey(s)
return tostring(s or ""):gsub("[%c%s]+", "")
end
​local function loadSavedKey()
for _, path in ipairs(KEY_PATHS) do
local ok, saved = safeCall(function()
if isfile and readfile and isfile(path) then
return readfile(path)
end
end)
if ok and type(saved) == "string" then
local clean = trimKey(saved)
if #clean >= 4 then
return clean
end
end
end
local gKey = rawget(getgenv and getgenv() or _G, "_AG_SAVED_KEY")
if type(gKey) == "string" and #trimKey(gKey) >= 4 then
return trimKey(gKey)
end
return ""
end
​local function saveKeyToFile(keyText)
local k = trimKey(keyText)
if #k < 4 then return false end
safeCall(function()
if getgenv then getgenv()._AG_SAVED_KEY = k end
_G._AG_SAVED_KEY = k
end)
local savedAny = false
for _, path in ipairs(KEY_PATHS) do
local ok = safeCall(function()
if writefile then
writefile(path, k)
return true
end
end)
if ok then savedAny = true end
end
return savedAny
end
​local function readClipboardText()
local candidates = {
function() return getclipboard and getclipboard() end,
function() return syn and syn.get_clipboard and syn.get_clipboard() end,
function() return Clipboard and Clipboard.get and Clipboard.get() end,
}
for _, fn in ipairs(candidates) do
local ok, val = safeCall(fn)
if ok and type(val) == "string" and #trimKey(val) > 0 then
return trimKey(val)
end
end
return ""
end
​local function loginWithKey(rawKey)
local key = tostring(rawKey or ""):gsub("^%s+", ""):gsub("%s+$", "")
if key == "" then return false, "Bạn chưa nhập key" end
​local uuid = getHWID()
local body = "g_id=" .. urlencode(encryptClientParam(CFG.GameId))
.. "&k_val=" .. urlencode(encryptClientParam(key))
.. "&u_hwid=" .. urlencode(encryptClientParam(uuid))
​local respBody, err = httpPost(CFG.Base, body)
if not respBody then
return false, "Không kết nối được server key (" .. tostring(err) .. ")"
end
​local plain = decryptServerPackage(respBody)
if plain == "" then return false, "Server trả về dữ liệu rỗng" end
​if not jsonTruthy(plain, "status") then
local reason = jsonString(plain, "reason") or "KEY SAI / HẾT HẠN"
return false, tostring(reason)
end
​local token = jsonString(plain, "token")
local rng = jsonNumber(plain, "rng")
local exp = jsonString(plain, "EXP")
if not exp then
local n = jsonNumber(plain, "EXP")
if n then exp = tostring(n) end
end
​if not token or #token == 0 then return false, "Thiếu token" end
if not rng then return false, "Thiếu rng" end
if rng + 30 <= os.time() then return false, "Lệch thời gian máy, chỉnh lại giờ đi" end
​local auth = uuid .. "#" .. CFG.Secret .. "#" .. key .. "#" .. CFG.GameId
local myToken = md5(auth)
if string.lower(myToken) ~= string.lower(token) then
return false, "Handshake sai (token mismatch)"
end
​return true, { key = key, token = token, exp = exp or "—", hwid = uuid }
end
​local State = {
Farm = false,
BringMob = true,
AutoAttack = false,
FastAttack = true,
OneHitKill = false,
ESPPlayer = false,
ESPMob = false,
EspLine = false,
EspBox = false,
EspHealth = false,
SilentAim = false,
AimbotEnabled = false,
AimbotMode = "Touch",
AimSmooth = 16,
AimFov = 130,
ShowFov = false,
Fly = false,
FlySpeed = 65,
TweenSpeed = 290,
FarmHeight = 14,
SelectedWeapon = "Melee",
HitboxBuff = false,
HitboxSize = 15,
Noclip = false,
InfJump = false,
AntiAfk = true,
AutoRejoin = false,
AutoExecScript = true,
WaterAvoid = true,
AutoBounty = false,
BountyTeam = "Pirates",
BountyWeapon = "Melee",
BountyTargetName = "",
BountyMinLevel = 20,
BountyRange = 450,
BountyAttackDelay = 0.03,
BountyTeleport = true,
BountySafeHealth = 2500,
WalkSpeed = 16,
JumpPower = 50,
UiScale = 95,
FixLag = false,
}
​local AttackDelay = 0.03
local SpawnCF = nil
local touchActive = false
local flyBV = nil
local flyBG = nil
local activeTween = nil
local lastTweenGoalPos = nil
local lastTweenGoalTime = 0
local DrawingESPStore = {}
local fovCircle = nil
local EspStore = {}
local EspStamp = 0
local FloaterButtons = {}
local activeConnections = {}
​local function trackConn(conn)
if conn then
activeConnections[#activeConnections + 1] = conn
end
return conn
end
​local function getHRP()
local c = LP.Character
if not c then return nil end
return c:FindFirstChild("HumanoidRootPart")
end
​local function getHum()
local c = LP.Character
if not c then return nil end
return c:FindFirstChildOfClass("Humanoid")
end
​local function enemiesFolder()
return Workspace:FindFirstChild("Enemies")
end
​local function isAlive(model)
if not model or not model.Parent then return false end
local h = model:FindFirstChildOfClass("Humanoid")
local r = model:FindFirstChild("HumanoidRootPart")
return h and r and h.Health > 0
end
​local function aliveMobs()
local list = {}
local f = enemiesFolder()
if f then
for _, m in ipairs(f:GetChildren()) do
if isAlive(m) then list[#list + 1] = m end
end
end
if #list == 0 then
for _, obj in ipairs(Workspace:GetChildren()) do
if obj:IsA("Model") and obj ~= LP.Character and not Players:GetPlayerFromCharacter(obj) then
if isAlive(obj) then list[#list + 1] = obj end
end
end
end
return list
end
​local function aliveTargets()
local list = {}
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character and isAlive(plr.Character) then
list[#list + 1] = plr.Character
end
end
for _, m in ipairs(aliveMobs()) do
list[#list + 1] = m
end
return list
end
​local function nearestFrom(list, origin)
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
​local autoExecQueued = false
local function setupAutoExecute()
if not State.AutoExecScript or autoExecQueued then return end
safeCall(function()
local qtp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
if type(qtp) == "function" then
autoExecQueued = true
local savedK = loadSavedKey()
local bootstrap = string.format([[
task.spawn(function()
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(2.5)
local g = (getgenv and getgenv()) or _G
if g._AG_BOOT_LOCK then return end
g._AG_BOOT_LOCK = true
g._AG_AUTO_KEY = %q
local srcPath = "AntigravityHub_Fixed_7.lua"
if isfile and readfile and isfile(srcPath) then
local fn = loadstring(readfile(srcPath))
if fn then pcall(fn) end
end
end)
]], savedK)
qtp(bootstrap)
end
end)
end
​local function isSharkRace()
local isFish = false
safeCall(function()
local data = LP:FindFirstChild("Data")
local raceObj = data and (data:FindFirstChild("Race") or data:FindFirstChild("RaceName"))
if raceObj then
local v = string.lower(tostring(raceObj.Value or ""))
if string.find(v, "fish") or string.find(v, "shark") or string.find(v, "cá") then
isFish = true
end
end
local char = LP.Character
if char and (char:FindFirstChild("WaterMovement") or char:FindFirstChild("Fishman")) then
isFish = true
end
end)
return isFish
end
​local waterRayParams = RaycastParams.new()
waterRayParams.FilterType = Enum.RaycastFilterType.Exclude
​local function isWaterHazardPos(pos)
if not State.WaterAvoid then return false end
if isSharkRace() then return false end
if pos.Y <= 0.6 then
return true
end
local ok, hitWater = safeCall(function()
if LP.Character then
waterRayParams.FilterDescendantsInstances = { LP.Character }
end
local res = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -18, 0), waterRayParams)
return res and res.Material == Enum.Material.Water
end)
return ok and hitWater and true or false
end
​local function sanitizeFlightTarget(targetCF)
if not targetCF then return nil end
if not State.WaterAvoid or isSharkRace() then
return targetCF
end
local pos = targetCF.Position
if isWaterHazardPos(pos) then
local safeY = math.max(pos.Y + 12, 14)
return CFrame.new(pos.X, safeY, pos.Z) * (targetCF - targetCF.Position)
end
return targetCF
end
​local function stopFlightTween()
if activeTween then
safeCall(function()
activeTween:Cancel()
activeTween:Destroy()
end)
activeTween = nil
end
lastTweenGoalPos = nil
end
​-- Chống leak Tween khi bay liên tục 2-3 phút: tái sử dụng tween nếu mục tiêu chỉ dịch chuyển nhẹ
local function flyToCFrame(rawTargetCF, speed)
local hrp = getHRP()
local hum = getHum()
if not hrp or not hum or not rawTargetCF then return false end
​local targetCF = sanitizeFlightTarget(rawTargetCF)
local spd = math.max(60, speed or State.TweenSpeed or 290)
local dist = (targetCF.Position - hrp.Position).Magnitude
​if dist <= 16 then
stopFlightTween()
hrp.AssemblyLinearVelocity = Vector3.zero
hrp.CFrame = targetCF
return true
end
​local now = os.clock()
if activeTween and activeTween.PlaybackState == Enum.PlaybackState.Playing and lastTweenGoalPos then
if (targetCF.Position - lastTweenGoalPos).Magnitude < 12 and (now - lastTweenGoalTime) < 0.35 then
return false
end
end
​stopFlightTween()
hrp.AssemblyLinearVelocity = Vector3.zero
local duration = math.clamp(dist / spd, 0.05, 8)
local tween = TweenService:Create(
hrp,
TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
{ CFrame = targetCF }
)
activeTween = tween
lastTweenGoalPos = targetCF.Position
lastTweenGoalTime = now
tween.Completed:Connect(function()
if activeTween == tween then
activeTween = nil
lastTweenGoalPos = nil
end
safeCall(function() tween:Destroy() end)
end)
tween:Play()
return false
end
​local ISLANDS_DATA = {
{ sea = 1, name = "Starter Island (Bandit)", pos = Vector3.new(1059, 16, 1546) },
{ sea = 1, name = "Jungle (Monkey / Gorilla)", pos = Vector3.new(-1598, 37, 153) },
{ sea = 1, name = "Pirate Village (Buggy)", pos = Vector3.new(-1140, 5, 3828) },
{ sea = 1, name = "Desert (Desert Bandit)", pos = Vector3.new(897, 7, 4388) },
{ sea = 1, name = "Frozen Village (Snow)", pos = Vector3.new(1386, 87, -1297) },
{ sea = 1, name = "Marine Fortress", pos = Vector3.new(-5035, 29, 4324) },
{ sea = 1, name = "Sky Island (Skypiea)", pos = Vector3.new(-4842, 718, -2623) },
{ sea = 1, name = "Prison", pos = Vector3.new(5308, 2, 474) },
{ sea = 1, name = "Colosseum", pos = Vector3.new(-1576, 8, -2984) },
{ sea = 1, name = "Magma Village", pos = Vector3.new(-5316, 12, 8517) },
{ sea = 1, name = "Underwater City", pos = Vector3.new(61122, 18, 1567) },
{ sea = 1, name = "Fountain City", pos = Vector3.new(5258, 39, 4050) },
{ sea = 2, name = "Kingdom of Rose (Cafe)", pos = Vector3.new(-427, 73, 1835) },
{ sea = 2, name = "Green Zone (Factory)", pos = Vector3.new(635, 73, 917) },
{ sea = 2, name = "Graveyard", pos = Vector3.new(-5495, 48, -794) },
{ sea = 2, name = "Snow Mountain", pos = Vector3.new(607, 401, -5371) },
{ sea = 2, name = "Hot and Cold", pos = Vector3.new(-6061, 16, -4904) },
{ sea = 2, name = "Cursed Ship", pos = Vector3.new(1040, 125, 32911) },
{ sea = 2, name = "Ice Castle", pos = Vector3.new(5668, 28, -6484) },
{ sea = 2, name = "Forgotten Island", pos = Vector3.new(-3056, 237, -10145) },
{ sea = 3, name = "Port Town", pos = Vector3.new(-291, 44, 5580) },
{ sea = 3, name = "Hydra Island", pos = Vector3.new(5834, 52, -1105) },
{ sea = 3, name = "Great Tree", pos = Vector3.new(2180, 29, -6738) },
{ sea = 3, name = "Turtle Island (Mansion)", pos = Vector3.new(-13233, 332, -7626) },
{ sea = 3, name = "Haunted Castle", pos = Vector3.new(-9481, 142, 5565) },
{ sea = 3, name = "Peanut Island", pos = Vector3.new(-2105, 38, -10195) },
{ sea = 3, name = "Ice Cream Island", pos = Vector3.new(-819, 66, -10965) },
{ sea = 3, name = "Cake Island", pos = Vector3.new(-2023, 38, -12028) },
{ sea = 3, name = "Choco / Candy Island", pos = Vector3.new(231, 25, -12200) },
{ sea = 3, name = "Tiki Outpost", pos = Vector3.new(-16547, 55, -172) },
}
​local function detectCurrentSea()
local p = getHRP()
local pos = p and p.Position or Vector3.zero
if pos.Z > 28000 or pos.Y < -400 or (pos.X > -17000 and pos.X < -8500 and pos.Z < -6000) then
return 3
end
local placeId = game.PlaceId
if placeId == 2753915549 then return 1
elseif placeId == 4442272183 then return 2
elseif placeId == 7449423635 then return 3 end
if pos.Z > 30000 or pos.Y > 380 or pos.Z < -4500 then
return 2
end
return 1
end
​local function teleportToSea(seaNum)
autoExecQueued = false
setupAutoExecute()
local ok = safeCall(function()
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local comm = remotes and remotes:FindFirstChild("CommF_")
if comm then
if seaNum == 2 then
comm:InvokeServer("DressrosaTeleport")
return
elseif seaNum == 3 then
comm:InvokeServer("ZouTeleport")
return
end
end
local seaPlaces = { [1] = 2753915549, [2] = 4442272183, [3] = 7449423635 }
local targetPlace = seaPlaces[seaNum]
if targetPlace and targetPlace ~= game.PlaceId then
TeleportService:Teleport(targetPlace, LP)
else
notify("Bạn đang ở Sea " .. tostring(seaNum) .. " rồi!", true)
end
end)
if ok then
notify("Đang chuyển tới Sea " .. tostring(seaNum) .. "...", true)
else
notify("Không chuyển Sea tự động được tại map này", false)
end
end
​local QUEST_DATA = {
{ min = 1, max = 9, quest = "BanditQuest1", id = 1, mob = "Bandit", npcPos = Vector3.new(1059, 16, 1546), mobPos = Vector3.new(1145, 17, 1634) },
{ min = 10, max = 14, quest = "JungleQuest", id = 1, mob = "Monkey", npcPos = Vector3.new(-1598, 37, 153), mobPos = Vector3.new(-1619, 21, 142) },
{ min = 15, max = 29, quest = "JungleQuest", id = 2, mob = "Gorilla", npcPos = Vector3.new(-1598, 37, 153), mobPos = Vector3.new(-1237, 6, -486) },
{ min = 30, max = 39, quest = "BuggyQuest1", id = 1, mob = "Pirate", npcPos = Vector3.new(-1140, 5, 3828), mobPos = Vector3.new(-1103, 13, 3896) },
{ min = 40, max = 59, quest = "BuggyQuest1", id = 2, mob = "Brute", npcPos = Vector3.new(-1140, 5, 3828), mobPos = Vector3.new(-1145, 15, 4350) },
{ min = 60, max = 74, quest = "DesertQuest", id = 1, mob = "Desert Bandit", npcPos = Vector3.new(897, 7, 4388), mobPos = Vector3.new(932, 7, 4484) },
{ min = 75, max = 89, quest = "DesertQuest", id = 2, mob = "Desert Officer", npcPos = Vector3.new(897, 7, 4388), mobPos = Vector3.new(1572, 10, 4373) },
{ min = 90, max = 99, quest = "SnowQuest", id = 1, mob = "Snow Bandit", npcPos = Vector3.new(1386, 87, -1297), mobPos = Vector3.new(1289, 106, -1442) },
{ min = 100, max = 119, quest = "SnowQuest", id = 2, mob = "Snowman", npcPos = Vector3.new(1386, 87, -1297), mobPos = Vector3.new(1289, 106, -1442) },
{ min = 120, max = 149, quest = "MarineQuest2", id = 1, mob = "Chief Petty Officer", npcPos = Vector3.new(-5035, 29, 4324), mobPos = Vector3.new(-4855, 23, 4308) },
{ min = 150, max = 174, quest = "SkyQuest", id = 1, mob = "Sky Bandit", npcPos = Vector3.new(-4842, 718, -2623), mobPos = Vector3.new(-4981, 278, -2830) },
{ min = 175, max = 189, quest = "SkyQuest", id = 2, mob = "Dark Master", npcPos = Vector3.new(-4842, 718, -2623), mobPos = Vector3.new(-5250, 389, -2272) },
{ min = 190, max = 209, quest = "PrisonerQuest", id = 1, mob = "Prisoner", npcPos = Vector3.new(5308, 2, 474), mobPos = Vector3.new(5411, 96, 690) },
{ min = 210, max = 249, quest = "PrisonerQuest", id = 2, mob = "Dangerous Prisoner", npcPos = Vector3.new(5308, 2, 474), mobPos = Vector3.new(5411, 96, 690) },
{ min = 250, max = 274, quest = "ColosseumQuest", id = 1, mob = "Toga Warrior", npcPos = Vector3.new(-1576, 8, -2984), mobPos = Vector3.new(-1779, 8, -2733) },
{ min = 275, max = 299, quest = "ColosseumQuest", id = 2, mob = "Gladiator", npcPos = Vector3.new(-1576, 8, -2984), mobPos = Vector3.new(-1274, 8, -3160) },
{ min = 300, max = 324, quest = "MagmaQuest", id = 1, mob = "Military Soldier", npcPos = Vector3.new(-5316, 12, 8517), mobPos = Vector3.new(-5369, 61, 8556) },
{ min = 325, max = 374, quest = "MagmaQuest", id = 2, mob = "Military Spy", npcPos = Vector3.new(-5316, 12, 8517), mobPos = Vector3.new(-5787, 75, 8820) },
{ min = 375, max = 399, quest = "FishmanQuest", id = 1, mob = "Fishman Warrior", npcPos = Vector3.new(61122, 18, 1567), mobPos = Vector3.new(60844, 98, 1640) },
{ min = 400, max = 449, quest = "FishmanQuest", id = 2, mob = "Fishman Commando", npcPos = Vector3.new(61122, 18, 1567), mobPos = Vector3.new(61738, 64, 1433) },
{ min = 450, max = 474, quest = "SkyExp1Quest", id = 1, mob = "God's Guard", npcPos = Vector3.new(-4722, 845, -1954), mobPos = Vector3.new(-4628, 866, -1931) },
{ min = 475, max = 524, quest = "SkyExp1Quest", id = 2, mob = "Shanda", npcPos = Vector3.new(-7863, 5545, -379), mobPos = Vector3.new(-7685, 5567, -502) },
{ min = 525, max = 549, quest = "SkyExp2Quest", id = 1, mob = "Royal Squad", npcPos = Vector3.new(-7903, 5636, -1412), mobPos = Vector3.new(-7654, 5637, -1407) },
{ min = 550, max = 624, quest = "SkyExp2Quest", id = 2, mob = "Royal Soldier", npcPos = Vector3.new(-7903, 5636, -1412), mobPos = Vector3.new(-7760, 5679, -1884) },
{ min = 625, max = 649, quest = "FountainQuest", id = 1, mob = "Galley Pirate", npcPos = Vector3.new(5258, 39, 4050), mobPos = Vector3.new(5595, 41, 3961) },
{ min = 650, max = 699, quest = "FountainQuest", id = 2, mob = "Galley Captain", npcPos = Vector3.new(5258, 39, 4050), mobPos = Vector3.new(5658, 92, 4928) },
{ min = 700, max = 724, quest = "Area1Quest", id = 1, mob = "Raider", npcPos = Vector3.new(-427, 73, 1835), mobPos = Vector3.new(-737, 39, 2392) },
{ min = 725, max = 774, quest = "Area1Quest", id = 2, mob = "Mercenary", npcPos = Vector3.new(-427, 73, 1835), mobPos = Vector3.new(-973, 95, 1836) },
{ min = 775, max = 799, quest = "Area2Quest", id = 1, mob = "Swan Pirate", npcPos = Vector3.new(635, 73, 917), mobPos = Vector3.new(778, 110, 1129) },
{ min = 800, max = 874, quest = "Area2Quest", id = 2, mob = "Factory Staff", npcPos = Vector3.new(635, 73, 917), mobPos = Vector3.new(882, 72, -49) },
{ min = 875, max = 899, quest = "MarineQuest3", id = 1, mob = "Marine Lieutenant", npcPos = Vector3.new(-2441, 73, -3219), mobPos = Vector3.new(-2552, 73, -3050) },
{ min = 900, max = 949, quest = "MarineQuest3", id = 2, mob = "Marine Captain", npcPos = Vector3.new(-2441, 73, -3219), mobPos = Vector3.new(-1695, 73, -3248) },
{ min = 950, max = 974, quest = "ZombieQuest", id = 1, mob = "Zombie", npcPos = Vector3.new(-5495, 48, -794), mobPos = Vector3.new(-5715, 90, -917) },
{ min = 975, max = 999, quest = "ZombieQuest", id = 2, mob = "Vampire", npcPos = Vector3.new(-5495, 48, -794), mobPos = Vector3.new(-6027, 7, -1313) },
{ min = 1000, max = 1049, quest = "SnowMountainQuest", id = 1, mob = "Snow Trooper", npcPos = Vector3.new(607, 401, -5371), mobPos = Vector3.new(535, 401, -5329) },
{ min = 1050, max = 1099, quest = "SnowMountainQuest", id = 2, mob = "Winter Warrior", npcPos = Vector3.new(607, 401, -5371), mobPos = Vector3.new(1223, 454, -5170) },
{ min = 1100, max = 1124, quest = "IceSideQuest", id = 1, mob = "Lab Subordinate", npcPos = Vector3.new(-6061, 16, -4904), mobPos = Vector3.new(-5941, 15, -4591) },
{ min = 1125, max = 1174, quest = "IceSideQuest", id = 2, mob = "Horned Warrior", npcPos = Vector3.new(-6061, 16, -4904), mobPos = Vector3.new(-6306, 15, -5752) },
{ min = 1175, max = 1199, quest = "FireSideQuest", id = 1, mob = "Magma Ninja", npcPos = Vector3.new(-5430, 16, -5298), mobPos = Vector3.new(-5233, 60, -6227) },
{ min = 1200, max = 1249, quest = "FireSideQuest", id = 2, mob = "Lava Pirate", npcPos = Vector3.new(-5430, 16, -5298), mobPos = Vector3.new(-4955, 60, -4836) },
{ min = 1250, max = 1274, quest = "ShipQuest1", id = 1, mob = "Ship Deckhand", npcPos = Vector3.new(1040, 125, 32911), mobPos = Vector3.new(1185, 125, 32979) },
{ min = 1275, max = 1299, quest = "ShipQuest1", id = 2, mob = "Ship Engineer", npcPos = Vector3.new(1040, 125, 32911), mobPos = Vector3.new(916, 44, 32970) },
{ min = 1300, max = 1324, quest = "ShipQuest2", id = 1, mob = "Ship Steward", npcPos = Vector3.new(971, 125, 33245), mobPos = Vector3.new(915, 130, 33419) },
{ min = 1325, max = 1349, quest = "ShipQuest2", id = 2, mob = "Ship Officer", npcPos = Vector3.new(971, 125, 33245), mobPos = Vector3.new(916, 181, 33335) },
{ min = 1350, max = 1374, quest = "FrostQuest", id = 1, mob = "Arctic Warrior", npcPos = Vector3.new(5668, 28, -6484), mobPos = Vector3.new(5995, 57, -6183) },
{ min = 1375, max = 1424, quest = "FrostQuest", id = 2, mob = "Snow Lurker", npcPos = Vector3.new(5668, 28, -6484), mobPos = Vector3.new(5518, 60, -6828) },
{ min = 1425, max = 1449, quest = "ForgottenQuest", id = 1, mob = "Sea Soldier", npcPos = Vector3.new(-3056, 237, -10145), mobPos = Vector3.new(-3028, 64, -9775) },
{ min = 1450, max = 1499, quest = "ForgottenQuest", id = 2, mob = "Water Fighter", npcPos = Vector3.new(-3056, 237, -10145), mobPos = Vector3.new(-3385, 239, -10552) },
{ min = 1500, max = 1524, quest = "PiratePortQuest", id = 1, mob = "Pirate Millionaire", npcPos = Vector3.new(-291, 44, 5580), mobPos = Vector3.new(-373, 75, 5550) },
{ min = 1525, max = 1574, quest = "PiratePortQuest", id = 2, mob = "Pistol Billionaire", npcPos = Vector3.new(-291, 44, 5580), mobPos = Vector3.new(-469, 74, 5904) },
{ min = 1575, max = 1599, quest = "AmazonQuest", id = 1, mob = "Dragon Crew Warrior", npcPos = Vector3.new(5834, 52, -1105), mobPos = Vector3.new(6241, 52, -1243) },
{ min = 1600, max = 1624, quest = "AmazonQuest", id = 2, mob = "Dragon Crew Archer", npcPos = Vector3.new(5834, 52, -1105), mobPos = Vector3.new(6488, 383, -110) },
{ min = 1625, max = 1649, quest = "AmazonQuest2", id = 1, mob = "Female Islander", npcPos = Vector3.new(5448, 602, 749), mobPos = Vector3.new(5825, 680, 704) },
{ min = 1650, max = 1699, quest = "AmazonQuest2", id = 2, mob = "Giant Islander", npcPos = Vector3.new(5448, 602, 749), mobPos = Vector3.new(4530, 656, -131) },
{ min = 1700, max = 1724, quest = "MarineTreeIsland", id = 1, mob = "Marine Commodore", npcPos = Vector3.new(2180, 29, -6738), mobPos = Vector3.new(2490, 190, -7160) },
{ min = 1725, max = 1774, quest = "MarineTreeIsland", id = 2, mob = "Marine Rear Admiral", npcPos = Vector3.new(2180, 29, -6738), mobPos = Vector3.new(3951, 229, -6912) },
{ min = 1775, max = 1799, quest = "DeepForestIsland3", id = 1, mob = "Fishman Raider", npcPos = Vector3.new(-10581, 332, -8758), mobPos = Vector3.new(-10560, 332, -8425) },
{ min = 1800, max = 1824, quest = "DeepForestIsland3", id = 2, mob = "Fishman Captain", npcPos = Vector3.new(-10581, 332, -8758), mobPos = Vector3.new(-10993, 332, -8940) },
{ min = 1825, max = 1849, quest = "DeepForestIsland", id = 1, mob = "Forest Pirate", npcPos = Vector3.new(-13233, 332, -7626), mobPos = Vector3.new(-13335, 380, -7660) },
{ min = 1850, max = 1899, quest = "DeepForestIsland", id = 2, mob = "Mythological Pirate", npcPos = Vector3.new(-13233, 332, -7626), mobPos = Vector3.new(-13844, 520, -7016) },
{ min = 1900, max = 1924, quest = "DeepForestIsland2", id = 1, mob = "Jungle Pirate", npcPos = Vector3.new(-12682, 391, -9901), mobPos = Vector3.new(-11982, 376, -10451) },
{ min = 1925, max = 1974, quest = "DeepForestIsland2", id = 2, mob = "Musketeer Pirate", npcPos = Vector3.new(-12682, 391, -9901), mobPos = Vector3.new(-13282, 496, -9565) },
{ min = 1975, max = 1999, quest = "HauntedQuest1", id = 1, mob = "Reborn Skeleton", npcPos = Vector3.new(-9481, 142, 5565), mobPos = Vector3.new(-8761, 142, 5963) },
{ min = 2000, max = 2024, quest = "HauntedQuest1", id = 2, mob = "Living Zombie", npcPos = Vector3.new(-9481, 142, 5565), mobPos = Vector3.new(-10103, 238, 6179) },
{ min = 2025, max = 2049, quest = "HauntedQuest2", id = 1, mob = "Demonic Soul", npcPos = Vector3.new(-9515, 172, 607), mobPos = Vector3.new(-9712, 204, 6193) },
{ min = 2050, max = 2074, quest = "HauntedQuest2", id = 2, mob = "Posessed Mummy", npcPos = Vector3.new(-9515, 172, 607), mobPos = Vector3.new(-9545, 69, 6339) },
{ min = 2075, max = 2099, quest = "NutsIslandQuest", id = 1, mob = "Peanut Scout", npcPos = Vector3.new(-2105, 38, -10195), mobPos = Vector3.new(-2150, 122, -10358) },
{ min = 2100, max = 2124, quest = "NutsIslandQuest", id = 2, mob = "Peanut President", npcPos = Vector3.new(-2105, 38, -10195), mobPos = Vector3.new(-2150, 122, -10358) },
{ min = 2125, max = 2149, quest = "IceCreamIslandQuest", id = 1, mob = "Ice Cream Chef", npcPos = Vector3.new(-819, 66, -10965), mobPos = Vector3.new(-789, 209, -11009) },
{ min = 2150, max = 2199, quest = "IceCreamIslandQuest", id = 2, mob = "Ice Cream Commander", npcPos = Vector3.new(-819, 66, -10965), mobPos = Vector3.new(-789, 209, -11009) },
{ min = 2200, max = 2224, quest = "CakeQuest1", id = 1, mob = "Cookie Crafter", npcPos = Vector3.new(-2023, 38, -12028), mobPos = Vector3.new(-2321, 36, -12216) },
{ min = 2225, max = 2249, quest = "CakeQuest1", id = 2, mob = "Cake Guard", npcPos = Vector3.new(-2023, 38, -12028), mobPos = Vector3.new(-1418, 36, -12255) },
{ min = 2250, max = 2274, quest = "CakeQuest2", id = 1, mob = "Baking Staff", npcPos = Vector3.new(-1928, 38, -12840), mobPos = Vector3.new(-1980, 36, -12983) },
{ min = 2275, max = 2299, quest = "CakeQuest2", id = 2, mob = "Head Baker", npcPos = Vector3.new(-1928, 38, -12840), mobPos = Vector3.new(-2251, 52, -13033) },
{ min = 2300, max = 2324, quest = "ChocQuest1", id = 1, mob = "Cocoa Warrior", npcPos = Vector3.new(231, 25, -12200), mobPos = Vector3.new(167, 26, -12238) },
{ min = 2325, max = 2349, quest = "ChocQuest1", id = 2, mob = "Chocolate Bar Battler", npcPos = Vector3.new(231, 25, -12200), mobPos = Vector3.new(701, 25, -12708) },
{ min = 2350, max = 2374, quest = "ChocQuest2", id = 1, mob = "Sweet Thief", npcPos = Vector3.new(151, 25, -12774), mobPos = Vector3.new(-140, 25, -12652) },
{ min = 2375, max = 2399, quest = "ChocQuest2", id = 2, mob = "Candy Rebel", npcPos = Vector3.new(151, 25, -12774), mobPos = Vector3.new(47, 25, -13029) },
{ min = 2400, max = 2424, quest = "CandyQuest1", id = 1, mob = "Candy Pirate", npcPos = Vector3.new(-1148, 14, -14446), mobPos = Vector3.new(-1371, 70, -14405) },
{ min = 2425, max = 2449, quest = "CandyQuest1", id = 2, mob = "Snow Demon", npcPos = Vector3.new(-1148, 14, -14446), mobPos = Vector3.new(-916, 70, -14638) },
{ min = 2450, max = 2474, quest = "TikiQuest1", id = 1, mob = "Isle Outlaw", npcPos = Vector3.new(-16547, 55, -172), mobPos = Vector3.new(-16431, 90, -223) },
{ min = 2475, max = 2524, quest = "TikiQuest1", id = 2, mob = "Island Boy", npcPos = Vector3.new(-16547, 55, -172), mobPos = Vector3.new(-16668, 70, -243) },
{ min = 2525, max = 2549, quest = "TikiQuest2", id = 1, mob = "Sun-kissed Warrior", npcPos = Vector3.new(-16541, 54, 1051), mobPos = Vector3.new(-16345, 80, 1004) },
{ min = 2550, max = 9999, quest = "TikiQuest2", id = 2, mob = "Isle Champion", npcPos = Vector3.new(-16541, 54, 1051), mobPos = Vector3.new(-16634, 85, 1106) },
}
​local function getPlayerLevel(plr)
local targetPlr = plr or LP
local lv = 1
safeCall(function()
local data = targetPlr:FindFirstChild("Data")
if data and data:FindFirstChild("Level") then
lv = tonumber(data.Level.Value) or 1
return
end
local ls = targetPlr:FindFirstChild("leaderstats")
if ls then
local l = ls:FindFirstChild("Level") or ls:FindFirstChild("Lv.") or ls:FindFirstChild("Lv")
if l then lv = tonumber(l.Value) or 1 end
end
end)
return lv
end
​local function getQuestForLevel()
local lv = getPlayerLevel(LP)
local chosen = QUEST_DATA[1]
for _, q in ipairs(QUEST_DATA) do
if lv >= q.min and lv <= q.max then
chosen = q
break
end
end
return chosen
end
​local function hasActiveQuest(mobName)
local active = false
local matches = false
safeCall(function()
local pg = LP:FindFirstChild("PlayerGui")
local main = pg and pg:FindFirstChild("Main")
local questGui = main and main:FindFirstChild("Quest")
if questGui and questGui.Visible then
active = true
local container = questGui:FindFirstChild("Container")
local title = container and container:FindFirstChild("QuestTitle") and container.QuestTitle:FindFirstChild("Title")
if title and type(title.Text) == "string" then
if string.find(string.lower(title.Text), string.lower(mobName), 1, true) then
matches = true
end
end
end
end)
return active, matches
end
​local function equipWeapon(weaponType)
local char = LP.Character
if not char then return nil end
local want = weaponType or State.SelectedWeapon or "Melee"
local current = char:FindFirstChildOfClass("Tool")
if current and (current.ToolTip == want or string.find(string.lower(current.Name), string.lower(want), 1, true)) then
return current
end
local bp = LP:FindFirstChild("Backpack")
if not bp then return current end
for _, tool in ipairs(bp:GetChildren()) do
if tool:IsA("Tool") then
if tool.ToolTip == want or string.find(string.lower(tool.Name), string.lower(want), 1, true) then
local hum = getHum()
if hum then safeCall(function() hum:EquipTool(tool) end) end
return tool
end
end
end
if not current then
local firstTool = bp:FindFirstChildOfClass("Tool")
if firstTool then
local hum = getHum()
if hum then safeCall(function() hum:EquipTool(firstTool) end) end
return firstTool
end
end
return current
end
​local cachedRegisterAttack, cachedRegisterHit
local function resolveFastAttackRemotes()
if cachedRegisterAttack and cachedRegisterHit and cachedRegisterAttack.Parent and cachedRegisterHit.Parent then
return cachedRegisterAttack, cachedRegisterHit
end
safeCall(function()
local modules = ReplicatedStorage:FindFirstChild("Modules")
local net = modules and modules:FindFirstChild("Net")
if net then
cachedRegisterAttack = net:FindFirstChild("RE/RegisterAttack")
cachedRegisterHit = net:FindFirstChild("RE/RegisterHit")
end
end)
return cachedRegisterAttack, cachedRegisterHit
end
​local function applyOneHitKill(targets)
if not State.OneHitKill then return end
local myHrp = getHRP()
if not myHrp then return end
local regAtk, regHit = resolveFastAttackRemotes()
if not (regAtk and regHit) then return end
​local list = targets
if not list or #list == 0 then
list = {}
for _, m in ipairs(aliveMobs()) do
local mr = m:FindFirstChild("HumanoidRootPart")
if mr and (mr.Position - myHrp.Position).Magnitude <= 140 then
list[#list + 1] = m
end
end
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character and isAlive(plr.Character) then
local pr = plr.Character:FindFirstChild("HumanoidRootPart")
if pr and (pr.Position - myHrp.Position).Magnitude <= 140 then
list[#list + 1] = plr.Character
end
end
end
end
​for _, mdl in ipairs(list) do
local hum = mdl:FindFirstChildOfClass("Humanoid")
local part = mdl:FindFirstChild("Head") or mdl:FindFirstChild("HumanoidRootPart")
if hum and hum.Health > 0 and part then
safeCall(function()
for _ = 1, 3 do
regAtk:FireServer(0)
regHit:FireServer(part, { { mdl, part } })
end
end)
end
end
end
​local function executeHyperAttack(specificTargets)
local char = LP.Character
local hrp = getHRP()
if not char or not hrp then return end
​local tool = char:FindFirstChildOfClass("Tool")
local regAtk, regHit = resolveFastAttackRemotes()
​local targets = specificTargets
if not targets or #targets == 0 then
targets = {}
for _, m in ipairs(aliveMobs()) do
local mr = m:FindFirstChild("HumanoidRootPart")
if mr and (mr.Position - hrp.Position).Magnitude <= 120 then
targets[#targets + 1] = m
end
end
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character and isAlive(plr.Character) then
local pr = plr.Character:FindFirstChild("HumanoidRootPart")
if pr and (pr.Position - hrp.Position).Magnitude <= 120 then
targets[#targets + 1] = plr.Character
end
end
end
end
​if tool then
safeCall(function() tool:Activate() end)
end
if VirtualUser then
safeCall(function()
VirtualUser:CaptureController()
VirtualUser:Button1Down(Vector2.new(1280, 672))
end)
end
​if regAtk and regHit and #targets > 0 then
local hitList = {}
local primaryPart = nil
for _, mdl in ipairs(targets) do
local part = mdl:FindFirstChild("Head") or mdl:FindFirstChild("HumanoidRootPart")
if part then
if not primaryPart then primaryPart = part end
hitList[#hitList + 1] = { mdl, part }
end
end
if primaryPart and #hitList > 0 then
safeCall(function()
regAtk:FireServer(0)
regHit:FireServer(primaryPart, hitList)
end)
end
end
​if State.OneHitKill and #targets > 0 then
applyOneHitKill(targets)
end
end
​local function bringMobsAround(centerPos, targetMobName)
if not State.BringMob then return end
for _, m in ipairs(aliveMobs()) do
if (not targetMobName) or string.find(string.lower(m.Name), string.lower(targetMobName), 1, true) then
local mr = m:FindFirstChild("HumanoidRootPart")
local mh = m:FindFirstChildOfClass("Humanoid")
if mr and mh and mh.Health > 0 then
local d = (mr.Position - centerPos).Magnitude
if d <= 260 and d > 2 then
safeCall(function()
mr.CFrame = CFrame.new(centerPos)
mr.CanCollide = false
mr.Size = Vector3.new(35, 35, 35)
mh.WalkSpeed = 0
mh.JumpPower = 0
end)
end
end
end
end
end
​local function getBestScreenTarget(maxFov)
local cam = Workspace.CurrentCamera
if not cam then return nil, nil end
local center = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
local bestPart = nil
local bestDist = (maxFov and maxFov > 0) and maxFov or math.huge
​for _, char in ipairs(aliveTargets()) do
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
​return bestPart, bestDist
end
​local FONT = Enum.Font.Gotham
local FONTB = Enum.Font.GothamBold
local FONTM = Enum.Font.GothamMedium
​local function new(class, props, parent)
local inst = Instance.new(class)
local targetParent = parent
for k, v in pairs(props) do
if k ~= "Parent" then inst[k] = v end
end
if props.Parent ~= nil then targetParent = props.Parent end
if targetParent then inst.Parent = targetParent end
return inst
end
​local function corner(inst, r)
return new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end
​local function stroke(inst, color, transparency, thickness)
return new("UIStroke", {
Color = color or THEME.accent,
Transparency = transparency or 0.5,
Thickness = thickness or 1,
ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, inst)
end
​local function pad(inst, all, left, right, top, bottom)
return new("UIPadding", {
PaddingLeft = UDim.new(0, left or all or 0),
PaddingRight = UDim.new(0, right or all or 0),
PaddingTop = UDim.new(0, top or all or 0),
PaddingBottom = UDim.new(0, bottom or all or 0),
}, inst)
end
​local function gradient(inst, c1, c2, rot)
return new("UIGradient", {
Color = ColorSequence.new(c1, c2),
Rotation = rot or 90,
}, inst)
end
​local function guiParent()
local ok, hui = safeCall(function() return gethui and gethui() end)
if ok and hui then return hui end
local ok2, cg = safeCall(function() return game:GetService("CoreGui") end)
if ok2 and cg then return cg end
return LP:WaitForChild("PlayerGui")
end
​local Screen = new("ScreenGui", {
Name = "AntigravityHub",
ResetOnSpawn = false,
IgnoreGuiInset = true,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
DisplayOrder = 999999,
}, guiParent())
safeCall(function()
if syn and syn.protect_gui then syn.protect_gui(Screen) end
end)
​local ToastHolder = new("Frame", {
Name = "Toasts",
Size = UDim2.new(0, 290, 1, -36),
Position = UDim2.new(1, -306, 0, 18),
BackgroundTransparency = 1,
ZIndex = 50,
}, Screen)
new("UIListLayout", {
Padding = UDim.new(0, 6),
SortOrder = Enum.SortOrder.LayoutOrder,
HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, ToastHolder)
​local function notify(text, good)
local holder = new("Frame", {
Size = UDim2.new(1, 0, 0, 36),
BackgroundColor3 = THEME.card2,
BackgroundTransparency = 0.08,
BorderSizePixel = 0,
ZIndex = 51,
}, ToastHolder)
corner(holder, 10)
stroke(holder, good and THEME.ok or THEME.bad, 0.35, 1)
new("TextLabel", {
Size = UDim2.new(1, -18, 1, 0),
Position = UDim2.new(0, 12, 0, 0),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
TextWrapped = true,
Text = tostring(text),
}, holder)
DELAY(2.5, function()
safeCall(function()
if holder and holder.Parent then
holder:Destroy()
end
end)
end)
end
​local function makeDraggableTapSafe(frame, handle, onTap)
local dragging = false
local moved = false
local startPos, startInput
trackConn(handle.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
moved = false
startInput = input.Position
startPos = frame.Position
end
end))
trackConn(UserInputService.InputChanged:Connect(function(input)
if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
local delta = input.Position - startInput
if delta.Magnitude > 6 then
moved = true
end
frame.Position = UDim2.new(
startPos.X.Scale, startPos.X.Offset + delta.X,
startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end
end))
trackConn(UserInputService.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
if dragging and not moved and onTap then
onTap()
end
dragging = false
moved = false
end
end))
end
​local function makeDraggable(frame, handle)
makeDraggableTapSafe(frame, handle, nil)
end
​local function sectionLabel(parent, text)
local row = new("Frame", {
Size = UDim2.new(1, 0, 0, 22),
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
TextSize = 10.5,
TextColor3 = THEME.accent2,
TextXAlignment = Enum.TextXAlignment.Left,
Text = string.upper(tostring(text)),
}, row)
return row
end
​local function addToggle(parent, text, default, cb)
local row = new("Frame", {
Size = UDim2.new(1, 0, 0, 35),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.15,
BorderSizePixel = 0,
}, parent)
corner(row, 10)
stroke(row, THEME.accent2, 0.85, 1)
new("TextLabel", {
Size = UDim2.new(1, -68, 1, 0),
Position = UDim2.new(0, 12, 0, 0),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
Text = tostring(text),
}, row)
​local track = new("Frame", {
Size = UDim2.new(0, 38, 0, 20),
Position = UDim2.new(1, -48, 0.5, -10),
BackgroundColor3 = THEME.dim,
BackgroundTransparency = 0.55,
BorderSizePixel = 0,
}, row)
corner(track, 10)
local knob = new("Frame", {
Size = UDim2.new(0, 16, 0, 16),
Position = UDim2.new(0, 2, 0, 2),
BackgroundColor3 = Color3.fromRGB(255, 255, 255),
BorderSizePixel = 0,
}, track)
corner(knob, 8)
​local on = default and true or false
local function paint()
track.BackgroundColor3 = on and THEME.accent or THEME.dim
track.BackgroundTransparency = on and 0.05 or 0.55
knob.Position = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
end
paint()
​local hit = new("TextButton", {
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
​local function addSlider(parent, text, minV, maxV, default, cb)
local row = new("Frame", {
Size = UDim2.new(1, 0, 0, 48),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.15,
BorderSizePixel = 0,
}, parent)
corner(row, 10)
stroke(row, THEME.accent2, 0.85, 1)
​new("TextLabel", {
Size = UDim2.new(1, -72, 0, 20),
Position = UDim2.new(0, 12, 0, 5),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
Text = tostring(text),
}, row)
​local valueLabel = new("TextLabel", {
Size = UDim2.new(0, 58, 0, 20),
Position = UDim2.new(1, -70, 0, 5),
BackgroundTransparency = 1,
Font = FONTB,
TextSize = 11.5,
TextColor3 = THEME.accent2,
TextXAlignment = Enum.TextXAlignment.Right,
Text = tostring(default),
}, row)
​local bar = new("Frame", {
Size = UDim2.new(1, -24, 0, 6),
Position = UDim2.new(0, 12, 1, -13),
BackgroundColor3 = Color3.fromRGB(30, 41, 59),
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
BackgroundColor3 = Color3.fromRGB(255, 255, 255),
BorderSizePixel = 0,
}, bar)
corner(knob, 6)
​local dragging = false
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
​local hit = new("TextButton", {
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
trackConn(UserInputService.InputChanged:Connect(function(input)
if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
apply(fromX(input.Position.X), true)
end
end))
trackConn(UserInputService.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = false
end
end))
return row
end
​local function addButton(parent, text, cb, height)
local btn = new("TextButton", {
Size = UDim2.new(1, 0, 0, height or 35),
BackgroundColor3 = THEME.card2,
BackgroundTransparency = 0.08,
BorderSizePixel = 0,
AutoButtonColor = true,
Font = FONTB,
TextSize = 11.5,
TextColor3 = THEME.text,
Text = tostring(text),
}, parent)
corner(btn, 10)
stroke(btn, THEME.accent2, 0.78, 1)
btn.MouseButton1Click:Connect(function()
local ok, err = safeCall(cb)
if not ok and err then notify("Lỗi: " .. tostring(err), false) end
end)
return btn
end
​local function addSelector(parent, labelText, options, getCurrentFn, onSelectFn)
local holder = new("Frame", {
Size = UDim2.new(1, 0, 0, 62),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.15,
BorderSizePixel = 0,
}, parent)
corner(holder, 10)
stroke(holder, THEME.accent2, 0.85, 1)
​new("TextLabel", {
Size = UDim2.new(1, -16, 0, 20),
Position = UDim2.new(0, 12, 0, 5),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
Text = tostring(labelText),
}, holder)
​local btns = {}
local count = #options
local gap = 6
local function refreshBtns()
local cur = getCurrentFn and getCurrentFn() or ""
for i, opt in ipairs(options) do
local b = btns[i]
local active = (opt == cur)
b.BackgroundColor3 = active and THEME.accent or THEME.card2
b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or THEME.dim
end
end
​for i, opt in ipairs(options) do
local b = new("TextButton", {
Size = UDim2.new(1 / count, -gap * ((count + 1) / count), 0, 26),
Position = UDim2.new((i - 1) / count, gap, 0, 29),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 10.5,
TextColor3 = THEME.dim,
Text = tostring(opt),
}, holder)
corner(b, 7)
btns[i] = b
b.MouseButton1Click:Connect(function()
if onSelectFn then onSelectFn(opt) end
refreshBtns()
end)
end
refreshBtns()
return holder, refreshBtns
end
​HUBF = HUBF or {}
​local Login = new("Frame", {
Name = "Login",
Size = UDim2.new(0, 380, 0, 325),
Position = UDim2.new(0.5, -190, 0.5, -162.5),
BackgroundColor3 = THEME.panel,
BackgroundTransparency = 0.05,
BorderSizePixel = 0,
ClipsDescendants = false,
}, Screen)
corner(Login, 16)
stroke(Login, THEME.accent, 0.35, 1.4)
gradient(Login, Color3.fromRGB(16, 24, 38), Color3.fromRGB(7, 11, 18), 90)
makeDraggable(Login, Login)
​new("TextLabel", {
Size = UDim2.new(1, 0, 0, 26),
Position = UDim2.new(0, 0, 0, 24),
BackgroundTransparency = 1,
Font = FONTB,
TextSize = 19,
TextColor3 = THEME.text,
Text = "ANTIGRAVITY HUB",
}, Login)
​new("TextLabel", {
Size = UDim2.new(1, 0, 0, 16),
Position = UDim2.new(0, 0, 0, 52),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11,
TextColor3 = THEME.accent2,
Text = "STABILITY / BOUNTY / FIX LAG EDITION  •  v" .. CFG.Version,
}, Login)
​local initialSavedKey = loadSavedKey()
if #initialSavedKey == 0 and type(getgenv and getgenv()._AG_AUTO_KEY) == "string" then
initialSavedKey = trimKey(getgenv()._AG_AUTO_KEY)
end
​local KeyBox = new("TextBox", {
Size = UDim2.new(1, -124, 0, 40),
Position = UDim2.new(0, 18, 0, 96),
BackgroundColor3 = THEME.bg,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 12.5,
TextColor3 = THEME.text,
PlaceholderText = "Nhập license key...",
PlaceholderColor3 = THEME.dim,
Text = initialSavedKey,
ClearTextOnFocus = false,
TextXAlignment = Enum.TextXAlignment.Left,
}, Login)
corner(KeyBox, 10)
stroke(KeyBox, THEME.accent, 0.5, 1)
pad(KeyBox, nil, 12, 8, 0, 0)
​local PasteKeyBtn = new("TextButton", {
Size = UDim2.new(0, 82, 0, 40),
Position = UDim2.new(1, -100, 0, 96),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 11,
TextColor3 = THEME.accent2,
Text = "PASTE KEY",
AutoButtonColor = true,
}, Login)
corner(PasteKeyBtn, 10)
stroke(PasteKeyBtn, THEME.accent2, 0.45, 1)
​local StatusLbl = new("TextLabel", {
Size = UDim2.new(1, -36, 0, 16),
Position = UDim2.new(0, 18, 0, 144),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 11,
TextColor3 = THEME.dim,
TextXAlignment = Enum.TextXAlignment.Left,
Text = "",
}, Login)
​local LoginBtn = new("TextButton", {
Size = UDim2.new(1, -36, 0, 38),
Position = UDim2.new(0, 18, 0, 168),
BackgroundColor3 = THEME.accent,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 12.5,
TextColor3 = Color3.fromRGB(255, 255, 255),
Text = "ĐĂNG NHẬP",
AutoButtonColor = false,
}, Login)
corner(LoginBtn, 10)
​local GetKeyBtn = new("TextButton", {
Size = UDim2.new(1, -36, 0, 34),
Position = UDim2.new(0, 18, 0, 216),
BackgroundColor3 = THEME.card,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.accent2,
Text = "LẤY KEY TẠI KEYCHEATER.SITE",
}, Login)
corner(GetKeyBtn, 10)
stroke(GetKeyBtn, THEME.accent, 0.55, 1)
​local loggingIn = false
local function setStatus(text, color)
StatusLbl.Text = tostring(text)
StatusLbl.TextColor3 = color or THEME.dim
end
​local function doLogin()
if loggingIn then return end
loggingIn = true
LoginBtn.Text = "ĐANG KIỂM TRA..."
setStatus("Đang xác thực key...", THEME.warn)
​SPAWN(function()
local ok, result = loginWithKey(KeyBox.Text)
loggingIn = false
LoginBtn.Text = "ĐĂNG NHẬP"
if ok then
saveKeyToFile(KeyBox.Text)
setupAutoExecute()
setStatus("Thành công (Đã lưu key)", THEME.ok)
notify("Đăng nhập thành công & đã lưu key", true)
WAIT(0.2)
Login.Visible = false
if HUBF.open then HUBF.open(result) end
else
setStatus(tostring(result), THEME.bad)
notify(tostring(result), false)
end
end)
end
​KeyBox.TextEditable = true
KeyBox.Active = true
KeyBox.Selectable = true
​local VKeyFrame = new("Frame", {
Name = "VirtualKeyboard",
Size = UDim2.new(0, 380, 0, 182),
Position = UDim2.new(0.5, -190, 0.5, 172),
BackgroundColor3 = THEME.panel,
BackgroundTransparency = 0.03,
BorderSizePixel = 0,
Visible = false,
ZIndex = 90,
}, Screen)
corner(VKeyFrame, 12)
stroke(VKeyFrame, THEME.accent2, 0.3, 1.2)
makeDraggable(VKeyFrame, VKeyFrame)
​local vkHeader = new("Frame", {
Size = UDim2.new(1, 0, 0, 26),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
ZIndex = 91,
}, VKeyFrame)
corner(vkHeader, 12)
new("TextLabel", {
Size = UDim2.new(1, -60, 1, 0),
Position = UDim2.new(0, 10, 0, 0),
BackgroundTransparency = 1,
Font = FONTB,
TextSize = 10.5,
TextColor3 = THEME.accent2,
TextXAlignment = Enum.TextXAlignment.Left,
Text = "BÀN PHÍM NHẬP KEY",
ZIndex = 92,
}, vkHeader)
​local vkClose = new("TextButton", {
Size = UDim2.new(0, 44, 0, 20),
Position = UDim2.new(1, -50, 0, 3),
BackgroundColor3 = THEME.bad,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 10,
TextColor3 = Color3.fromRGB(255, 255, 255),
Text = "ĐÓNG",
ZIndex = 92,
}, vkHeader)
corner(vkClose, 6)
vkClose.MouseButton1Click:Connect(function()
VKeyFrame.Visible = false
end)
​local vkRows = {
{ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-" },
{ "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "_" },
{ "A", "S", "D", "F", "G", "H", "J", "K", "L", "DEL" },
{ "Z", "X", "C", "V", "B", "N", "M", "PASTE", "CLR", "OK" },
}
​for rIdx, rowKeys in ipairs(vkRows) do
local yPos = 31 + (rIdx - 1) * 36
local count = #rowKeys
local gap = 3
local totalW = 364
local keyW = math.floor((totalW - gap * (count - 1)) / count)
for cIdx, kLabel in ipairs(rowKeys) do
local xPos = 8 + (cIdx - 1) * (keyW + gap)
local kb = new("TextButton", {
Size = UDim2.new(0, keyW, 0, 31),
Position = UDim2.new(0, xPos, 0, yPos),
BackgroundColor3 = (kLabel == "OK" and THEME.ok) or (kLabel == "PASTE" and THEME.accent) or (kLabel == "DEL" and THEME.warn) or (kLabel == "CLR" and THEME.bad) or THEME.card,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 10.5,
TextColor3 = Color3.fromRGB(255, 255, 255),
Text = kLabel,
ZIndex = 92,
}, VKeyFrame)
corner(kb, 6)
kb.MouseButton1Click:Connect(function()
if kLabel == "DEL" then
KeyBox.Text = string.sub(KeyBox.Text, 1, math.max(0, #KeyBox.Text - 1))
elseif kLabel == "CLR" then
KeyBox.Text = ""
elseif kLabel == "PASTE" then
local clip = readClipboardText()
if #clip > 0 then
KeyBox.Text = clip
setStatus("Đã dán key (" .. #clip .. " ký tự)", THEME.ok)
else
setStatus("Clipboard trống hoặc không đọc được", THEME.bad)
end
elseif kLabel == "OK" then
VKeyFrame.Visible = false
doLogin()
else
KeyBox.Text = KeyBox.Text .. kLabel
end
end)
end
end
​local function openKeyboardHelper()
safeCall(function() KeyBox:CaptureFocus() end)
VKeyFrame.Visible = true
end
​KeyBox.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
openKeyboardHelper()
end
end)
​PasteKeyBtn.MouseButton1Click:Connect(function()
local clip = readClipboardText()
if #clip > 0 then
KeyBox.Text = clip
saveKeyToFile(clip)
setStatus("Đã dán & lưu key (" .. #clip .. " ký tự)", THEME.ok)
notify("Đã dán key từ bộ nhớ tạm!", true)
else
openKeyboardHelper()
setStatus("Clipboard trống — hãy dùng bàn phím bên dưới", THEME.warn)
end
end)
​if #initialSavedKey > 0 then
setStatus("Đã tự động tải key đã lưu (" .. #initialSavedKey .. " ký tự)", THEME.ok)
end
​LoginBtn.MouseButton1Click:Connect(function()
VKeyFrame.Visible = false
doLogin()
end)
KeyBox.FocusLost:Connect(function(enter)
if enter then
VKeyFrame.Visible = false
doLogin()
end
end)
GetKeyBtn.MouseButton1Click:Connect(function()
safeCall(function()
if setclipboard then setclipboard(CFG.GetKey) end
end)
notify("Đã copy link: " .. CFG.GetKey, true)
end)
​local HubFrame, Content, TabBar, FloatOpenBtn, UiScaleObj
local Pages = {}
local TabButtons = {}
local HubReady = false
​local function setHubVisible(visible)
if not HubFrame then return end
HubFrame.Visible = visible
if FloatOpenBtn then
FloatOpenBtn.Visible = not visible
end
end
​local function espClear(key)
local e = EspStore[key]
if not e then return end
if e.hl then safeCall(function() e.hl:Destroy() end) end
if e.bb then safeCall(function() e.bb:Destroy() end) end
EspStore[key] = nil
end
​local function espEntry(key, part, color, text, height)
local e = EspStore[key]
if e and e.bb and e.bb.Parent and e.bb.Parent == part then
return e
end
if e then espClear(key) end
local bb = new("BillboardGui", {
Size = UDim2.new(0, 150, 0, 22),
StudsOffset = Vector3.new(0, height or 3, 0),
AlwaysOnTop = true,
MaxDistance = 800,
Parent = part,
})
local lbl = new("TextLabel", {
Size = UDim2.new(1, 0, 1, 0),
BackgroundTransparency = 1,
Font = FONTB,
TextSize = 11.5,
TextColor3 = color,
TextStrokeTransparency = 0.4,
Text = text,
}, bb)
e = { bb = bb, lbl = lbl }
EspStore[key] = e
return e
end
​local function espPlayerHighlight(plr, root)
local e = EspStore[plr]
if e and e.hl and e.hl.Parent then return e.hl end
local hl = new("Highlight", {
FillColor = THEME.accent,
FillTransparency = 0.84,
OutlineColor = THEME.accent2,
OutlineTransparency = 0.15,
Parent = root,
})
if EspStore[plr] then EspStore[plr].hl = hl end
return hl
end
​local function updateEsp()
EspStamp = EspStamp + 1
local stamp = EspStamp
local myHrp = getHRP()
​local function touch(key, part, color, text, height)
local e = espEntry(key, part, color, text, height)
if e then e.stamp = stamp end
return e
end
​if State.ESPPlayer then
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
if hrp and hum then
local lv = getPlayerLevel(plr)
local e = touch(plr, hrp, THEME.accent2, plr.Name, 3.5)
if e then
espPlayerHighlight(plr, plr.Character)
local dist = myHrp and math.floor((myHrp.Position - hrp.Position).Magnitude) or 0
e.lbl.Text = string.format("%s [Lv.%d] %d/%d %dm", plr.Name, lv,
math.floor(hum.Health), math.floor(hum.MaxHealth), dist)
end
end
end
end
end
​if State.ESPMob then
for _, m in ipairs(aliveMobs()) do
local hrp = m:FindFirstChild("HumanoidRootPart")
local hum = m:FindFirstChildOfClass("Humanoid")
if hrp and hum then
local e = touch(m, hrp, Color3.fromRGB(251, 113, 133), m.Name, 2.8)
if e then
local dist = myHrp and math.floor((myHrp.Position - hrp.Position).Magnitude) or 0
e.lbl.Text = string.format("%s %d/%d %dm", m.Name,
math.floor(hum.Health), math.floor(hum.MaxHealth), dist)
end
end
end
end
​for k, e in pairs(EspStore) do
if e.stamp ~= stamp then espClear(k) end
end
end
​local function GetDrawingESP(plr)
if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return nil end
if not DrawingESPStore[plr] then
local ok1, box = safeCall(Drawing.new, "Square")
local ok2, line = safeCall(Drawing.new, "Line")
local ok3, hp = safeCall(Drawing.new, "Square")
if ok1 and ok2 and ok3 and box and line and hp then
box.Thickness = 1
box.Filled = false
box.Visible = false
line.Thickness = 1
line.Visible = false
hp.Filled = true
hp.Visible = false
DrawingESPStore[plr] = { Box = box, Line = line, Health = hp }
end
end
return DrawingESPStore[plr]
end
​local function ClearDrawingESP(plr)
local esp = DrawingESPStore[plr]
if esp then
for _, obj in pairs(esp) do
safeCall(function() obj.Visible = false end)
end
end
end
​local function getCharacterScreenBounds(cam, hrp, head)
local topScreen, topOk = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.75, 0))
local botScreen, botOk = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.0, 0))
local rootScreen, rootOk = cam:WorldToViewportPoint(hrp.Position)
​if not rootOk or rootScreen.Z <= 0 then
return nil
end
​local topY = topOk and topScreen.Z > 0 and topScreen.Y or nil
local botY = botOk and botScreen.Z > 0 and botScreen.Y or nil
​if topY and botY and botY > topY then
local h = math.clamp(botY - topY, 12, 600)
local w = math.clamp(h * 0.52, 8, 320)
local cx = (topOk and topScreen.X or rootScreen.X)
return cx, topY, w, h
end
​local dist = math.max(1, rootScreen.Z)
local fovRad = math.rad(cam.FieldOfView)
local viewH = cam.ViewportSize.Y
local h = math.clamp((5.4 / (2 * dist * math.tan(fovRad * 0.5))) * viewH, 12, 600)
local w = math.clamp(h * 0.52, 8, 320)
local top = rootScreen.Y - h * 0.52
return rootScreen.X, top, w, h
end
​local function updateEspVisuals()
local cam = Workspace.CurrentCamera
if not cam then return end
local anyEspOn = State.EspLine or State.EspBox or State.EspHealth
​for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP then
local esp = GetDrawingESP(plr)
if esp then
if not anyEspOn then
ClearDrawingESP(plr)
else
local char = plr.Character
local p_hrp = char and char:FindFirstChild("HumanoidRootPart")
local p_hum = char and char:FindFirstChildOfClass("Humanoid")
local head = char and char:FindFirstChild("Head")
if p_hrp and p_hum and p_hum.Health > 0 and head then
local cx, topY, w, h = getCharacterScreenBounds(cam, p_hrp, head)
if cx then
local boxX = cx - w * 0.5
esp.Box.Visible = State.EspBox
esp.Box.Size = Vector2.new(w, h)
esp.Box.Position = Vector2.new(boxX, topY)
esp.Box.Color = Color3.fromRGB(248, 250, 252)
esp.Box.Thickness = 1
esp.Box.Filled = false
​esp.Line.Visible = State.EspLine
esp.Line.From = Vector2.new(cam.ViewportSize.X * 0.5, 0)
esp.Line.To = Vector2.new(cx, topY)
esp.Line.Color = Color3.fromRGB(94, 234, 212)
esp.Line.Thickness = 1
​local hpRatio = math.clamp(p_hum.Health / math.max(1, p_hum.MaxHealth), 0, 1)
local barH = math.max(1, h * hpRatio)
esp.Health.Visible = State.EspHealth
esp.Health.Size = Vector2.new(2, barH)
esp.Health.Position = Vector2.new(boxX - 5, topY + (h - barH))
esp.Health.Color = Color3.fromRGB(34, 197, 94)
esp.Health.Filled = true
else
ClearDrawingESP(plr)
end
else
ClearDrawingESP(plr)
end
end
end
end
end
end
​local function updateFovCircle()
if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return end
if not fovCircle then
local ok, c = safeCall(Drawing.new, "Circle")
if ok and c then
c.NumSides = 48
c.Thickness = 1.5
c.Color = Color3.fromRGB(34, 197, 94)
c.Transparency = 1
c.Filled = false
fovCircle = c
end
end
if not fovCircle then return end
local cam = Workspace.CurrentCamera
local show = (State.ShowFov or State.AimbotEnabled or State.SilentAim) and (State.AimFov > 0) and (cam ~= nil)
fovCircle.Visible = show
if show then
fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
fovCircle.Radius = State.AimFov
end
end
​local function applyAimbotStep()
if not State.AimbotEnabled then return end
if State.AimbotMode == "Touch" and not touchActive then return end
local cam = Workspace.CurrentCamera
if not cam then return end
local targetPart = getBestScreenTarget(State.AimFov)
if not targetPart then return end
​local currentCF = cam.CFrame
local goalCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
local alpha = math.clamp(1 / math.max(1, State.AimSmooth), 0.04, 1)
cam.CFrame = currentCF:Lerp(goalCF, alpha)
end
​local function applySilentAimStep()
if not State.SilentAim then return end
local cam = Workspace.CurrentCamera
local hrp = getHRP()
if not cam or not hrp then return end
local targetPart = getBestScreenTarget(State.AimFov)
if not targetPart then return end
​safeCall(function()
local lookDir = (targetPart.Position - hrp.Position).Unit
local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
if flatLook.Magnitude > 0.001 then
hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook.Unit)
end
end)
end
​local function stopFly()
if flyBV then safeCall(function() flyBV:Destroy() end); flyBV = nil end
if flyBG then safeCall(function() flyBG:Destroy() end); flyBG = nil end
local hum = getHum()
if hum then safeCall(function() hum.PlatformStand = false end) end
end
​local function startFly()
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
​local function updateFly()
if not State.Fly then return end
local hrp = getHRP()
local hum = getHum()
local cam = Workspace.CurrentCamera
if not hrp or not hum or not cam or not flyBV or not flyBG then
if hrp and hum and State.Fly then startFly() end
return
end
​local moveDir = hum.MoveDirection
local vel = Vector3.new(moveDir.X * State.FlySpeed, 0, moveDir.Z * State.FlySpeed)
​if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
vel = vel + Vector3.new(0, State.FlySpeed, 0)
elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
vel = vel - Vector3.new(0, State.FlySpeed, 0)
elseif moveDir.Magnitude > 0.05 then
local lookY = cam.CFrame.LookVector.Y
vel = vel + Vector3.new(0, lookY * State.FlySpeed * 0.45, 0)
end
​local nextPos = hrp.Position + vel * 0.03
if isWaterHazardPos(nextPos) and vel.Y <= 0 then
vel = Vector3.new(vel.X, math.max(18, State.FlySpeed * 0.5), vel.Z)
end
​flyBV.Velocity = vel
if moveDir.Magnitude > 0.05 then
flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(moveDir.X, 0, moveDir.Z).Unit)
else
local camLook = cam.CFrame.LookVector
flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(camLook.X, 0, camLook.Z).Unit)
end
end
​local originalHitboxSizes = {}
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
​local function updateHitboxBuff()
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
​local function applySpeed(v)
local hum = getHum()
if hum then hum.WalkSpeed = v end
end
​local function applyJump(v)
local hum = getHum()
if hum then
safeCall(function() hum.UseJumpPower = true end)
hum.JumpPower = v
end
end
​local function applyUiScale(pct)
State.UiScale = math.clamp(pct, 65, 130)
if UiScaleObj then
UiScaleObj.Scale = State.UiScale / 100
end
end
​local fixLagConn = nil
local function stripVisualEffect(obj)
if not obj or not obj.Parent then return end
safeCall(function()
if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
obj.Enabled = false
elseif obj:IsA("Explosion") then
obj.Visible = false
elseif obj:IsA("Decal") or obj:IsA("Texture") then
obj.Transparency = 1
elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
obj.Enabled = false
elseif obj:IsA("BasePart") then
obj.CastShadow = false
if obj.Material == Enum.Material.Neon or obj.Material == Enum.Material.ForceField or obj.Material == Enum.Material.Glass then
obj.Material = Enum.Material.SmoothPlastic
end
obj.Reflectance = 0
elseif obj:IsA("MeshPart") then
obj.CastShadow = false
obj.TextureID = ""
obj.Material = Enum.Material.SmoothPlastic
elseif obj:IsA("SpecialMesh") then
obj.TextureId = ""
elseif obj:IsA("PostEffect") or obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
or obj:IsA("ColorCorrectionEffect") or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect") then
obj.Enabled = false
elseif obj:IsA("Atmosphere") or obj:IsA("Clouds") then
obj:Destroy()
end
end)
end
​local function applyFixLag(enable)
State.FixLag = enable and true or false
if not State.FixLag then
if fixLagConn then
safeCall(function() fixLagConn:Disconnect() end)
fixLagConn = nil
end
notify("Đã tắt Fix Lag game", false)
return
end
​safeCall(function()
settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.DistanceMm
end)
safeCall(function()
Lighting.GlobalShadows = false
Lighting.FogEnd = 9e9
Lighting.Brightness = 1
Lighting.Technology = Enum.Technology.Compatibility
for _, v in ipairs(Lighting:GetChildren()) do
stripVisualEffect(v)
end
end)
safeCall(function()
local terrain = Workspace:FindFirstChildOfClass("Terrain")
if terrain then
terrain.WaterWaveSize = 0
terrain.WaterWaveSpeed = 0
terrain.WaterReflectance = 0
terrain.WaterTransparency = 0
terrain.Decoration = false
end
end)
​SPAWN(function()
local descendants = Workspace:GetDescendants()
for i = 1, #descendants do
if not State.FixLag then break end
stripVisualEffect(descendants[i])
if i % 400 == 0 then WAIT() end
end
end)
​if not fixLagConn then
fixLagConn = trackConn(Workspace.DescendantAdded:Connect(function(inst)
if State.FixLag then
stripVisualEffect(inst)
end
end))
end
notify("Fix Lag ON: Đã giảm tải cả game & xoá hiệu ứng!", true)
end
​local function getBountyTargets()
local list = {}
local myHrp = getHRP()
if not myHrp then return list end
​local pinnedName = string.lower(tostring(State.BountyTargetName or "")):gsub("^%s+", ""):gsub("%s+$", "")
local minLv = tonumber(State.BountyMinLevel) or 20
​for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
if hrp and hum and hum.Health > 0 then
local lv = getPlayerLevel(plr)
local nameMatch = (pinnedName == "") or string.find(string.lower(plr.Name), pinnedName, 1, true)
or string.find(string.lower(tostring(plr.DisplayName or "")), pinnedName, 1, true)
local levelOk = (pinnedName ~= "") or (lv >= minLv)
if nameMatch and levelOk then
local d = (hrp.Position - myHrp.Position).Magnitude
list[#list + 1] = { plr = plr, char = plr.Character, hrp = hrp, hum = hum, lv = lv, dist = d }
end
end
end
end
table.sort(list, function(a, b) return a.dist < b.dist end)
return list
end
​local function setBountyTeam(teamName)
safeCall(function()
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local comm = remotes and remotes:FindFirstChild("CommF_")
if comm then comm:InvokeServer("SetTeam", teamName) end
end)
end
​local bountyLoopRunning = false
local function bountyStep()
if not State.AutoBounty then return end
local myHrp = getHRP()
local myHum = getHum()
if not myHrp or not myHum then return end
​if State.BountySafeHealth > 0 and myHum.Health < State.BountySafeHealth then
stopFlightTween()
return
end
​local targets = getBountyTargets()
if #targets == 0 then return end
​local best = nil
local pinnedName = tostring(State.BountyTargetName or ""):gsub("%s+", "")
if pinnedName ~= "" then
best = targets[1]
else
for _, t in ipairs(targets) do
if t.dist <= State.BountyRange then
best = t
break
end
end
if not best then
best = targets[1]
if not best or best.dist > State.BountyRange * 4 then return end
end
end
​if State.BountyTeleport then
local goalCF = best.hrp.CFrame * CFrame.new(0, 6.5, 3)
flyToCFrame(goalCF, State.TweenSpeed)
end
​if best.dist <= 45 then
equipWeapon(State.BountyWeapon)
executeHyperAttack({ best.char })
end
end
​local function startBountyLoop()
if not State.AutoBounty or bountyLoopRunning then return end
bountyLoopRunning = true
SPAWN(function()
while State.AutoBounty do
safeCall(bountyStep)
WAIT(math.max(0.03, State.BountyAttackDelay))
end
bountyLoopRunning = false
stopFlightTween()
end)
end
​local _floaterIndex = 0
local FLOATER_PALETTE = {
{ bg = Color3.fromRGB(16, 185, 129), stroke = Color3.fromRGB(167, 243, 208), text = Color3.fromRGB(7, 16, 12) },
{ bg = Color3.fromRGB(14, 165, 233), stroke = Color3.fromRGB(186, 230, 253), text = Color3.fromRGB(255, 255, 255) },
{ bg = Color3.fromRGB(245, 158, 11), stroke = Color3.fromRGB(254, 243, 199), text = Color3.fromRGB(24, 15, 2) },
{ bg = Color3.fromRGB(168, 85, 247), stroke = Color3.fromRGB(233, 213, 255), text = Color3.fromRGB(255, 255, 255) },
}
​local function createFloater(key, label, getStateFn, setStateFn)
if FloaterButtons[key] then return FloaterButtons[key] end
_floaterIndex = _floaterIndex + 1
local idx = _floaterIndex
local startY = 135 + (idx - 1) * 58
​local btn = new("TextButton", {
Name = "Floater_" .. key,
Size = UDim2.new(0, 50, 0, 50),
Position = UDim2.new(1, -74, 0, startY),
BackgroundColor3 = THEME.card2,
BackgroundTransparency = 0.05,
BorderSizePixel = 0,
AutoButtonColor = false,
Font = FONTB,
TextSize = 9.5,
TextColor3 = THEME.text,
TextWrapped = true,
Text = label .. "\nOFF",
Visible = false,
ZIndex = 66,
}, Screen)
corner(btn, 25)
local st = stroke(btn, THEME.accent2, 0.25, 2)
​local colorStep = idx
local function refreshVisual()
local active = false
local ok, val = safeCall(getStateFn)
if ok and val then active = true end
btn.Text = label .. (active and "\nON" or "\nOFF")
if active then
local pal = FLOATER_PALETTE[((colorStep - 1) % #FLOATER_PALETTE) + 1]
btn.BackgroundColor3 = pal.bg
btn.TextColor3 = pal.text
st.Color = pal.stroke
else
btn.BackgroundColor3 = THEME.card2
btn.TextColor3 = THEME.dim
st.Color = THEME.accent2
end
end
​makeDraggableTapSafe(btn, btn, function()
local ok, cur = safeCall(getStateFn)
local nextVal = not (ok and cur)
if nextVal then colorStep = colorStep + 1 end
safeCall(setStateFn, nextVal)
refreshVisual()
end)
​FloaterButtons[key] = { button = btn, refresh = refreshVisual, label = label }
return FloaterButtons[key]
end
​local function toggleFloaterVisible(key, show)
local f = FloaterButtons[key]
if not f then return end
f.button.Visible = show and true or false
f.refresh()
end
​SPAWN(function()
while WAIT(0.4) do
for _, f in pairs(FloaterButtons) do
if f.button and f.button.Visible then
safeCall(f.refresh)
end
end
end
end)
​local function buildHub(info)
FloatOpenBtn = new("TextButton", {
Name = "FloatOpen",
Size = UDim2.new(0, 54, 0, 54),
Position = UDim2.new(0, 18, 0.5, -27),
BackgroundColor3 = THEME.accent,
BorderSizePixel = 0,
AutoButtonColor = false,
Font = FONTB,
TextSize = 11.5,
TextColor3 = Color3.fromRGB(255, 255, 255),
Text = "HUB",
Visible = false,
ZIndex = 60,
}, Screen)
corner(FloatOpenBtn, 27)
stroke(FloatOpenBtn, THEME.accent2, 0.2, 2)
makeDraggableTapSafe(FloatOpenBtn, FloatOpenBtn, function()
setHubVisible(true)
end)
​HubFrame = new("Frame", {
Name = "Main",
Size = UDim2.new(0, 560, 0, 385),
Position = UDim2.new(0.5, -280, 0.5, -192.5),
BackgroundColor3 = THEME.bg,
BackgroundTransparency = 0.05,
BorderSizePixel = 0,
ClipsDescendants = true,
Visible = true,
}, Screen)
corner(HubFrame, 16)
stroke(HubFrame, THEME.accent, 0.35, 1.4)
​UiScaleObj = new("UIScale", {
Scale = State.UiScale / 100,
}, HubFrame)
​local Header = new("Frame", {
Size = UDim2.new(1, 0, 0, 44),
BackgroundColor3 = THEME.panel,
BackgroundTransparency = 0.12,
BorderSizePixel = 0,
}, HubFrame)
​local dot = new("Frame", {
Size = UDim2.new(0, 8, 0, 8),
Position = UDim2.new(0, 15, 0.5, -4),
BackgroundColor3 = THEME.ok,
BorderSizePixel = 0,
}, Header)
corner(dot, 4)
​new("TextLabel", {
Size = UDim2.new(0, 260, 1, 0),
Position = UDim2.new(0, 30, 0, 0),
BackgroundTransparency = 1,
Font = FONTB,
TextSize = 13.5,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
Text = "ANTIGRAVITY HUB  •  SEA " .. tostring(detectCurrentSea()),
}, Header)
​local MinBtn = new("TextButton", {
Size = UDim2.new(0, 28, 0, 26),
Position = UDim2.new(1, -38, 0.5, -13),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
Font = FONTB,
TextSize = 14,
TextColor3 = THEME.text,
Text = "—",
}, Header)
corner(MinBtn, 8)
makeDraggable(HubFrame, Header)
​local Side = new("Frame", {
Size = UDim2.new(0, 142, 1, -54),
Position = UDim2.new(0, 8, 0, 48),
BackgroundColor3 = THEME.panel,
BackgroundTransparency = 0.25,
BorderSizePixel = 0,
}, HubFrame)
corner(Side, 12)
stroke(Side, THEME.accent, 0.75, 1)
​TabBar = new("ScrollingFrame", {
Size = UDim2.new(1, -10, 1, -34),
Position = UDim2.new(0, 5, 0, 6),
BackgroundTransparency = 1,
BorderSizePixel = 0,
CanvasSize = UDim2.new(0, 0, 0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollBarThickness = 2,
ScrollBarImageColor3 = THEME.accent,
}, Side)
new("UIListLayout", {
Padding = UDim.new(0, 4),
SortOrder = Enum.SortOrder.LayoutOrder,
}, TabBar)
​new("TextLabel", {
Size = UDim2.new(1, -10, 0, 20),
Position = UDim2.new(0, 5, 1, -24),
BackgroundTransparency = 1,
Font = FONTM,
TextSize = 10,
TextColor3 = THEME.dim,
TextXAlignment = Enum.TextXAlignment.Left,
Text = "EXP: " .. tostring(info and info.exp or "—"),
TextTruncate = Enum.TextTruncate.AtEnd,
}, Side)
​Content = new("ScrollingFrame", {
Size = UDim2.new(1, -162, 1, -54),
Position = UDim2.new(0, 156, 0, 48),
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
​local function makePage(key)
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
​local function addTab(key, label)
local btn = new("TextButton", {
Size = UDim2.new(1, 0, 0, 33),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.5,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.dim,
TextXAlignment = Enum.TextXAlignment.Left,
Text = "   " .. label,
AutoButtonColor = false,
}, TabBar)
corner(btn, 9)
local marker = new("Frame", {
Size = UDim2.new(0, 3, 0, 15),
Position = UDim2.new(0, 4, 0.5, -7.5),
BackgroundColor3 = THEME.accent2,
BackgroundTransparency = 1,
BorderSizePixel = 0,
}, btn)
TabButtons[key] = { btn = btn, marker = marker }
btn.MouseButton1Click:Connect(function()
HUBF.switchTab(key)
end)
end
​local farmPage = makePage("farm")
sectionLabel(farmPage, "Farm & Đánh Nhanh")
addToggle(farmPage, "Auto Farm Level (Nhận NV + Bay + Gom)", State.Farm, function(on)
State.Farm = on
if not on then stopFlightTween() end
end)
addToggle(farmPage, "Hút quái (Bring Mob)", State.BringMob, function(on) State.BringMob = on end)
addToggle(farmPage, "Auto Attack (Tự cầm & đánh nhanh)", State.AutoAttack, function(on) State.AutoAttack = on end)
addToggle(farmPage, "Fast Attack (Spam đánh thường siêu nhanh)", State.FastAttack, function(on) State.FastAttack = on end)
addToggle(farmPage, "1 Hit Kill (Dồn sát thương hạ nhanh)", State.OneHitKill, function(on)
State.OneHitKill = on
notify(on and "Đã bật 1 Hit Kill" or "Đã tắt 1 Hit Kill", on)
end)
addSelector(farmPage, "Vũ khí đánh", { "Melee", "Sword", "Blox Fruit" },
function() return State.SelectedWeapon end,
function(opt) State.SelectedWeapon = opt; notify("Vũ khí: " .. opt, true) end)
addSlider(farmPage, "Tốc độ bay (Tween)", 100, 450, State.TweenSpeed, function(v) State.TweenSpeed = v end)
addSlider(farmPage, "Độ cao bay trên quái", 6, 30, State.FarmHeight, function(v) State.FarmHeight = v end)
​local bountyPage = makePage("bounty")
sectionLabel(bountyPage, "Auto Bounty & Ghim Địch")
addToggle(bountyPage, "Bật Auto Bounty", State.AutoBounty, function(on)
State.AutoBounty = on
if on then startBountyLoop() else stopFlightTween() end
end)
addSelector(bountyPage, "Vũ khí săn Bounty", { "Melee", "Sword", "Blox Fruit" },
function() return State.BountyWeapon end,
function(opt) State.BountyWeapon = opt; notify("Vũ khí Bounty: " .. opt, true) end)
addSlider(bountyPage, "Bỏ qua địch dưới Lv (Mặc định 20)", 1, 100, State.BountyMinLevel, function(v)
State.BountyMinLevel = v
end)
​local pinBox = new("TextBox", {
Size = UDim2.new(1, 0, 0, 34),
BackgroundColor3 = THEME.card,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 11.5,
TextColor3 = THEME.text,
PlaceholderText = "Ghim tên đối tượng (để trống = tự tìm)...",
PlaceholderColor3 = THEME.dim,
Text = "",
ClearTextOnFocus = false,
TextXAlignment = Enum.TextXAlignment.Left,
}, bountyPage)
corner(pinBox, 9)
stroke(pinBox, THEME.accent2, 0.75, 1)
pad(pinBox, nil, 10, 10, 0, 0)
pinBox.FocusLost:Connect(function()
State.BountyTargetName = tostring(pinBox.Text or "")
if State.BountyTargetName ~= "" then
notify("Đã ghim đối tượng: " .. State.BountyTargetName, true)
else
notify("Đã bỏ ghim đối tượng (tự động)", true)
end
end)
​local playerListFrame = new("ScrollingFrame", {
Size = UDim2.new(1, 0, 0, 105),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.2,
BorderSizePixel = 0,
CanvasSize = UDim2.new(0, 0, 0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollBarThickness = 2,
ScrollBarImageColor3 = THEME.accent2,
}, bountyPage)
corner(playerListFrame, 9)
stroke(playerListFrame, THEME.accent2, 0.8, 1)
pad(playerListFrame, 4)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, playerListFrame)
​local function refreshPlayersList()
for _, c in ipairs(playerListFrame:GetChildren()) do
if c:IsA("TextButton") then c:Destroy() end
end
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP then
local lv = getPlayerLevel(plr)
local b = new("TextButton", {
Size = UDim2.new(1, 0, 0, 25),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 11,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
Text = string.format("  %s  [Lv.%d] — Bấm ghim & Bay tới", plr.Name, lv),
}, playerListFrame)
corner(b, 7)
b.MouseButton1Click:Connect(function()
State.BountyTargetName = plr.Name
pinBox.Text = plr.Name
if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
flyToCFrame(plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 6, 3), State.TweenSpeed)
end
notify("Đã ghim & đang bay tới " .. plr.Name, true)
end)
end
end
end
refreshPlayersList()
addButton(bountyPage, "Làm mới danh sách người chơi", refreshPlayersList)
addSelector(bountyPage, "Chọn phe", { "Pirates", "Marines" },
function() return State.BountyTeam end,
function(opt) State.BountyTeam = opt; setBountyTeam(opt); notify("Phe: " .. opt, true) end)
​local combatPage = makePage("combat")
sectionLabel(combatPage, "Aimbot & Silent Aim")
addToggle(combatPage, "Bật Aimbot", State.AimbotEnabled, function(on)
State.AimbotEnabled = on
updateFovCircle()
end)
addSelector(combatPage, "Chế độ Aimbot", { "Auto", "Touch" },
function() return State.AimbotMode end,
function(opt)
State.AimbotMode = opt
notify("Chế độ Aimbot: " .. (opt == "Auto" and "Tự động" or "Giữ/Chạm màn hình"), true)
end)
addToggle(combatPage, "Silent Aim", State.SilentAim, function(on)
State.SilentAim = on
updateFovCircle()
end)
addToggle(combatPage, "Hiện vòng FOV", State.ShowFov, function(on)
State.ShowFov = on
updateFovCircle()
end)
addSlider(combatPage, "Aim FOV", 10, 700, State.AimFov, function(v)
State.AimFov = v
updateFovCircle()
end)
addSlider(combatPage, "Aim Smooth", 1, 45, State.AimSmooth, function(v) State.AimSmooth = v end)
addToggle(combatPage, "Buff Hitbox", State.HitboxBuff, function(on)
State.HitboxBuff = on
updateHitboxBuff()
end)
addSlider(combatPage, "Kích thước Hitbox", 2, 400, State.HitboxSize, function(v)
State.HitboxSize = v
updateHitboxBuff()
end)
​sectionLabel(combatPage, "ESP")
addToggle(combatPage, "ESP Box", State.EspBox, function(on) State.EspBox = on; updateEspVisuals() end)
addToggle(combatPage, "ESP Line", State.EspLine, function(on) State.EspLine = on; updateEspVisuals() end)
addToggle(combatPage, "ESP Thanh máu (HP)", State.EspHealth, function(on) State.EspHealth = on; updateEspVisuals() end)
addToggle(combatPage, "ESP Người chơi (Tên + Lv + HP)", State.ESPPlayer, function(on) State.ESPPlayer = on end)
addToggle(combatPage, "ESP Quái", State.ESPMob, function(on) State.ESPMob = on end)
​local tpPage = makePage("teleport")
sectionLabel(tpPage, "Di chuyển & Tránh Nước")
addToggle(tpPage, "Bay tự do (Fly)", State.Fly, function(on)
State.Fly = on
if on then startFly() else stopFly() end
end)
addSlider(tpPage, "Tốc độ Fly", 15, 250, State.FlySpeed, function(v) State.FlySpeed = v end)
addToggle(tpPage, "Tránh bay xuống nước (Trừ tộc Cá)", State.WaterAvoid, function(on)
State.WaterAvoid = on
notify(on and "Bật tránh nước nguy hiểm" or "Tắt tránh nước", true)
end)
addToggle(tpPage, "Xuyên vật thể (Noclip)", State.Noclip, function(on) State.Noclip = on end)
addToggle(tpPage, "Nhảy vô hạn (Infinite Jump)", State.InfJump, function(on) State.InfJump = on end)
​sectionLabel(tpPage, "Chuyển Sea 1 - 2 - 3")
addButton(tpPage, "Chuyển tới SEA 1", function() teleportToSea(1) end)
addButton(tpPage, "Chuyển tới SEA 2", function() teleportToSea(2) end)
addButton(tpPage, "Chuyển tới SEA 3", function() teleportToSea(3) end)
​sectionLabel(tpPage, "Bay tới Đảo (Chọn & Bay)")
local islandScroll = new("ScrollingFrame", {
Size = UDim2.new(1, 0, 0, 125),
BackgroundColor3 = THEME.card,
BackgroundTransparency = 0.2,
BorderSizePixel = 0,
CanvasSize = UDim2.new(0, 0, 0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollBarThickness = 2,
ScrollBarImageColor3 = THEME.accent2,
}, tpPage)
corner(islandScroll, 9)
stroke(islandScroll, THEME.accent2, 0.8, 1)
pad(islandScroll, 4)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, islandScroll)
​local selectedIsland = nil
for _, isl in ipairs(ISLANDS_DATA) do
local b = new("TextButton", {
Size = UDim2.new(1, 0, 0, 25),
BackgroundColor3 = THEME.card2,
BorderSizePixel = 0,
Font = FONTM,
TextSize = 11,
TextColor3 = THEME.text,
TextXAlignment = Enum.TextXAlignment.Left,
Text = string.format("  [Sea %d] %s", isl.sea, isl.name),
}, islandScroll)
corner(b, 7)
b.MouseButton1Click:Connect(function()
selectedIsland = isl
local curSea = detectCurrentSea()
if isl.sea ~= curSea then
notify("Đảo này ở Sea " .. isl.sea .. " — đang chuyển Sea...", false)
teleportToSea(isl.sea)
else
flyToCFrame(CFrame.new(isl.pos + Vector3.new(0, 8, 0)), State.TweenSpeed)
notify("Đang bay tới " .. isl.name, true)
end
end)
end
addButton(tpPage, "Bay tới đảo đã chọn", function()
if not selectedIsland then
notify("Hãy chọn một đảo ở danh sách trên trước", false)
return
end
local curSea = detectCurrentSea()
if selectedIsland.sea ~= curSea then
teleportToSea(selectedIsland.sea)
else
flyToCFrame(CFrame.new(selectedIsland.pos + Vector3.new(0, 8, 0)), State.TweenSpeed)
notify("Đang bay tới " .. selectedIsland.name, true)
end
end)
​local sysPage = makePage("system")
sectionLabel(sysPage, "Fix Lag Cả Game & Tự Chạy Lại")
addToggle(sysPage, "Fix Lag Toàn Game (Xoá hiệu ứng + Giảm tải)", State.FixLag, function(on)
applyFixLag(on)
end)
addButton(sysPage, "Dọn RAM Ngay (GC)", function()
safeCall(function() collectgarbage("collect") end)
notify("Đã dọn bộ nhớ RAM!", true)
end)
addToggle(sysPage, "Auto chạy lại script khi đổi server / vào lại", State.AutoExecScript, function(on)
State.AutoExecScript = on
autoExecQueued = false
if on then setupAutoExecute() end
notify(on and "Đã bật Auto Re-Execute" or "Đã tắt Auto Re-Execute", true)
end)
addToggle(sysPage, "Anti AFK", State.AntiAfk, function(on) State.AntiAfk = on end)
addToggle(sysPage, "Auto Rejoin khi chết", State.AutoRejoin, function(on) State.AutoRejoin = on end)
addSlider(sysPage, "Scale giao diện (%)", 65, 125, State.UiScale, function(v) applyUiScale(v) end)
​sectionLabel(sysPage, "Floater Nút Tròn Kéo Thả")
addToggle(sysPage, "Floater Auto Farm", false, function(on) toggleFloaterVisible("farm", on) end)
addToggle(sysPage, "Floater Đánh Nhanh", false, function(on) toggleFloaterVisible("attack", on) end)
addToggle(sysPage, "Floater Auto Bounty", false, function(on) toggleFloaterVisible("bounty", on) end)
addToggle(sysPage, "Floater Aimbot", false, function(on) toggleFloaterVisible("aim", on) end)
​addTab("farm", "FARM & ĐÁNH")
addTab("bounty", "BOUNTY")
addTab("combat", "AIM & ESP")
addTab("teleport", "BAY & SEA")
addTab("system", "FIX LAG")
​createFloater("farm", "FARM", function() return State.Farm end, function(on)
State.Farm = on
if not on then stopFlightTween() end
end)
createFloater("attack", "ĐÁNH", function() return State.FastAttack or State.AutoAttack end, function(on)
State.FastAttack = on
State.AutoAttack = on
end)
createFloater("bounty", "BOUNTY", function() return State.AutoBounty end, function(on)
State.AutoBounty = on
if on then startBountyLoop() else stopFlightTween() end
end)
createFloater("aim", "AIM", function() return State.AimbotEnabled end, function(on)
State.AimbotEnabled = on
updateFovCircle()
end)
​HUBF.switchTab("farm")
​MinBtn.MouseButton1Click:Connect(function()
setHubVisible(false)
notify("Đã thu nhỏ — bấm nút HUB để mở lại", true)
end)
​HubReady = true
setupAutoExecute()
notify("Antigravity Hub sẵn sàng", true)
end
​function HUBF.switchTab(key)
if not Pages[key] then return end
for k, page in pairs(Pages) do
page.Visible = (k == key)
end
for k, data in pairs(TabButtons) do
local active = (k == key)
data.btn.BackgroundTransparency = active and 0.05 or 0.5
data.btn.TextColor3 = active and THEME.text or THEME.dim
data.marker.BackgroundTransparency = active and 0 or 1
end
end
​function HUBF.open(info)
if HubReady and HubFrame then
setHubVisible(true)
return
end
local ok, err = safeCall(buildHub, info)
if not ok then
notify("Lỗi dựng giao diện: " .. tostring(err), false)
end
end
​trackConn(UserInputService.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
touchActive = true
end
end))
​trackConn(UserInputService.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
touchActive = false
end
end))
​trackConn(Players.PlayerRemoving:Connect(function(plr)
local esp = DrawingESPStore[plr]
if esp then
for _, obj in pairs(esp) do safeCall(function() obj:Remove() end) end
DrawingESPStore[plr] = nil
end
end))
​-- Chạy 1 vòng render chính duy nhất để tránh tích tụ nhiều callback nặng khi bay 2-3 phút
local _frameTick = 0
trackConn(RunService.RenderStepped:Connect(function()
_frameTick = _frameTick + 1
if State.Fly then safeCall(updateFly) end
if State.AimbotEnabled then safeCall(applyAimbotStep) end
if State.SilentAim then safeCall(applySilentAimStep) end
if _frameTick % 3 == 0 then
if State.ShowFov or State.AimbotEnabled or State.SilentAim or fovCircle then
safeCall(updateFovCircle)
end
if State.EspLine or State.EspBox or State.EspHealth then
safeCall(updateEspVisuals)
end
end
end))
​-- Noclip chỉ chỉnh CanCollide khi có bật tính năng di chuyển/bay
local _noclipTick = 0
trackConn(RunService.Stepped:Connect(function()
_noclipTick = _noclipTick + 1
if _noclipTick % 3 ~= 0 then return end
local needNoclip = State.Noclip or State.Farm or State.AutoBounty or State.Fly
if not needNoclip then return end
local c = LP.Character
if not c then return end
safeCall(function()
for _, part in ipairs(c:GetDescendants()) do
if part:IsA("BasePart") and part.CanCollide then
part.CanCollide = false
end
end
end)
end))
​trackConn(UserInputService.JumpRequest:Connect(function()
if not State.InfJump then return end
local hum = getHum()
if hum then safeCall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
end))
​-- Auto Farm Level (tăng interval lên 0.22s để ổn định khi bay liên tục nhiều phút)
SPAWN(function()
while WAIT(0.22) do
if State.Farm then
safeCall(function()
local p = getHRP()
if not p then return end
local q = getQuestForLevel()
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local comm = remotes and remotes:FindFirstChild("CommF_")
if comm and q then
local active, matches = hasActiveQuest(q.mob)
if active and not matches then
comm:InvokeServer("AbandonQuest")
WAIT(0.25)
active = false
end
if not active then
if (p.Position - q.npcPos).Magnitude > 12 then
flyToCFrame(CFrame.new(q.npcPos + Vector3.new(0, 3, 0)), State.TweenSpeed)
return
else
stopFlightTween()
p.AssemblyLinearVelocity = Vector3.zero
comm:InvokeServer("StartQuest", q.quest, q.id)
WAIT(0.25)
return
end
end
end
​local targetList = {}
for _, m in ipairs(aliveMobs()) do
if (not q) or string.find(string.lower(m.Name), string.lower(q.mob), 1, true) then
targetList[#targetList + 1] = m
end
end
if #targetList == 0 and not comm then targetList = aliveMobs() end
​if #targetList > 0 then
local mob = nearestFrom(targetList, p.Position)
local mr = mob and mob:FindFirstChild("HumanoidRootPart")
if mr then
local hoverCF = CFrame.new(mr.Position + Vector3.new(0, State.FarmHeight, 0))
flyToCFrame(hoverCF, State.TweenSpeed)
equipWeapon(State.SelectedWeapon)
bringMobsAround(mr.Position, q and q.mob or nil)
if (p.Position - mr.Position).Magnitude <= (State.FarmHeight + 28) then
executeHyperAttack(targetList)
end
end
elseif q and q.mobPos then
flyToCFrame(CFrame.new(q.mobPos + Vector3.new(0, State.FarmHeight, 0)), State.TweenSpeed)
end
end)
end
end
end)
​-- Spam đánh bình thường / Auto Attack ổn định
SPAWN(function()
while WAIT(math.max(0.035, AttackDelay)) do
if State.AutoAttack or State.FastAttack or State.OneHitKill then
safeCall(function()
if State.AutoAttack then equipWeapon(State.SelectedWeapon) end
executeHyperAttack(nil)
end)
end
end
end)
​SPAWN(function()
while WAIT(0.85) do
if State.ESPPlayer or State.ESPMob then
safeCall(updateEsp)
end
end
end)
​SPAWN(function()
while WAIT(0.35) do
if State.HitboxBuff then safeCall(updateHitboxBuff) end
end
end)
​-- Dọn rác bộ nhớ định kỳ mỗi 45s để tránh tràn bộ nhớ / đứng game khi chơi lâu
SPAWN(function()
while WAIT(45) do
safeCall(function()
collectgarbage("step", 200)
end)
end
end)
​trackConn(LP.Idled:Connect(function()
if not State.AntiAfk then return end
safeCall(function()
if VirtualUser then
VirtualUser:CaptureController()
VirtualUser:ClickButton2(Vector2.zero)
end
end)
end))
​trackConn(LP.CharacterAdded:Connect(function(char)
stopFlightTween()
stopFly()
WAIT(0.8)
applySpeed(State.WalkSpeed)
applyJump(State.JumpPower)
if State.Fly then safeCall(startFly) end
if State.FixLag then applyFixLag(true) end
if State.AutoExecScript then setupAutoExecute() end
if State.AutoRejoin and char then
local hum = char:WaitForChild("Humanoid", 10)
if hum then
hum.Died:Connect(function()
WAIT(2)
safeCall(function() TeleportService:Teleport(game.PlaceId, LP) end)
end)
end
end
end))
​SPAWN(function()
local tries = 0
while not getHRP() and tries < 120 do
tries = tries + 1
WAIT(0.5)
end
applySpeed(State.WalkSpeed)
applyJump(State.JumpPower)
setupAutoExecute()
if not SpawnCF then
local hrp2 = getHRP()
if hrp2 then SpawnCF = hrp2.CFrame + Vector3.new(0, 3, 0) end
end
safeCall(function()
local g = (getgenv and getgenv()) or _G
g._AG_BOOT_LOCK = nil
end)
end)
​notify("Antigravity Hub đã load — nhập key để vào", true)