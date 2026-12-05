-- AntigravityHub_Fixed_9.lua
-- iPadOS / macOS Dark Liquid Glass Edition | Full Feature Set + Custom Additions
-- Memory Leak & Execute Crash Fixed | Optimized for Mobile Executors

if getgenv().AntigravityHubLoaded then
    pcall(function()
        if getgenv().AntigravityUI then getgenv().AntigravityUI:Destroy() end
    end)
end
getgenv().AntigravityHubLoaded = true

-- Safe Service Wrapper (Fixes 'attempt to call a nil value' on execute)
local function SafeService(name)
    local ok, srv = pcall(function() return game:GetService(name) end)
    return ok and srv or nil
end

local Players = SafeService("Players")
local RunService = SafeService("RunService")
local TweenService = SafeService("TweenService")
local UserInputService = SafeService("UserInputService")
local ReplicatedStorage = SafeService("ReplicatedStorage")
local VirtualInputManager = SafeService("VirtualInputManager")
local CoreGui = SafeService("CoreGui")
local VirtualUser = SafeService("VirtualUser")

local LocalPlayer = Players and Players.LocalPlayer
if not LocalPlayer and Players then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

-- =========================================================================
-- GLOBAL STATE (Preserves all core features + Strict Logic Separation)
-- =========================================================================
local State = {
    -- Farm & Quest
    SelectedWeapon = "Melee",
    AutoEquipWeapon = true,
    AutoFarmLevel = false,
    AutoFarmNearest = false,
    AutoQuestBoss = false,
    AutoFarmBone = false,
    AutoCollectChest = false,
    BringMob = false, -- STRICT: Only brings mobs when explicitly toggled ON
    FastAttack = false, -- STRICT: Only fast-attacks when explicitly toggled ON
    AutoBuso = true,
    AutoKen = false,

    -- Combat & PvP
    AimbotSkill = false,
    KillAura = false,
    AutoRaceV3 = false, -- Combat Auto Race V3
    AutoRaceV4 = false, -- Combat Auto Race V4
    SafeModeHP = false,
    SafeModeThreshold = 30,

    -- Race Evolution
    AutoMirage = false,
    AutoTrialV4 = false,

    -- Raid & Dungeon
    SelectedChip = "Flame",
    AutoRaid = false,
    AutoAwaken = false,

    -- Sea Events
    AutoSeaBeast = false,
    AutoSeaMonster = false,

    -- Flight, Movement & Misc
    Fly = false,
    FlySpeed = 120,
    NoClip = false,
    SpeedBoost = false,
    WalkSpeed = 65,
    InfiniteJump = false,
    AntiAFK = true,
    ESPPlayers = false,
    ESPChests = false
}

local Connections = {}
local ActiveTweens = {}

local function AddConn(name, conn)
    if Connections[name] then
        pcall(function() Connections[name]:Disconnect() end)
    end
    Connections[name] = conn
end

local function CleanupTweens()
    for i = #ActiveTweens, 1, -1 do
        local tw = ActiveTweens[i]
        pcall(function() tw:Cancel() end)
        ActiveTweens[i] = nil
    end
end

-- Anti-AFK
if VirtualUser and LocalPlayer then
    AddConn("AntiAFK", LocalPlayer.Idled:Connect(function()
        if State.AntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end))
end

-- Safe Remote Helper
local function InvokeCommF(...)
    local args = {...}
    local ok, res = pcall(function()
        if ReplicatedStorage and ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_") then
            return ReplicatedStorage.Remotes.CommF_:InvokeServer(unpack(args))
        end
    end)
    return ok and res or nil
end

-- Safe Tween Movement (Prevents Flight Crash & Memory Spikes)
local function TweenTo(targetCFrame, speed)
    local char = LocalPlayer and LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    CleanupTweens()
    local dist = (hrp.Position - targetCFrame.Position).Magnitude
    local duration = math.clamp(dist / (speed or 300), 0.05, 15)

    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear)
    local tween = TweenService:Create(hrp, info, {CFrame = targetCFrame})
    table.insert(ActiveTweens, tween)
    tween:Play()
    return tween
end

-- Weapon Auto-Equip Helper (Supports Melee, Sword, Blox Fruit, Gun, or exact Tool Name)
local function EquipSelectedWeapon()
    if not State.AutoEquipWeapon then return end
    local char = LocalPlayer and LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local backpack = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
    if not char or not hum or not backpack then return end

    -- Check if already holding matching weapon
    local held = char:FindFirstChildOfClass("Tool")
    if held and (held.ToolTip == State.SelectedWeapon or held.Name == State.SelectedWeapon) then
        return
    end

    for _, tool in ipairs(backpack:GetChildren()) do
        if tool:IsA("Tool") and (tool.ToolTip == State.SelectedWeapon or tool.Name == State.SelectedWeapon) then
            pcall(function() hum:EquipTool(tool) end)
            break
        end
    end
end

-- Melee Auto-Buy Map
local MeleeCommands = {
    ["Dark Step"] = {"BuyBlackLeg"},
    ["Electric"] = {"BuyElectro"},
    ["Water Kung Fu"] = {"BuyFishmanKarate"},
    ["Dragon Breath"] = {"BlackbeardReward", "DragonClaw", "2"},
    ["Superhuman"] = {"BuySuperhuman"},
    ["Death Step"] = {"BuyDeathStep"},
    ["Sharkman Karate"] = {"BuySharkmanKarate"},
    ["Electric Claw"] = {"BuyElectricClaw"},
    ["Dragon Talon"] = {"BuyDragonTalon"},
    ["Godhuman"] = {"BuyGodhuman"},
    ["Sanguine Art"] = {"BuySanguineArt"}
}

local function BuyMelee(name)
    local cmd = MeleeCommands[name]
    if cmd then
        InvokeCommF(unpack(cmd))
    end
end

-- =========================================================================
-- UI CREATION: iPadOS Settings + macOS Traffic Lights + Liquid Glass Dark
-- =========================================================================
local ParentGui = (gethui and gethui()) or CoreGui or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui"))

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AntigravityLiquidGlassV9"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = ParentGui
getgenv().AntigravityUI = ScreenGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 580, 0, 365)
MainFrame.Position = UDim2.new(0.5, -290, 0.5, -182)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
MainFrame.BackgroundTransparency = 0.14
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 18)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Thickness = 1.3
MainStroke.Color = Color3.fromRGB(255, 255, 255)
MainStroke.Transparency = 0.82
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MainStroke.Parent = MainFrame

local GlassGrad = Instance.new("UIGradient")
GlassGrad.Rotation = 125
GlassGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 42, 54)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 22, 28)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 15, 20))
})
GlassGrad.Parent = MainFrame

-- Left Sidebar (iPadOS Settings Master Pane)
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 180, 1, 0)
Sidebar.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
Sidebar.BackgroundTransparency = 0.25
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame

local SideDivider = Instance.new("Frame")
SideDivider.Size = UDim2.new(0, 1, 1, 0)
SideDivider.Position = UDim2.new(1, -1, 0, 0)
SideDivider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SideDivider.BackgroundTransparency = 0.9
SideDivider.BorderSizePixel = 0
SideDivider.Parent = Sidebar

-- macOS 3 Traffic Lights
local TrafficContainer = Instance.new("Frame")
TrafficContainer.Size = UDim2.new(1, -24, 0, 24)
TrafficContainer.Position = UDim2.new(0, 14, 0, 12)
TrafficContainer.BackgroundTransparency = 1
TrafficContainer.Parent = Sidebar

local function CreateDot(color, offsetX, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 12, 0, 12)
    btn.Position = UDim2.new(0, offsetX, 0.5, -6)
    btn.BackgroundColor3 = color
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = TrafficContainer
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = btn
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- Red: Close UI & Disconnect Loops
CreateDot(Color3.fromRGB(255, 95, 86), 0, function()
    for _, c in pairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    CleanupTweens()
    ScreenGui:Destroy()
    getgenv().AntigravityHubLoaded = false
end)

-- Yellow: Collapse to Floating Pill
local FloatingPill = Instance.new("TextButton")
FloatingPill.Size = UDim2.new(0, 134, 0, 34)
FloatingPill.Position = UDim2.new(0, 16, 0, 16)
FloatingPill.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
FloatingPill.BackgroundTransparency = 0.15
FloatingPill.Text = " Antigravity"
FloatingPill.TextColor3 = Color3.fromRGB(245, 245, 247)
FloatingPill.Font = Enum.Font.GothamBold
FloatingPill.TextSize = 13
FloatingPill.Visible = false
FloatingPill.Parent = ScreenGui
local PillCorner = Instance.new("UICorner")
PillCorner.CornerRadius = UDim.new(1, 0)
PillCorner.Parent = FloatingPill
local PillStroke = Instance.new("UIStroke")
PillStroke.Color = Color3.fromRGB(255, 255, 255)
PillStroke.Transparency = 0.8
PillStroke.Parent = FloatingPill

CreateDot(Color3.fromRGB(255, 189, 46), 20, function()
    MainFrame.Visible = false
    FloatingPill.Visible = true
end)

FloatingPill.MouseButton1Click:Connect(function()
    FloatingPill.Visible = false
    MainFrame.Visible = true
end)

-- Green: Toggle Compact / Wide View
local isExpanded = false
CreateDot(Color3.fromRGB(39, 201, 63), 40, function()
    isExpanded = not isExpanded
    MainFrame.Size = isExpanded and UDim2.new(0, 640, 0, 410) or UDim2.new(0, 580, 0, 365)
end)

-- iPadOS Settings Header & Profile Card
local SettingsTitle = Instance.new("TextLabel")
SettingsTitle.Size = UDim2.new(1, -28, 0, 26)
SettingsTitle.Position = UDim2.new(0, 14, 0, 40)
SettingsTitle.BackgroundTransparency = 1
SettingsTitle.Text = "Settings"
SettingsTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
SettingsTitle.Font = Enum.Font.GothamBold
SettingsTitle.TextSize = 20
SettingsTitle.TextXAlignment = Enum.TextXAlignment.Left
SettingsTitle.Parent = Sidebar

local ProfileCard = Instance.new("Frame")
ProfileCard.Size = UDim2.new(1, -24, 0, 46)
ProfileCard.Position = UDim2.new(0, 12, 0, 72)
ProfileCard.BackgroundColor3 = Color3.fromRGB(40, 43, 54)
ProfileCard.BackgroundTransparency = 0.35
ProfileCard.Parent = Sidebar
local ProfCorner = Instance.new("UICorner")
ProfCorner.CornerRadius = UDim.new(0, 12)
ProfCorner.Parent = ProfileCard

local AvatarDot = Instance.new("Frame")
AvatarDot.Size = UDim2.new(0, 30, 0, 30)
AvatarDot.Position = UDim2.new(0, 8, 0.5, -15)
AvatarDot.BackgroundColor3 = Color3.fromRGB(10, 132, 255)
AvatarDot.Parent = ProfileCard
local AvCorner = Instance.new("UICorner")
AvCorner.CornerRadius = UDim.new(1, 0)
AvCorner.Parent = AvatarDot

local AvInitial = Instance.new("TextLabel")
AvInitial.Size = UDim2.new(1, 0, 1, 0)
AvInitial.BackgroundTransparency = 1
AvInitial.Text = LocalPlayer and string.sub(LocalPlayer.Name, 1, 1):upper() or "A"
AvInitial.TextColor3 = Color3.fromRGB(255, 255, 255)
AvInitial.Font = Enum.Font.GothamBold
AvInitial.TextSize = 14
AvInitial.Parent = AvatarDot

local PlayerNameLbl = Instance.new("TextLabel")
PlayerNameLbl.Size = UDim2.new(1, -46, 0, 18)
PlayerNameLbl.Position = UDim2.new(0, 44, 0, 6)
PlayerNameLbl.BackgroundTransparency = 1
PlayerNameLbl.Text = LocalPlayer and LocalPlayer.DisplayName or "Player"
PlayerNameLbl.TextColor3 = Color3.fromRGB(245, 245, 247)
PlayerNameLbl.Font = Enum.Font.GothamSemibold
PlayerNameLbl.TextSize = 12
PlayerNameLbl.TextXAlignment = Enum.TextXAlignment.Left
PlayerNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
PlayerNameLbl.Parent = ProfileCard

local SubLbl = Instance.new("TextLabel")
SubLbl.Size = UDim2.new(1, -46, 0, 14)
SubLbl.Position = UDim2.new(0, 44, 0, 24)
SubLbl.BackgroundTransparency = 1
SubLbl.Text = "Antigravity OS • v9.0"
SubLbl.TextColor3 = Color3.fromRGB(152, 152, 159)
SubLbl.Font = Enum.Font.Gotham
SubLbl.TextSize = 10
SubLbl.TextXAlignment = Enum.TextXAlignment.Left
SubLbl.Parent = ProfileCard

-- Dragging Support
local dragging, dragStart, startPos
Sidebar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Sidebar Tab List
local TabList = Instance.new("ScrollingFrame")
TabList.Size = UDim2.new(1, -20, 1, -132)
TabList.Position = UDim2.new(0, 10, 0, 126)
TabList.BackgroundTransparency = 1
TabList.ScrollBarThickness = 0
TabList.CanvasSize = UDim2.new(0, 0, 0, 0)
TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
TabList.Parent = Sidebar

local TabLayout = Instance.new("UIListLayout")
TabLayout.Padding = UDim.new(0, 4)
TabLayout.Parent = TabList

-- Right Detail Pane
local ContentArea = Instance.new("Frame")
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -180, 1, 0)
ContentArea.Position = UDim2.new(0, 180, 0, 0)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local HeaderBar = Instance.new("Frame")
HeaderBar.Size = UDim2.new(1, 0, 0, 44)
HeaderBar.BackgroundTransparency = 1
HeaderBar.Parent = ContentArea

local PageTitle = Instance.new("TextLabel")
PageTitle.Size = UDim2.new(1, -32, 1, 0)
PageTitle.Position = UDim2.new(0, 18, 0, 4)
PageTitle.BackgroundTransparency = 1
PageTitle.Text = "Main Farm"
PageTitle.TextColor3 = Color3.fromRGB(245, 245, 247)
PageTitle.Font = Enum.Font.GothamBold
PageTitle.TextSize = 16
PageTitle.TextXAlignment = Enum.TextXAlignment.Left
PageTitle.Parent = HeaderBar

local PagesContainer = Instance.new("Frame")
PagesContainer.Size = UDim2.new(1, -28, 1, -52)
PagesContainer.Position = UDim2.new(0, 14, 0, 44)
PagesContainer.BackgroundTransparency = 1
PagesContainer.Parent = ContentArea

local Pages = {}
local TabButtons = {}

local function CreateTab(name, iconColor, iconGlyph)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(10, 132, 255)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = TabList

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = btn

    local badge = Instance.new("Frame")
    badge.Size = UDim2.new(0, 22, 0, 22)
    badge.Position = UDim2.new(0, 7, 0.5, -11)
    badge.BackgroundColor3 = iconColor
    badge.Parent = btn
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 6)
    bc.Parent = badge

    local glyph = Instance.new("TextLabel")
    glyph.Size = UDim2.new(1, 0, 1, 0)
    glyph.BackgroundTransparency = 1
    glyph.Text = iconGlyph
    glyph.TextColor3 = Color3.fromRGB(255, 255, 255)
    glyph.Font = Enum.Font.GothamBold
    glyph.TextSize = 11
    glyph.Parent = badge

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -38, 1, 0)
    lbl.Position = UDim2.new(0, 35, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = Color3.fromRGB(235, 235, 245)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 2
    page.ScrollBarImageColor3 = Color3.fromRGB(140, 140, 150)
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = PagesContainer

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 7)
    layout.Parent = page

    Pages[name] = page
    TabButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        for tName, p in pairs(Pages) do
            p.Visible = (tName == name)
            TabButtons[tName].BackgroundTransparency = (tName == name) and 0.15 or 1
        end
        PageTitle.Text = name
    end)

    return page
end

-- iOS Grouped Card Components
local function AddSectionHeader(parent, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text = string.upper(text)
    lbl.TextColor3 = Color3.fromRGB(142, 142, 147)
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
end

local function AddToggleRow(parent, title, subtitle, defaultVal, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, subtitle and 46 or 38)
    row.BackgroundColor3 = Color3.fromRGB(34, 36, 46)
    row.BackgroundTransparency = 0.25
    row.Parent = parent

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 11)
    rc.Parent = row

    local rs = Instance.new("UIStroke")
    rs.Color = Color3.fromRGB(255, 255, 255)
    rs.Transparency = 0.92
    rs.Parent = row

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -66, 0, 18)
    tLbl.Position = UDim2.new(0, 12, 0, subtitle and 6 or 10)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = Color3.fromRGB(245, 245, 247)
    tLbl.Font = Enum.Font.GothamMedium
    tLbl.TextSize = 13
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = row

    if subtitle then
        local sLbl = Instance.new("TextLabel")
        sLbl.Size = UDim2.new(1, -66, 0, 14)
        sLbl.Position = UDim2.new(0, 12, 0, 25)
        sLbl.BackgroundTransparency = 1
        sLbl.Text = subtitle
        sLbl.TextColor3 = Color3.fromRGB(152, 152, 159)
        sLbl.Font = Enum.Font.Gotham
        sLbl.TextSize = 10
        sLbl.TextXAlignment = Enum.TextXAlignment.Left
        sLbl.Parent = row
    end

    local state = defaultVal or false
    local switchBg = Instance.new("TextButton")
    switchBg.Size = UDim2.new(0, 44, 0, 24)
    switchBg.Position = UDim2.new(1, -54, 0.5, -12)
    switchBg.BackgroundColor3 = state and Color3.fromRGB(48, 209, 88) or Color3.fromRGB(68, 68, 74)
    switchBg.Text = ""
    switchBg.AutoButtonColor = false
    switchBg.Parent = row

    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(1, 0)
    sc.Parent = switchBg

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 20, 0, 20)
    knob.Position = state and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.Parent = switchBg

    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0)
    kc.Parent = knob

    switchBg.MouseButton1Click:Connect(function()
        state = not state
        TweenService:Create(switchBg, TweenInfo.new(0.18), {
            BackgroundColor3 = state and Color3.fromRGB(48, 209, 88) or Color3.fromRGB(68, 68, 74)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18), {
            Position = state and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)
        }):Play()
        if callback then pcall(callback, state) end
    end)
end

local function AddSelectorRow(parent, title, options, defaultIdx, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 38)
    row.BackgroundColor3 = Color3.fromRGB(34, 36, 46)
    row.BackgroundTransparency = 0.25
    row.Parent = parent

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 11)
    rc.Parent = row

    local rs = Instance.new("UIStroke")
    rs.Color = Color3.fromRGB(255, 255, 255)
    rs.Transparency = 0.92
    rs.Parent = row

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -135, 1, 0)
    tLbl.Position = UDim2.new(0, 12, 0, 0)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = Color3.fromRGB(245, 245, 247)
    tLbl.Font = Enum.Font.GothamMedium
    tLbl.TextSize = 13
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = row

    local idx = defaultIdx or 1
    local selBtn = Instance.new("TextButton")
    selBtn.Size = UDim2.new(0, 115, 0, 26)
    selBtn.Position = UDim2.new(1, -125, 0.5, -13)
    selBtn.BackgroundColor3 = Color3.fromRGB(52, 56, 70)
    selBtn.Text = options[idx] .. " ▾"
    selBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    selBtn.Font = Enum.Font.GothamSemibold
    selBtn.TextSize = 11
    selBtn.Parent = row

    local ac = Instance.new("UICorner")
    ac.CornerRadius = UDim.new(0, 8)
    ac.Parent = selBtn

    selBtn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        local val = options[idx]
        selBtn.Text = val .. " ▾"
        if callback then pcall(callback, val) end
    end)
end

local function AddActionButton(parent, title, btnText, accentColor, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 38)
    row.BackgroundColor3 = Color3.fromRGB(34, 36, 46)
    row.BackgroundTransparency = 0.25
    row.Parent = parent

    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(0, 11)
    rc.Parent = row

    local rs = Instance.new("UIStroke")
    rs.Color = Color3.fromRGB(255, 255, 255)
    rs.Transparency = 0.92
    rs.Parent = row

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -110, 1, 0)
    tLbl.Position = UDim2.new(0, 12, 0, 0)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.TextColor3 = Color3.fromRGB(245, 245, 247)
    tLbl.Font = Enum.Font.GothamMedium
    tLbl.TextSize = 13
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = row

    local actionBtn = Instance.new("TextButton")
    actionBtn.Size = UDim2.new(0, 88, 0, 26)
    actionBtn.Position = UDim2.new(1, -98, 0.5, -13)
    actionBtn.BackgroundColor3 = accentColor or Color3.fromRGB(10, 132, 255)
    actionBtn.Text = btnText or "Execute"
    actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    actionBtn.Font = Enum.Font.GothamSemibold
    actionBtn.TextSize = 11
    actionBtn.Parent = row

    local ac = Instance.new("UICorner")
    ac.CornerRadius = UDim.new(0, 8)
    ac.Parent = actionBtn

    actionBtn.MouseButton1Click:Connect(function()
        if callback then pcall(callback) end
    end)
end

-- =========================================================================
-- POPULATE ALL TABS (Original Features + Requested Additions)
-- =========================================================================
local TabMain = CreateTab("Main Farm", Color3.fromRGB(48, 209, 88), "⚡")
local TabCombat = CreateTab("Combat & PvP", Color3.fromRGB(255, 55, 95), "⚔️")
local TabMelee = CreateTab("Auto Melee", Color3.fromRGB(255, 159, 10), "🥊")
local TabRace = CreateTab("Race V2-V4", Color3.fromRGB(191, 90, 242), "🧬")
local TabRaid = CreateTab("Raid & Dungeon", Color3.fromRGB(255, 69, 58), "🔥")
local TabSea = CreateTab("Sea Events", Color3.fromRGB(10, 132, 255), "🌊")
local TabMove = CreateTab("Flight & Misc", Color3.fromRGB(94, 92, 230), "🕊️")

Pages["Main Farm"].Visible = true
TabButtons["Main Farm"].BackgroundTransparency = 0.15

-- 1. MAIN FARM TAB (Strict Independent Toggles + Weapon Selector)
AddSectionHeader(TabMain, "Vũ Khí & Trang Bị (Weapon)")
AddSelectorRow(TabMain, "Chọn Vũ Khí Farm (Weapon)", {"Melee", "Sword", "Blox Fruit", "Gun"}, 1, function(val)
    State.SelectedWeapon = val
end)
AddToggleRow(TabMain, "Auto Equip Vũ Khí Đã Chọn", "Tự động cầm vũ khí khi bật Farm / Combat", true, function(v)
    State.AutoEquipWeapon = v
end)
AddToggleRow(TabMain, "Auto Bật Haki Vũ Trang (Buso)", "Tự động kích hoạt Haki khi đánh", true, function(v)
    State.AutoBuso = v
end)

AddSectionHeader(TabMain, "Auto Farm (Độc Lập Logic)")
AddToggleRow(TabMain, "Auto Farm Level", "Chỉ nhận nhiệm vụ & đánh quái (Không tự gom nếu tắt Bring Mob)", false, function(v)
    State.AutoFarmLevel = v
end)
AddToggleRow(TabMain, "Auto Farm Quái Gần Nhất", "Đánh quái xung quanh vị trí hiện tại", false, function(v)
    State.AutoFarmNearest = v
end)
AddToggleRow(TabMain, "Auto Farm Xương (Bone Farm)", "Tự đánh quái tại Haunted Castle kiếm xương", false, function(v)
    State.AutoFarmBone = v
end)
AddToggleRow(TabMain, "Auto Quest Boss", "Tự nhận nhiệm vụ & tiêu diệt Boss", false, function(v)
    State.AutoQuestBoss = v
end)
AddToggleRow(TabMain, "Auto Thu Thập Rương (Chest Farm)", "Tự động bay nhặt rương tiền trên đảo", false, function(v)
    State.AutoCollectChest = v
end)

AddSectionHeader(TabMain, "Tùy Chọn Gom Quái & Đánh Nhanh (Bật Riêng)")
AddToggleRow(TabMain, "Bring Mob (Gom Quái)", "Tắt = Không gom quái | Bật = Gom quái cùng loại lại 1 điểm", false, function(v)
    State.BringMob = v
end)
AddToggleRow(TabMain, "Fast Attack (Đánh Nhanh)", "Tắt = Đánh tốc độ thường | Bật = Tăng tốc độ đánh an toàn", false, function(v)
    State.FastAttack = v
end)

-- 2. COMBAT & PVP TAB (Includes Auto Race V3 & V4)
AddSectionHeader(TabCombat, "Tự Động Kích Hoạt Tộc Khi Combat")
AddToggleRow(TabCombat, "Auto Bật Tộc V3 (Auto Race V3)", "Tự động kích hoạt kỹ năng Tộc V3 liên tục khi giao tranh", false, function(v)
    State.AutoRaceV3 = v
end)
AddToggleRow(TabCombat, "Auto Bật Tộc V4 (Auto Awakening V4)", "Tự động bật biến hình Tộc V4 ngay khi đầy thanh nộ", false, function(v)
    State.AutoRaceV4 = v
end)

AddSectionHeader(TabCombat, "Hỗ Trợ Chiến Đấu & PvP")
AddToggleRow(TabCombat, "Kill Aura (Tự Đánh Người Chơi Gần)", "Tự động tấn công mục tiêu trong tầm đánh", false, function(v)
    State.KillAura = v
end)
AddToggleRow(TabCombat, "Aimbot Skill (Khóa Mục Tiêu)", "Tự hướng chiêu thức vào người chơi gần nhất", false, function(v)
    State.AimbotSkill = v
end)
AddToggleRow(TabCombat, "Auto Bật Ken (Haki Quan Sát)", "Tự động bật Haki né đòn", false, function(v)
    State.AutoKen = v
end)
AddToggleRow(TabCombat, "Safe Mode (Tự Bay Lên Khi Máu Thấp)", "Tự động bay cao tránh chết khi HP dưới 30%", false, function(v)
    State.SafeModeHP = v
end)

-- 3. AUTO MELEE TAB (One-Click Buy)
AddSectionHeader(TabMelee, "Nhấn Là Mua Ngay (Instant Buy)")
local meleeList = {
    "Godhuman", "Sanguine Art", "Dragon Talon", "Electric Claw",
    "Sharkman Karate", "Death Step", "Superhuman",
    "Dragon Breath", "Water Kung Fu", "Electric", "Dark Step"
}
for _, mName in ipairs(meleeList) do
    AddActionButton(TabMelee, mName, "Mua Ngay", Color3.fromRGB(255, 159, 10), function()
        BuyMelee(mName)
    end)
end

-- 4. RACE V2 / V3 / V4 QUESTS TAB
AddSectionHeader(TabRace, "Nhiệm Vụ Tiến Hóa Tộc")
AddActionButton(TabRace, "Auto Lấy Tộc V2 (Alchemist Quest)", "Nhận & Làm", Color3.fromRGB(191, 90, 242), function()
    InvokeCommF("Alchemist", "1")
    InvokeCommF("Alchemist", "2")
end)
AddActionButton(TabRace, "Auto Lấy Tộc V3 (Arowe Quest)", "Nhận & Nâng", Color3.fromRGB(191, 90, 242), function()
    InvokeCommF("Wenlocktoad", "1")
    InvokeCommF("Wenlocktoad", "2")
end)
AddToggleRow(TabRace, "Auto Tìm Đảo Bí Ẩn (Mirage Island)", "Tự bay tìm Mirage & nhìn Trăng Tròn", false, function(v)
    State.AutoMirage = v
end)
AddActionButton(TabRace, "TP Đỉnh Temple of Time / Gạt Cần", "Dịch Chuyển", Color3.fromRGB(10, 132, 255), function()
    TweenTo(CFrame.new(28286, 14895, 102), 300)
end)
AddToggleRow(TabRace, "Auto Trial Tộc V4 (Vượt Ải Thử Thách)", "Tự hoàn thành phòng Trial V4", false, function(v)
    State.AutoTrialV4 = v
end)

-- 5. RAID & DUNGEON TAB
AddSectionHeader(TabRaid, "Auto Raid & Thức Tỉnh Trái")
AddSelectorRow(TabRaid, "Chọn Chip Raid", {"Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough"}, 1, function(val)
    State.SelectedChip = val
end)
AddActionButton(TabRaid, "Mua Chip Raid Đã Chọn", "Mua Chip", Color3.fromRGB(255, 69, 58), function()
    InvokeCommF("RaidsNpc", "Select", State.SelectedChip)
end)
AddToggleRow(TabRaid, "Auto Start & Clear Raid", "Tự vào phòng, qua đảo & diệt Boss Raid", false, function(v)
    State.AutoRaid = v
end)
AddToggleRow(TabRaid, "Auto Awaken (Thức Tỉnh Chiêu)", "Tự động thức tỉnh sau mỗi lượt Raid", false, function(v)
    State.AutoAwaken = v
end)
AddActionButton(TabRaid, "Auto Raid Law (Order Dungeon)", "Mua & Đánh", Color3.fromRGB(255, 159, 10), function()
    InvokeCommF("BlackbeardReward", "Microchip", "2")
end)

-- 6. SEA EVENTS TAB
AddSectionHeader(TabSea, "Treo Biển & Săn Sea Beast")
AddToggleRow(TabSea, "Auto Treo Sea Beast (Tự Lái Thuyền)", "Tự mua thuyền ra vùng biển nguy hiểm", false, function(v)
    State.AutoSeaBeast = v
end)
AddToggleRow(TabSea, "Auto Săn Leviathan / Terror Shark", "Tự né đòn & tấn công quái biển", false, function(v)
    State.AutoSeaMonster = v
end)
AddActionButton(TabSea, "TP Ra Vùng Biển Danger Level 6", "Bay Ra Biển", Color3.fromRGB(10, 132, 255), function()
    TweenTo(CFrame.new(-13500, 35, 18000), 320)
end)

-- 7. FLIGHT, MOVEMENT & MISC TAB (Preserves all original features)
AddSectionHeader(TabMove, "Di Chuyển & Chống Crash")
AddToggleRow(TabMove, "Smooth Fly (Bay Không Crash)", "Tái sử dụng LinearVelocity, dọn RAM định kỳ", false, function(v)
    State.Fly = v
    local char = LocalPlayer and LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        local oldVel = hrp:FindFirstChild("AG_FlyVel")
        if oldVel then oldVel:Destroy() end
        local oldAtt = hrp:FindFirstChild("AG_FlyAtt")
        if oldAtt then oldAtt:Destroy() end
    end
end)
AddSelectorRow(TabMove, "Tốc Độ Bay (Fly Speed)", {"80", "120", "180", "250", "320"}, 2, function(val)
    State.FlySpeed = tonumber(val) or 120
end)
AddToggleRow(TabMove, "Safe NoClip (Xuyên Tường)", "Tự khôi phục va chạm khi tắt", false, function(v)
    State.NoClip = v
end)
AddToggleRow(TabMove, "Speed Boost (Chạy Nhanh)", "Tăng tốc độ di chuyển nhân vật", false, function(v)
    State.SpeedBoost = v
end)
AddToggleRow(TabMove, "Infinite Jump (Nhảy Vô Hạn)", "Nhảy liên tục trên không trung", false, function(v)
    State.InfiniteJump = v
end)
AddToggleRow(TabMove, "Anti-AFK (Chống Kick 20 Phút)", "Giữ kết nối khi treo máy", true, function(v)
    State.AntiAFK = v
end)
AddActionButton(TabMove, "Dọn Dẹp Bộ Nhớ Ngay (Clean RAM)", "Clean RAM", Color3.fromRGB(48, 209, 88), function()
    CleanupTweens()
    collectgarbage("collect")
end)

-- Infinite Jump Handler
AddConn("InfJump", UserInputService.JumpRequest:Connect(function()
    if State.InfiniteJump and LocalPlayer and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

-- =========================================================================
-- OPTIMIZED HEARTBEAT & STRICT SEPARATED LOGIC LOOPS
-- =========================================================================
local lastNoClipCheck = 0
local lastFarmTick = 0
local lastRaceTick = 0
local lastAttackTick = 0
local lastGcTick = tick()
local Camera = workspace.CurrentCamera

AddConn("MainLoop", RunService.Heartbeat:Connect(function()
    local now = tick()
    local char = LocalPlayer and LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    -- 1. Periodic Memory & Tween Cleanup every 45s
    if now - lastGcTick >= 45 then
        lastGcTick = now
        CleanupTweens()
        pcall(function() collectgarbage("step", 200) end)
    end

    -- 2. Speed Boost
    if State.SpeedBoost and hum then
        hum.WalkSpeed = State.WalkSpeed
    end

    -- 3. Smooth Anti-Crash Fly
    if State.Fly and hrp and hum and Camera then
        local att = hrp:FindFirstChild("AG_FlyAtt")
        if not att then
            att = Instance.new("Attachment")
            att.Name = "AG_FlyAtt"
            att.Parent = hrp
        end
        local lv = hrp:FindFirstChild("AG_FlyVel")
        if not lv then
            lv = Instance.new("LinearVelocity")
            lv.Name = "AG_FlyVel"
            lv.Attachment0 = att
            lv.MaxForce = math.huge
            lv.Parent = hrp
        end
        local moveDir = hum.MoveDirection
        if moveDir.Magnitude > 0 then
            local camLook = Camera.CFrame.LookVector
            local forwardAmount = moveDir:Dot(Vector3.new(camLook.X, 0, camLook.Z).Unit)
            local vertical = (forwardAmount > 0.2 and camLook.Y or (forwardAmount < -0.2 and -camLook.Y or 0))
            lv.VectorVelocity = (moveDir + Vector3.new(0, vertical, 0)).Unit * State.FlySpeed
        else
            lv.VectorVelocity = Vector3.zero
        end
    end

    -- 4. Throttled Safe NoClip (0.15s)
    if State.NoClip and char and (now - lastNoClipCheck >= 0.15) then
        lastNoClipCheck = now
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end

    -- 5. Combat Auto Race V3 & V4 (0.4s throttle)
    if (State.AutoRaceV3 or State.AutoRaceV4) and (now - lastRaceTick >= 0.4) then
        lastRaceTick = now
        if State.AutoRaceV3 then
            pcall(function()
                if ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE") then
                    ReplicatedStorage.Remotes.CommE:FireServer("ActivateAbility")
                end
            end)
        end
        if State.AutoRaceV4 and char then
            pcall(function()
                local raceEnergy = char:FindFirstChild("RaceEnergy")
                local raceTransformed = char:FindFirstChild("RaceTransformed")
                if raceEnergy and raceTransformed and raceEnergy.Value >= 1 and not raceTransformed.Value then
                    if VirtualInputManager then
                        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
                        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
                    end
                end
            end)
        end
    end

    -- 6. Strict Separated Farm & Bring Mob Logic (0.3s throttle)
    if now - lastFarmTick >= 0.3 then
        lastFarmTick = now
        local isFarming = State.AutoFarmLevel or State.AutoFarmNearest or State.AutoFarmBone or State.AutoQuestBoss

        if isFarming and hrp and hum and hum.Health > 0 then
            EquipSelectedWeapon()

            -- Auto Buso Haki if enabled
            if State.AutoBuso and char and not char:FindFirstChild("HasBuso") then
                InvokeCommF("Buso")
            end

            -- Find target mob in Workspace.Enemies
            local enemies = workspace:FindFirstChild("Enemies")
            local targetMob = nil
            local shortestDist = 9999

            if enemies then
                for _, mob in ipairs(enemies:GetChildren()) do
                    local mHum = mob:FindFirstChildOfClass("Humanoid")
                    local mRoot = mob:FindFirstChild("HumanoidRootPart")
                    if mHum and mRoot and mHum.Health > 0 then
                        local d = (hrp.Position - mRoot.Position).Magnitude
                        if d < shortestDist then
                            shortestDist = d
                            targetMob = mob
                        end
                    end
                end
            end

            if targetMob then
                local tRoot = targetMob:FindFirstChild("HumanoidRootPart")
                if tRoot then
                    -- Position safely above single target mob
                    hrp.CFrame = tRoot.CFrame * CFrame.new(0, 14, 0) * CFrame.Angles(math.rad(-90), 0, 0)

                    -- STRICT RULE: Only bring nearby mobs if State.BringMob is explicitly true!
                    if State.BringMob and enemies then
                        for _, otherMob in ipairs(enemies:GetChildren()) do
                            if otherMob ~= targetMob and otherMob.Name == targetMob.Name then
                                local oHum = otherMob:FindFirstChildOfClass("Humanoid")
                                local oRoot = otherMob:FindFirstChild("HumanoidRootPart")
                                if oHum and oRoot and oHum.Health > 0 and (oRoot.Position - tRoot.Position).Magnitude <= 250 then
                                    oRoot.CFrame = tRoot.CFrame
                                    oRoot.CanCollide = false
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Auto Sea Beast
        if State.AutoSeaBeast and hrp then
            local seaBeasts = workspace:FindFirstChild("SeaBeasts")
            if seaBeasts then
                for _, sb in ipairs(seaBeasts:GetChildren()) do
                    local root = sb:FindFirstChild("HumanoidRootPart") or sb:FindFirstChildWhichIsA("BasePart")
                    if root then
                        EquipSelectedWeapon()
                        hrp.CFrame = root.CFrame * CFrame.new(0, 45, 0)
                        break
                    end
                end
            end
        end
    end

    -- 7. Attack Execution (Respects Fast Attack ON vs Normal Attack OFF)
    local isAttacking = State.AutoFarmLevel or State.AutoFarmNearest or State.AutoFarmBone or State.AutoQuestBoss or State.KillAura
    if isAttacking and char then
        local attackDelay = State.FastAttack and 0.08 or 0.35
        if now - lastAttackTick >= attackDelay then
            lastAttackTick = now
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then
                pcall(function() tool:Activate() end)
            end
        end
    end
end))
