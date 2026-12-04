-- Lua 5.1 (Luau), AntigravityHub_Fixed.lua, Roblox Client Executor, Blox Fruits / Universal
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
    return string.match(src, '"' .. field .. '"%s*:%s*"([^"]*)"')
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

local AVATAR_B64 = "iVBORw0KGgoAAAANSUhEUgAAAKAAAACgCAMAAAC8EZcfAAABLFBMVEUzXv0yYPo0YPgxYfgxYP0vYe4uXfs4YP40YP0uYfo0V+dMcedHZNc2Vtc5Yvw4WMnJ4vumvep5lNlSa9YpS9cqTOVYdcbp+f7+/v7d8v7B1O2UqeZzi9koScmMpdnX6Py2y/eSo/Jke9g+X9UrUcksVeXBzfd0jMtZddYvTuUvTfMzYOxac+Li6v3H2vekuvN5k+VSassrU9l3jeZjeshDXNQyTtaZs+e2yeyLpuZngtiqxOxzkcpIZbhIZsm80vc0TMaDm9hCXMpohs2dt/FOb99McM290u3R2vkzYftTaeQdSNk6VreUp9eEnOYdR8hegd6Xn9WdsdsqSbeAlvFDZPcyS7pvkeGpxPRQaL1Eb7qNpfFjd79AVr1AXviXq7dng+Rpe+E8YMqmut3hH/NpAAALFUlEQVR42u1cbVsTOxpOMmkmk+1k+jI4U0ot1o62HSl0gPJ2LAgK6FHPHt3juuvuWd39//9hk0yBFkWTgY790OfyakGgvfvkzvOeALCQhSxkIQtZyEIgmnOA1rwDhOkjBBimYlkWnD81SkwYY4GuUJhDgNAqSIBCiQjM5YpDpTM0j9gUKEwwTr+1AaAUEPmonuYDIMYCio3kg0BFiONYVDwJiHMimEgo7C9F12WAU+yIXSI0SMi84INyfZlXKpUrVddfAhShCw2SyXXGPw2g3CHuvSAMw9pyfaUqFEmw0CQkaD60SAUQ1LgfphI0Vx+0HrYbkfyJsIxEKE6xkUxxEuemT/lGjoPcR+GVBM3y406x2wNIuBVCUiwETQPMCaEkICVW/GQtnJagv74xcP1uD9m22NtYkFI4RPg1I+HsARLIk80g/EqC2qP6VnV72AUcEI6Jg5VMmSk4CXomACGkBFJ3J7xBmrt7+8VhwpjFxZaRAMVnwhMrPfO1huJtycN+eKMEQengl6cPWa9HkE0VJOcK1eypKB1bbxSE35egv7P5xG0z6Q8ptiwnVR0GOXgc4Um6j8MfS9A8rLe8IWPM5sJCpoQU8Q+ZPUBwVA71RFjJZ63i0O9xsbfzsoIYo+NmqC1B0C9XBkdSk3zmARpOAUYnQWgma/3nKwOvncT2rAGqcCuph+YS1Fb39r1Gwgj65j7Bkxs8uy0iwtZydzfMJoGwklsjFkWAT6iSKkAXFhIqfCoXg+YwsQhRMXvRDLOL8ImVU6/BRMyLEJbhOQFKpejSFUiA6ilLKEMJX2qFt5S1s/qmjHfjAreUbwL2Xfka8VHt5H54exEGSFAy8SORRdg2RZfOGk87VvNgUASrh+HdSHBerrSOh6wHuACmVDcVpIn01sKme4TYvWotvDuRYVrVTZKIy2QMp35GBD0oU9QjojxodzeC8E4lqB3e3y+6SYRsYYHEsnKRh4lNnImKlFB3Pbx7EQaovn88XOqBl1bBITjzXiHEPu6Hs5GgtL4yeqg0eQtbjaNOEM5OZJj2ym0whtJdYuy9Mf+1Es5Y1h7t3XvtonGZz5SCL/1yOHsJSi8YVUm4cW2GFUs5AAxLRWJlyhBQtB/kAXDdjWG2FCbZywNfWEnsjLvYXc0DX23AsiaAxWYeAJePRFiSBaDNNnOh4JsGz1Yk4Y16HviClcQmOFPPyDvLA2BTUJBk8XU0Ol3LA+Chl7FgR6NKLkam7spSvXmNBCP3eS4UPGE2cZQCtWh4ETkSGI/6eQAsuQwRYKDAlA02ImwrFwqu+1zB02Zh+ouE8OhtPn7OFOBFNM1/282Fgp0IGVdAsCwqAC8XP9cfyT6b6R7GjsjY/5qLnyt7WVwIFtt+qBNqBb+/KwW3+SBBJUEZOhaOQ1lRh4K10dH7wd/K55kx1k7ZReFDt1osP5ADKRvoUHB3+w/OfLe6/3Y1m0069AoEaBvpy9+EFmArOlqpDwGxbNDr9tjrrfph01iT9xMETT2cfLDsoY6fC1a6gg7CPHBOSNTwOpV3fTOMWwk3zuXkElv8g46fKxVjFYhA2WeiPGaJ543+/rGkDbJZJJk6KRCyf+hw6mMSg8mEllLEosgfndR39YzorputF4CRrxVqVVQlX0TDaCKZjmPGhtuD33VeYC8x7gQof0ORVlUrGEWqEQAhnSg4KZL8caSTLgT7kSlAkq6WXknh3FPlZjxZVJEDF5jg+L0Oh/tFYyeXvpfNtKpaO656/WvFZdXxjP6pU5ldb2fYHqkGK3puyr5yApMoMY8qOp+wIlbYUIXjurZWSaHZYXSqSA8vV9n2D3Q+4dMoY/+BaYVayy6d7iJAqNrEhNisqEXBYyLLzBmMjB4F6z691v9Pi824QNyW1gu4CJvDoxjb/icdI/aviF5GwRBfjaNgTN1nOi+w4b50MnS8xbtodW9qrxm+BnDMY0yHZ3ocxpn6I7TX0aHg6rSbIpcBnYjHj9a0Qq1sVTfM2abOAr1l0wYqncFQsVBXqwO506aA2hk4iG4elJlyU90by2L+A61Qi9nmVTeMqDAyWqHWgN20A6kWh5v/vtS5mS+m7KmOjTjwUAFPj9iM305wuKbF4QydB5VwDn/RWeENnxcg/UaLmWp2IAWHsXmXU9qNo486AKs96sDrVR/pGYAmh1vMzlIVFKZ9pBNq9Y/+TPU1PYgph6E0OVxkNAtA4Ue1ujfvPvzJbUKx+DfVPSO6HC4LP5cBIMZoWNd5/f88LbYjRK/NVItABvJEj8MJV3NyhvtY5BeagzLNg73PRT9hjNtqJDidhRGml7a1Qq0Bi7O02WEBvNKuagXNj7889Rhj0Co4GMK0cc5GOi/QbyMZaFmmAC20tGXalN7oeH7EAOJQFp1A9FkrXWhbcnELxhx86Rs3EIPa4YMvR57rMiT8kK3XgTxJkJySMtUgzTwoU9t91nrlJj0e/1eHgs0qkxqEJgDVyBfoVTMXVoPzg8row3utstjqthobMvMkVCWctxqUCYJ+/Y1W9yYZZ6yGACmYyaDMN2K1JVvhw6YU1EvHbt+98VKj5mAjDsr+XCuX0vlBwybjWriR/gj3H+eBL3ybEAiMm5zSTeUyKBMGHRJbxASg+kVKONnOpXtzXiQIGgGE6Uxy3PuST/fGNS14QDmTTDBzP+WywpVEBmkmGC0HAoQJ8nIZlFkbRNSwQSePbCLxR6e5UPBsaFxRUOcjEV9ayYWCdZ8bR1kwrQi8yYWCK72MBwvIcDkXPzfKEOkrBUajXKYUZEkhE0CklY7dfoUfmHdv0gHI2NvJBeAXZpzOpXEjG+UyENrcBqYASfoHrFrKw8qUfZsYA7TGx3Tv1c9qMwYZVBrcvDINrfQkQtf3Ohs7hzOd7m51sxSNpA4xEQEXZZHrjh6Xm7MC2d/m2U4mY0wJdhxCqS0U2R59/rQ7E8e8PpSRsSk2eU5XzmkWUnYIO8WixBvs3z+8a0oGlS4wnjQS6zum7bjXQWTfDSG25LuDSvl2ozvXKxCnzM6wulekhY6MrnEag3EEGHOPO5X/3RklD90Y3Eqsq9O3l1+6jWFx/9PqnYDcS1DWsyNpyX1SmXhc1aW2TZjY25v1s7XbgmxFL7MUpsHF8eoLqwjTZUdxLPJDLHa3BRHoNo4EJc9vg7FZ7XGcUYF4YnKDjL8n8sSWuioFyp3HUZSw4pO3B5lX+8DjeJZnjtUtGixpePv1wyxWMvg0RLO9hkEgLBS4MOXJ9unJjrEBCj4zNFN0qiGP1QlSxuJ2o7pZNoqAmscMzfBmg3HPRt5FguS0EebMH1Zbz1abBn5ORu+5XQZDEEI9Ycpfb9WXtQzQ426+AOVeF0ZSOG7ffbG588PZwWDUBflcnITRVOmdyrk8V5jylfXv7pvlh2Dm93+MTbo69K2+cRxMUlPORQTUHp3sfbyRkjtuDvcbCCjqJgpHRuESKVTH1uV/QwvFLIpY9d6b/jd77hsRyuGil6nDPZfzWlfuwUZxkrjVjfWvKLnWEQEI+AkyvSmpvHOIiMxh1KmsT1nJRx5QuQ/EP+OKJDx1d4LcNiT6dak4Oby851MRwgHL+klXOOFrxQBhJJFMwQYr91UyG3S6QPYdEPxZd0xd99qQQmnKkd/wRpXnpZJLqINBnpc2/UChwieKwJLIMfAoSopVdtHAnhMNps0/cJEnIpmMoKty5DxgnP5SDtXEV9W+eRKUzo6OtQjm6R5DDNNZizSKvLzGkMwPwPR6JnUjCpifDXItc/26Xj83+Mj308f5lHnHt5CFLGQhC1lIPvJ/LnfiT5+GvqQAAAAASUVORK5CYII="

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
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
    Version = "1.2",
}

local THEME = {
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
    safeCall(function() if gethwid then candidates[#candidates + 1] = gethwid() end end)
    safeCall(function() if syn and syn.get_hwid then candidates[#candidates + 1] = syn.get_hwid() end end)
    safeCall(function() if get_hwid then candidates[#candidates + 1] = get_hwid() end end)
    safeCall(function() if syn and syn.get_user_id then candidates[#candidates + 1] = tostring(syn.get_user_id()) end end)
    for _, v in ipairs(candidates) do
        if type(v) == "string" and #v >= 8 then return v end
    end

    local file = "AntigravityHub.hwid"
    local ok, stored = safeCall(function()
        if isfile and readfile and isfile(file) then return readfile(file) end
    end)
    if ok and type(stored) == "string" and #stored >= 8 then return stored end

    local id = makeHexId(16)
    safeCall(function() if writefile then writefile(file, id) end end)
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


local KEY_PATHS = {
    "AntigravityHub_Key.txt",
    "AntigravityHub.key",
    "workspace/AntigravityHub.key",
}

local function trimKey(s)
    return tostring(s or ""):gsub("[%c%s]+", "")
end

local function loadSavedKey()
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

local function saveKeyToFile(keyText)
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

local function readClipboardText()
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
    BringMob = true,
    AutoAttack = false,
    AutoChest = false,
    AutoFruit = false,
    FastAttack = true,
    KillAuraFx = false,
    ESPPlayer = false,
    ESPFruit = false,
    ESPChest = false,
    ESPMob = false,
    EspLine = false,
    EspBox = false,
    EspHealth = false,
    SilentAim = false,
    AimbotOnTouch = false,
    AimSmooth = 15,
    AimFov = 120,
    ShowFov = false,
    Fly = false,
    FlySpeed = 60,
    TweenSpeed = 280,
    FarmHeight = 14,
    SelectedWeapon = "Melee",
    HitboxBuff = false,
    HitboxSize = 15,
    Noclip = false,
    InfJump = false,
    AntiAfk = true,
    AutoRejoin = false,
    AutoBounty = false,
    BountyTeam = "Pirates",
    BountyRange = 350,
    BountyAttackDelay = 0.05,
    BountyTeleport = true,
    BountySafeHealth = 2500,
    WalkSpeed = 16,
    JumpPower = 50,
    UiScale = 100,
    FixLag = false,
}

local AttackDelay = 0.02
local SpawnCF = nil
local touchActive = false
local flyBV = nil
local flyBG = nil
local activeTween = nil
local originalHitboxProps = {}
local DrawingESPStore = {}
local fovCircle = nil
local EspStore = {}
local EspStamp = 0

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
    return Workspace:FindFirstChild("Enemies")
end

local function isAlive(model)
    if not model or not model.Parent then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    local r = model:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end

local function aliveMobs()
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

local function aliveTargets()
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

local function partOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst end
    return inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle")
        or inst:FindFirstChildWhichIsA("BasePart", true)
end

-- ============================================================
-- TWEEN BAY (DÙNG CHUNG CHO FARM, QUEST, CHEST, BOUNTY)
-- ============================================================
local function stopFlightTween()
    if activeTween then
        safeCall(function() activeTween:Cancel() end)
        activeTween = nil
    end
end

local function flyToCFrame(targetCF, speed)
    local hrp = getHRP()
    local hum = getHum()
    if not hrp or not hum or not targetCF then return false end

    local spd = math.max(50, speed or State.TweenSpeed or 280)
    local dist = (targetCF.Position - hrp.Position).Magnitude

    for _, part in ipairs(LP.Character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end

    if dist <= 18 then
        stopFlightTween()
        hrp.Velocity = Vector3.zero
        hrp.CFrame = targetCF
        return true
    end

    local duration = dist / spd
    stopFlightTween()
    hrp.Velocity = Vector3.zero
    local tween = TweenService:Create(
        hrp,
        TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
        { CFrame = targetCF }
    )
    activeTween = tween
    tween:Play()
    return false
end

-- ============================================================
-- BLOX FRUITS QUEST TABLE & AUTO QUEST / EQUIP / ATTACK
-- ============================================================
local QUEST_DATA = {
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
    -- Sea 2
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
    -- Sea 3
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

local function getPlayerLevel()
    local lv = 1
    safeCall(function()
        local data = LP:FindFirstChild("Data")
        if data and data:FindFirstChild("Level") then
            lv = tonumber(data.Level.Value) or 1
            return
        end
        local ls = LP:FindFirstChild("leaderstats")
        if ls then
            local l = ls:FindFirstChild("Level") or ls:FindFirstChild("Lv.") or ls:FindFirstChild("Lv")
            if l then lv = tonumber(l.Value) or 1 end
        end
    end)
    return lv
end

local function getQuestForLevel()
    local lv = getPlayerLevel()
    local chosen = QUEST_DATA[1]
    for _, q in ipairs(QUEST_DATA) do
        if lv >= q.min and lv <= q.max then
            chosen = q
            break
        end
    end
    return chosen
end

local function hasActiveQuest(mobName)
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

local function equipWeapon()
    local char = LP.Character
    if not char then return nil end
    local current = char:FindFirstChildOfClass("Tool")
    local want = State.SelectedWeapon or "Melee"
    if current then
        if current.ToolTip == want or current.Name == want then
            return current
        end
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

local cachedRegisterAttack, cachedRegisterHit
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

-- SIÊU ĐÁNH NHANH (MULTI-HIT + REMOTE BYPASS + VIRTUALUSER)
local function executeHyperAttack(specificTargets)
    local char = LP.Character
    local hrp = getHRP()
    if not char or not hrp then return end

    local tool = char:FindFirstChildOfClass("Tool")
    local regAtk, regHit = resolveFastAttackRemotes()

    local targets = specificTargets
    if not targets or #targets == 0 then
        targets = {}
        for _, m in ipairs(aliveMobs()) do
            local mr = m:FindFirstChild("HumanoidRootPart")
            if mr and (mr.Position - hrp.Position).Magnitude <= 85 then
                targets[#targets + 1] = m
            end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character and isAlive(plr.Character) then
                local pr = plr.Character:FindFirstChild("HumanoidRootPart")
                if pr and (pr.Position - hrp.Position).Magnitude <= 85 then
                    targets[#targets + 1] = plr.Character
                end
            end
        end
    end

    if tool then
        safeCall(function() tool:Activate() end)
    end
    if VirtualUser then
        safeCall(function()
            VirtualUser:CaptureController()
            VirtualUser:Button1Down(Vector2.new(1280, 672))
        end)
    end

    if regAtk and regHit and #targets > 0 then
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
end

local function bringMobsAround(centerPos, targetMobName)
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
                        mr.Size = Vector3.new(50, 50, 50)
                        mh.WalkSpeed = 0
                        mh.JumpPower = 0
                    end)
                end
            end
        end
    end
end

-- ============================================================
-- AIMBOT / SILENT AIM / FOV
-- ============================================================
local function getBestScreenTarget(maxFov)
    local cam = Workspace.CurrentCamera
    if not cam then return nil, nil end
    local center = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
    local bestPart = nil
    local bestDist = (maxFov and maxFov > 0) and maxFov or math.huge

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
    local ok, hui = safeCall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local ok2, cg = safeCall(function() return game:GetService("CoreGui") end)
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

local function addWide(parent, text, cb)
    local btn = addButton(parent, text, cb, 38)
    btn.BackgroundColor3 = THEME.accent
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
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

local initialSavedKey = loadSavedKey()

local KeyBox = new("TextBox", {
    Size = UDim2.new(1, -124, 0, 40),
    Position = UDim2.new(0, 18, 0, 156),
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

local PasteKeyBtn = new("TextButton", {
    Size = UDim2.new(0, 82, 0, 40),
    Position = UDim2.new(1, -100, 0, 156),
    BackgroundColor3 = THEME.card2,
    BorderSizePixel = 0,
    Font = FONTB,
    TextSize = 11.5,
    TextColor3 = THEME.accent2,
    Text = "PASTE KEY",
    AutoButtonColor = true,
}, Login)
corner(PasteKeyBtn, 10)
stroke(PasteKeyBtn, THEME.accent2, 0.45, 1)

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
            saveKeyToFile(KeyBox.Text)
            setStatus("Thành công (Đã lưu key)", THEME.ok)
            notify("Đăng nhập thành công & đã lưu key", true)
            WAIT(0.25)
            Login.Visible = false
            if HUBF.open then HUBF.open(result) end
        else
            setStatus(tostring(result), THEME.bad)
            notify(tostring(result), false)
        end
    end)
end

-- Fix bàn phím trên bản Roblox Fix Lag / Lite (ép TextEditable + CaptureFocus + Bàn phím ảo dự phòng)
KeyBox.TextEditable = true
KeyBox.Active = true
KeyBox.Selectable = true

local VKeyFrame = new("Frame", {
    Name = "VirtualKeyboard",
    Size = UDim2.new(0, 390, 0, 185),
    Position = UDim2.new(0.5, -195, 0.5, 180),
    BackgroundColor3 = THEME.panel,
    BackgroundTransparency = 0.03,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 90,
}, Screen)
corner(VKeyFrame, 12)
stroke(VKeyFrame, THEME.accent2, 0.3, 1.2)
makeDraggable(VKeyFrame, VKeyFrame)

local vkHeader = new("Frame", {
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
    TextSize = 11,
    TextColor3 = THEME.accent2,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "BÀN PHÍM NHẬP KEY (FIX BẢN LITE)",
    ZIndex = 92,
}, vkHeader)

local vkClose = new("TextButton", {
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

local vkRows = {
    { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-" },
    { "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "_" },
    { "A", "S", "D", "F", "G", "H", "J", "K", "L", "DEL" },
    { "Z", "X", "C", "V", "B", "N", "M", "PASTE", "CLR", "OK" },
}

local vkShift = true
for rIdx, rowKeys in ipairs(vkRows) do
    local yPos = 32 + (rIdx - 1) * 36
    local count = #rowKeys
    local gap = 3
    local totalW = 374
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
                KeyBox.Text = KeyBox.Text .. (vkShift and string.upper(kLabel) or string.lower(kLabel))
            end
        end)
    end
end

local function openKeyboardHelper()
    safeCall(function() KeyBox:CaptureFocus() end)
    VKeyFrame.Visible = true
end

KeyBox.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        openKeyboardHelper()
    end
end)

PasteKeyBtn.MouseButton1Click:Connect(function()
    local clip = readClipboardText()
    if #clip > 0 then
        KeyBox.Text = clip
        saveKeyToFile(clip)
        setStatus("Đã dán & lưu tạm key (" .. #clip .. " ký tự)", THEME.ok)
        notify("Đã dán key từ bộ nhớ tạm!", true)
    else
        openKeyboardHelper()
        setStatus("Không đọc được clipboard — hãy dùng bàn phím bên dưới", THEME.warn)
        notify("Clipboard trống, đã mở bàn phím nhập tay", false)
    end
end)

if #initialSavedKey > 0 then
    setStatus("Đã tự động tải key đã lưu (" .. #initialSavedKey .. " ký tự)", THEME.ok)
end

LoginBtn.MouseButton1Click:Connect(function()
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

local HubFrame, Content, TabBar, FloatOpenBtn, UiScaleObj, ConfirmFrame
local Pages = {}
local TabButtons = {}
local CurrentTab = "farm"
local HubReady = false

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

local function findFruits()
    local out = {}
    for _, v in ipairs(Workspace:GetChildren()) do
        if nameHas(v, "fruit") or v:IsA("Tool") then
            if partOf(v) then out[#out + 1] = v end
        end
    end
    return out
end

local function findChests()
    local out = {}
    local seen = {}
    local function addIfChest(v)
        if seen[v] then return end
        if nameHas(v, "chest") then
            local p = partOf(v)
            if p and p.Parent then
                if v:IsA("BasePart") and v.Transparency >= 1 then return end
                seen[v] = true
                out[#out + 1] = v
            end
        end
    end
    for _, v in ipairs(Workspace:GetChildren()) do
        addIfChest(v)
    end
    local folder = Workspace:FindFirstChild("Chests")
    if folder then
        for _, v in ipairs(folder:GetChildren()) do
            addIfChest(v)
        end
    end
    local map = Workspace:FindFirstChild("Map")
    if map then
        for _, v in ipairs(map:GetDescendants()) do
            if v:IsA("Model") or v:IsA("BasePart") then
                addIfChest(v)
            end
        end
    end
    return out
end

local function espClear(key)
    local e = EspStore[key]
    if not e then return end
    if e.hl then safeCall(function() e.hl:Destroy() end) end
    if e.bb then safeCall(function() e.bb:Destroy() end) end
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

local function GetDrawingESP(plr)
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

local function ClearDrawingESP(plr)
    local esp = DrawingESPStore[plr]
    if esp then
        for _, obj in pairs(esp) do
            safeCall(function() obj.Visible = false end)
        end
    end
end

local function RemoveAllDrawingESP()
    for plr, esp in pairs(DrawingESPStore) do
        for _, obj in pairs(esp) do
            safeCall(function() obj:Remove() end)
        end
        DrawingESPStore[plr] = nil
    end
end

local function updateEspVisuals()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local anyEspOn = State.EspLine or State.EspBox or State.EspHealth

    for _, plr in ipairs(Players:GetPlayers()) do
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
                        local pos, onScreen = cam:WorldToViewportPoint(p_hrp.Position)
                        if onScreen and pos.Z > 0 then
                            local headP = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                            local legP = cam:WorldToViewportPoint(p_hrp.Position - Vector3.new(0, 3, 0))
                            local h = math.max(10, legP.Y - headP.Y)
                            local w = math.max(6, h / 2)

                            esp.Box.Visible = State.EspBox
                            esp.Box.Size = Vector2.new(w, h)
                            esp.Box.Position = Vector2.new(pos.X - w / 2, headP.Y)
                            esp.Box.Color = Color3.new(1, 1, 1)
                            esp.Box.Thickness = 1
                            esp.Box.Filled = false

                            esp.Line.Visible = State.EspLine
                            esp.Line.From = Vector2.new(cam.ViewportSize.X / 2, 0)
                            esp.Line.To = Vector2.new(pos.X, headP.Y)
                            esp.Line.Color = Color3.new(1, 1, 1)
                            esp.Line.Thickness = 1

                            local hpRatio = math.clamp(p_hum.Health / math.max(1, p_hum.MaxHealth), 0, 1)
                            local barH = h * hpRatio
                            esp.Health.Visible = State.EspHealth
                            esp.Health.Size = Vector2.new(2, math.max(1, barH))
                            esp.Health.Position = Vector2.new(pos.X - w / 2 - 5, headP.Y + (h - barH))
                            esp.Health.Color = Color3.fromRGB(0, 255, 0)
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

local function updateFovCircle()
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return end
    if not fovCircle then
        local ok, c = safeCall(Drawing.new, "Circle")
        if ok and c then
            c.NumSides = 64
            c.Thickness = 1.5
            c.Color = Color3.fromRGB(0, 255, 0)
            c.Transparency = 1
            c.Filled = false
            fovCircle = c
        end
    end
    if not fovCircle then return end
    local cam = Workspace.CurrentCamera
    local show = (State.ShowFov or State.AimbotOnTouch or State.SilentAim) and (State.AimFov > 0) and (cam ~= nil)
    fovCircle.Visible = show
    if show then
        fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        fovCircle.Radius = State.AimFov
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

-- ============================================================
-- HITBOX (GIỮ NGUYÊN CƠ CHẾ CŨ + HỖ TRỢ NHẬN ĐÒN)
-- ============================================================
local originalHitboxSizes = {}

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
    local myHrp = getHRP()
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
            if myHrp and (hrp.Position - myHrp.Position).Magnitude <= math.max(85, sz * 1.5) then
                safeCall(function()
                    local regAtk, regHit = resolveFastAttackRemotes()
                    if regAtk and regHit then
                        regAtk:FireServer(0)
                        regHit:FireServer(hrp, { { char, hrp } })
                    end
                end)
            end
        end
    end
end

local function applySpeed(v)
    local hum = getHum()
    if hum then hum.WalkSpeed = v end
end

local function applyJump(v)
    local hum = getHum()
    if hum then
        safeCall(function() hum.UseJumpPower = true end)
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
        flyToCFrame(r.CFrame * CFrame.new(0, State.FarmHeight, 0), State.TweenSpeed)
        return true
    end
    return false, "Mob không có HRP"
end

local function serverHop()
    local ok = safeCall(function()
        local req = (syn and syn.request) or (http and http.request) or http_request or request
        if type(req) ~= "function" then error("no http") end
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
        local res = req({ Url = url, Method = "GET" })
        local body = res and (res.Body or res.body)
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

local function cleanupAndDestroyHub()
    State.Farm = false
    State.BringMob = false
    State.AutoAttack = false
    State.AutoChest = false
    State.AutoFruit = false
    State.FastAttack = false
    State.KillAuraFx = false
    State.ESPPlayer = false
    State.ESPMob = false
    State.ESPFruit = false
    State.ESPChest = false
    State.EspLine = false
    State.EspBox = false
    State.EspHealth = false
    State.SilentAim = false
    State.AimbotOnTouch = false
    State.ShowFov = false
    State.Fly = false
    State.HitboxBuff = false
    State.Noclip = false
    State.InfJump = false
    State.AutoBounty = false
    if fixLagConn then safeCall(function() fixLagConn:Disconnect() end); fixLagConn = nil end
    stopFlightTween()
    stopFly()
    restoreHitbox()
    RemoveAllDrawingESP()
    for k in pairs(EspStore) do espClear(k) end
    for _, f in pairs(FloaterButtons) do safeCall(function() f.button:Destroy() end) end
    if fovCircle then safeCall(function() fovCircle:Remove() end); fovCircle = nil end
    safeCall(function() Screen:Destroy() end)
end

local function applyUiScale(pct)
    State.UiScale = math.clamp(pct, 65, 130)
    if UiScaleObj then
        UiScaleObj.Scale = State.UiScale / 100
    end
end

local fixLagConn = nil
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

local function applyFixLag(enable)
    State.FixLag = enable and true or false
    if not State.FixLag then
        if fixLagConn then
            safeCall(function() fixLagConn:Disconnect() end)
            fixLagConn = nil
        end
        notify("Đã tắt chế độ Fix Lag", false)
        return
    end

    safeCall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    safeCall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 1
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

    SPAWN(function()
        local descendants = Workspace:GetDescendants()
        for i = 1, #descendants do
            stripVisualEffect(descendants[i])
            if i % 350 == 0 then WAIT() end
        end
    end)

    if not fixLagConn then
        fixLagConn = Workspace.DescendantAdded:Connect(function(inst)
            if State.FixLag then
                stripVisualEffect(inst)
            end
        end)
    end
    notify("Fix Lag ON: Đã xoá hiệu ứng màu mè & giảm tải GPU!", true)
end

-- ============================================================
-- AUTO BOUNTY (BAY TỚI NGƯỜI CHƠI + SIÊU ĐÁNH NHANH)
-- ============================================================
local function getBountyTargets()
    local list = {}
    local myHrp = getHRP()
    if not myHrp then return list end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local d = (hrp.Position - myHrp.Position).Magnitude
                list[#list + 1] = { plr = plr, char = plr.Character, hrp = hrp, hum = hum, dist = d }
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

local function setBountyTeam(teamName)
    local ok = safeCall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local comm = remotes and remotes:FindFirstChild("CommF_")
        if comm then comm:InvokeServer("SetTeam", teamName) end
    end)
    return ok
end

local function attackTarget(target)
    if not target or not target.hrp or not target.hrp.Parent then return end
    local myHrp = getHRP()
    local myHum = getHum()
    if not myHrp or not myHum or myHum.Health <= 0 then return end
    equipWeapon()
    executeHyperAttack({ target.char })
end

local function bountyStep()
    if not State.AutoBounty then return end
    local myHrp = getHRP()
    local myHum = getHum()
    if not myHrp or not myHum then return end

    if State.BountySafeHealth > 0 and myHum.Health < State.BountySafeHealth then
        stopFlightTween()
        return
    end

    local targets = getBountyTargets()
    if #targets == 0 then return end

    local best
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

    if State.BountyTeleport then
        local goalCF = best.hrp.CFrame * CFrame.new(0, 7, 3)
        flyToCFrame(goalCF, State.TweenSpeed)
    end

    if best.dist <= 30 then
        attackTarget(best)
    end
end

local function startBountyLoop()
    if not State.AutoBounty then return end
    SPAWN(function()
        while State.AutoBounty do
            safeCall(bountyStep)
            WAIT(State.BountyAttackDelay)
        end
        stopFlightTween()
    end)
end


-- ============================================================
-- FLOATER BUTTONS CHO CÁC CHỨC NĂNG CHÍNH
-- ============================================================
local FloaterHolder = new("Frame", {
    Name = "Floaters",
    Size = UDim2.new(0, 170, 0, 260),
    Position = UDim2.new(1, -186, 0.32, 0),
    BackgroundTransparency = 1,
    ZIndex = 65,
}, Screen)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, FloaterHolder)

local FloaterButtons = {}

local function createFloater(key, label, getStateFn, setStateFn)
    if FloaterButtons[key] then return FloaterButtons[key] end
    local btn = new("TextButton", {
        Name = "Floater_" .. key,
        Size = UDim2.new(0, 148, 0, 32),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.text,
        Text = label .. ": OFF",
        Visible = false,
        ZIndex = 66,
    }, FloaterHolder)
    corner(btn, 9)
    local st = stroke(btn, THEME.accent2, 0.45, 1)

    local function refreshVisual()
        local active = false
        local ok, val = safeCall(getStateFn)
        if ok and val then active = true end
        btn.Text = label .. (active and ": ON" or ": OFF")
        btn.BackgroundColor3 = active and THEME.accent or THEME.card2
        st.Color = active and THEME.ok or THEME.accent2
    end

    makeDraggableTapSafe(btn, btn, function()
        local ok, cur = safeCall(getStateFn)
        local nextVal = not (ok and cur)
        safeCall(setStateFn, nextVal)
        refreshVisual()
    end)

    FloaterButtons[key] = { button = btn, refresh = refreshVisual, label = label }
    return FloaterButtons[key]
end

local function toggleFloaterVisible(key, show)
    local f = FloaterButtons[key]
    if not f then return end
    f.button.Visible = show and true or false
    f.refresh()
end

SPAWN(function()
    while WAIT(0.25) do
        for _, f in pairs(FloaterButtons) do
            if f.button.Visible then
                safeCall(f.refresh)
            end
        end
    end
end)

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
        Size = UDim2.new(0, 580, 0, 395),
        Position = UDim2.new(0.5, -290, 0.5, -197.5),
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
        Position = UDim2.new(1, -38, 0.5, -14),
        BackgroundColor3 = THEME.card,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.text,
        Text = "—",
    }, Header)
    corner(MinBtn, 8)

    makeDraggable(HubFrame, Header)

    local Side = new("Frame", {
        Size = UDim2.new(0, 152, 1, -56),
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
        Size = UDim2.new(1, -172, 1, -56),
        Position = UDim2.new(0, 166, 0, 50),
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

    ConfirmFrame = new("Frame", {
        Name = "ConfirmClose",
        Size = UDim2.new(0, 320, 0, 150),
        Position = UDim2.new(0.5, -160, 0.5, -75),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 75,
    }, HubFrame)
    corner(ConfirmFrame, 14)
    stroke(ConfirmFrame, THEME.bad, 0.25, 1.5)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 24),
        Position = UDim2.new(0, 12, 0, 14),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.text,
        Text = "XÁC NHẬN GỠ HUB?",
    }, ConfirmFrame)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 36),
        Position = UDim2.new(0, 12, 0, 40),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.dim,
        TextWrapped = true,
        Text = "Tắt toàn bộ chức năng đang chạy và gỡ giao diện Antigravity Hub khỏi màn hình.",
    }, ConfirmFrame)

    local cancelBtn = new("TextButton", {
        Size = UDim2.new(0.5, -18, 0, 36),
        Position = UDim2.new(0, 12, 1, -48),
        BackgroundColor3 = THEME.card2,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.text,
        Text = "HUỶ",
    }, ConfirmFrame)
    corner(cancelBtn, 9)

    local confirmYesBtn = new("TextButton", {
        Size = UDim2.new(0.5, -18, 0, 36),
        Position = UDim2.new(0.5, 6, 1, -48),
        BackgroundColor3 = THEME.bad,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "GỠ NGAY",
    }, ConfirmFrame)
    corner(confirmYesBtn, 9)

    cancelBtn.MouseButton1Click:Connect(function()
        ConfirmFrame.Visible = false
    end)
    confirmYesBtn.MouseButton1Click:Connect(function()
        ConfirmFrame.Visible = false
        cleanupAndDestroyHub()
    end)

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

    local farmPage = makePage("farm")
    sectionLabel(farmPage, "Farm Level & Nhiệm vụ")
    addToggle(farmPage, "Auto Farm Level (Nhận NV + Bay trên đầu + Gom)", State.Farm, function(on)
        State.Farm = on
        if not on then stopFlightTween() end
    end)
    addToggle(farmPage, "Hút quái (Bring Mob)", State.BringMob, function(on) State.BringMob = on end)
    addToggle(farmPage, "Auto Attack (Siêu đánh nhanh)", State.AutoAttack, function(on) State.AutoAttack = on end)
    addToggle(farmPage, "Auto Farm Chest (Bay tới rương)", State.AutoChest, function(on)
        State.AutoChest = on
        if on then
            notify("Đang bay đi farm chest", true)
        else
            stopFlightTween()
        end
    end)
    addToggle(farmPage, "Auto lượm trái (Fruit)", State.AutoFruit, function(on)
        State.AutoFruit = on
        if on then notify("Bật auto lượm trái", true) end
    end)
    addToggle(farmPage, "Auto Rejoin khi chết", State.AutoRejoin, function(on) State.AutoRejoin = on end)

    sectionLabel(farmPage, "Vũ khí & Khoảng cách")
    addButton(farmPage, "Chọn vũ khí: Melee", function()
        State.SelectedWeapon = "Melee"
        notify("Vũ khí farm: Melee", true)
    end)
    addButton(farmPage, "Chọn vũ khí: Sword", function()
        State.SelectedWeapon = "Sword"
        notify("Vũ khí farm: Sword", true)
    end)
    addButton(farmPage, "Chọn vũ khí: Blox Fruit", function()
        State.SelectedWeapon = "Blox Fruit"
        notify("Vũ khí farm: Blox Fruit", true)
    end)
    addSlider(farmPage, "Độ cao bay trên đầu quái", 6, 30, State.FarmHeight, function(v)
        State.FarmHeight = v
    end)
    addSlider(farmPage, "Tốc độ bay Tween (Farm/Chest/Bounty)", 100, 450, State.TweenSpeed, function(v)
        State.TweenSpeed = v
    end)
    addWide(farmPage, "BAY TỚI MOB GẦN NHẤT", function()
        local ok, err = teleportNearestMob()
        if ok then notify("Đang bay tới mob", true) else notify(err or "Không tới được", false) end
    end)

    local combatPage = makePage("combat")
    sectionLabel(combatPage, "Aimbot & Silent Aim")
    addToggle(combatPage, "Aimbot (chạm màn hình mới aim)", State.AimbotOnTouch, function(on)
        State.AimbotOnTouch = on
        updateFovCircle()
    end)
    addToggle(combatPage, "Silent Aim", State.SilentAim, function(on)
        State.SilentAim = on
        updateFovCircle()
    end)
    addToggle(combatPage, "Hiện vòng FOV", State.ShowFov, function(on)
        State.ShowFov = on
        updateFovCircle()
    end)
    addSlider(combatPage, "Aim Smooth", 1, 50, State.AimSmooth, function(v)
        State.AimSmooth = v
    end)
    addSlider(combatPage, "Aim FOV (Radius)", 0, 800, State.AimFov, function(v)
        State.AimFov = v
        updateFovCircle()
    end)

    sectionLabel(combatPage, "Combat & Hitbox (Blox Fruits Ready)")
    addToggle(combatPage, "Fast Attack — Siêu đánh nhanh (Multi-Hit)", State.FastAttack, function(on)
        State.FastAttack = on
        if on then notify("Fast attack bật", true) end
    end)
    addSlider(combatPage, "Độ trễ đánh (giây x100)", 1, 30, 2, function(v)
        AttackDelay = v / 100
    end)
    addToggle(combatPage, "Kill Aura (vòng sáng quanh người)", State.KillAuraFx, function(on)
        State.KillAuraFx = on
    end)
    addToggle(combatPage, "Buff Hitbox (Fix Blox Fruits)", State.HitboxBuff, function(on)
        State.HitboxBuff = on
        updateHitboxBuff()
    end)
    addSlider(combatPage, "Kích thước Hitbox (Max 1000)", 2, 1000, State.HitboxSize, function(v)
        State.HitboxSize = v
        updateHitboxBuff()
    end)
    addButton(combatPage, "Mua / bật Busoshoku Haki", function()
        local ok = safeCall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local comm = remotes and remotes:FindFirstChild("CommF_")
            if not comm then error("missing CommF_") end
            comm:InvokeServer("BuyHaki", "Buso")
        end)
        notify(ok and "Đã gửi lệnh mua Buso" or "Không gọi được server game", ok)
    end)
    addButton(combatPage, "Mua / bật Ken Haki (Observation)", function()
        local ok = safeCall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local comm = remotes and remotes:FindFirstChild("CommF_")
            if not comm then error("missing CommF_") end
            comm:InvokeServer("BuyHaki", "Geppo")
        end)
        notify(ok and "Đã gửi lệnh" or "Không gọi được server game", ok)
    end)

    local visualPage = makePage("visual")
    sectionLabel(visualPage, "ESP Line, Box & HP")
    addToggle(visualPage, "ESP Line", State.EspLine, function(on)
        State.EspLine = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Box", State.EspBox, function(on)
        State.EspBox = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Thanh máu (HP)", State.EspHealth, function(on)
        State.EspHealth = on
        updateEspVisuals()
    end)

    sectionLabel(visualPage, "ESP Thực thể & Ánh sáng")
    addToggle(visualPage, "ESP Người chơi", State.ESPPlayer, function(on) State.ESPPlayer = on end)
    addToggle(visualPage, "ESP Quái", State.ESPMob, function(on) State.ESPMob = on end)
    addToggle(visualPage, "ESP Trái ác quỷ", State.ESPFruit, function(on) State.ESPFruit = on end)
    addToggle(visualPage, "ESP Rương (Chest)", State.ESPChest, function(on) State.ESPChest = on end)
    addButton(visualPage, "Fullbright — sáng toàn map", function()
        local ok = safeCall(function()
            Lighting.Brightness = 3
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
        end)
        notify(ok and "Đã bật fullbright" or "Không chỉnh được ánh sáng", ok)
    end)

    local playerPage = makePage("player")
    sectionLabel(playerPage, "Di chuyển & Nhân vật")
    addSlider(playerPage, "Tốc độ chạy (WalkSpeed)", 16, 300, State.WalkSpeed, function(v)
        State.WalkSpeed = v
        applySpeed(v)
    end)
    addSlider(playerPage, "Lực nhảy (JumpPower)", 50, 500, State.JumpPower, function(v)
        State.JumpPower = v
        applyJump(v)
    end)
    addToggle(playerPage, "Bay (Fly — không khoá cứng WASD)", State.Fly, function(on)
        State.Fly = on
        if on then
            startFly()
            notify("Fly bật: di chuyển tự do bằng joystick/WASD + Space/Ctrl", true)
        else
            stopFly()
        end
    end)
    addSlider(playerPage, "Tốc độ bay", 15, 300, State.FlySpeed, function(v)
        State.FlySpeed = v
    end)
    addToggle(playerPage, "Xuyên vật thể (Noclip)", State.Noclip, function(on) State.Noclip = on end)
    addToggle(playerPage, "Nhảy vô hạn (Infinite Jump)", State.InfJump, function(on) State.InfJump = on end)

    local bountyPage = makePage("bounty")
    sectionLabel(bountyPage, "Auto Bounty (Bay + Siêu đánh nhanh)")
    addToggle(bountyPage, "Bật Auto Bounty", State.AutoBounty, function(on)
        State.AutoBounty = on
        if on then
            notify("Auto Bounty đã bật", true)
            startBountyLoop()
        else
            stopFlightTween()
            notify("Auto Bounty đã tắt", false)
        end
    end)
    addSlider(bountyPage, "Bán kính tìm mục tiêu", 100, 2000, State.BountyRange, function(v)
        State.BountyRange = v
    end)
    addSlider(bountyPage, "Độ trễ đánh (giây x100)", 1, 30, math.floor(State.BountyAttackDelay * 100), function(v)
        State.BountyAttackDelay = v / 100
    end)
    addSlider(bountyPage, "Máu tối thiểu để đánh", 0, 10000, State.BountySafeHealth, function(v)
        State.BountySafeHealth = v
    end)
    addToggle(bountyPage, "Bay tới mục tiêu", State.BountyTeleport, function(on)
        State.BountyTeleport = on
    end)

    sectionLabel(bountyPage, "Chọn phe (Team)")
    addButton(bountyPage, "PIRATES", function()
        State.BountyTeam = "Pirates"
        setBountyTeam("Pirates")
        notify("Đã chọn phe Pirates", true)
    end)
    addButton(bountyPage, "MARINES", function()
        State.BountyTeam = "Marines"
        setBountyTeam("Marines")
        notify("Đã chọn phe Marines", true)
    end)
    addButton(bountyPage, "BAY TỚI NGƯỜI CHƠI GẦN NHẤT", function()
        local myHrp = getHRP()
        if not myHrp then return end
        local targets = getBountyTargets()
        local t = targets[1]
        if t and t.hrp then
            flyToCFrame(t.hrp.CFrame * CFrame.new(0, 7, 3), State.TweenSpeed)
            notify("Đang bay tới: " .. t.plr.Name, true)
        else
            notify("Không có người chơi nào", false)
        end
    end)
    addButton(bountyPage, "LÀM MỚI MỤC TIÊU", function()
        local targets = getBountyTargets()
        notify("Tìm thấy " .. #targets .. " người chơi", true)
    end)

    local tpPage = makePage("teleport")
    sectionLabel(tpPage, "Dịch chuyển & Bay tới mục tiêu")
    local mobList = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 140),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent2,
    }, tpPage)
    corner(mobList, 10)
    stroke(mobList, THEME.accent2, 0.8, 1)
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
                    if r.Parent then
                        flyToCFrame(r.CFrame * CFrame.new(0, State.FarmHeight, 0), State.TweenSpeed)
                    end
                end)
            end
        end
    end
    refreshMobs()

    addButton(tpPage, "LÀM MỚI DANH SÁCH MOB", refreshMobs)
    addButton(tpPage, "BAY TỚI CHEST GẦN NHẤT", function()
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
            flyToCFrame(CFrame.new(best.Position + Vector3.new(0, 3, 0)), State.TweenSpeed)
            notify("Đang bay tới chest gần nhất", true)
        else
            notify("Map này không có chest quanh đây", false)
        end
    end)
    addButton(tpPage, "BAY TỚI TRÁI GẦN NHẤT", function()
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
            flyToCFrame(CFrame.new(best.Position + Vector3.new(0, 3, 0)), State.TweenSpeed)
            notify("Đang bay tới trái gần nhất", true)
        else
            notify("Không thấy trái nào", false)
        end
    end)
    addButton(tpPage, "VỀ ĐIỂM SPAWN", function()
        if SpawnCF then
            flyToCFrame(SpawnCF, State.TweenSpeed)
            notify("Đang bay về spawn", true)
        else
            notify("Chưa lưu được điểm spawn", false)
        end
    end)

    local uiPage = makePage("ui")
    sectionLabel(uiPage, "Kích thước UI")
    addSlider(uiPage, "Kích thước UI (%)", 65, 130, State.UiScale, function(v)
        applyUiScale(v)
    end)

    sectionLabel(uiPage, "Floater Nút Nổi Chức Năng")
    addToggle(uiPage, "Floater Auto Farm", false, function(on) toggleFloaterVisible("farm", on) end)
    addToggle(uiPage, "Floater Siêu Đánh Nhanh", false, function(on) toggleFloaterVisible("attack", on) end)
    addToggle(uiPage, "Floater Auto Chest", false, function(on) toggleFloaterVisible("chest", on) end)
    addToggle(uiPage, "Floater Hitbox", false, function(on) toggleFloaterVisible("hitbox", on) end)
    addToggle(uiPage, "Floater Auto Bounty", false, function(on) toggleFloaterVisible("bounty", on) end)

    local miscPage = makePage("misc")
    sectionLabel(miscPage, "Tối ưu & Giảm Lag (Lite Client)")
    addToggle(miscPage, "Fix Lag Siêu Mượt (Xoá hiệu ứng màu mè)", State.FixLag, function(on)
        applyFixLag(on)
    end)
    addButton(miscPage, "Dọn Rác Bộ Nhớ (Clear Cache)", function()
        safeCall(function() collectgarbage("collect") end)
        notify("Đã dọn bộ nhớ RAM!", true)
    end)

    sectionLabel(miscPage, "Hệ thống & Server")
    addToggle(miscPage, "Anti AFK (không bị kick)", State.AntiAfk, function(on) State.AntiAfk = on end)
    addButton(miscPage, "ĐỔI SERVER (HOP)", serverHop)
    addButton(miscPage, "REJOIN SERVER NÀY", function()
        safeCall(function()
            TeleportService:Teleport(game.PlaceId, LP)
        end)
    end)
    addButton(miscPage, "COPY JOB ID", function()
        safeCall(function()
            if setclipboard then setclipboard(game.JobId) end
        end)
        notify("Đã copy Job ID", true)
    end)

    sectionLabel(miscPage, "Gỡ Hub (Có xác nhận)")
    addButton(miscPage, "TẮT / GỠ HUB", function()
        if ConfirmFrame then
            ConfirmFrame.Visible = true
        end
    end)

    addTab("farm", "FARM")
    addTab("combat", "AIM / COMBAT")
    addTab("visual", "ESP")
    addTab("player", "PLAYER")
    addTab("teleport", "TELEPORT")
    addTab("ui", "UI")
    addTab("bounty", "AUTO BOUNTY")
    addTab("misc", "MISC")

    createFloater("farm", "Auto Farm", function() return State.Farm end, function(on)
        State.Farm = on
        if not on then stopFlightTween() end
    end)
    createFloater("attack", "Siêu Đánh", function() return State.FastAttack or State.AutoAttack end, function(on)
        State.FastAttack = on
        State.AutoAttack = on
    end)
    createFloater("chest", "Auto Chest", function() return State.AutoChest end, function(on)
        State.AutoChest = on
        if not on then stopFlightTween() end
    end)
    createFloater("hitbox", "Hitbox", function() return State.HitboxBuff end, function(on)
        State.HitboxBuff = on
        updateHitboxBuff()
    end)
    createFloater("bounty", "Auto Bounty", function() return State.AutoBounty end, function(on)
        State.AutoBounty = on
        if on then startBountyLoop() else stopFlightTween() end
    end)

    HUBF.switchTab("farm")

    MinBtn.MouseButton1Click:Connect(function()
        setHubVisible(false)
        notify("Đã thu nhỏ — bấm nút tròn MỞ để mở lại", true)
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

Players.PlayerRemoving:Connect(function(plr)
    local esp = DrawingESPStore[plr]
    if esp then
        for _, obj in pairs(esp) do
            safeCall(function() obj:Remove() end)
        end
        DrawingESPStore[plr] = nil
    end
end)

local _frameTick = 0
RunService.RenderStepped:Connect(function()
    _frameTick = _frameTick + 1
    if State.Fly then safeCall(updateFly) end
    if State.AimbotOnTouch and touchActive then safeCall(applyAimbotOnTouch) end
    if State.SilentAim then safeCall(applySilentAimStep) end
    if _frameTick % 2 == 0 then
        if State.ShowFov or State.AimbotOnTouch or State.SilentAim or fovCircle then
            safeCall(updateFovCircle)
        end
        if State.EspLine or State.EspBox or State.EspHealth then
            safeCall(updateEspVisuals)
        end
    end
end)

RunService.Stepped:Connect(function()
    local needNoclip = State.Noclip or State.Farm or State.AutoChest or State.AutoBounty or State.AutoFruit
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
end)

UserInputService.JumpRequest:Connect(function()
    if not State.InfJump then return end
    local hum = getHum()
    if hum then
        safeCall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO FARM LEVEL: NHẬN NV -> BAY TRÊN ĐẦU QUÁI -> CẦM VŨ KHÍ -> GOM QUÁI -> ĐÁNH TỪ TRÊN
-- ============================================================
SPAWN(function()
    while WAIT(0.15) do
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
                        WAIT(0.2)
                        active = false
                    end
                    if not active then
                        local npcDist = (p.Position - q.npcPos).Magnitude
                        if npcDist > 12 then
                            flyToCFrame(CFrame.new(q.npcPos + Vector3.new(0, 3, 0)), State.TweenSpeed)
                            return
                        else
                            stopFlightTween()
                            p.Velocity = Vector3.zero
                            comm:InvokeServer("StartQuest", q.quest, q.id)
                            WAIT(0.25)
                            return
                        end
                    end
                end

                local targetList = {}
                for _, m in ipairs(aliveMobs()) do
                    if (not q) or string.find(string.lower(m.Name), string.lower(q.mob), 1, true) then
                        targetList[#targetList + 1] = m
                    end
                end
                if #targetList == 0 and not comm then
                    targetList = aliveMobs()
                end

                if #targetList > 0 then
                    local mob = nearestFrom(targetList, p.Position)
                    local mr = mob and mob:FindFirstChild("HumanoidRootPart")
                    if mr then
                        local hoverCF = CFrame.new(mr.Position + Vector3.new(0, State.FarmHeight, 0)) * CFrame.Angles(math.rad(-90), 0, 0)
                        flyToCFrame(hoverCF, State.TweenSpeed)
                        equipWeapon()
                        bringMobsAround(mr.Position, q and q.mob or nil)
                        if (p.Position - mr.Position).Magnitude <= (State.FarmHeight + 25) then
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

-- ============================================================
-- VÒNG LẶP AUTO ATTACK & FAST ATTACK SIÊU NHANH
-- ============================================================
SPAWN(function()
    while WAIT(AttackDelay) do
        if State.AutoAttack or State.FastAttack then
            safeCall(function()
                if State.AutoAttack then equipWeapon() end
                executeHyperAttack(nil)
            end)
        end
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO FARM CHEST (BAY TỚI RƯƠNG GIỐNG LOGIC BAY NGƯỜI CHƠI)
-- ============================================================
SPAWN(function()
    while WAIT(0.15) do
        if State.AutoChest then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local best, bd
                for _, c in ipairs(findChests()) do
                    local part = partOf(c)
                    if part and part.Parent then
                        local d = (part.Position - p.Position).Magnitude
                        if not bd or d < bd then best, bd = part, d end
                    end
                end
                if best then
                    local goalCF = CFrame.new(best.Position + Vector3.new(0, 2, 0))
                    flyToCFrame(goalCF, State.TweenSpeed)
                    if bd <= 14 then
                        local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
                            or (best.Parent and best.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
                        if prompt and type(fireproximityprompt) == "function" then
                            safeCall(fireproximityprompt, prompt)
                        end
                        if type(firetouchinterest) == "function" then
                            safeCall(function()
                                firetouchinterest(p, best, 0)
                                firetouchinterest(p, best, 1)
                            end)
                        end
                    end
                end
            end)
        end
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO FRUIT (BAY TỚI TRÁI)
-- ============================================================
SPAWN(function()
    while WAIT(0.25) do
        if State.AutoFruit then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local list = findFruits()
                if #list == 0 then return end
                local best, bd
                for _, f in ipairs(list) do
                    local part = partOf(f)
                    if part then
                        local d = (part.Position - p.Position).Magnitude
                        if not bd or d < bd then best, bd = part, d end
                    end
                end
                if best then
                    flyToCFrame(CFrame.new(best.Position + Vector3.new(0, 2, 0)), State.TweenSpeed)
                end
            end)
        end
    end
end)

SPAWN(function()
    while WAIT(0.7) do
        if State.ESPPlayer or State.ESPMob or State.ESPFruit or State.ESPChest then
            safeCall(updateEsp)
        end
    end
end)

SPAWN(function()
    while WAIT(0.25) do
        if State.HitboxBuff then
            safeCall(updateHitboxBuff)
        end
    end
end)

SPAWN(function()
    local ring
    while WAIT(0.3) do
        if State.KillAuraFx then
            local hrp = getHRP()
            if hrp and not ring then
                ring = new("Part", {
                    Size = Vector3.new(14, 0.2, 14),
                    Material = Enum.Material.Neon,
                    Color = THEME.accent,
                    Transparency = 0.55,
                    CanCollide = false,
                    Anchored = true,
                    Shape = Enum.PartType.Cylinder,
                    Rotation = Vector3.new(0, 0, 90),
                    Parent = Workspace,
                })
            end
            if ring and hrp then
                ring.CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
                ring.Transparency = 0.5 + math.abs(math.sin(tick())) * 0.25
            end
        elseif ring then
            safeCall(function() ring:Destroy() end)
            ring = nil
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

LP.CharacterAdded:Connect(function(char)
    WAIT(1)
    applySpeed(State.WalkSpeed)
    applyJump(State.JumpPower)
    if State.Fly then
        safeCall(startFly)
    end
    if State.AutoRejoin and char then
        local hum = char:WaitForChild("Humanoid", 10)
        if hum then
            hum.Died:Connect(function()
                WAIT(2)
                safeCall(function() TeleportService:Teleport(game.PlaceId, LP) end)
            end)
        end
    end
end)

SPAWN(function()
    local tries = 0
    while not getHRP() and tries < 120 do
        tries = tries + 1
        WAIT(0.5)
    end
    applySpeed(State.WalkSpeed)
    applyJump(State.JumpPower)
    if not SpawnCF then
        local hrp2 = getHRP()
        if hrp2 then SpawnCF = hrp2.CFrame + Vector3.new(0, 3, 0) end
    end
end)

notify("Antigravity Hub đã load — nhập key để vào", true)
