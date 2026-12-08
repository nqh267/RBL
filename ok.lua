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

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
    return pcall(fn, ...)
end

local AVATAR_B64 = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAASmklEQVR42u1dW6wlx1Vdu6q7770zY7AhsQkgDCQkOCGKIoSEQjB/9oxJghKPo8kYC1uKUAKWkKIggvjgCykfkQIf+DF2JCTAsTJje8bDIE/sfCQmtuM8+OEhwsvxOJZAQGbGcx+nu6s2H1XdXd3ncU9Xn0f1uaelnnvumXO7T9dee9Xeu/beRVjx49CP/Cx3+fud//sPWuXxobWgDzYwaC3wgw0IWgv9YIOB1kI/2GCgcAX/1l4LfhgI/05rABxAwYcOBFoL/mADYelf4tCPHizBDwHhf5cLBFqe4N92oAU/DIR/W4osxFr4gUyBSxoTWgv+YLOBWAv/YLMBLeaBfm4tfC8m+FfqNQCWL3jum64sHAi0esLn2f05hQOGeYFgLhc9/Kb+CZ8n/DmNHK3Fg2D7f2YPAjpQwh8lSW7+NU+8JK0YCGi2wn97eMInMg9ZSI7qj93UfObaL9WnuDFotEwQfJeCA0BwwicyMicCEQEkytfceHQu5GtfMLMVvrbvcQMQqwMC6rfwx/M0EYEEAUKAhAQJARKiBIJ5dCqFz8xgzUb4WoNZA1oDrOxPtkzAQQBgViCgfgt/BAAIIDLCJikgZASKIpC0pwUEQ4ALADDAmqG1BmsFVhqscrDOAfuTtAZYW1Zo2gPLcxG7goC6Cf8dwfn5REbrTzz7T1Nd4ZF3A4f/ZMrb/dk7DQgCYgEDgn/xvrnor/DHwJlgqH8ecKsZkuEcXWQhug52eCcBgnDmQ++dSvsBYPuPphD+A++1xiSF+dyLBMDhN78j3Ng+AQRr9c/ysoXxGGgWpa9MRPsb/TwHrP6FFQgiwrkTt+6r/eU8OoEF6Au31jyHUE8jmzkCwOcG85/0/YKCszWVKSAmaCcjgVU6Clcdxp/nMUhoav9+LECl/8/lPVblEP3V/gkoYAa0CexcuO9Yp6tFjx0DmOsgCPxoIysx3QVvCX/eLyN7VAXstIbWutXgnfxQU/s1CLoP7k/DHriFZ8oAfZoHTHRP28iexjO/e9e+9D/q/w+duwvENgLIumZgUIDxAC+G2+8DR268JXDOo2pupsacXcT1W7JAqR2kIUhDE4PITAM8tKgYLgqO3HgLX/vvf6YDxgDVLM3M0MwlAPbT/qYxaKjfCH5VNL4VAMLX/vHun7t4pzXw7O9/vNWl3vz8xyFoOPZDPcPBfjIU+9Nrf85KV53f2fx85ZlHWw3cK888ChJUhn+J6oGmfo2NBwCO3PjOnnu7BCaz/s8k/ehRSgibR0Blgkn/RmKSLFfABuBmxpbRfCIARvj/9eJprytfev40RCQhpEA5HwwF//qtJ2L1tL+YuAUgInN2GSCbTCJKFqCRNkdfWSAaP/f3xeqjSg4EuwooAYrAIgKLZCjhoxnsmQiAOIGQEbSIQEKBNQOkRwifVoMBjtz0Lu6dfUNc5QLYjCCWESATpMef7DRARx98EjJJIOIIJIVJNilzArhXtuCRm97FK2cDcOM1kwALCYgILOPZaEkc26lAmiRTqsegVjYO0Afjr87Copz7WSTQJ54e+ZePPd3uTsdOPV1OBaLMLl4NY1DU6f8XuG9+f/kYjvAhEiDamOlAyWQDIk5AMgJImAyhYvi4P2NmZNx7BhjWfiYCyFA/ZAzcfX7iFVqzwCPnIeLYppfLMelh3G8G6KcFUPn8IAEWxvibxyHjBDKOasGh2mJUn6eAJjX0KfADOH6/jIF7Lszlznd84QIoissCk1qGcI9YwJW1qPuxvfP/nKCPBIsYkNPP/W2nAcMCGxBRbMrNSJgMZJCzNNyv9YEyEEQ9iv1wOf0a+idhXD+S8dzovzIGE+g0hs5TQCto1jAJQ/WchLUNMFevn6t/qUH/d59tdcUXH283XRx9+CxEYuMColgjaBqn3C8AXPdj7+a+QaBali0CP37ar3aveRmDIopB0k4D5E4D/TgKmYteaf+o+LtwXL/fbD+p5ztvtP6bo6eerkcHmy5hj1hA9MMARCPwY12/Yq2/pfFXHDf84+ehdq7ia3/6eS9jkGRc9h6oJwuMeh3muIo+EcCQx1JG/mLgnvOtL6l330C+c9WLBY49er5igSImQNQ7IzDql+St8WeXfbmkfz/LX+1cAUmGiP2kZjyCFFpIEGkw1AhXJWzXQPRF+6syL0f7SQIyAqL2ANj48v3Qe9egdt9AvnsNz/3h/e0HLzbLxELKemSQemQDXPeW93C5jt6Dk+16P4Q0hp/cAE4+1Z7+B9vm3NuG2t2G2ttubww+9BREsgGKjUcAN3WMnATSQM/r3vIeFn2g//r077h+noEfefZecLoDPdiGGtifezt49lP3zsglnGjArKeA9hgogGC1SgiArPHXMvADAJztgNNdcLoHTnehBntQg12ovZ32LPDwWcjSJRSOho1zXddGYDftL1y/LmHfbA/I98Ccg0mDtYCGgvJUB5EkEGkKkWdgZZpI1RpOIlxjUATtp7LrSws7p1q/X/gFfvD4nUCeglUGVhl0nkFn9kxTPPPJO9u7hDYwVMQF4DSmdNyWIM+oL9pfuX6ik+uHfABWKUhlYM5NwScTNBhaEFTqNyQyTqCiFDrPQEo4LmHYLBCuDVALp7quX7Hm3z7wgy/eCagUUBlY5YBWtjGkAqvcsEGa4qIPCxSBIRn1yiUUoWr/0DtFzp/sov1G+NB51QLWnqwVdG5AoLLUmwUKY7CWOFp7rLDAEFGIiQAMMLFNtnCoX0YgGYM9Ez5JZ4BWtumDU/btlBGzUtB55hkZ3IBOB9B5BtYawilNL5kssDrz4N3A0vUjJ+z7sSfaC/+xDwNsNd/p+VN2BrevWSlwnuPiJz7c+h63P/hEmT5eGYNhrw+I8FQf9e5eRbkX+a/5AwCx0XwqGz7XqdgAwXQJZ62hc+XvEsaxEx4eNb3xGgDTWwPCBH6k8f3ZI+wrzpw0mg89xMKj6jvY2gTP/d7J9oGhh56yLqG0gSFRXx3mNQO00P6CQo32k+fcb3r9VCWPKJs+oN5j2MnqYWazZ4CXMbhhWEBI27iagmWBsANBKBZ9IlCUQJ886/eQNo9fSGfzCJtJbOL3stpjgKrNJciz3/DRU2ch48TsU1AkjLidRQIKDImQyJ5rWzc5S74iAnnO/VvP3Q8pJWQUQUSRbfgQVd0/LFWTtO/b/ydryD3/x/f7ga50CWXVaDpAFhAhzQB1q63K96cohjp5zs/PTWLIjRhyIzGVPUliFm+S2BhsSWzfd99LbEl4DBH5VRgfe+RctUooRqwSBmILiKuvf4dC7fkPKQyNRn7a/6Z/+CzirU3EW1uItrYQHTqEaOuQ/bmFaHMT0eYWoq1N8/vWIUSb9jObW/bcxN8/9Fl/j6AIDEn7TCKccb76+ncoatjAy4r6WPq3YRkikFPoSfGw8ff6p6e59mcW+iSf/u5wYEgNBtAyB5QGEde9T15+YChMN7BG/wmy42c8hL/443NvbwSGHjhjw8PSyRVYu4H7un7GQhcgGUM06D9U4Y8DgZkG4qqiGDSiqcTyDAICgB/6iV/kUADAJEwThmgDtHkY+cm/7YXgJ00JF+67A9nOtpkO8twmjTgiWNI0cPX736YlFoaY+3Lt/qKifkf7+yh8lw1EI2+wvnllMx65hMKQq9//Fi2LAGq/Ngo904+e7a3wXRAcO3XWTAO1XIHluoSFzJdkA4xb83dq/az//eOf6zcAimnAbS9Dgsa08V08EkTN8F7kCQDklCQIKrd1JRnV4v59BYHrFkbJhmkvYwNDQpAzHlxrc7iIc+lewHDBV+X6IUqQHa/39+0bCJoxgdseOG1tgbBcwhIAV177Fi3M+OOm0WNj/mQTPsZU+vYFBE3hu4EhESUQwiaMoGEM8mKMQSPrQAJB3Aj8QMbIP3pm7OdDB8E44QPA7Q+eMbZAVKw4UjgMsLTAj10m5bLJ0/5x/1BBMEn4FQu4LmEzZWzxLWaGIPjDP/lLvCgAFNpvevttAMlhaM8Wbzd9+zPgdBuc7kJngzL1m20OoDmnHVwqF6WICCSkXUqOIZMNyM0txIcO45f/wG+R6MJ9v47cDQxpXlhg6Mpr36xdOJoCEzMk+/qij9WJKte/Q4ev9NoV8MAAgPMUnOeAzk1WTwGA1upRAMBEJ0UUmeXkLDV1BZ6HjBPoKIXOFUizASnMV6ShwNB8j8VWBvHw3M9Ojz+ffL/iyK69AU53wOlevfCjSOvyBgAAEsZ9k5EpHlHKeys6ADh66in8zb13gLIMUAqkNZi5vkSwIPNADFPEyzQ/459HrPs7Ld48j63z9yDf3Ua+twOV7kKle1DZACo3pVrmzJ3X05xFkUgGnaVQ6QAq3UO+t4t8dwf57ja+8ql7OrBAXO5BMJwnMJ+e3Vdee5mWxAA84jdH+2Xk1eSpONRgF0j3wHbuN5U/7E/97ncmk55GmktNLdlBSn8AJBtQ6QBCSlOLoNkI3l0gpPlTwUgv4Mqll2nWVb7cnNucfD/IBHziS35z2JMnTTVOZuZ9U+dnNo4upn/Y/YRRvt7vdD6rre1qN6PmXEFnuWGFwcArdRwAbvvzL5Xt52uJo0M2wIx8/0sv05LcQB5hZFKZ9Mmim/HH2cAYfSoHa1vvV9P85orjtM5RUTRWAKIAlYZWBgQqTZEPBp2MQeMSul3GmptS8eIZwLDAN2geYKi8nWpXLz5xxv+KVvhQjvAdLTKi9NccckFRMoEFQZ5Dp6n3dzeBochZJRynNB1dvwmyFIvQfm7aAKXl3623Pz1+V73alzXqzWSdYg9v43W4sKOoHGJrKF78nbs6skBUZg+Xs2YNCLx4BqiQM4suHw6dltu7mGofPtlhVy+VOZqPhua6lCr8T2psFWvtBNaAtjWEOs28H+How0+WkcFqKxqq+Iu7zv3fWOLu4WPCvrXu3l2OUvt1tVv0UECr60w26jq2mlhpaNtYopMWFo0l3CZTwNy1fyoAXLn0EvmtOdfbD1aVUVSWe3UBgPjiR0Ccm6pfmJRr06KP5rOGLqrvX/UU0GbPgDzHxU98pBsAoqJaicr7wd2ikNq3c7xy6SXqDIDZ2P+MepsXMwXwidMz0X5iHh3Ln5kPPYIFCs9AabDKoTJ/Frj9gdPlCiEaexHNe1loKgBcfvUl8uD+4QCQs7MnhH8QhR4/Xqd/cMP4m99R7hVZNJTQdhrIMlz85HF/QQhZbzo9UpWmh8O0MhPtLthhbx83+QMS+u5z/lLIU0DnZauX0uirxVNnXYPlJm8IGx8g21VEQ+cmLuB7HHv0XLkPUVm+7o5fC2OwjcIuJB+Am9TcUUVJZSCdA1rbME/D9Ztr9LTpElYA0Fk2o8vT/KnMBwCXX31xJl9J/9ZF/y/8lx8wrd607fiB5hLqnA9nw6oCe8ymuZTKUly47wPel/7gX12cKpY6Sxm1ZoBuIOiyOFMYfwOj/aXxx+M1aK7a74S5NEMrDc5zqHTQ6Q4mOYQn3HW2svEeqet/6n28nxHIDj2z3eZF/fYL/tr/F7eBVAboDKRNsyeqccAiyqwqA7dIcTHOjQBJYbOGYnzwr7/sfYcnfuN9Bgi6uAft69lcfvUFr4eOZqQMkz9oNbVzSEalgO32VS6dNi86976H1Z7xNWvA9hnUKgeybizHBbM1BU7z5rS2LHDzOBZoJn9ybUWuXAsgaSuBpE0Ld/fiLQItuW3uqKomj/b/iRat/aPdXAZXQaIyhUyaLCLbcgY1F69YWVS2MWXRrlbZdQYbaQTqnsCY57v8vRdoKQAYD4JhAJRjRgUI3KCQdatqS6Fs3bxyQb6a85cq/MlTQRG+qyqdyC7yFAAoHqFoTqlNMIm1ofzy/ZpfMxYAXYQ/sxG7/uZfaQkCJzZAznr9UC89rrp6WlBULE+14VkeAFyGY+fR7Pez7W5GuqeFoN2OpbVL7yf8r9NSp4DJIKgGiJuRLHaKYPb9CuxmZw0NBC21/+6oiKeT90xT2CVcHxdghPBHPPcshD/zUZsOBE3tGb0haMmotW/ZEPxSNH8yEzT/Hfp2IzqGNp0+an54TsKfy8hND4Jpwxw04h0aCYqlgqCpzWNe7feMixT+3Ebv+pvfz+MHaBIYJn1RmqBOCAcETRvGVxwjAH75e18X3SNpCwAAANzw0+/n6Qap7bfsw96ss3/OH7zyd3N58LmO5mgQtJkCerYR75yec17CX9gITweE9bFIwReHWJUHWQs/YAaomOBX10wwlfCfX5hclqKZayAsX/ALnQJCeNC18AM1sw86GyxbGYLRxBt+5tYDBYQf/OfXghj74Kh41YEQiuCDBcCqAiE0wQcPgFUBQqiC7w0A6mD4Ne6H0L/am3HtrTsWGhj6JPSVAMCyAdFXga8sAOYFjFUR9Ljj/wGWr29zay5X3AAAAABJRU5ErkJggg=="

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = workspace
local TeleportService = game:GetService("TeleportService")

local _vuOk, VirtualUser = safeCall(function() return game:GetService("VirtualUser") end)
if not _vuOk then VirtualUser = nil end

local LP = Players.LocalPlayer
local WAIT = task.wait
local SPAWN = task.spawn
local DELAY = task.delay

local CFG = {
    Version = "1.4 (No Key)",
}

local PRESETS = {
    ["Dark Blue"] = {
        bg = Color3.fromRGB(28, 28, 30),
        panel = Color3.fromRGB(22, 22, 24),
        card = Color3.fromRGB(44, 44, 46),
        card2 = Color3.fromRGB(58, 58, 60),
        accent = Color3.fromRGB(10, 132, 255),
        accent2 = Color3.fromRGB(100, 210, 255),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(152, 152, 157),
        ok = Color3.fromRGB(48, 209, 88),
        bad = Color3.fromRGB(255, 69, 58),
        warn = Color3.fromRGB(255, 159, 10),
        sep = Color3.fromRGB(68, 68, 72),
    },
    ["macOS Graphite"] = {
        bg = Color3.fromRGB(30, 30, 32),
        panel = Color3.fromRGB(24, 24, 26),
        card = Color3.fromRGB(46, 46, 49),
        card2 = Color3.fromRGB(62, 62, 66),
        accent = Color3.fromRGB(94, 92, 230),
        accent2 = Color3.fromRGB(191, 90, 242),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(152, 152, 157),
        ok = Color3.fromRGB(48, 209, 88),
        bad = Color3.fromRGB(255, 69, 58),
        warn = Color3.fromRGB(255, 214, 10),
        sep = Color3.fromRGB(70, 70, 74),
    },
    ["iPadOS Light"] = {
        bg = Color3.fromRGB(242, 242, 247),
        panel = Color3.fromRGB(232, 232, 237),
        card = Color3.fromRGB(255, 255, 255),
        card2 = Color3.fromRGB(229, 229, 234),
        accent = Color3.fromRGB(0, 122, 255),
        accent2 = Color3.fromRGB(50, 173, 230),
        text = Color3.fromRGB(28, 28, 30),
        dim = Color3.fromRGB(110, 110, 115),
        ok = Color3.fromRGB(52, 199, 89),
        bad = Color3.fromRGB(255, 59, 48),
        warn = Color3.fromRGB(255, 149, 0),
        sep = Color3.fromRGB(209, 209, 214),
    },
    ["Emerald Mint"] = {
        bg = Color3.fromRGB(24, 30, 28),
        panel = Color3.fromRGB(19, 24, 22),
        card = Color3.fromRGB(38, 46, 43),
        card2 = Color3.fromRGB(50, 60, 56),
        accent = Color3.fromRGB(48, 209, 88),
        accent2 = Color3.fromRGB(102, 212, 207),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(152, 165, 160),
        ok = Color3.fromRGB(48, 209, 88),
        bad = Color3.fromRGB(255, 69, 58),
        warn = Color3.fromRGB(255, 214, 10),
        sep = Color3.fromRGB(64, 76, 72),
    },
    ["Crimson Red"] = {
        bg = Color3.fromRGB(32, 24, 26),
        panel = Color3.fromRGB(25, 19, 21),
        card = Color3.fromRGB(48, 38, 40),
        card2 = Color3.fromRGB(64, 50, 53),
        accent = Color3.fromRGB(255, 55, 95),
        accent2 = Color3.fromRGB(255, 100, 130),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(174, 152, 156),
        ok = Color3.fromRGB(48, 209, 88),
        bad = Color3.fromRGB(255, 69, 58),
        warn = Color3.fromRGB(255, 159, 10),
        sep = Color3.fromRGB(78, 62, 65),
    },
    ["Amber Gold"] = {
        bg = Color3.fromRGB(32, 29, 24),
        panel = Color3.fromRGB(25, 23, 19),
        card = Color3.fromRGB(48, 44, 37),
        card2 = Color3.fromRGB(64, 58, 49),
        accent = Color3.fromRGB(255, 159, 10),
        accent2 = Color3.fromRGB(255, 214, 10),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(174, 166, 152),
        ok = Color3.fromRGB(48, 209, 88),
        bad = Color3.fromRGB(255, 69, 58),
        warn = Color3.fromRGB(255, 214, 10),
        sep = Color3.fromRGB(78, 72, 62),
    },
}

local THEME = {}
for k, v in pairs(PRESETS["Dark Blue"]) do
    THEME[k] = v
end

-- ============================================================
-- TRẠNG THÁI CHỨC NĂNG (ĐÃ XOÁ HOÀN TOÀN BRING MOB & NO KEY)
-- ============================================================
local State = {
    -- 1. AUTO FARM LEVEL & MASTERY
    Farm = false,
    AutoQuest = true,
    FarmMode = "Level", -- "Level" / "Mastery"
    MasteryWeaponType = "Blox Fruit", -- "Blox Fruit" / "Sword" / "Gun"
    MasteryHealthPct = 25,
    MasterySkills = { Z = true, X = true, C = true, V = false },
    SelectedWeaponType = "Melee", -- Melee / Sword / Blox Fruit / Gun
    HoverHeight = 14,
    TweenSpeed = 290,
    AutoAttack = false,
    FastAttackDelay = 0.08,

    -- 2. AUTO FARM XƯƠNG (BONE - SEA 3)
    AutoFarmBone = false,
    AutoTradeBone = false,
    BoneTradeThreshold = 50,

    -- 3. AUTO KATAKURI / CAKE PRINCE / DOUGH KING
    AutoCakePrince = false,
    AutoSpawnCakeBoss = true,
    HopIfNoCakeBoss = false,

    -- 4. AUTO UP TỘC V4 & MIRAGE ISLAND & GREAT TREE
    AutoRaceV3 = false,
    AutoRaceV4 = false,
    AutoFindMirage = false,
    AutoLookMoon = false,
    AutoCollectGear = false,
    AutoTrialV4 = false,
    AutoKillTrialPlayers = false,

    -- 5. AUTO FARM BOSS & ELITE HUNTER
    AutoBoss = false,
    SelectedBoss = "Tất cả Boss",
    AutoEliteHunter = false,
    HopIfNoBoss = false,

    -- 6. AUTO BOUNTY / HONOR + WHITELIST
    AutoBounty = false,
    BountyTargetName = "",
    BountyWhitelist = {}, -- { [playerName] = true }
    BountyTeam = "Pirates",
    BountyRange = 6000,
    BountyHoverHeight = 18,
    BountySafeHealth = 2500,
    BountySafeModeActive = false,
    BountyUseSkills = true,
    HopIfNoBounty = false,

    -- 7. AUTO RAID / DUNGEON & AWAKEN
    AutoRaid = false,
    AutoBuyChip = false,
    SelectedChip = "Flame",
    AutoAwaken = false,
    KillAuraRaid = false,

    -- 8. AUTO FRUIT & AUTO CHEST (BAY DỊCH CHUYỂN)
    AutoFruit = false,
    AutoStoreFruit = false,
    AutoRandomFruit = false,
    AutoBuyFruitSniper = false,
    SniperFruitName = "Kitsune-Kitsune",
    HopIfNoFruit = false,
    AutoChest = false,
    HopIfNoChest = false,

    -- 9. AUTO SEA EVENTS
    AutoSeaBeast = false,
    AutoTerrorShark = false,
    AutoPirateRaid = false,

    -- 10. ESP (LINE, BOX, HEALTH, COUNT, NAME, LV + MOB, FRUIT, CHEST)
    EspLine = false,
    EspBox = false,
    EspHealth = false,
    EspCount = false,
    EspName = false,
    EspLevel = false,
    EspTextSize = 11,
    ESPMob = false,
    ESPFruit = false,
    ESPChest = false,

    -- 11. PLAYER, MISC & UI
    Fly = false,
    FlySpeed = 70,
    WalkSpeed = 16,
    JumpPower = 50,
    Noclip = false,
    InfJump = false,
    WalkOnWater = false,
    NoStun = false,
    AutoBuso = true,
    AutoObservation = false,
    AutoStats = false,
    StatChoice = "Melee",
    AntiAfk = true,
    AutoRejoin = false,
    UiScale = 100,
    UiPreset = "Dark Blue",
}

local SpawnCF = nil
local flyBV = nil
local flyBG = nil
local DrawingESPStore = {}
local espCountText = nil
local EspStore = {}
local EspStamp = 0
local WaterPlatform = nil

-- Biến điều khiển Bay mượt (Không dùng Teleport CFrame tức thì)
local ActiveFlightGoal = nil
local ActiveFlightToken = 0
local ActiveFlightBodyVel = nil
local CurrentHoverTargetHRP = nil
local CurrentSafeFloatPos = nil

-- Biến chống bấm nhầm khi đang vuốt cuộn ở tab phải (Mobile/Touch + Mouse)
local IsContentScrolling = false
local LastScrollEndTick = 0

local function canActivateControl()
    return (not IsContentScrolling) and ((tick() - LastScrollEndTick) > 0.16)
end

-- ============================================================
-- UI HELPERS (ĐÃ FIX VUỐT CHỌN CHỨC NĂNG Ở TAB PHẢI)
-- ============================================================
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

local function guiParent()
    local ok, hui = safeCall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local ok2, cg = safeCall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local Screen = new("ScreenGui", {
    Name = "AGYHub",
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
            if delta.Magnitude > 6 then moved = true end
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved and onTap then onTap() end
            dragging = false
            moved = false
        end
    end)
end

local function makeDraggable(frame, handle)
    makeDraggableTapSafe(frame, handle, nil)
end

-- Helper bắt thao tác Chạm / Click an toàn với ScrollFrame (không kích hoạt khi đang vuốt cuộn)
local function bindTapSafe(btn, onTap)
    local pressPos = nil
    local pressTime = 0
    local moved = false
    local activeInput = nil

    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            activeInput = input
            pressPos = input.Position
            pressTime = tick()
            moved = false
        end
    end)

    btn.InputChanged:Connect(function(input)
        if activeInput and pressPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if (input.Position - pressPos).Magnitude > 8 then
                moved = true
            end
        end
    end)

    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if activeInput and pressPos then
                local dist = (input.Position - pressPos).Magnitude
                local dur = tick() - pressTime
                if not moved and dist <= 8 and dur < 0.7 and canActivateControl() then
                    onTap()
                end
            end
            activeInput = nil
            pressPos = nil
            moved = false
        end
    end)
end

-- ============================================================
-- UI COMPONENTS
-- ============================================================
local function sectionLabel(parent, text)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
    }, parent)
    new("TextLabel", {
        Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.new(0, 6, 0, 2),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 10.5,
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
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)
    stroke(row, THEME.sep or THEME.dim, 0.72, 1)

    new("TextLabel", {
        Size = UDim2.new(1, -68, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = tostring(text),
    }, row)

    local track = new("Frame", {
        Size = UDim2.new(0, 42, 0, 22),
        Position = UDim2.new(1, -52, 0.5, -11),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
    }, row)
    corner(track, 11)

    local knob = new("Frame", {
        Size = UDim2.new(0, 18, 0, 18),
        Position = UDim2.new(0, 2, 0, 2),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
    }, track)
    corner(knob, 9)

    local on = default and true or false
    local function paint()
        TweenService:Create(track, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = on and THEME.ok or THEME.card2,
            BackgroundTransparency = on and 0 or 0.15,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = on and UDim2.new(1, -20, 0, 2) or UDim2.new(0, 2, 0, 2),
        }):Play()
    end
    paint()

    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)
    bindTapSafe(hit, function()
        on = not on
        paint()
        local ok, err = safeCall(cb, on)
        if not ok and err then notify("Lỗi: " .. tostring(err), false) end
    end)
    return row
end

local function addSlider(parent, text, minV, maxV, default, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 10)
    stroke(row, THEME.sep or THEME.dim, 0.72, 1)

    new("TextLabel", {
        Size = UDim2.new(1, -72, 0, 20),
        Position = UDim2.new(0, 12, 0, 5),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = tostring(text),
    }, row)

    local valueLabel = new("TextLabel", {
        Size = UDim2.new(0, 54, 0, 20),
        Position = UDim2.new(1, -66, 0, 5),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = tostring(default),
    }, row)

    local bar = new("Frame", {
        Size = UDim2.new(1, -24, 0, 4),
        Position = UDim2.new(0, 12, 1, -13),
        BackgroundColor3 = THEME.card2,
        BorderSizePixel = 0,
    }, row)
    corner(bar, 2)
    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = THEME.accent,
        BorderSizePixel = 0,
    }, bar)
    corner(fill, 2)
    local knob = new("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
    }, bar)
    corner(knob, 8)
    stroke(knob, THEME.sep or THEME.dim, 0.65, 1)

    local dragging = false
    local function apply(v, fire)
        v = math.clamp(tonumber(v) or minV, minV, maxV)
        local ratio = (maxV > minV) and ((v - minV) / (maxV - minV)) or 0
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
        Size = UDim2.new(1, 0, 0, 24),
        Position = UDim2.new(0, 0, 0.5, -12),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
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
            if not canActivateControl() then return end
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
        Size = UDim2.new(1, 0, 0, height or 36),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTM,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "   " .. tostring(text),
    }, parent)
    corner(btn, 10)
    stroke(btn, THEME.sep or THEME.dim, 0.72, 1)

    new("TextLabel", {
        Size = UDim2.new(0, 22, 1, 0),
        Position = UDim2.new(1, -26, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 14,
        TextColor3 = THEME.accent2,
        Text = "›",
    }, btn)

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = THEME.card2 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = THEME.card }):Play()
    end)
    bindTapSafe(btn, function()
        local ok, err = safeCall(cb)
        if not ok and err then notify("Lỗi: " .. tostring(err), false) end
    end)
    return btn
end

local function addWide(parent, text, cb)
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = THEME.accent,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = tostring(text),
    }, parent)
    corner(btn, 10)
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.16 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.04 }):Play()
    end)
    bindTapSafe(btn, function()
        local ok, err = safeCall(cb)
        if not ok and err then notify("Lỗi: " .. tostring(err), false) end
    end)
    return btn
end

HUBF = HUBF or {}

local CachedLogoAsset = nil
local function getAGYLogoAsset()
    if CachedLogoAsset then return CachedLogoAsset end
    local ok, asset = safeCall(function()
        if not (writefile and getcustomasset and AVATAR_B64) then return nil end
        local name = "AGYHubLogoA.png"
        safeCall(function() writefile(name, b64decode(AVATAR_B64)) end)
        return getcustomasset(name)
    end)
    if ok and asset then
        CachedLogoAsset = asset
        return asset
    end
    return nil
end

-- ============================================================
-- BACKEND UTILITIES & CORE MOVEMENT (SMOOTH FLIGHT - NO TELEPORT)
-- ============================================================
local function getHRP()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function isAlive(model)
    if not model then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    local r = model:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end

local function getPlayerLevelOf(plr)
    local lv = 1
    safeCall(function()
        local data = plr and plr:FindFirstChild("Data")
        local levelObj = data and data:FindFirstChild("Level")
        if levelObj and tonumber(levelObj.Value) then
            lv = tonumber(levelObj.Value)
        end
    end)
    return lv
end

local function invokeCommF(...)
    local args = { ... }
    local ok, res = safeCall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local comm = remotes and remotes:FindFirstChild("CommF_")
        if not comm then error("missing CommF_") end
        return comm:InvokeServer(unpack(args))
    end)
    return ok, res
end

local function stopAutoFlight()
    ActiveFlightGoal = nil
    ActiveFlightToken = ActiveFlightToken + 1
    if ActiveFlightBodyVel then
        safeCall(function() ActiveFlightBodyVel:Destroy() end)
        ActiveFlightBodyVel = nil
    end
end

local function ensureFlightBodyVel(hrp)
    if not hrp then return nil end
    if ActiveFlightBodyVel and ActiveFlightBodyVel.Parent == hrp then
        return ActiveFlightBodyVel
    end
    if ActiveFlightBodyVel then
        safeCall(function() ActiveFlightBodyVel:Destroy() end)
    end
    ActiveFlightBodyVel = new("BodyVelocity", {
        Name = "AGY_AutoFlightVel",
        MaxForce = Vector3.new(9e5, 9e5, 9e5),
        Velocity = Vector3.zero,
        Parent = hrp,
    })
    return ActiveFlightBodyVel
end

local function flyStepToward(goalPos, arrivalDist)
    local hrp = getHRP()
    local hum = getHum()
    if not hrp or not hum or hum.Health <= 0 or not goalPos then
        return false
    end

    if hum.PlatformStand and not State.Fly then
        hum.PlatformStand = false
    end
    if hum.Sit then
        hum.Sit = false
    end

    local offset = goalPos - hrp.Position
    local dist = offset.Magnitude
    local reach = arrivalDist or 10

    if dist <= reach then
        if ActiveFlightBodyVel then
            ActiveFlightBodyVel.Velocity = Vector3.zero
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    local bv = ensureFlightBodyVel(hrp)
    local speed = math.clamp(State.TweenSpeed or 290, 120, 420)
    if dist < 45 then
        speed = math.max(95, dist * 4.5)
    end
    local dir = offset.Unit
    if bv then
        bv.Velocity = dir * speed
    end
    hrp.AssemblyLinearVelocity = dir * speed
    return false
end

local function flyToPositionAsync(targetPos, label, arrivalDist, onArrived)
    if not targetPos then return end
    stopAutoFlight()
    local token = ActiveFlightToken
    ActiveFlightGoal = targetPos
    if label then
        notify("Đang bay tới: " .. tostring(label) .. "...", true)
    end
    SPAWN(function()
        local startTick = tick()
        while ActiveFlightToken == token and ActiveFlightGoal do
            local hrp = getHRP()
            local hum = getHum()
            if not hrp or not hum or hum.Health <= 0 then
                break
            end
            if tick() - startTick > 60 then
                break
            end
            local arrived = flyStepToward(ActiveFlightGoal, arrivalDist or 8)
            if arrived then
                if label then
                    notify("Đã tới: " .. tostring(label), true)
                end
                if onArrived then
                    safeCall(onArrived)
                end
                break
            end
            RunService.Heartbeat:Wait()
        end
        if ActiveFlightToken == token then
            stopAutoFlight()
        end
    end)
end

local function flyToGreatTreeRaceRoom()
    local myHrp = getHRP()
    if not myHrp then
        notify("Chưa tìm thấy nhân vật", false)
        return
    end
    local greatTreeTopPos = Vector3.new(2681, 1682, -7190)
    local templePortalPos = Vector3.new(28612, 14897, 105)

    if (myHrp.Position - templePortalPos).Magnitude < 2500 then
        flyToPositionAsync(Vector3.new(28286, 14896, 102), "Phòng Tộc (Temple of Time)", 8)
        return
    end

    flyToPositionAsync(greatTreeTopPos, "Đỉnh Cây Đại Thụ (Great Tree)", 10, function()
        WAIT(0.35)
        invokeCommF("RaceV4Progress", "Check")
        invokeCommF("RaceV4Progress", "Teleport")
        local port = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("GreatTree")
        if port then
            for _, d in ipairs(port:GetDescendants()) do
                if d:IsA("BasePart") and (string.find(string.lower(d.Name), "tele", 1, true) or string.find(string.lower(d.Name), "portal", 1, true)) then
                    flyToPositionAsync(d.Position, "Cổng vào Phòng Tộc", 5)
                    return
                end
            end
        end
    end)
end

-- ============================================================
-- QUÉT QUÁI & BAY LƠ LỬNG TRÊN ĐẦU MỤC TIÊU (ĐÃ XOÁ BRING MOB)
-- ============================================================
local function enemiesFolder()
    return Workspace:FindFirstChild("Enemies")
end

local function aliveMobs(filterName)
    local list = {}
    local f = enemiesFolder()
    if not f then return list end
    local lowerFilter = filterName and string.lower(filterName) or nil
    for _, m in ipairs(f:GetChildren()) do
        if isAlive(m) then
            if not lowerFilter or string.find(string.lower(m.Name), lowerFilter, 1, true) then
                list[#list + 1] = m
            end
        end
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

local function lockHoverAboveTarget(targetHrp, customHeight)
    local myHrp = getHRP()
    local myHum = getHum()
    if not myHrp or not myHum or not targetHrp or not targetHrp.Parent then return end
    if myHum.PlatformStand and not State.Fly then
        myHum.PlatformStand = false
    end
    local h = math.clamp(customHeight or State.HoverHeight or 14, 8, 40)
    local hoverPos = targetHrp.Position + Vector3.new(0, h, 0)
    local dist = (hoverPos - myHrp.Position).Magnitude
    if dist > 18 then
        flyStepToward(hoverPos, 10)
    else
        if ActiveFlightBodyVel then
            ActiveFlightBodyVel.Velocity = Vector3.zero
        end
        myHrp.AssemblyLinearVelocity = Vector3.zero
        myHrp.AssemblyAngularVelocity = Vector3.zero
        local lookFlat = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
        if lookFlat.Magnitude < 0.01 then lookFlat = Vector3.new(0, 0, -1) end
        myHrp.CFrame = CFrame.lookAt(hoverPos, hoverPos + lookFlat.Unit)
    end
end

-- ============================================================
-- VŨ KHÍ, TẤN CÔNG NHANH & MASTERY KILL-SWITCH
-- ============================================================
local function equipWeaponByType(wantTip)
    local c = LP.Character
    if not c then return nil end
    local hum = getHum()
    local currentTool = c:FindFirstChildOfClass("Tool")
    if currentTool and (not wantTip or wantTip == "Any" or tostring(currentTool.ToolTip) == wantTip) then
        return currentTool
    end

    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, item in ipairs(bp:GetChildren()) do
            if item:IsA("Tool") and (not wantTip or wantTip == "Any" or tostring(item.ToolTip) == wantTip) then
                if hum then safeCall(function() hum:EquipTool(item) end) end
                return item
            end
        end
        for _, item in ipairs(bp:GetChildren()) do
            if item:IsA("Tool") then
                local tip = tostring(item.ToolTip or "")
                if tip == "Melee" or tip == "Sword" or tip == "Blox Fruit" or tip == "Gun" or item:FindFirstChild("LeftClickRemote") then
                    if hum then safeCall(function() hum:EquipTool(item) end) end
                    return item
                end
            end
        end
        local anyTool = bp:FindFirstChildOfClass("Tool")
        if anyTool then
            if hum then safeCall(function() hum:EquipTool(anyTool) end) end
            return anyTool
        end
    end
    return currentTool
end

local function castMasterySkills()
    safeCall(function()
        local vim = game:GetService("VirtualInputManager")
        local keyMap = {
            { flag = State.MasterySkills.Z, key = Enum.KeyCode.Z },
            { flag = State.MasterySkills.X, key = Enum.KeyCode.X },
            { flag = State.MasterySkills.C, key = Enum.KeyCode.C },
            { flag = State.MasterySkills.V, key = Enum.KeyCode.V },
        }
        for _, item in ipairs(keyMap) do
            if item.flag then
                vim:SendKeyEvent(true, item.key, false, game)
                WAIT(0.03)
                vim:SendKeyEvent(false, item.key, false, game)
            end
        end
    end)
end

local function performAttackOnTarget(targetModel, forceToolType)
    local c = LP.Character
    local myHrp = getHRP()
    local myHum = getHum()
    if not c or not myHrp or not myHum or myHum.Health <= 0 then return end

    local desiredTool = forceToolType or State.SelectedWeaponType
    if not forceToolType and State.FarmMode == "Mastery" and targetModel and isAlive(targetModel) then
        local tHum = targetModel:FindFirstChildOfClass("Humanoid")
        if tHum and tHum.MaxHealth > 0 then
            local hpPct = (tHum.Health / tHum.MaxHealth) * 100
            if hpPct <= State.MasteryHealthPct then
                desiredTool = State.MasteryWeaponType
                equipWeaponByType(desiredTool)
                castMasterySkills()
            end
        end
    end

    local tool = equipWeaponByType(desiredTool)
    if tool then
        safeCall(function() tool:Activate() end)
    end

    if VirtualUser then
        safeCall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton1(Vector2.new(500, 500))
        end)
    end

    safeCall(function()
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        local regAtk = net and net:FindFirstChild("RE/RegisterAttack")
        local regHit = net and net:FindFirstChild("RE/RegisterHit")
        if regAtk and regHit then
            local hits = {}
            local primaryPart = nil
            if targetModel and isAlive(targetModel) then
                local tHrp = targetModel:FindFirstChild("HumanoidRootPart") or targetModel:FindFirstChild("Head")
                if tHrp then
                    primaryPart = tHrp
                    hits[#hits + 1] = { targetModel, tHrp }
                end
            end
            for _, m in ipairs(aliveMobs()) do
                if m ~= targetModel then
                    local tHrp = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")
                    if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= 75 then
                        if not primaryPart then primaryPart = tHrp end
                        hits[#hits + 1] = { m, tHrp }
                    end
                end
            end
            if #hits > 0 and primaryPart then
                regAtk:FireServer(0)
                regHit:FireServer(primaryPart, hits)
            end
        end
    end)
end

-- ============================================================
-- BẢNG NHIỆM VỤ SEA 1 - 2 - 3 (LEVEL -> QUEST + QUÁI + TỌA ĐỘ)
-- ============================================================
local QUEST_DB = {
    -- SEA 1
    { minLv = 1,    quest = "BanditQuest1",        idx = 1, mob = "Bandit",                npcPos = Vector3.new(1059, 17, 1549),     farmPos = Vector3.new(1145, 25, 1634) },
    { minLv = 10,   quest = "JungleQuest",         idx = 1, mob = "Monkey",                npcPos = Vector3.new(-1598, 37, 153),     farmPos = Vector3.new(-1448, 50, 114) },
    { minLv = 15,   quest = "JungleQuest",         idx = 2, mob = "Gorilla",               npcPos = Vector3.new(-1598, 37, 153),     farmPos = Vector3.new(-1142, 45, -515) },
    { minLv = 30,   quest = "BuggyQuest1",         idx = 1, mob = "Pirate",                npcPos = Vector3.new(-1141, 5, 3831),      farmPos = Vector3.new(-1103, 20, 3896) },
    { minLv = 40,   quest = "BuggyQuest1",         idx = 2, mob = "Brute",                 npcPos = Vector3.new(-1141, 5, 3831),      farmPos = Vector3.new(-1140, 20, 4305) },
    { minLv = 60,   quest = "DesertQuest",         idx = 1, mob = "Desert Bandit",         npcPos = Vector3.new(894, 7, 4392),       farmPos = Vector3.new(924, 15, 4481) },
    { minLv = 75,   quest = "DesertQuest",         idx = 2, mob = "Desert Officer",        npcPos = Vector3.new(894, 7, 4392),       farmPos = Vector3.new(1608, 15, 4371) },
    { minLv = 90,   quest = "SnowQuest",           idx = 1, mob = "Snow Bandit",           npcPos = Vector3.new(1389, 88, -1298),    farmPos = Vector3.new(1354, 95, -1323) },
    { minLv = 100,  quest = "SnowQuest",           idx = 2, mob = "Snowman",               npcPos = Vector3.new(1389, 88, -1298),    farmPos = Vector3.new(1201, 145, -1550) },
    { minLv = 120,  quest = "MarineQuest2",        idx = 1, mob = "Chief Petty Officer",   npcPos = Vector3.new(-5039, 29, 4324),    farmPos = Vector3.new(-4881, 30, 4273) },
    { minLv = 150,  quest = "SkyQuest",            idx = 1, mob = "Sky Bandit",            npcPos = Vector3.new(-4839, 718, -2619),  farmPos = Vector3.new(-4953, 305, -2899) },
    { minLv = 175,  quest = "SkyQuest",            idx = 2, mob = "Dark Master",           npcPos = Vector3.new(-4839, 718, -2619),  farmPos = Vector3.new(-5259, 400, -2277) },
    { minLv = 190,  quest = "PrisonerQuest",       idx = 1, mob = "Prisoner",              npcPos = Vector3.new(5308, 2, 475),       farmPos = Vector3.new(5098, 10, 474) },
    { minLv = 210,  quest = "PrisonerQuest",       idx = 2, mob = "Dangerous Prisoner",    npcPos = Vector3.new(5308, 2, 475),       farmPos = Vector3.new(5654, 25, 866) },
    { minLv = 250,  quest = "ColosseumQuest",      idx = 1, mob = "Toga Warrior",          npcPos = Vector3.new(-1580, 7, -2986),    farmPos = Vector3.new(-1820, 60, -2740) },
    { minLv = 300,  quest = "MagmaQuest",          idx = 1, mob = "Military Soldier",      npcPos = Vector3.new(-5313, 12, 8515),    farmPos = Vector3.new(-5411, 20, 8454) },
    { minLv = 325,  quest = "MagmaQuest",          idx = 2, mob = "Military Spy",          npcPos = Vector3.new(-5313, 12, 8515),    farmPos = Vector3.new(-5802, 95, 8828) },
    { minLv = 375,  quest = "FishmanQuest",        idx = 1, mob = "Fishman Warrior",       npcPos = Vector3.new(61122, 19, 1569),    farmPos = Vector3.new(60878, 25, 1509) },
    { minLv = 400,  quest = "FishmanQuest",        idx = 2, mob = "Fishman Commando",      npcPos = Vector3.new(61122, 19, 1569),    farmPos = Vector3.new(61922, 25, 1493) },
    { minLv = 450,  quest = "SkyExp1Quest",        idx = 1, mob = "God's Guard",           npcPos = Vector3.new(-4721, 845, -1953),  farmPos = Vector3.new(-4710, 855, -1927) },
    { minLv = 475,  quest = "SkyExp1Quest",        idx = 2, mob = "Shanda",                npcPos = Vector3.new(-7859, 5545, -381),  farmPos = Vector3.new(-7678, 5575, -497) },
    { minLv = 525,  quest = "SkyExp2Quest",        idx = 1, mob = "Royal Squad",           npcPos = Vector3.new(-7906, 5636, -1411), farmPos = Vector3.new(-7624, 5665, -1467) },
    { minLv = 550,  quest = "SkyExp2Quest",        idx = 2, mob = "Royal Soldier",         npcPos = Vector3.new(-7906, 5636, -1411), farmPos = Vector3.new(-7836, 5655, -1790) },
    { minLv = 625,  quest = "FountainQuest",       idx = 1, mob = "Galley Pirate",         npcPos = Vector3.new(5259, 39, 4050),     farmPos = Vector3.new(5551, 85, 3930) },
    { minLv = 650,  quest = "FountainQuest",       idx = 2, mob = "Galley Captain",        npcPos = Vector3.new(5259, 39, 4050),     farmPos = Vector3.new(5441, 85, 4950) },
    -- SEA 2
    { minLv = 700,  quest = "Area1Quest",          idx = 1, mob = "Raider",                npcPos = Vector3.new(-429, 73, 1836),     farmPos = Vector3.new(-728, 60, 2345) },
    { minLv = 725,  quest = "Area1Quest",          idx = 2, mob = "Mercenary",             npcPos = Vector3.new(-429, 73, 1836),     farmPos = Vector3.new(-1004, 88, 1496) },
    { minLv = 775,  quest = "Area2Quest",          idx = 1, mob = "Swan Pirate",           npcPos = Vector3.new(638, 73, 918),       farmPos = Vector3.new(1068, 145, 1321) },
    { minLv = 800,  quest = "Area2Quest",          idx = 2, mob = "Factory Staff",         npcPos = Vector3.new(632, 73, 918),       farmPos = Vector3.new(73, 90, -27) },
    { minLv = 875,  quest = "MarineQuest3",        idx = 1, mob = "Marine Lieutenant",     npcPos = Vector3.new(-2440, 73, -3216),   farmPos = Vector3.new(-2821, 80, -3074) },
    { minLv = 900,  quest = "MarineQuest3",        idx = 2, mob = "Marine Captain",        npcPos = Vector3.new(-2440, 73, -3216),   farmPos = Vector3.new(-1861, 88, -3254) },
    { minLv = 950,  quest = "ZombieQuest",         idx = 1, mob = "Zombie",                npcPos = Vector3.new(-5497, 48, -795),    farmPos = Vector3.new(-5657, 85, -928) },
    { minLv = 975,  quest = "ZombieQuest",         idx = 2, mob = "Vampire",               npcPos = Vector3.new(-5497, 48, -795),    farmPos = Vector3.new(-6037, 40, -1340) },
    { minLv = 1000, quest = "SnowMountainQuest",   idx = 1, mob = "Snow Trooper",          npcPos = Vector3.new(609, 401, -5372),    farmPos = Vector3.new(549, 435, -5572) },
    { minLv = 1050, quest = "SnowMountainQuest",   idx = 2, mob = "Winter Warrior",        npcPos = Vector3.new(609, 401, -5372),    farmPos = Vector3.new(1142, 480, -5199) },
    { minLv = 1100, quest = "IceSideQuest",        idx = 1, mob = "Lab Subordinate",       npcPos = Vector3.new(-6064, 16, -4902),   farmPos = Vector3.new(-5707, 25, -4513) },
    { minLv = 1125, quest = "IceSideQuest",        idx = 2, mob = "Horned Warrior",        npcPos = Vector3.new(-6064, 16, -4902),   farmPos = Vector3.new(-6341, 25, -5723) },
    { minLv = 1175, quest = "FireSideQuest",       idx = 1, mob = "Magma Ninja",           npcPos = Vector3.new(-5428, 16, -5299),   farmPos = Vector3.new(-5449, 65, -5920) },
    { minLv = 1200, quest = "FireSideQuest",       idx = 2, mob = "Lava Pirate",           npcPos = Vector3.new(-5428, 16, -5299),   farmPos = Vector3.new(-5213, 65, -4739) },
    { minLv = 1250, quest = "ShipQuest1",          idx = 1, mob = "Ship Deckhand",         npcPos = Vector3.new(1037, 125, 32911),   farmPos = Vector3.new(1212, 160, 33059) },
    { minLv = 1275, quest = "ShipQuest1",          idx = 2, mob = "Ship Engineer",         npcPos = Vector3.new(1037, 125, 32911),   farmPos = Vector3.new(919, 135, 33179) },
    { minLv = 1300, quest = "ShipQuest2",          idx = 1, mob = "Ship Steward",          npcPos = Vector3.new(968, 125, 33244),    farmPos = Vector3.new(919, 138, 33436) },
    { minLv = 1325, quest = "ShipQuest2",          idx = 2, mob = "Ship Officer",          npcPos = Vector3.new(968, 125, 33244),    farmPos = Vector3.new(1036, 190, 33293) },
    { minLv = 1350, quest = "FrostQuest",          idx = 1, mob = "Arctic Warrior",        npcPos = Vector3.new(5667, 27, -6486),    farmPos = Vector3.new(5966, 85, -6179) },
    { minLv = 1375, quest = "FrostQuest",          idx = 2, mob = "Snow Lurker",           npcPos = Vector3.new(5667, 27, -6486),    farmPos = Vector3.new(5407, 78, -6880) },
    { minLv = 1425, quest = "ForgottenQuest",      idx = 1, mob = "Sea Soldier",           npcPos = Vector3.new(-3054, 240, -10142), farmPos = Vector3.new(-3028, 75, -9722) },
    { minLv = 1450, quest = "ForgottenQuest",      idx = 2, mob = "Water Fighter",         npcPos = Vector3.new(-3054, 240, -10142), farmPos = Vector3.new(-3352, 295, -10534) },
    -- SEA 3
    { minLv = 1500, quest = "PiratePortQuest",     idx = 1, mob = "Pirate Millionaire",    npcPos = Vector3.new(-290, 43, 5580),     farmPos = Vector3.new(-245, 55, 5580) },
    { minLv = 1525, quest = "PiratePortQuest",     idx = 2, mob = "Pistol Billionaire",    npcPos = Vector3.new(-290, 43, 5580),     farmPos = Vector3.new(-187, 95, 6013) },
    { minLv = 1575, quest = "AmazonQuest",         idx = 1, mob = "Dragon Crew Warrior",   npcPos = Vector3.new(5832, 51, -1101),    farmPos = Vector3.new(6141, 60, -1340) },
    { minLv = 1600, quest = "AmazonQuest",         idx = 2, mob = "Dragon Crew Archer",    npcPos = Vector3.new(5832, 51, -1101),    farmPos = Vector3.new(6616, 385, -381) },
    { minLv = 1625, quest = "AmazonQuest2",        idx = 1, mob = "Female Islander",       npcPos = Vector3.new(5446, 601, 749),     farmPos = Vector3.new(4685, 780, 1008) },
    { minLv = 1650, quest = "AmazonQuest2",        idx = 2, mob = "Giant Islander",        npcPos = Vector3.new(5446, 601, 749),     farmPos = Vector3.new(4729, 600, -36) },
    { minLv = 1700, quest = "MarineTreeIsland",    idx = 1, mob = "Marine Commodore",      npcPos = Vector3.new(2180, 29, -6740),    farmPos = Vector3.new(2286, 80, -7124) },
    { minLv = 1725, quest = "MarineTreeIsland",    idx = 2, mob = "Marine Rear Admiral",   npcPos = Vector3.new(2180, 29, -6740),    farmPos = Vector3.new(3656, 170, -7001) },
    { minLv = 1775, quest = "DeepForestIsland3",   idx = 1, mob = "Fishman Raider",        npcPos = Vector3.new(-10581, 331, -8757), farmPos = Vector3.new(-10407, 340, -8360) },
    { minLv = 1800, quest = "DeepForestIsland3",   idx = 2, mob = "Fishman Captain",       npcPos = Vector3.new(-10581, 331, -8757), farmPos = Vector3.new(-10994, 360, -9087) },
    { minLv = 1825, quest = "DeepForestIsland",    idx = 1, mob = "Forest Pirate",         npcPos = Vector3.new(-13234, 331, -7625), farmPos = Vector3.new(-13274, 340, -7769) },
    { minLv = 1850, quest = "DeepForestIsland",    idx = 2, mob = "Mythological Pirate",   npcPos = Vector3.new(-13234, 331, -7625), farmPos = Vector3.new(-13680, 510, -6998) },
    { minLv = 1900, quest = "DeepForestIsland2",   idx = 1, mob = "Jungle Pirate",         npcPos = Vector3.new(-12680, 389, -9902), farmPos = Vector3.new(-12256, 340, -10485) },
    { minLv = 1925, quest = "DeepForestIsland2",   idx = 2, mob = "Musketeer Pirate",      npcPos = Vector3.new(-12680, 389, -9902), farmPos = Vector3.new(-13457, 400, -9859) },
    { minLv = 1975, quest = "HauntedQuest1",       idx = 1, mob = "Reborn Skeleton",       npcPos = Vector3.new(-9479, 141, 5566),   farmPos = Vector3.new(-8763, 175, 6168) },
    { minLv = 2000, quest = "HauntedQuest1",       idx = 2, mob = "Living Zombie",         npcPos = Vector3.new(-9479, 141, 5566),   farmPos = Vector3.new(-10144, 148, 5855) },
    { minLv = 2025, quest = "HauntedQuest2",       idx = 1, mob = "Demonic Soul",          npcPos = Vector3.new(-9516, 172, 6078),   farmPos = Vector3.new(-9505, 180, 6158) },
    { minLv = 2050, quest = "HauntedQuest2",       idx = 2, mob = "Posessed Mummy",        npcPos = Vector3.new(-9516, 172, 6078),   farmPos = Vector3.new(-9582, 16, 6205) },
    { minLv = 2075, quest = "NutsIslandQuest",     idx = 1, mob = "Peanut Scout",          npcPos = Vector3.new(-2104, 38, -10194),  farmPos = Vector3.new(-2143, 55, -10029) },
    { minLv = 2100, quest = "NutsIslandQuest",     idx = 2, mob = "Peanut President",      npcPos = Vector3.new(-2104, 38, -10194),  farmPos = Vector3.new(-1859, 48, -10424) },
    { minLv = 2125, quest = "IceCreamIslandQuest", idx = 1, mob = "Ice Cream Chef",      npcPos = Vector3.new(-820, 66, -10965),   farmPos = Vector3.new(-872, 75, -10919) },
    { minLv = 2150, quest = "IceCreamIslandQuest", idx = 2, mob = "Ice Cream Commander", npcPos = Vector3.new(-820, 66, -10965),   farmPos = Vector3.new(-558, 120, -11290) },
    { minLv = 2200, quest = "CakeQuest1",          idx = 1, mob = "Cookie Crafter",        npcPos = Vector3.new(-2021, 38, -12028),  farmPos = Vector3.new(-2374, 48, -12125) },
    { minLv = 2225, quest = "CakeQuest1",          idx = 2, mob = "Cake Guard",            npcPos = Vector3.new(-2021, 38, -12028),  farmPos = Vector3.new(-1598, 50, -12244) },
    { minLv = 2250, quest = "CakeQuest2",          idx = 1, mob = "Baking Staff",          npcPos = Vector3.new(-1927, 38, -12842),  farmPos = Vector3.new(-1887, 85, -12998) },
    { minLv = 2275, quest = "CakeQuest2",          idx = 2, mob = "Head Baker",            npcPos = Vector3.new(-1927, 38, -12842),  farmPos = Vector3.new(-2216, 90, -12878) },
    { minLv = 2300, quest = "ChocQuest1",          idx = 1, mob = "Cocoa Warrior",         npcPos = Vector3.new(233, 25, -12200),    farmPos = Vector3.new(-21, 90, -12238) },
    { minLv = 2325, quest = "ChocQuest1",          idx = 2, mob = "Chocolate Bar Battler", npcPos = Vector3.new(233, 25, -12200),    farmPos = Vector3.new(647, 90, -12551) },
    { minLv = 2350, quest = "ChocQuest2",          idx = 1, mob = "Sweet Thief",           npcPos = Vector3.new(150, 25, -12774),    farmPos = Vector3.new(165, 85, -12600) },
    { minLv = 2375, quest = "ChocQuest2",          idx = 2, mob = "Candy Rebel",           npcPos = Vector3.new(150, 25, -12774),    farmPos = Vector3.new(134, 85, -13005) },
    { minLv = 2400, quest = "CandyQuest1",         idx = 1, mob = "Candy Pirate",          npcPos = Vector3.new(-1150, 20, -14446),  farmPos = Vector3.new(-1310, 35, -14500) },
    { minLv = 2425, quest = "CandyQuest1",         idx = 2, mob = "Snow Demon",            npcPos = Vector3.new(-1150, 20, -14446),  farmPos = Vector3.new(-880, 35, -14500) },
    { minLv = 2450, quest = "TikiQuest1",          idx = 1, mob = "Isle Outlaw",           npcPos = Vector3.new(-16547, 61, -173),   farmPos = Vector3.new(-16442, 125, -264) },
    { minLv = 2475, quest = "TikiQuest1",          idx = 2, mob = "Island Boy",            npcPos = Vector3.new(-16547, 61, -173),   farmPos = Vector3.new(-16901, 95, -192) },
    { minLv = 2500, quest = "TikiQuest2",          idx = 1, mob = "Sun-kissed Warrior",    npcPos = Vector3.new(-16539, 55, 1051),   farmPos = Vector3.new(-16347, 75, 1004) },
    { minLv = 2525, quest = "TikiQuest2",          idx = 2, mob = "Isle Champion",         npcPos = Vector3.new(-16539, 55, 1051),   farmPos = Vector3.new(-16641, 245, 1031) },
    { minLv = 2550, quest = "TikiQuest3",          idx = 1, mob = "Serpent Hunter",        npcPos = Vector3.new(-16665, 105, 1579),  farmPos = Vector3.new(-16521, 115, 1488) },
    { minLv = 2575, quest = "TikiQuest3",          idx = 2, mob = "Skull Slayer",          npcPos = Vector3.new(-16665, 105, 1579),  farmPos = Vector3.new(-16855, 130, 1478) },
}

local function getClosestQuestForLevel(lv)
    local chosen = QUEST_DB[1]
    local bestDiff = math.huge
    for _, q in ipairs(QUEST_DB) do
        if q.minLv <= lv then
            local diff = lv - q.minLv
            if diff < bestDiff then
                bestDiff = diff
                chosen = q
            end
        end
    end
    return chosen
end

local function getQuestUIState(mobName)
    local visible = false
    local matches = false
    local titleText = ""
    safeCall(function()
        local pgui = LP:FindFirstChild("PlayerGui")
        local main = pgui and pgui:FindFirstChild("Main")
        local questFrame = main and main:FindFirstChild("Quest")
        if questFrame and questFrame.Visible then
            local container = questFrame:FindFirstChild("Container")
            local title = container and container:FindFirstChild("QuestTitle")
            local lbl = title and title:FindFirstChild("Title")
            if lbl and type(lbl.Text) == "string" and lbl.Text ~= "" and lbl.Text ~= "Title" then
                visible = true
                titleText = lbl.Text
                if mobName then
                    local lowTitle = string.lower(lbl.Text)
                    local lowMob = string.lower(mobName)
                    if string.find(lowTitle, lowMob, 1, true) then
                        matches = true
                    end
                end
            end
        end
    end)
    return visible, matches, titleText
end

local LastQuestAbandonTick = 0
local LastQuestStartTick = 0
local QuestBypassUntil = 0

local function takeQuestIfNeeded(qData)
    if not State.AutoQuest or not qData then return true end
    if tick() < QuestBypassUntil then return true end

    local isVisible, isMatch = getQuestUIState(qData.mob)
    if isVisible and isMatch then
        return true
    end
    if isVisible and not isMatch then
        if tick() - LastQuestAbandonTick > 1.2 then
            LastQuestAbandonTick = tick()
            invokeCommF("AbandonQuest")
        end
        return false
    end

    local myHrp = getHRP()
    if not myHrp then return false end

    local arrived = flyStepToward(qData.npcPos + Vector3.new(0, 4, 0), 14)
    if not arrived then
        return false
    end

    if tick() - LastQuestStartTick > 0.6 then
        LastQuestStartTick = tick()
        invokeCommF("StartQuest", qData.quest, qData.idx)
        WAIT(0.25)
        local nowVis = getQuestUIState(qData.mob)
        if nowVis then
            return true
        else
            QuestBypassUntil = tick() + 8
            return true
        end
    end
    return false
end

-- ============================================================
-- ESP ĐẦY ĐỦ: LINE, BOX, HEALTH, COUNT, NAME, LV + MOB, FRUIT, CHEST
-- ============================================================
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
    local out = collectByName(Workspace, "fruit", 60)
    for _, v in ipairs(Workspace:GetChildren()) do
        if v:IsA("Tool") and v:FindFirstChild("Handle") and nameHas(v, "fruit") then
            out[#out + 1] = v
        end
    end
    return out
end

local function findChests()
    local out = {}
    for _, v in ipairs(collectByName(Workspace, "chest", 60)) do
        out[#out + 1] = v
    end
    local folder = Workspace:FindFirstChild("Chests")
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

local function espClear(key)
    local e = EspStore[key]
    if not e then return end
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
        Size = UDim2.new(0, 175, 0, 24),
        StudsOffset = Vector3.new(0, height or 3, 0),
        AlwaysOnTop = true,
        MaxDistance = 4000,
        Parent = part,
    })
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = State.EspTextSize or 11,
        TextColor3 = color,
        TextStrokeTransparency = 0.35,
        Text = text,
    }, bb)
    e = { bb = bb, lbl = lbl }
    EspStore[key] = e
    return e
end

local function updateEntityEsp()
    EspStamp = EspStamp + 1
    local stamp = EspStamp
    local myHrp = getHRP()

    local function touch(key, part, color, text, height)
        local e = espEntry(key, part, color, text, height)
        if e then
            e.stamp = stamp
            e.lbl.TextSize = State.EspTextSize or 11
            e.lbl.Text = text
        end
        return e
    end

    if State.ESPMob then
        for _, m in ipairs(aliveMobs()) do
            local hrp = m:FindFirstChild("HumanoidRootPart")
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hrp and hum then
                local dist = myHrp and math.floor((myHrp.Position - hrp.Position).Magnitude) or 0
                touch(m, hrp, Color3.fromRGB(255, 130, 145),
                    string.format("[MOB] %s | %d/%d | %dm", m.Name, math.floor(hum.Health), math.floor(hum.MaxHealth), dist), 3.0)
            end
        end
    end

    if State.ESPFruit then
        for _, f in ipairs(findFruits()) do
            local part = partOf(f)
            if part then
                local dist = myHrp and math.floor((myHrp.Position - part.Position).Magnitude) or 0
                touch(f, part, Color3.fromRGB(140, 255, 120),
                    string.format("[FRUIT] %s | %dm", f.Name, dist), 4.0)
            end
        end
    end

    if State.ESPChest then
        for _, c in ipairs(findChests()) do
            local part = partOf(c)
            if part then
                local dist = myHrp and math.floor((myHrp.Position - part.Position).Magnitude) or 0
                touch(c, part, Color3.fromRGB(255, 220, 100),
                    string.format("[CHEST] %s | %dm", c.Name, dist), 3.2)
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
        local ok4, infoTxt = safeCall(Drawing.new, "Text")
        if ok1 and ok2 and ok3 and ok4 and box and line and hp and infoTxt then
            box.Thickness = 1
            box.Filled = false
            box.Visible = false
            line.Thickness = 1
            line.Visible = false
            hp.Filled = true
            hp.Visible = false
            infoTxt.Size = State.EspTextSize or 11
            infoTxt.Center = true
            infoTxt.Outline = true
            infoTxt.Color = Color3.fromRGB(255, 255, 255)
            infoTxt.Visible = false
            DrawingESPStore[plr] = { Box = box, Line = line, Health = hp, Info = infoTxt }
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
    if espCountText then
        safeCall(function() espCountText:Remove() end)
        espCountText = nil
    end
end

local function updateEspVisuals()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local anyEspOn = State.EspLine or State.EspBox or State.EspHealth or State.EspName or State.EspLevel
    local alivePlayerCount = 0
    local myHrp = getHRP()

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local p_hrp = char and char:FindFirstChild("HumanoidRootPart")
            local p_hum = char and char:FindFirstChildOfClass("Humanoid")
            local head = char and char:FindFirstChild("Head")
            local alive = (p_hrp ~= nil and p_hum ~= nil and p_hum.Health > 0)
            if alive then
                alivePlayerCount = alivePlayerCount + 1
            end

            local esp = GetDrawingESP(plr)
            if esp then
                if not anyEspOn or not alive or not head then
                    ClearDrawingESP(plr)
                else
                    local pos, onScreen = cam:WorldToViewportPoint(p_hrp.Position)
                    if onScreen and pos.Z > 0 then
                        local headP = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                        local legP = cam:WorldToViewportPoint(p_hrp.Position - Vector3.new(0, 3, 0))
                        local h = math.max(10, legP.Y - headP.Y)
                        local w = math.max(6, h / 2)

                        esp.Box.Visible = State.EspBox
                        esp.Box.Size = Vector2.new(w, h)
                        esp.Box.Position = Vector2.new(pos.X - w / 2, headP.Y)
                        esp.Box.Color = State.BountyWhitelist[plr.Name] and THEME.ok or Color3.new(1, 1, 1)
                        esp.Box.Thickness = 1
                        esp.Box.Filled = false

                        esp.Line.Visible = State.EspLine
                        esp.Line.From = Vector2.new(cam.ViewportSize.X / 2, 0)
                        esp.Line.To = Vector2.new(pos.X, headP.Y)
                        esp.Line.Color = State.BountyWhitelist[plr.Name] and THEME.ok or Color3.new(1, 1, 1)
                        esp.Line.Thickness = 1

                        local hpRatio = math.clamp(p_hum.Health / math.max(1, p_hum.MaxHealth), 0, 1)
                        local barH = h * hpRatio
                        esp.Health.Visible = State.EspHealth
                        esp.Health.Size = Vector2.new(2, math.max(1, barH))
                        esp.Health.Position = Vector2.new(pos.X - w / 2 - 5, headP.Y + (h - barH))
                        esp.Health.Color = Color3.fromRGB(0, 255, 0)
                        esp.Health.Filled = true

                        local showInfo = State.EspName or State.EspLevel
                        esp.Info.Visible = showInfo
                        if showInfo then
                            local parts = {}
                            if State.EspName then
                                parts[#parts + 1] = plr.Name
                            end
                            if State.EspLevel then
                                parts[#parts + 1] = "[Lv." .. tostring(getPlayerLevelOf(plr)) .. "]"
                            end
                            local dist = myHrp and math.floor((myHrp.Position - p_hrp.Position).Magnitude) or 0
                            parts[#parts + 1] = "(" .. dist .. "m)"
                            local txtSize = State.EspTextSize or 11
                            esp.Info.Size = txtSize
                            esp.Info.Position = Vector2.new(pos.X, headP.Y - (txtSize + 4))
                            esp.Info.Color = State.BountyWhitelist[plr.Name] and THEME.ok or Color3.fromRGB(255, 255, 255)
                            esp.Info.Text = table.concat(parts, " ")
                        end
                    else
                        ClearDrawingESP(plr)
                    end
                end
            end
        end
    end

    if type(Drawing) == "table" and type(Drawing.new) == "function" then
        if not espCountText then
            local ok, t = safeCall(Drawing.new, "Text")
            if ok and t then
                t.Size = 18
                t.Center = true
                t.Outline = true
                t.Color = Color3.fromRGB(56, 189, 248)
                espCountText = t
            end
        end
        if espCountText then
            espCountText.Visible = State.EspCount
            if State.EspCount then
                espCountText.Position = Vector2.new(cam.ViewportSize.X * 0.5, 42)
                espCountText.Text = string.format("Enemy: %d", alivePlayerCount)
            end
        end
    end
end

-- ============================================================
-- FLY TỰ DO, SERVER HOP, REDEEM CODES & DANH SÁCH ĐẢO
-- ============================================================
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
    flyBV = new("BodyVelocity", {
        MaxForce = Vector3.new(9e5, 9e5, 9e5),
        Velocity = Vector3.zero,
        Parent = hrp,
    })
    flyBG = new("BodyGyro", {
        MaxTorque = Vector3.new(0, 9e5, 0),
        P = 4e4,
        CFrame = hrp.CFrame,
        Parent = hrp,
    })
end

local function updateFly()
    if not State.Fly then return end
    local hrp = getHRP()
    local hum = getHum()
    local cam = Workspace.CurrentCamera
    if not hrp or not hum or not cam then return end
    if not flyBV or not flyBV.Parent or not flyBG or not flyBG.Parent then
        startFly()
        return
    end

    if hum.PlatformStand then hum.PlatformStand = false end
    local moveDir = hum.MoveDirection
    local vel = Vector3.zero

    if moveDir.Magnitude > 0.05 then
        local camCF = cam.CFrame
        local flatForward = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
        local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
        if flatForward.Magnitude > 0.001 then flatForward = flatForward.Unit end
        if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit end

        local forwardAmt = moveDir:Dot(flatForward)
        local rightAmt = moveDir:Dot(flatRight)
        local flyDir3D = (camCF.LookVector * forwardAmt) + (camCF.RightVector * rightAmt)
        if flyDir3D.Magnitude > 0.001 then
            vel = flyDir3D.Unit * State.FlySpeed
        end
    end

    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        vel = vel + Vector3.new(0, State.FlySpeed, 0)
    elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        vel = vel - Vector3.new(0, State.FlySpeed, 0)
    end

    flyBV.Velocity = vel
    local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
    if flatLook.Magnitude > 0.01 then
        flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatLook.Unit)
    end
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
            if id ~= game.JobId then
                ids[#ids + 1] = id
            end
        end
        if #ids == 0 then error("no server") end
        local jobId = ids[math.random(1, #ids)]
        TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LP)
    end)
    if not ok then notify("Đổi server thất bại, thử lại sau", false) end
end

local PROMO_CODES = {
    "KITT_RESET", "Sub2CaptainMaui", "SUB2GAMERROBOT_RESET1", "kittgaming",
    "Sub2Fer999", "Enyu_is_Pro", "Magicbus", "JCWK", "Starcodeheo",
    "Bluxxy", "fudd10_v2", "SUB2GAMERROBOT_EXP1", "Sub2NoobMaster123",
    "Sub2UncleKizaru", "Sub2Daigrock", "Axiore", "TantaiGaming",
    "StrawHatMaine", "Sub2OfficialNoobie", "Fudd10", "Bignews",
    "TheGreatAce", "SECRET_ADMIN", "ADMIN_TROLL", "STAFFBATTLE",
    "NOOB2PRO", "DEVSCOOKING", "CODE_SERVICIO", "E_N_Y_U",
}

local function redeemAllCodes()
    SPAWN(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local redeem = remotes and remotes:FindFirstChild("Redeem")
        if not redeem then
            notify("Không tìm thấy Remote nhập Code", false)
            return
        end
        notify("Đang nhập " .. #PROMO_CODES .. " mã code...", true)
        for _, code in ipairs(PROMO_CODES) do
            safeCall(function() redeem:InvokeServer(code) end)
            WAIT(0.15)
        end
        notify("Đã nhập xong toàn bộ Code!", true)
    end)
end

local function travelToSea(seaNum)
    local cmd = (seaNum == 1 and "TravelMain") or (seaNum == 2 and "TravelDressrosa") or (seaNum == 3 and "TravelZou")
    if not cmd then return end
    local ok = invokeCommF(cmd)
    notify(ok and ("Đang chuyển sang Sea " .. seaNum .. "...") or "Không thể chuyển Sea lúc này", ok)
end

local SPECIAL_LOCATIONS_DB = {
    -- SEA 1
    { sea = 1, name = "Blox Fruit Dealer / Gacha (Jungle)", pos = Vector3.new(-1327, 45, 345) },
    { sea = 1, name = "Ability Teacher (Jump / Soru / Haki)", pos = Vector3.new(1347, 38, -1325) },
    { sea = 1, name = "Saber Expert (Jungle)", pos = Vector3.new(-1402, 30, 12) },
    -- SEA 2
    { sea = 2, name = "Quán Café (Kingdom of Rose)", pos = Vector3.new(-380, 75, 298) },
    { sea = 2, name = "Phòng Đổi Trái & Thức Tỉnh (Cafe)", pos = Vector3.new(-385, 75, 255) },
    { sea = 2, name = "Phòng Raid / Law (Hot & Cold)", pos = Vector3.new(-6438, 252, -4501) },
    { sea = 2, name = "Arowe (Nâng Tộc V3 - Green Zone)", pos = Vector3.new(-2152, 74, -3656) },
    -- SEA 3
    { sea = 3, name = "Dinh Thự Mansion (Turtle)", pos = Vector3.new(-12550, 338, -7476) },
    { sea = 3, name = "Lâu Đài Trên Biển (Castle on the Sea)", pos = Vector3.new(-5075, 315, -3150) },
    { sea = 3, name = "Đỉnh Cây Đại Thụ (Great Tree)", pos = Vector3.new(2681, 1682, -7190) },
    { sea = 3, name = "Đền Thời Gian (Temple of Time / V4)", pos = Vector3.new(28286, 14896, 102) },
    { sea = 3, name = "Death King (Đổi Xương - Haunted)", pos = Vector3.new(-9515, 142, 5535) },
    { sea = 3, name = "Elite Hunter NPC (Castle)", pos = Vector3.new(-5418, 314, -2824) },
}

local function flyToNearestFruitOnce()
    local p = getHRP()
    if not p then
        notify("Chưa tìm thấy nhân vật", false)
        return
    end
    local list = findFruits()
    local bestPart, bestName, bestDist
    for _, f in ipairs(list) do
        local part = partOf(f)
        if part then
            local d = (part.Position - p.Position).Magnitude
            if not bestDist or d < bestDist then
                bestPart, bestName, bestDist = part, f.Name, d
            end
        end
    end
    if bestPart then
        flyToPositionAsync(bestPart.Position + Vector3.new(0, 3, 0), "Trái Ác Quỷ: " .. tostring(bestName) .. " (" .. math.floor(bestDist) .. "m)", 5)
    else
        notify("Không tìm thấy Trái Ác Quỷ nào đang rơi trên Map", false)
    end
end

local function flyToNearestChestOnce()
    local p = getHRP()
    if not p then
        notify("Chưa tìm thấy nhân vật", false)
        return
    end
    local list = findChests()
    local bestPart, bestName, bestDist
    for _, c in ipairs(list) do
        local part = partOf(c)
        if part and part.Parent then
            local d = (part.Position - p.Position).Magnitude
            if not bestDist or d < bestDist then
                bestPart, bestName, bestDist = part, c.Name, d
            end
        end
    end
    if bestPart then
        flyToPositionAsync(bestPart.Position + Vector3.new(0, 3, 0), "Rương: " .. tostring(bestName) .. " (" .. math.floor(bestDist) .. "m)", 5)
    else
        notify("Không tìm thấy Rương nào trên Map", false)
    end
end

local ISLAND_DB = {
    -- SEA 1
    { sea = 1, name = "Starter Island (Pirate)",       pos = Vector3.new(1059, 45, 1549) },
    { sea = 1, name = "Marine Starter",                 pos = Vector3.new(-2573, 45, 2046) },
    { sea = 1, name = "Jungle Island",                  pos = Vector3.new(-1598, 65, 153) },
    { sea = 1, name = "Pirate Village (Buggy)",         pos = Vector3.new(-1141, 45, 3831) },
    { sea = 1, name = "Desert Island",                  pos = Vector3.new(894, 45, 4392) },
    { sea = 1, name = "Middle Town",                    pos = Vector3.new(-655, 45, 1575) },
    { sea = 1, name = "Frozen Village (Snow)",          pos = Vector3.new(1389, 115, -1298) },
    { sea = 1, name = "Marine Fortress",                pos = Vector3.new(-5039, 65, 4324) },
    { sea = 1, name = "Skylands (Lower)",               pos = Vector3.new(-4839, 735, -2619) },
    { sea = 1, name = "Skylands (Upper Temple)",        pos = Vector3.new(-7859, 5565, -381) },
    { sea = 1, name = "Prison Island",                  pos = Vector3.new(5308, 45, 475) },
    { sea = 1, name = "Colosseum (Sea 1)",              pos = Vector3.new(-1580, 45, -2986) },
    { sea = 1, name = "Magma Village",                  pos = Vector3.new(-5313, 45, 8515) },
    { sea = 1, name = "Underwater City (Fishman)",      pos = Vector3.new(61122, 45, 1569) },
    { sea = 1, name = "Fountain City (Galley)",         pos = Vector3.new(5259, 65, 4050) },
    -- SEA 2
    { sea = 2, name = "Kingdom of Rose (Café)",         pos = Vector3.new(-380, 95, 255) },
    { sea = 2, name = "Green Zone",                     pos = Vector3.new(-2440, 95, -3216) },
    { sea = 2, name = "Graveyard Island",               pos = Vector3.new(-5497, 75, -795) },
    { sea = 2, name = "Snow Mountain",                  pos = Vector3.new(609, 420, -5372) },
    { sea = 2, name = "Hot and Cold Island",            pos = Vector3.new(-5428, 45, -5299) },
    { sea = 2, name = "Cursed Ship",                    pos = Vector3.new(1037, 150, 32911) },
    { sea = 2, name = "Ice Castle",                     pos = Vector3.new(5667, 55, -6486) },
    { sea = 2, name = "Forgotten Island",               pos = Vector3.new(-3054, 260, -10142) },
    { sea = 2, name = "Dark Arena",                     pos = Vector3.new(3780, 45, -3499) },
    -- SEA 3
    { sea = 3, name = "Port Town",                      pos = Vector3.new(-290, 65, 5580) },
    { sea = 3, name = "Hydra Island",                   pos = Vector3.new(5229, 625, 345) },
    { sea = 3, name = "Great Tree (Cây Đại Thụ)",       pos = Vector3.new(2681, 1682, -7190) },
    { sea = 3, name = "Floating Turtle (Mansion)",      pos = Vector3.new(-12550, 355, -7560) },
    { sea = 3, name = "Castle on the Sea",              pos = Vector3.new(-5075, 330, -3150) },
    { sea = 3, name = "Haunted Castle (Farm Bone)",     pos = Vector3.new(-9516, 185, 6078) },
    { sea = 3, name = "Sea of Treats (Peanut)",         pos = Vector3.new(-2104, 65, -10194) },
    { sea = 3, name = "Cake Land (Cake Prince)",        pos = Vector3.new(-2021, 65, -12028) },
    { sea = 3, name = "Chocolate Land",                 pos = Vector3.new(233, 55, -12200) },
    { sea = 3, name = "Candy Cane Island",              pos = Vector3.new(-1150, 55, -14446) },
    { sea = 3, name = "Tiki Outpost",                   pos = Vector3.new(-16547, 85, -173) },
}

-- ============================================================
-- AUTO BOUNTY + WHITELIST MỤC TIÊU + BAY TRÊN ĐẦU ĐỊCH TRÁNH BỊ ĐẤM
-- ============================================================
local BountyLoopRunning = false

local function getBountyTargets()
    local list = {}
    local myHrp = getHRP()
    if not myHrp then return list end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not State.BountyWhitelist[plr.Name] and plr.Character and isAlive(plr.Character) then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local hasForceField = plr.Character:FindFirstChildOfClass("ForceField") ~= nil
            if hrp and hum and not hasForceField then
                local d = (hrp.Position - myHrp.Position).Magnitude
                local lv = getPlayerLevelOf(plr)
                list[#list + 1] = { plr = plr, char = plr.Character, hrp = hrp, hum = hum, dist = d, lv = lv }
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

local function castBountySkills()
    if not State.BountyUseSkills then return end
    safeCall(function()
        local vim = game:GetService("VirtualInputManager")
        for _, key in ipairs({ Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }) do
            vim:SendKeyEvent(true, key, false, game)
            WAIT(0.03)
            vim:SendKeyEvent(false, key, false, game)
        end
    end)
end

local function bountyStep()
    if not State.AutoBounty then
        State.BountySafeModeActive = false
        CurrentSafeFloatPos = nil
        return
    end
    local myHrp = getHRP()
    local myHum = getHum()
    if not myHrp or not myHum or myHum.Health <= 0 then return end

    local safeThreshold = State.BountySafeHealth
    local resumeThreshold = math.min(myHum.MaxHealth * 0.85, safeThreshold + math.max(500, myHum.MaxHealth * 0.15))

    if safeThreshold > 0 and myHum.Health < safeThreshold and myHum.Health < myHum.MaxHealth * 0.85 then
        if not State.BountySafeModeActive then
            State.BountySafeModeActive = true
            CurrentHoverTargetHRP = nil
            CurrentSafeFloatPos = myHrp.Position + Vector3.new(0, 320, 0)
            notify("Safe Mode: Máu thấp! Đang bay lên cao né đòn...", false)
        end
        return
    elseif State.BountySafeModeActive then
        if myHum.Health >= resumeThreshold then
            State.BountySafeModeActive = false
            CurrentSafeFloatPos = nil
            stopAutoFlight()
            notify("Safe Mode: Đã hồi máu, tiếp tục săn Bounty!", true)
        else
            return
        end
    end

    local targets = getBountyTargets()
    if #targets == 0 then
        CurrentHoverTargetHRP = nil
        if State.HopIfNoBounty then
            notify("Hết mục tiêu Bounty -> Đang đổi server...", true)
            WAIT(1.5)
            serverHop()
        end
        return
    end

    local best = nil
    if State.BountyTargetName ~= "" and not State.BountyWhitelist[State.BountyTargetName] then
        for _, t in ipairs(targets) do
            if t.plr.Name == State.BountyTargetName then
                best = t
                break
            end
        end
    end

    if not best then
        for _, t in ipairs(targets) do
            if t.dist <= State.BountyRange then
                best = t
                break
            end
        end
        if not best then best = targets[1] end
    end

    if best and best.hrp and best.hrp.Parent then
        CurrentHoverTargetHRP = best.hrp
        local hoverHeight = math.clamp(State.BountyHoverHeight or 18, 10, 40)
        local hoverGoal = best.hrp.Position + Vector3.new(0, hoverHeight, 0)
        local dist = (best.hrp.Position - myHrp.Position).Magnitude
        if dist > 45 then
            flyStepToward(hoverGoal, 12)
        else
            lockHoverAboveTarget(best.hrp, hoverHeight)
            performAttackOnTarget(best.char)
            if State.BountyUseSkills then
                castBountySkills()
            end
        end
    else
        CurrentHoverTargetHRP = nil
    end
end

local function startBountyLoop()
    if BountyLoopRunning then return end
    BountyLoopRunning = true
    SPAWN(function()
        while State.AutoBounty do
            safeCall(bountyStep)
            WAIT(math.max(0.06, State.FastAttackDelay))
        end
        BountyLoopRunning = false
        CurrentHoverTargetHRP = nil
        State.BountySafeModeActive = false
        CurrentSafeFloatPos = nil
        stopAutoFlight()
    end)
end

-- ============================================================
-- RAID, MELEE & TỘC V4 / MIRAGE ISLAND
-- ============================================================
local MELEE_LIST = {
    { label = "Black Leg (Dark Step)", cmd = "BuyBlackLeg" },
    { label = "Electro", cmd = "BuyElectro" },
    { label = "Fishman Karate", cmd = "BuyFishmanKarate" },
    { label = "Dragon Claw", cmd = "BlackbeardReward", arg2 = "DragonClaw", arg3 = "2" },
    { label = "Superhuman", cmd = "BuySuperhuman" },
    { label = "Death Step", cmd = "BuyDeathStep" },
    { label = "Sharkman Karate", cmd = "BuySharkmanKarate" },
    { label = "Electric Claw", cmd = "BuyElectricClaw" },
    { label = "Dragon Talon", cmd = "BuyDragonTalon" },
    { label = "Godhuman", cmd = "BuyGodhuman" },
    { label = "Sanguine Art", cmd = "BuySanguineArt" },
}

local RAID_CHIPS = {
    "Flame", "Ice", "Quake", "Light", "Dark", "Spider",
    "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough",
}

local function flyNextRaidIsland()
    local myHrp = getHRP()
    if not myHrp then return false end
    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    if not locations then return false end
    for i = 5, 1, -1 do
        local isl = locations:FindFirstChild("Island " .. i)
        if isl and isl:IsA("BasePart") then
            flyStepToward(isl.Position + Vector3.new(0, 65, 0), 15)
            return true
        end
    end
    return false
end

local function findMirageIsland()
    local locations = Workspace:FindFirstChild("_WorldOrigin") and Workspace._WorldOrigin:FindFirstChild("Locations")
    if locations then
        local m = locations:FindFirstChild("Mirage Island")
        if m then return m end
    end
    local map = Workspace:FindFirstChild("Map")
    if map then
        local m = map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")
        if m then return m end
    end
    return nil
end

local function findBlueGear()
    local map = Workspace:FindFirstChild("Map")
    local mystic = map and (map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island"))
    if not mystic then return nil end
    for _, obj in ipairs(mystic:GetDescendants()) do
        if obj:IsA("BasePart") and (nameHas(obj, "gear") or (obj.Material == Enum.Material.Neon and obj.Transparency < 0.8 and obj.Size.Magnitude < 12)) then
            return obj
        end
    end
    return nil
end

-- ============================================================
-- DỰNG GIAO DIỆN HUB CHÍNH (NO KEY - MỞ TRỰC TIẾP)
-- ============================================================
local HubFrame, Content, TabBar, FloatOpenBtn, UiScaleObj, ConfirmFrame
local Pages = {}
local TabButtons = {}
local CurrentTab = "farm"
local HubReady = false

local function setHubVisible(visible)
    if not HubFrame then return end
    HubFrame.Visible = visible
    if FloatOpenBtn then FloatOpenBtn.Visible = not visible end
end

local function cleanupAndDestroyHub()
    State.Farm = false
    State.AutoFarmBone = false
    State.AutoTradeBone = false
    State.AutoCakePrince = false
    State.AutoBoss = false
    State.AutoEliteHunter = false
    State.AutoBounty = false
    State.AutoRaid = false
    State.AutoFruit = false
    State.AutoSeaBeast = false
    State.AutoTerrorShark = false
    State.AutoPirateRaid = false
    State.AutoFindMirage = false
    State.AutoLookMoon = false
    State.AutoCollectGear = false
    State.AutoTrialV4 = false
    State.Fly = false
    State.EspLine = false
    State.EspBox = false
    State.EspHealth = false
    State.EspCount = false
    State.EspName = false
    State.EspLevel = false
    State.ESPMob = false
    State.ESPFruit = false
    State.ESPChest = false
    CurrentHoverTargetHRP = nil
    CurrentSafeFloatPos = nil
    stopAutoFlight()
    stopFly()
    RemoveAllDrawingESP()
    for k in pairs(EspStore) do espClear(k) end
    if WaterPlatform then safeCall(function() WaterPlatform:Destroy() end); WaterPlatform = nil end
    safeCall(function() Screen:Destroy() end)
end

local function applyTheme(presetName)
    local p = PRESETS[presetName]
    if not p then return end
    State.UiPreset = presetName
    for k, v in pairs(p) do THEME[k] = v end
    if HubFrame then HubFrame.BackgroundColor3 = THEME.bg end
    if FloatOpenBtn then FloatOpenBtn.BackgroundColor3 = THEME.accent end
    notify("Đã đổi màu UI: " .. presetName, true)
end

local function applyUiScale(pct)
    State.UiScale = math.clamp(pct, 65, 130)
    if UiScaleObj then UiScaleObj.Scale = State.UiScale / 100 end
end

local function bindScrollFrameSafe(scrollFrame)
    if not scrollFrame then return end
    local touchStartPos = nil
    local isTrackingTouch = false

    scrollFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            isTrackingTouch = true
            touchStartPos = input.Position
        end
    end)

    scrollFrame.InputChanged:Connect(function(input)
        if isTrackingTouch and touchStartPos and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            if (input.Position - touchStartPos).Magnitude > 8 then
                IsContentScrolling = true
            end
        end
    end)

    scrollFrame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            if IsContentScrolling then
                LastScrollEndTick = tick()
            end
            IsContentScrolling = false
            isTrackingTouch = false
            touchStartPos = nil
        end
    end)

    scrollFrame:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        LastScrollEndTick = tick()
    end)
end

local function buildHub(info)
    if HubFrame then return end

    FloatOpenBtn = new("TextButton", {
        Name = "FloatOpen",
        Size = UDim2.new(0, 48, 0, 48),
        Position = UDim2.new(0, 16, 0.5, -24),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.text,
        Text = "AGY",
        Visible = false,
        ZIndex = 60,
    }, Screen)
    corner(FloatOpenBtn, 24)
    stroke(FloatOpenBtn, THEME.accent, 0.3, 1.5)
    local floatLogoImg = new("ImageLabel", {
        Size = UDim2.new(1, -6, 1, -6),
        Position = UDim2.new(0, 3, 0, 3),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        Image = "",
        ZIndex = 61,
    }, FloatOpenBtn)
    corner(floatLogoImg, 21)
    SPAWN(function()
        local asset = getAGYLogoAsset()
        if asset then
            floatLogoImg.Image = asset
            FloatOpenBtn.Text = ""
        end
    end)
    makeDraggableTapSafe(FloatOpenBtn, FloatOpenBtn, function() setHubVisible(true) end)

    HubFrame = new("Frame", {
        Name = "Main",
        Size = UDim2.new(0, 615, 0, 395),
        Position = UDim2.new(0.5, -307, 0.5, -197),
        BackgroundColor3 = THEME.bg,
        BackgroundTransparency = 0.03,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = true,
    }, Screen)
    corner(HubFrame, 16)
    stroke(HubFrame, THEME.sep or THEME.dim, 0.45, 1.2)

    UiScaleObj = new("UIScale", { Scale = State.UiScale / 100 }, HubFrame)

    local Side = new("Frame", {
        Size = UDim2.new(0, 184, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = THEME.panel,
        BackgroundTransparency = 0.03,
        BorderSizePixel = 0,
    }, HubFrame)

    new("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = THEME.sep or THEME.dim,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
    }, Side)

    local TopLeftBar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundTransparency = 1,
    }, Side)
    makeDraggable(HubFrame, TopLeftBar)

    local dotSpecs = {
        { color = Color3.fromRGB(255, 95, 86),  x = 14 },
        { color = Color3.fromRGB(255, 189, 46), x = 32 },
        { color = Color3.fromRGB(39, 201, 63),  x = 50 },
    }
    for idx, d in ipairs(dotSpecs) do
        local dotBtn = new("TextButton", {
            Size = UDim2.new(0, 12, 0, 12),
            Position = UDim2.new(0, d.x, 0.5, -6),
            BackgroundColor3 = d.color,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "",
        }, TopLeftBar)
        corner(dotBtn, 6)
        dotBtn.MouseButton1Click:Connect(function()
            if idx == 1 or idx == 2 then
                setHubVisible(false)
                notify("Đã ẩn menu — chạm nút nổi AGY để mở lại", true)
            else
                applyUiScale(100)
                notify("Đã đặt lại kích thước giao diện 100%", true)
            end
        end)
    end

    local ProfileCard = new("Frame", {
        Size = UDim2.new(1, -16, 0, 42),
        Position = UDim2.new(0, 8, 0, 42),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
    }, Side)
    corner(ProfileCard, 10)

    local BadgeCircle = new("Frame", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(0, 7, 0.5, -14),
        BackgroundColor3 = THEME.accent,
        BorderSizePixel = 0,
    }, ProfileCard)
    corner(BadgeCircle, 14)
    local badgeLogoImg = new("ImageLabel", {
        Size = UDim2.new(1, -2, 1, -2),
        Position = UDim2.new(0, 1, 0, 1),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        Image = "",
    }, BadgeCircle)
    corner(badgeLogoImg, 13)
    local badgeFallbackLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 9.5,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "AGY",
    }, BadgeCircle)
    SPAWN(function()
        local asset = getAGYLogoAsset()
        if asset then
            badgeLogoImg.Image = asset
            badgeFallbackLbl.Visible = false
        end
    end)

    new("TextLabel", {
        Size = UDim2.new(1, -42, 0, 16),
        Position = UDim2.new(0, 40, 0, 6),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 11.5,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = LP.DisplayName or LP.Name,
    }, ProfileCard)

    new("TextLabel", {
        Size = UDim2.new(1, -42, 0, 13),
        Position = UDim2.new(0, 40, 0, 22),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 9.5,
        TextColor3 = THEME.ok,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "AGY Hub • No Key",
    }, ProfileCard)

    TabBar = new("ScrollingFrame", {
        Size = UDim2.new(1, -14, 1, -96),
        Position = UDim2.new(0, 7, 0, 90),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = THEME.dim,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, Side)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, TabBar)
    bindScrollFrameSafe(TabBar)

    local RightPane = new("Frame", {
        Size = UDim2.new(1, -184, 1, 0),
        Position = UDim2.new(0, 184, 0, 0),
        BackgroundTransparency = 1,
    }, HubFrame)

    local RightHeader = new("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
    }, RightPane)
    makeDraggable(HubFrame, RightHeader)

    local PageTitleLbl = new("TextLabel", {
        Size = UDim2.new(1, -96, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 15.5,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Auto Farm",
    }, RightHeader)

    local MinPill = new("TextButton", {
        Size = UDim2.new(0, 68, 0, 24),
        Position = UDim2.new(1, -80, 0.5, -12),
        BackgroundColor3 = THEME.card2,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = FONTB,
        TextSize = 10.5,
        TextColor3 = THEME.text,
        Text = "ẨN MENU",
    }, RightHeader)
    corner(MinPill, 8)
    stroke(MinPill, THEME.sep or THEME.dim, 0.55, 1)

    new("Frame", {
        Size = UDim2.new(1, -24, 0, 1),
        Position = UDim2.new(0, 12, 1, -1),
        BackgroundColor3 = THEME.sep or THEME.dim,
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
    }, RightHeader)

    Content = new("ScrollingFrame", {
        Size = UDim2.new(1, -16, 1, -52),
        Position = UDim2.new(0, 10, 0, 48),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = THEME.accent2,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        Active = true,
    }, RightPane)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, Content)
    pad(Content, nil, 0, 4, 0, 12)
    bindScrollFrameSafe(Content)

    ConfirmFrame = new("Frame", {
        Name = "ConfirmClose",
        Size = UDim2.new(0, 290, 0, 140),
        Position = UDim2.new(0.5, -145, 0.5, -70),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.02,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 75,
    }, HubFrame)
    corner(ConfirmFrame, 14)
    stroke(ConfirmFrame, THEME.sep or THEME.dim, 0.4, 1.2)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 22),
        Position = UDim2.new(0, 12, 0, 12),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 13.5,
        TextColor3 = THEME.text,
        Text = "Gỡ hoàn toàn AGY Hub?",
    }, ConfirmFrame)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 34),
        Position = UDim2.new(0, 12, 0, 36),
        BackgroundTransparency = 1,
        Font = FONTM,
        TextSize = 11,
        TextColor3 = THEME.dim,
        TextWrapped = true,
        Text = "Toàn bộ chức năng sẽ dừng và giao diện sẽ bị xóa khỏi màn hình.",
    }, ConfirmFrame)

    local cancelBtn = new("TextButton", {
        Size = UDim2.new(0.5, -16, 0, 34),
        Position = UDim2.new(0, 12, 1, -44),
        BackgroundColor3 = THEME.card2,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = THEME.text,
        Text = "Hủy",
    }, ConfirmFrame)
    corner(cancelBtn, 9)

    local confirmYesBtn = new("TextButton", {
        Size = UDim2.new(0.5, -16, 0, 34),
        Position = UDim2.new(0.5, 4, 1, -44),
        BackgroundColor3 = THEME.bad,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "Gỡ Hub",
    }, ConfirmFrame)
    corner(confirmYesBtn, 9)

    cancelBtn.MouseButton1Click:Connect(function() ConfirmFrame.Visible = false end)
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
        new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
        Pages[key] = page
        return page
    end

    local function addTab(key, label, badgeColor, badgeGlyph)
        local btn = new("TextButton", {
            Size = UDim2.new(1, -2, 0, 33),
            BackgroundColor3 = THEME.accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
        }, TabBar)
        corner(btn, 8)

        local iconBox = new("Frame", {
            Size = UDim2.new(0, 21, 0, 21),
            Position = UDim2.new(0, 7, 0.5, -10.5),
            BackgroundColor3 = badgeColor or THEME.accent,
            BorderSizePixel = 0,
        }, btn)
        corner(iconBox, 6)
        new("TextLabel", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = FONTB,
            TextSize = 10,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = badgeGlyph or "•",
        }, iconBox)

        local titleLbl = new("TextLabel", {
            Size = UDim2.new(1, -38, 1, 0),
            Position = UDim2.new(0, 34, 0, 0),
            BackgroundTransparency = 1,
            Font = FONTM,
            TextSize = 11.5,
            TextColor3 = THEME.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = label,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, btn)

        TabButtons[key] = { btn = btn, lbl = titleLbl, title = label }
        bindTapSafe(btn, function()
            HUBF.switchTab(key)
            PageTitleLbl.Text = label
        end)
    end

    -- ============================================================
    -- TAB 1: AUTO FARM (LEVEL, MASTERY, BONE, CAKE PRINCE, BOSS)
    -- ============================================================
    local farmPage = makePage("farm")
    sectionLabel(farmPage, "1. Auto Farm Level & Mastery")
    addToggle(farmPage, "Bật Auto Farm (Bay mượt trên đầu quái)", State.Farm, function(on)
        State.Farm = on
        if on then
            State.AutoFarmBone = false
            State.AutoCakePrince = false
            State.AutoBoss = false
            State.AutoEliteHunter = false
            notify("Đã bật Auto Farm (" .. State.FarmMode .. ")", true)
        else
            CurrentHoverTargetHRP = nil
            stopAutoFlight()
        end
    end)
    addToggle(farmPage, "Tự nhận nhiệm vụ sát LV (Auto Quest)", State.AutoQuest, function(on)
        State.AutoQuest = on
    end)

    local farmModeLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.accent2,
        Text = "  Chế độ Farm: " .. State.FarmMode .. " | Kết liễu Mastery: " .. State.MasteryWeaponType,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, farmPage)
    addButton(farmPage, "Chế độ: Farm Level", function()
        State.FarmMode = "Level"
        farmModeLbl.Text = "  Chế độ Farm: " .. State.FarmMode .. " | Kết liễu Mastery: " .. State.MasteryWeaponType
        notify("Đã chọn Farm Level", true)
    end, 30)
    addButton(farmPage, "Chế độ: Farm Mastery (Đổi vũ khí/trái khi quái yếu)", function()
        State.FarmMode = "Mastery"
        farmModeLbl.Text = "  Chế độ Farm: " .. State.FarmMode .. " | Kết liễu Mastery: " .. State.MasteryWeaponType
        notify("Đã chọn Farm Mastery", true)
    end, 30)
    for _, mType in ipairs({ "Blox Fruit", "Sword", "Gun" }) do
        addButton(farmPage, "Cày Mastery cho: " .. mType, function()
            State.MasteryWeaponType = mType
            farmModeLbl.Text = "  Chế độ Farm: " .. State.FarmMode .. " | Kết liễu Mastery: " .. State.MasteryWeaponType
            notify("Sẽ đổi sang " .. mType .. " khi quái dưới " .. State.MasteryHealthPct .. "% HP", true)
        end, 28)
    end
    addSlider(farmPage, "Ngưỡng % HP quái để đổi vũ khí Mastery", 10, 60, State.MasteryHealthPct, function(v)
        State.MasteryHealthPct = v
    end)

    sectionLabel(farmPage, "Vị Trí Bay Trên Đầu & Tấn Công")
    addSlider(farmPage, "Độ cao bay ngay trên đầu quái", 8, 35, State.HoverHeight, function(v)
        State.HoverHeight = v
    end)
    addSlider(farmPage, "Tốc độ bay mượt (Tween Speed)", 140, 400, State.TweenSpeed, function(v)
        State.TweenSpeed = v
    end)
    addToggle(farmPage, "Auto Attack (Đánh nhanh liên tục)", State.AutoAttack, function(on)
        State.AutoAttack = on
    end)

    local weaponLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.accent2,
        Text = "  Vũ khí đánh chính: " .. State.SelectedWeaponType,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, farmPage)
    for _, wType in ipairs({ "Melee", "Sword", "Blox Fruit", "Gun" }) do
        addButton(farmPage, "Vũ khí chính: " .. wType, function()
            State.SelectedWeaponType = wType
            weaponLbl.Text = "  Vũ khí đánh chính: " .. wType
            notify("Đã chọn vũ khí: " .. wType, true)
        end, 28)
    end

    sectionLabel(farmPage, "2 & 3. Auto Farm Xương & Katakuri / Cake Prince (Sea 3)")
    addToggle(farmPage, "Auto Farm Xương (Haunted Castle)", State.AutoFarmBone, function(on)
        State.AutoFarmBone = on
        if on then
            State.Farm = false
            State.AutoCakePrince = false
            State.AutoBoss = false
            State.AutoEliteHunter = false
            notify("Bật Auto Farm Xương (Haunted Castle)", true)
        else
            CurrentHoverTargetHRP = nil
            stopAutoFlight()
        end
    end)
    addToggle(farmPage, "Auto Trade Bones (Đổi xương Death King)", State.AutoTradeBone, function(on)
        State.AutoTradeBone = on
    end)
    addToggle(farmPage, "Auto Katakuri / Cake Prince / Dough King", State.AutoCakePrince, function(on)
        State.AutoCakePrince = on
        if on then
            State.Farm = false
            State.AutoFarmBone = false
            State.AutoBoss = false
            State.AutoEliteHunter = false
            notify("Bật Auto Farm Đảo Bánh & Cake Prince", true)
        else
            CurrentHoverTargetHRP = nil
            stopAutoFlight()
        end
    end)
    addToggle(farmPage, "Tự triệu hồi Boss Bánh khi đủ 500 quái", State.AutoSpawnCakeBoss, function(on)
        State.AutoSpawnCakeBoss = on
    end)

    sectionLabel(farmPage, "5. Auto Boss & Elite Hunter")
    addToggle(farmPage, "Auto Săn Elite Hunter (Diablo / Urban / Deandre)", State.AutoEliteHunter, function(on)
        State.AutoEliteHunter = on
        if on then
            State.Farm = false
            State.AutoFarmBone = false
            State.AutoCakePrince = false
            State.AutoBoss = false
            notify("Bật Auto Săn Elite Hunter", true)
        else
            CurrentHoverTargetHRP = nil
            stopAutoFlight()
        end
    end)
    addToggle(farmPage, "Auto Farm Boss đang có trên Server", State.AutoBoss, function(on)
        State.AutoBoss = on
        if on then
            State.Farm = false
            State.AutoFarmBone = false
            State.AutoCakePrince = false
            State.AutoEliteHunter = false
            notify("Bật Auto Săn Boss trên Server", true)
        else
            CurrentHoverTargetHRP = nil
            stopAutoFlight()
        end
    end)
    addToggle(farmPage, "Đổi Server (Hop) nếu hết Boss / Elite", State.HopIfNoBoss, function(on)
        State.HopIfNoBoss = on
    end)

    -- ============================================================
    -- TAB 2: SĂN BOUNTY + WHITELIST NGƯỜI CHƠI
    -- ============================================================
    local bountyPage = makePage("bounty")
    sectionLabel(bountyPage, "6. Auto Farm Bounty / Honor (Bay trên đầu địch)")
    addToggle(bountyPage, "Bật Auto Bounty (Bay trên đầu địch & xả chiêu)", State.AutoBounty, function(on)
        State.AutoBounty = on
        if on then
            State.BountySafeModeActive = false
            CurrentSafeFloatPos = nil
            notify("Auto Bounty đã bật!", true)
            startBountyLoop()
        else
            CurrentHoverTargetHRP = nil
            State.BountySafeModeActive = false
            CurrentSafeFloatPos = nil
            stopAutoFlight()
            notify("Auto Bounty đã tắt", false)
        end
    end)
    addToggle(bountyPage, "Tự tung combo chiêu Z / X / C", State.BountyUseSkills, function(on)
        State.BountyUseSkills = on
    end)
    addToggle(bountyPage, "Đổi Server (Hop) khi hết mục tiêu", State.HopIfNoBounty, function(on)
        State.HopIfNoBounty = on
    end)
    addSlider(bountyPage, "Độ cao bay trên đầu địch (tránh bị đấm)", 10, 40, State.BountyHoverHeight, function(v)
        State.BountyHoverHeight = v
    end)
    addSlider(bountyPage, "Bán kính tìm mục tiêu", 200, 10000, State.BountyRange, function(v)
        State.BountyRange = v
    end)
    addSlider(bountyPage, "Safe Mode: Máu thấp -> bay lên trời né đòn", 0, 12000, State.BountySafeHealth, function(v)
        State.BountySafeHealth = v
    end)

    sectionLabel(bountyPage, "Chọn Mục Tiêu & Whitelist (Bỏ qua không đánh)")
    local selectedTargetLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.accent2,
        Text = "  Mục tiêu: Tự động (Gần nhất, trừ Whitelist)",
        TextXAlignment = Enum.TextXAlignment.Left,
    }, bountyPage)
    corner(selectedTargetLbl, 8)

    local targetListScroll = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 135),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent2,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, bountyPage)
    corner(targetListScroll, 10)
    stroke(targetListScroll, THEME.accent2, 0.8, 1)
    pad(targetListScroll, 5)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, targetListScroll)
    bindScrollFrameSafe(targetListScroll)

    local function refreshBountyTargetList()
        for _, c in ipairs(targetListScroll:GetChildren()) do
            if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end
        end

        local allBtn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundColor3 = THEME.card2,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            Font = FONTB,
            TextSize = 11,
            TextColor3 = THEME.ok,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = "  [TỰ ĐỘNG] Đánh mục tiêu gần nhất (trừ Whitelist)",
        }, targetListScroll)
        corner(allBtn, 7)
        bindTapSafe(allBtn, function()
            State.BountyTargetName = ""
            selectedTargetLbl.Text = "  Mục tiêu: Tự động (Gần nhất, trừ Whitelist)"
            notify("Đã đặt mục tiêu: Tự động gần nhất", true)
        end)

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = THEME.card2,
                    BackgroundTransparency = 0.25,
                    BorderSizePixel = 0,
                }, targetListScroll)
                corner(row, 7)

                local isWL = State.BountyWhitelist[plr.Name] == true
                local lv = getPlayerLevelOf(plr)

                local pinBtn = new("TextButton", {
                    Size = UDim2.new(1, -78, 1, 0),
                    BackgroundTransparency = 1,
                    Font = FONTM,
                    TextSize = 11,
                    TextColor3 = isWL and THEME.dim or THEME.text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = string.format("  %s [Lv.%d]%s", plr.Name, lv, isWL and " (WL)" or ""),
                }, row)
                bindTapSafe(pinBtn, function()
                    if State.BountyWhitelist[plr.Name] then
                        notify(plr.Name .. " đang ở trong Whitelist!", false)
                        return
                    end
                    State.BountyTargetName = plr.Name
                    selectedTargetLbl.Text = "  Mục tiêu khóa: " .. plr.Name
                    notify("Đã khóa mục tiêu: " .. plr.Name, true)
                end)

                local wlBtn = new("TextButton", {
                    Size = UDim2.new(0, 70, 0, 20),
                    Position = UDim2.new(1, -74, 0.5, -10),
                    BackgroundColor3 = isWL and THEME.ok or THEME.card,
                    BorderSizePixel = 0,
                    Font = FONTB,
                    TextSize = 10,
                    TextColor3 = isWL and Color3.fromRGB(255, 255, 255) or THEME.accent2,
                    Text = isWL and "WL: BẬT" or "+ WHITELIST",
                }, row)
                corner(wlBtn, 6)
                bindTapSafe(wlBtn, function()
                    if State.BountyWhitelist[plr.Name] then
                        State.BountyWhitelist[plr.Name] = nil
                        notify("Đã xóa " .. plr.Name .. " khỏi Whitelist", true)
                    else
                        State.BountyWhitelist[plr.Name] = true
                        if State.BountyTargetName == plr.Name then
                            State.BountyTargetName = ""
                            selectedTargetLbl.Text = "  Mục tiêu: Tự động (Gần nhất, trừ Whitelist)"
                        end
                        notify("Đã thêm " .. plr.Name .. " vào Whitelist (không đánh)", true)
                    end
                    refreshBountyTargetList()
                end)
            end
        end
    end
    refreshBountyTargetList()

    addButton(bountyPage, "LÀM MỚI DANH SÁCH NGƯỜI CHƠI & WHITELIST", function()
        refreshBountyTargetList()
        notify("Đã cập nhật danh sách người chơi", true)
    end)
    addButton(bountyPage, "XÓA TOÀN BỘ WHITELIST", function()
        State.BountyWhitelist = {}
        refreshBountyTargetList()
        notify("Đã xóa toàn bộ Whitelist", true)
    end)

    sectionLabel(bountyPage, "Chọn phe (Team)")
    addButton(bountyPage, "PIRATES", function()
        State.BountyTeam = "Pirates"
        invokeCommF("SetTeam", "Pirates")
        notify("Đã chọn phe Pirates", true)
    end)
    addButton(bountyPage, "MARINES", function()
        State.BountyTeam = "Marines"
        invokeCommF("SetTeam", "Marines")
        notify("Đã chọn phe Marines", true)
    end)

    -- ============================================================
    -- TAB 3: BAY TỚI ĐẢO & CÂY ĐẠI THỤ (SMOOTH FLIGHT - NO TELEPORT)
    -- ============================================================
    local tpPage = makePage("teleport")
    sectionLabel(tpPage, "Dịch Chuyển Nhanh (Bay Mượt Tới Trái, Rương & Auto Farm Rương)")
    addToggle(tpPage, "Auto Farm Rương (Bay mượt nhặt toàn bộ Rương)", State.AutoChest, function(on)
        State.AutoChest = on
        if on then
            State.Farm = false
            State.AutoFarmBone = false
            State.AutoCakePrince = false
            notify("Đã bật Auto Farm Rương (Bay mượt)", true)
        else
            stopAutoFlight()
        end
    end)
    addToggle(tpPage, "Đổi Server (Hop) khi nhặt hết Rương", State.HopIfNoChest, function(on)
        State.HopIfNoChest = on
    end)
    addButton(tpPage, "Dịch chuyển (Bay) đến Trái Ác Quỷ gần nhất", function()
        flyToNearestFruitOnce()
    end)
    addButton(tpPage, "Dịch chuyển (Bay) đến Rương gần nhất", function()
        flyToNearestChestOnce()
    end)
    addToggle(tpPage, "Auto Dịch chuyển (Bay) nhặt Trái Ác Quỷ liên tục", State.AutoFruit, function(on)
        State.AutoFruit = on
        if on then
            notify("Đang tự động bay nhặt Trái Ác Quỷ...", true)
        else
            stopAutoFlight()
        end
    end)
    addWide(tpPage, "DỪNG BAY / DỊCH CHUYỂN (STOP FLIGHT)", function()
        State.AutoChest = false
        State.AutoFruit = false
        stopAutoFlight()
        notify("Đã dừng bay dịch chuyển", true)
    end)

    sectionLabel(tpPage, "Dịch Chuyển Khu Vực & NPC Quan Trọng (Bay Mượt)")
    for _, loc in ipairs(SPECIAL_LOCATIONS_DB) do
        addButton(tpPage, string.format("[Sea %d] %s", loc.sea, loc.name), function()
            flyToPositionAsync(loc.pos, loc.name, 10)
        end, 28)
    end

    sectionLabel(tpPage, "Chuyển Sea 1 - 2 - 3")
    addButton(tpPage, "Chuyển sang SEA 1", function() travelToSea(1) end)
    addButton(tpPage, "Chuyển sang SEA 2", function() travelToSea(2) end)
    addButton(tpPage, "Chuyển sang SEA 3", function() travelToSea(3) end)

    sectionLabel(tpPage, "4. Cây Đại Thụ & Đảo Bí Ẩn (Mirage / Race V4)")
    addWide(tpPage, "AUTO BAY LÊN CÂY ĐẠI THỤ -> VÀO PHÒNG LẤY TỘC", function()
        flyToGreatTreeRaceRoom()
    end)
    addButton(tpPage, "Bay tới Đền Thời Gian (Temple of Time)", function()
        flyToPositionAsync(Vector3.new(28286, 14896, 102), "Đền Thời Gian (Race V4)", 10)
    end)
    addToggle(tpPage, "Auto Bay tới Đảo Bí Ẩn (Mirage Island)", State.AutoFindMirage, function(on)
        State.AutoFindMirage = on
        if on then notify("Đang quét Mirage Island...", true) else stopAutoFlight() end
    end)
    addToggle(tpPage, "Auto Nhìn Trăng & Bật Tộc V3 (Mirage)", State.AutoLookMoon, function(on)
        State.AutoLookMoon = on
    end)
    addToggle(tpPage, "Auto Bay Nhặt Bánh Răng (Blue Gear)", State.AutoCollectGear, function(on)
        State.AutoCollectGear = on
        if not on then stopAutoFlight() end
    end)
    addToggle(tpPage, "Auto Vượt Ải Trial V4", State.AutoTrialV4, function(on)
        State.AutoTrialV4 = on
    end)
    addToggle(tpPage, "Auto PvP Cuối Ải Trial V4 (Kill Players)", State.AutoKillTrialPlayers, function(on)
        State.AutoKillTrialPlayers = on
    end)

    sectionLabel(tpPage, "Bay Mượt Tới Các Đảo (Sea 1 - 2 - 3)")
    local selectedSeaFilter = 0
    local islandListScroll = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 145),
        BackgroundColor3 = THEME.card,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = THEME.accent2,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, tpPage)
    corner(islandListScroll, 10)
    stroke(islandListScroll, THEME.accent2, 0.8, 1)
    pad(islandListScroll, 5)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, islandListScroll)
    bindScrollFrameSafe(islandListScroll)

    local function rebuildIslandButtons()
        for _, c in ipairs(islandListScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for _, isl in ipairs(ISLAND_DB) do
            if selectedSeaFilter == 0 or isl.sea == selectedSeaFilter then
                local b = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, 25),
                    BackgroundColor3 = THEME.card2,
                    BackgroundTransparency = 0.2,
                    BorderSizePixel = 0,
                    Font = FONTM,
                    TextSize = 11,
                    TextColor3 = THEME.text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Text = string.format("  [Sea %d] %s", isl.sea, isl.name),
                }, islandListScroll)
                corner(b, 7)
                bindTapSafe(b, function()
                    flyToPositionAsync(isl.pos, isl.name, 12)
                end)
            end
        end
    end
    rebuildIslandButtons()

    addButton(tpPage, "Lọc Đảo: Tất Cả Sea (1 - 2 - 3)", function() selectedSeaFilter = 0; rebuildIslandButtons() end, 28)
    addButton(tpPage, "Lọc Đảo: Chỉ Sea 1", function() selectedSeaFilter = 1; rebuildIslandButtons() end, 28)
    addButton(tpPage, "Lọc Đảo: Chỉ Sea 2", function() selectedSeaFilter = 2; rebuildIslandButtons() end, 28)
    addButton(tpPage, "Lọc Đảo: Chỉ Sea 3", function() selectedSeaFilter = 3; rebuildIslandButtons() end, 28)

    -- ============================================================
    -- TAB 4: RAID, TRÁI ÁC QUỶ & TỘC (MELEE, FRUIT, RAID)
    -- ============================================================
    local raidFruitPage = makePage("raidfruit")
    sectionLabel(raidFruitPage, "7. Auto Raid / Dungeon & Awaken")
    addToggle(raidFruitPage, "Auto Raid (Bay qua đảo & diệt quái Raid)", State.AutoRaid, function(on)
        State.AutoRaid = on
        if on then notify("Auto Raid bật!", true) else stopAutoFlight() end
    end)
    addToggle(raidFruitPage, "Kill Aura Raid (Đánh lan quái Raid)", State.KillAuraRaid, function(on)
        State.KillAuraRaid = on
    end)
    addToggle(raidFruitPage, "Auto Mua Chip Raid (" .. State.SelectedChip .. ")", State.AutoBuyChip, function(on)
        State.AutoBuyChip = on
    end)
    addToggle(raidFruitPage, "Auto Thức Tỉnh Chiêu (Auto Awaken)", State.AutoAwaken, function(on)
        State.AutoAwaken = on
    end)

    local chipLbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = FONTB,
        TextSize = 11,
        TextColor3 = THEME.accent2,
        Text = "  Chip Raid đang chọn: " .. State.SelectedChip,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, raidFruitPage)
    addButton(raidFruitPage, "MUA CHIP RAID ĐANG CHỌN", function()
        local ok = invokeCommF("RaidsNpc", "Select", State.SelectedChip)
        notify(ok and ("Đã mua Chip: " .. State.SelectedChip) or "Lỗi mua Chip", ok)
    end)
    for _, chip in ipairs(RAID_CHIPS) do
        addButton(raidFruitPage, "Chọn Chip: " .. chip, function()
            State.SelectedChip = chip
            chipLbl.Text = "  Chip Raid đang chọn: " .. chip
            notify("Đã chọn Chip Raid: " .. chip, true)
        end, 26)
    end

    sectionLabel(raidFruitPage, "8. Auto Fruit (Nhặt Trái / Store / Random)")
    addToggle(raidFruitPage, "Auto Bay Nhặt Trái Ác Quỷ trên Map", State.AutoFruit, function(on)
        State.AutoFruit = on
        if not on then stopAutoFlight() end
    end)
    addToggle(raidFruitPage, "Auto Cất Trái vào Kho (Store Fruit)", State.AutoStoreFruit, function(on)
        State.AutoStoreFruit = on
    end)
    addToggle(raidFruitPage, "Auto Quay Trái Ngẫu Nhiên (Random Fruit)", State.AutoRandomFruit, function(on)
        State.AutoRandomFruit = on
    end)
    addToggle(raidFruitPage, "Auto Săn Mua Trái Shop (" .. State.SniperFruitName .. ")", State.AutoBuyFruitSniper, function(on)
        State.AutoBuyFruitSniper = on
    end)
    addToggle(raidFruitPage, "Đổi Server (Hop) nếu không có Trái", State.HopIfNoFruit, function(on)
        State.HopIfNoFruit = on
    end)

    sectionLabel(raidFruitPage, "Nâng Cấp Tộc & Mua Võ (Melee)")
    addToggle(raidFruitPage, "Auto Bật Tộc V3 (Phím T)", State.AutoRaceV3, function(on) State.AutoRaceV3 = on end)
    addToggle(raidFruitPage, "Auto Bật Thức Tỉnh V4 (Phím Y)", State.AutoRaceV4, function(on) State.AutoRaceV4 = on end)
    addButton(raidFruitPage, "Đổi Tộc Ngẫu Nhiên (Reroll Race - 3000 Frags)", function()
        local ok = invokeCommF("BlackbeardReward", "Reroll", "2")
        notify(ok and "Đã gửi lệnh đổi tộc" or "Lỗi đổi tộc", ok)
    end)
    for _, mItem in ipairs(MELEE_LIST) do
        addButton(raidFruitPage, "Mua / Lấy Võ: " .. mItem.label, function()
            local ok
            if mItem.arg2 then
                ok = invokeCommF(mItem.cmd, mItem.arg2, mItem.arg3)
            else
                ok = invokeCommF(mItem.cmd)
            end
            notify(ok and ("Đã mua/trang bị: " .. mItem.label) or ("Lỗi: " .. mItem.label), ok)
        end, 28)
    end

    -- ============================================================
    -- TAB 5: SỰ KIỆN BIỂN (SEA EVENTS)
    -- ============================================================
    local seaPage = makePage("sea")
    sectionLabel(seaPage, "9. Auto Sea Events (Bay mượt trên đầu & xả chiêu)")
    addToggle(seaPage, "Auto Săn Sea Beast (bay trên đầu & né đòn)", State.AutoSeaBeast, function(on)
        State.AutoSeaBeast = on
        if on then notify("Đang tìm và săn Sea Beast...", true) else stopAutoFlight() end
    end)
    addToggle(seaPage, "Auto Săn Terror Shark & Quái Biển", State.AutoTerrorShark, function(on)
        State.AutoTerrorShark = on
        if on then notify("Đang tìm và săn Terror Shark...", true) else stopAutoFlight() end
    end)
    addToggle(seaPage, "Auto Pirate Raid (Castle on the Sea)", State.AutoPirateRaid, function(on)
        State.AutoPirateRaid = on
        if not on then stopAutoFlight() end
    end)

    -- ============================================================
    -- TAB 6: ESP (LINE, BOX, HEALTH, COUNT, NAME, LV + MOB, FRUIT, CHEST)
    -- ============================================================
    local visualPage = makePage("visual")
    sectionLabel(visualPage, "10. ESP Người Chơi (Line, Box, Health, Count, Name, Lv)")
    addToggle(visualPage, "ESP Line", State.EspLine, function(on)
        State.EspLine = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Box", State.EspBox, function(on)
        State.EspBox = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Health (Thanh máu)", State.EspHealth, function(on)
        State.EspHealth = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Count (Đếm số người chơi)", State.EspCount, function(on)
        State.EspCount = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Name (Tên người chơi)", State.EspName, function(on)
        State.EspName = on
        updateEspVisuals()
    end)
    addToggle(visualPage, "ESP Level (Cấp độ người chơi)", State.EspLevel, function(on)
        State.EspLevel = on
        updateEspVisuals()
    end)
    addSlider(visualPage, "Kích thước chữ ESP (Name / Lv / Mob / Fruit)", 8, 20, State.EspTextSize, function(v)
        State.EspTextSize = v
        for _, e in pairs(EspStore) do
            if e.lbl then e.lbl.TextSize = v end
        end
        updateEspVisuals()
    end)

    sectionLabel(visualPage, "ESP Quái, Trái Ác Quỷ & Rương")
    addToggle(visualPage, "ESP Quái (Mob)", State.ESPMob, function(on)
        State.ESPMob = on
        if not on then updateEntityEsp() end
    end)
    addToggle(visualPage, "ESP Trái Ác Quỷ (Fruit)", State.ESPFruit, function(on)
        State.ESPFruit = on
        if not on then updateEntityEsp() end
    end)
    addToggle(visualPage, "ESP Rương (Chest)", State.ESPChest, function(on)
        State.ESPChest = on
        if not on then updateEntityEsp() end
    end)

    sectionLabel(visualPage, "Ánh sáng")
    addButton(visualPage, "Fullbright — sáng toàn map", function()
        local ok = safeCall(function()
            Lighting.Brightness = 3
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
        end)
        notify(ok and "Đã bật Fullbright" or "Không chỉnh được ánh sáng", ok)
    end)

    -- ============================================================
    -- TAB 7: NHÂN VẬT & PHỤ TRỢ (STATS, HAKI, FLY, NOCLIP)
    -- ============================================================
    local playerPage = makePage("player")
    sectionLabel(playerPage, "Di chuyển & Nhân vật")
    addSlider(playerPage, "Tốc độ chạy (WalkSpeed)", 16, 300, State.WalkSpeed, function(v)
        State.WalkSpeed = v
        local hum = getHum()
        if hum then hum.WalkSpeed = v end
    end)
    addSlider(playerPage, "Lực nhảy (JumpPower)", 50, 500, State.JumpPower, function(v)
        State.JumpPower = v
        local hum = getHum()
        if hum then
            safeCall(function() hum.UseJumpPower = true end)
            hum.JumpPower = v
        end
    end)
    addToggle(playerPage, "Bay tự do (Fly)", State.Fly, function(on)
        State.Fly = on
        if on then startFly() else stopFly() end
    end)
    addSlider(playerPage, "Tốc độ bay (Fly Speed)", 15, 350, State.FlySpeed, function(v) State.FlySpeed = v end)
    addToggle(playerPage, "Đi trên mặt nước (Walk on Water)", State.WalkOnWater, function(on) State.WalkOnWater = on end)
    addToggle(playerPage, "Chống choáng (No Stun)", State.NoStun, function(on) State.NoStun = on end)
    addToggle(playerPage, "Xuyên vật thể (Noclip)", State.Noclip, function(on) State.Noclip = on end)
    addToggle(playerPage, "Nhảy vô hạn (Infinite Jump)", State.InfJump, function(on) State.InfJump = on end)

    sectionLabel(playerPage, "Auto Haki & Cộng Điểm (Stats)")
    addToggle(playerPage, "Auto Bật Haki Vũ Trang (Buso)", State.AutoBuso, function(on) State.AutoBuso = on end)
    addToggle(playerPage, "Auto Luyện Haki Quan Sát (Observation)", State.AutoObservation, function(on) State.AutoObservation = on end)
    addToggle(playerPage, "Auto Cộng Điểm Stats", State.AutoStats, function(on) State.AutoStats = on end)
    for _, stName in ipairs({ "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }) do
        addButton(playerPage, "Ưu tiên Stats: " .. stName, function()
            State.StatChoice = stName
            notify("Đã chọn Stats ưu tiên: " .. stName, true)
        end, 28)
    end

    -- ============================================================
    -- TAB 8: GIAO DIỆN & CÀI ĐẶT
    -- ============================================================
    local uiPage = makePage("ui")
    sectionLabel(uiPage, "Kích thước UI")
    addSlider(uiPage, "Kích thước UI (%)", 65, 130, State.UiScale, function(v) applyUiScale(v) end)

    sectionLabel(uiPage, "Bảng màu UI")
    local presetOrder = { "Dark Blue", "macOS Graphite", "iPadOS Light", "Emerald Mint", "Crimson Red", "Amber Gold" }
    for _, pName in ipairs(presetOrder) do
        addButton(uiPage, "Màu: " .. pName, function() applyTheme(pName) end, 32)
    end

    local miscPage = makePage("misc")
    sectionLabel(miscPage, "Tiện ích & Server")
    addWide(miscPage, "NHẬP TOÀN BỘ CODE X2 EXP / RESET STATS", redeemAllCodes)
    addToggle(miscPage, "Anti AFK (không bị kick)", State.AntiAfk, function(on) State.AntiAfk = on end)
    addToggle(miscPage, "Auto Rejoin khi chết", State.AutoRejoin, function(on) State.AutoRejoin = on end)
    addButton(miscPage, "ĐỔI SERVER (SERVER HOP)", serverHop)
    addButton(miscPage, "REJOIN SERVER NÀY", function()
        safeCall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end)

    sectionLabel(miscPage, "An toàn Menu")
    local unlockDestroyCount = 0
    local safeUnloadBtn
    safeUnloadBtn = addButton(miscPage, "Mở khóa gỡ Hub (Bấm 3 lần để mở)", function()
        unlockDestroyCount = unlockDestroyCount + 1
        if unlockDestroyCount < 3 then
            safeUnloadBtn.Text = string.format("   Tiếp tục bấm %d lần nữa để gỡ Hub", 3 - unlockDestroyCount)
            notify("Bảo vệ chống bấm nhầm: còn " .. (3 - unlockDestroyCount) .. " lần", true)
        else
            unlockDestroyCount = 0
            safeUnloadBtn.Text = "   Mở khóa gỡ Hub (Bấm 3 lần để mở)"
            if ConfirmFrame then ConfirmFrame.Visible = true end
        end
    end)

    addTab("farm",      "Auto Farm",    Color3.fromRGB(48, 209, 88),   "F")
    addTab("bounty",    "Săn Bounty",   Color3.fromRGB(255, 55, 95),   "B")
    addTab("teleport",  "Dịch Chuyển",  Color3.fromRGB(100, 210, 255), "T")
    addTab("raidfruit", "Raid & Trái",  Color3.fromRGB(191, 90, 242),  "R")
    addTab("sea",       "Sự Kiện Biển", Color3.fromRGB(50, 173, 230),  "W")
    addTab("visual",    "Hiển Thị ESP", Color3.fromRGB(94, 92, 230),   "E")
    addTab("player",    "Nhân Vật",     Color3.fromRGB(10, 132, 255),  "P")
    addTab("ui",        "Giao Diện",    Color3.fromRGB(142, 142, 147), "U")
    addTab("misc",      "Cài Đặt",      Color3.fromRGB(99, 99, 102),   "⚙")

    HUBF.switchTab("farm")
    PageTitleLbl.Text = "Auto Farm"

    MinPill.MouseButton1Click:Connect(function()
        setHubVisible(false)
        notify("Đã thu gọn menu — chạm nút nổi AGY để mở lại", true)
    end)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            setHubVisible(not HubFrame.Visible)
        end
    end)

    HubReady = true
    notify("AGY Hub (No Key) đã sẵn sàng!", true)
end

function HUBF.switchTab(key)
    if not Pages[key] then return end
    CurrentTab = key
    if Content then
        Content.CanvasPosition = Vector2.new(0, 0)
    end
    for k, page in pairs(Pages) do page.Visible = (k == key) end
    for k, data in pairs(TabButtons) do
        local active = (k == key)
        TweenService:Create(data.btn, TweenInfo.new(0.15), {
            BackgroundColor3 = active and THEME.accent or THEME.card,
            BackgroundTransparency = active and 0.16 or 1,
        }):Play()
        if data.lbl then
            data.lbl.TextColor3 = active and Color3.fromRGB(255, 255, 255) or THEME.text
        end
    end
end

function HUBF.open(info)
    if HubReady and HubFrame then
        setHubVisible(true)
        return
    end
    local ok, err = safeCall(buildHub, info)
    if not ok then
        warn("[AGYHub] build loi: " .. tostring(err))
        notify("Lỗi dựng giao diện: " .. tostring(err), false)
    end
end

Players.PlayerRemoving:Connect(function(plr)
    local esp = DrawingESPStore[plr]
    if esp then
        for _, obj in pairs(esp) do safeCall(function() obj:Remove() end) end
        DrawingESPStore[plr] = nil
    end
end)

-- ============================================================
-- VÒNG LẶP HEARTBEAT / RENDERSTEPPED / STEPPED
-- ============================================================
RunService.Heartbeat:Connect(function()
    if State.AutoBounty and State.BountySafeModeActive and CurrentSafeFloatPos then
        flyStepToward(CurrentSafeFloatPos, 10)
        return
    end

    local anyHoverMode = State.Farm or State.AutoBounty or State.AutoFarmBone or State.AutoCakePrince or State.AutoBoss or State.AutoEliteHunter
    if anyHoverMode and CurrentHoverTargetHRP and CurrentHoverTargetHRP.Parent then
        local parentModel = CurrentHoverTargetHRP.Parent
        if isAlive(parentModel) then
            local h = State.AutoBounty and (State.BountyHoverHeight or 18) or (State.HoverHeight or 14)
            lockHoverAboveTarget(CurrentHoverTargetHRP, h)
        else
            CurrentHoverTargetHRP = nil
        end
    end

    if State.WalkOnWater then
        local myHrp = getHRP()
        if myHrp then
            if not WaterPlatform then
                WaterPlatform = new("Part", {
                    Name = "AGY_WaterPlatform",
                    Size = Vector3.new(24, 1, 24),
                    Transparency = 1,
                    Anchored = true,
                    CanCollide = true,
                    Parent = Workspace,
                })
            end
            WaterPlatform.CFrame = CFrame.new(myHrp.Position.X, -3.5, myHrp.Position.Z)
        end
    elseif WaterPlatform then
        safeCall(function() WaterPlatform:Destroy() end)
        WaterPlatform = nil
    end

    if State.NoStun then
        local c = LP.Character
        local hum = getHum()
        if c and hum then
            if hum.WalkSpeed == 0 and State.WalkSpeed > 0 then
                hum.WalkSpeed = State.WalkSpeed
            end
            for _, child in ipairs(c:GetChildren()) do
                if child.Name == "Stun" or child.Name == "Busy" or child.Name == "Knockback" then
                    safeCall(function() child:Destroy() end)
                end
            end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    safeCall(updateFly)
    safeCall(updateEspVisuals)

    if State.AutoLookMoon then
        safeCall(function()
            local cam = Workspace.CurrentCamera
            local moonDir = Lighting:GetMoonDirection()
            if cam and moonDir and moonDir.Magnitude > 0.01 then
                cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + moonDir)
                invokeCommF("Wenlocktoad", "3")
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, Enum.KeyCode.T, false, game)
                vim:SendKeyEvent(false, Enum.KeyCode.T, false, game)
            end
        end)
    end
end)

RunService.Stepped:Connect(function()
    local forceNoclip = State.Noclip or State.Farm or State.AutoBounty or State.AutoFarmBone
        or State.AutoCakePrince or State.AutoBoss or State.AutoEliteHunter
        or State.AutoChest or State.AutoFruit or State.AutoRaid or (ActiveFlightGoal ~= nil)
    if not forceNoclip then return end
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
    if hum then safeCall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
end)

-- ============================================================
-- VÒNG LẶP AUTO FARM CHÍNH (ĐÃ XOÁ BRING MOB)
-- ============================================================
local BONE_MOB_NAMES = {
    ["reborn skeleton"] = true,
    ["living zombie"] = true,
    ["demonic soul"] = true,
    ["posessed mummy"] = true,
}

local CAKE_MOB_NAMES = {
    ["cookie crafter"] = true,
    ["cake guard"] = true,
    ["baking staff"] = true,
    ["head baker"] = true,
    ["cake prince"] = true,
    ["dough king"] = true,
}

local ELITE_BOSS_NAMES = {
    ["diablo"] = true,
    ["urban"] = true,
    ["deandre"] = true,
}

SPAWN(function()
    while WAIT(0.14) do
        if State.Farm then
            safeCall(function()
                local p = getHRP()
                if not p then return end

                if State.AutoBuso and LP.Character and not LP.Character:FindFirstChild("HasBuso") then
                    invokeCommF("Buso")
                end

                local lv = getPlayerLevelOf(LP)
                local qData = getClosestQuestForLevel(lv)
                local questReady = takeQuestIfNeeded(qData)
                if not questReady then
                    CurrentHoverTargetHRP = nil
                    return
                end

                local targetList = aliveMobs(qData and qData.mob or nil)
                if #targetList == 0 then
                    targetList = aliveMobs()
                end

                local mob = nearestFrom(targetList, p.Position)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mr then
                        local horizDist = Vector3.new(mr.Position.X - p.Position.X, 0, mr.Position.Z - p.Position.Z).Magnitude
                        local totalDist = (mr.Position - p.Position).Magnitude
                        if horizDist <= 45 and totalDist <= 75 then
                            CurrentHoverTargetHRP = mr
                            lockHoverAboveTarget(mr, State.HoverHeight)
                            performAttackOnTarget(mob)
                        else
                            CurrentHoverTargetHRP = nil
                            flyStepToward(mr.Position + Vector3.new(0, math.clamp(State.HoverHeight, 8, 35), 0), 10)
                        end
                    end
                else
                    CurrentHoverTargetHRP = nil
                    if qData and qData.farmPos then
                        flyStepToward(qData.farmPos + Vector3.new(0, State.HoverHeight, 0), 12)
                    end
                end
            end)
        elseif State.AutoFarmBone then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                if State.AutoBuso and LP.Character and not LP.Character:FindFirstChild("HasBuso") then
                    invokeCommF("Buso")
                end
                local boneMobs = {}
                for _, m in ipairs(aliveMobs()) do
                    local ln = string.lower(m.Name)
                    for key in pairs(BONE_MOB_NAMES) do
                        if string.find(ln, key, 1, true) then
                            boneMobs[#boneMobs + 1] = m
                            break
                        end
                    end
                end
                local mob = nearestFrom(boneMobs, p.Position)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mr then
                        CurrentHoverTargetHRP = mr
                        local dist = (mr.Position - p.Position).Magnitude
                        if dist <= 60 then
                            lockHoverAboveTarget(mr, State.HoverHeight)
                            performAttackOnTarget(mob)
                        else
                            flyStepToward(mr.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                        end
                    end
                else
                    CurrentHoverTargetHRP = nil
                    flyStepToward(Vector3.new(-9516, 185, 6078), 14)
                end
            end)
        elseif State.AutoCakePrince then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                if State.AutoBuso and LP.Character and not LP.Character:FindFirstChild("HasBuso") then
                    invokeCommF("Buso")
                end
                if State.AutoSpawnCakeBoss then
                    invokeCommF("CakePrinceSpawner", true)
                end
                local cakeMobs = {}
                for _, m in ipairs(aliveMobs()) do
                    local ln = string.lower(m.Name)
                    for key in pairs(CAKE_MOB_NAMES) do
                        if string.find(ln, key, 1, true) then
                            cakeMobs[#cakeMobs + 1] = m
                            break
                        end
                    end
                end
                local mob = nearestFrom(cakeMobs, p.Position)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mr then
                        CurrentHoverTargetHRP = mr
                        local dist = (mr.Position - p.Position).Magnitude
                        if dist <= 60 then
                            lockHoverAboveTarget(mr, State.HoverHeight)
                            performAttackOnTarget(mob)
                        else
                            flyStepToward(mr.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                        end
                    end
                else
                    CurrentHoverTargetHRP = nil
                    flyStepToward(Vector3.new(-2021, 65, -12028), 14)
                end
            end)
        elseif State.AutoEliteHunter then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                invokeCommF("EliteHunter")
                local eliteMobs = {}
                for _, m in ipairs(aliveMobs()) do
                    local ln = string.lower(m.Name)
                    for key in pairs(ELITE_BOSS_NAMES) do
                        if string.find(ln, key, 1, true) then
                            eliteMobs[#eliteMobs + 1] = m
                            break
                        end
                    end
                end
                local mob = nearestFrom(eliteMobs, p.Position)
                if mob then
                    local mr = mob:FindFirstChild("HumanoidRootPart")
                    if mr then
                        CurrentHoverTargetHRP = mr
                        local dist = (mr.Position - p.Position).Magnitude
                        if dist <= 60 then
                            lockHoverAboveTarget(mr, State.HoverHeight)
                            performAttackOnTarget(mob)
                        else
                            flyStepToward(mr.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                        end
                    end
                else
                    CurrentHoverTargetHRP = nil
                    if State.HopIfNoBoss then
                        notify("Không thấy Elite Boss -> Đổi server...", true)
                        WAIT(1.5)
                        serverHop()
                    end
                end
            end)
        elseif State.AutoBoss then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local bosses = {}
                for _, m in ipairs(aliveMobs()) do
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    if hum and hum.MaxHealth >= 85000 then
                        bosses[#bosses + 1] = m
                    end
                end
                local boss = nearestFrom(bosses, p.Position)
                if boss then
                    local br = boss:FindFirstChild("HumanoidRootPart")
                    if br then
                        CurrentHoverTargetHRP = br
                        local dist = (br.Position - p.Position).Magnitude
                        if dist <= 65 then
                            lockHoverAboveTarget(br, State.HoverHeight + 4)
                            performAttackOnTarget(boss)
                        else
                            flyStepToward(br.Position + Vector3.new(0, State.HoverHeight + 4, 0), 12)
                        end
                    end
                else
                    CurrentHoverTargetHRP = nil
                    if State.HopIfNoBoss then
                        notify("Không có Boss trên server -> Đổi server...", true)
                        WAIT(1.5)
                        serverHop()
                    end
                end
            end)
        end
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO ATTACK ĐỘC LẬP
-- ============================================================
SPAWN(function()
    while WAIT(State.FastAttackDelay) do
        if State.AutoAttack then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local nearestMob = nearestFrom(aliveMobs(), p.Position)
                performAttackOnTarget(nearestMob)
            end)
        end
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO FRUIT, MIRAGE GEAR & PHỤ TRỢ (STATS, BONE, HAKI)
-- ============================================================
SPAWN(function()
    while WAIT(0.25) do
        if State.AutoFruit then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local list = findFruits()
                if #list == 0 then
                    if State.HopIfNoFruit then
                        notify("Không có trái trên map -> Đổi server...", true)
                        WAIT(1.5)
                        serverHop()
                    end
                    return
                end
                local best, bd
                for _, f in ipairs(list) do
                    local part = partOf(f)
                    if part then
                        local d = (part.Position - p.Position).Magnitude
                        if not bd or d < bd then best, bd = part, d end
                    end
                end
                if best and bd and bd < 15000 then
                    flyStepToward(best.Position + Vector3.new(0, 3, 0), 5)
                end
            end)
        end

        if State.AutoChest then
            safeCall(function()
                local p = getHRP()
                if not p then return end
                local list = findChests()
                local best, bd
                for _, c in ipairs(list) do
                    local part = partOf(c)
                    if part and part.Parent then
                        local d = (part.Position - p.Position).Magnitude
                        if not bd or d < bd then best, bd = part, d end
                    end
                end
                if best and bd then
                    flyStepToward(best.Position + Vector3.new(0, 2.5, 0), 4)
                elseif State.HopIfNoChest then
                    notify("Đã nhặt hết Rương -> Đang đổi server...", true)
                    WAIT(1.5)
                    serverHop()
                end
            end)
        end

        if State.AutoFindMirage then
            safeCall(function()
                local mirage = findMirageIsland()
                if mirage then
                    local targetPart = mirage:IsA("BasePart") and mirage or mirage:FindFirstChildWhichIsA("BasePart", true)
                    if targetPart then
                        flyStepToward(targetPart.Position + Vector3.new(0, 260, 0), 18)
                    end
                end
            end)
        end

        if State.AutoCollectGear then
            safeCall(function()
                local gear = findBlueGear()
                if gear then
                    flyStepToward(gear.Position + Vector3.new(0, 3, 0), 5)
                end
            end)
        end
    end
end)

SPAWN(function()
    while WAIT(1.2) do
        if State.AutoStoreFruit then
            safeCall(function()
                local containers = { LP.Character, LP:FindFirstChild("Backpack") }
                for _, cont in ipairs(containers) do
                    if cont then
                        for _, item in ipairs(cont:GetChildren()) do
                            if item:IsA("Tool") and string.find(item.Name, "Fruit", 1, true) then
                                local cleanFruit = item.Name:gsub(" Fruit", "")
                                invokeCommF("StoreFruit", cleanFruit .. "-" .. cleanFruit, item)
                            end
                        end
                    end
                end
            end)
        end

        if State.AutoRandomFruit then
            invokeCommF("Cousin", "Buy")
        end

        if State.AutoBuyFruitSniper then
            invokeCommF("BuyFruit", State.SniperFruitName)
        end

        if State.AutoTradeBone then
            invokeCommF("Bones", "Buy", 1, 1)
        end

        if State.AutoObservation then
            safeCall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                WAIT(0.03)
                vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end

        if State.AutoStats then
            safeCall(function()
                local data = LP:FindFirstChild("Data")
                local pts = data and data:FindFirstChild("Points")
                if pts and pts.Value > 0 then
                    invokeCommF("AddPoint", State.StatChoice, pts.Value)
                end
            end)
        end
    end
end)

SPAWN(function()
    while WAIT(0.7) do
        if State.ESPMob or State.ESPFruit or State.ESPChest then
            safeCall(updateEntityEsp)
        end
    end
end)

-- ============================================================
-- VÒNG LẶP AUTO RAID, AWAKEN, TỘC V3/V4 & SEA EVENTS
-- ============================================================
SPAWN(function()
    while WAIT(0.2) do
        if State.AutoRaid or State.KillAuraRaid then
            safeCall(function()
                local myHrp = getHRP()
                if not myHrp then return end
                local mobs = aliveMobs()
                if #mobs > 0 then
                    local best = nearestFrom(mobs, myHrp.Position)
                    if best and State.AutoRaid then
                        local bHrp = best:FindFirstChild("HumanoidRootPart")
                        if bHrp then
                            flyStepToward(bHrp.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                        end
                    end
                    for _, m in ipairs(mobs) do
                        local mHrp = m:FindFirstChild("HumanoidRootPart")
                        local mHum = m:FindFirstChildOfClass("Humanoid")
                        if mHrp and mHum and (mHrp.Position - myHrp.Position).Magnitude <= 120 then
                            performAttackOnTarget(m)
                            if State.KillAuraRaid then
                                safeCall(function() mHum.Health = 0 end)
                            end
                        end
                    end
                elseif State.AutoRaid then
                    flyNextRaidIsland()
                end
            end)
        end

        if State.AutoTrialV4 then
            safeCall(function()
                local myHrp = getHRP()
                if not myHrp then return end
                local mobs = aliveMobs()
                if #mobs > 0 then
                    local best = nearestFrom(mobs, myHrp.Position)
                    if best then
                        local bHrp = best:FindFirstChild("HumanoidRootPart")
                        if bHrp then
                            flyStepToward(bHrp.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                            performAttackOnTarget(best)
                        end
                    end
                elseif State.AutoKillTrialPlayers then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LP and not State.BountyWhitelist[plr.Name] and plr.Character and isAlive(plr.Character) then
                            local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= 450 then
                                flyStepToward(tHrp.Position + Vector3.new(0, State.BountyHoverHeight, 0), 10)
                                performAttackOnTarget(plr.Character)
                                castBountySkills()
                                break
                            end
                        end
                    end
                end
            end)
        end
    end
end)

SPAWN(function()
    while WAIT(1.5) do
        if State.AutoBuyChip then
            invokeCommF("RaidsNpc", "Select", State.SelectedChip)
        end
        if State.AutoAwaken then
            invokeCommF("Awakener", "Check")
            invokeCommF("Awakener", "Awaken")
        end
        if State.AutoRaceV3 then
            invokeCommF("Wenlocktoad", "3")
            safeCall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, Enum.KeyCode.T, false, game)
                WAIT(0.03)
                vim:SendKeyEvent(false, Enum.KeyCode.T, false, game)
            end)
        end
        if State.AutoRaceV4 then
            safeCall(function()
                local bp = LP:FindFirstChild("Backpack")
                local c = LP.Character
                if (bp and bp:FindFirstChild("Awakening")) or (c and c:FindFirstChild("Awakening")) then
                    local vim = game:GetService("VirtualInputManager")
                    vim:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
                    WAIT(0.03)
                    vim:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
                end
            end)
        end
    end
end)

SPAWN(function()
    while WAIT(0.2) do
        if State.AutoSeaBeast or State.AutoTerrorShark then
            safeCall(function()
                local myHrp = getHRP()
                if not myHrp then return end

                if State.AutoSeaBeast then
                    local sbFolder = Workspace:FindFirstChild("SeaBeasts")
                    if sbFolder then
                        for _, sb in ipairs(sbFolder:GetChildren()) do
                            local sbHrp = sb:FindFirstChild("HumanoidRootPart") or sb:FindFirstChildWhichIsA("BasePart")
                            local sbHum = sb:FindFirstChildOfClass("Humanoid")
                            if sbHrp and (not sbHum or sbHum.Health > 0) then
                                flyStepToward(sbHrp.Position + Vector3.new(0, 48, 0), 14)
                                if (sbHrp.Position - myHrp.Position).Magnitude <= 95 then
                                    performAttackOnTarget(sb)
                                    safeCall(function()
                                        local vim = game:GetService("VirtualInputManager")
                                        for _, k in ipairs({ Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }) do
                                            vim:SendKeyEvent(true, k, false, game)
                                            WAIT(0.02)
                                            vim:SendKeyEvent(false, k, false, game)
                                        end
                                    end)
                                end
                                break
                            end
                        end
                    end
                end

                if State.AutoTerrorShark then
                    for _, m in ipairs(aliveMobs()) do
                        local lowerN = string.lower(m.Name)
                        if string.find(lowerN, "terror", 1, true) or string.find(lowerN, "shark", 1, true) or string.find(lowerN, "piranha", 1, true) then
                            local mHrp = m:FindFirstChild("HumanoidRootPart")
                            if mHrp then
                                flyStepToward(mHrp.Position + Vector3.new(0, 24, 0), 12)
                                if (mHrp.Position - myHrp.Position).Magnitude <= 75 then
                                    performAttackOnTarget(m)
                                end
                                break
                            end
                        end
                    end
                end
            end)
        end

        if State.AutoPirateRaid then
            safeCall(function()
                local myHrp = getHRP()
                if not myHrp then return end
                local castlePos = Vector3.new(-5075, 330, -3150)
                local mobs = aliveMobs()
                local foundNearCastle = nil
                for _, m in ipairs(mobs) do
                    local mHrp = m:FindFirstChild("HumanoidRootPart")
                    if mHrp and (mHrp.Position - castlePos).Magnitude < 1200 then
                        foundNearCastle = m
                        break
                    end
                end
                if foundNearCastle then
                    local fHrp = foundNearCastle:FindFirstChild("HumanoidRootPart")
                    flyStepToward(fHrp.Position + Vector3.new(0, State.HoverHeight, 0), 10)
                    if (fHrp.Position - myHrp.Position).Magnitude <= 65 then
                        performAttackOnTarget(foundNearCastle)
                    end
                else
                    flyStepToward(castlePos, 15)
                end
            end)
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
    local hum = getHum()
    if hum then
        hum.WalkSpeed = State.WalkSpeed
        safeCall(function() hum.UseJumpPower = true end)
        hum.JumpPower = State.JumpPower
    end
    if State.Fly then safeCall(startFly) end
    if State.AutoRejoin and char then
        local h = char:WaitForChild("Humanoid", 10)
        if h then
            h.Died:Connect(function()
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
    local hum = getHum()
    if hum then
        hum.WalkSpeed = State.WalkSpeed
        safeCall(function() hum.UseJumpPower = true end)
        hum.JumpPower = State.JumpPower
    end
    if not SpawnCF then
        local hrp2 = getHRP()
        if hrp2 then SpawnCF = hrp2.CFrame + Vector3.new(0, 3, 0) end
    end
end)

-- ============================================================
-- KHỞI CHẠY TRỰC TIẾP HUB (KHÔNG CẦN KEY)
-- ============================================================
HUBF.open({ exp = "No Key" })
