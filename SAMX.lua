--[[
    Transform to Fly Brainrot  SAMX
    Premium UI - Teleport, Discord, Keybinds, Floating HOME (top-center)
    With Disable Animations toggle AND ShowHide Floating HOME
    ADDED Auto Cash Toggle with interval selection (1s5s10s)
]]
local Players = gameGetService(Players)
local TweenService = gameGetService(TweenService)
local UserInputService = gameGetService(UserInputService)
local CoreGui = gameGetService(CoreGui)
local Lighting = gameGetService(Lighting)
local GuiService = gameGetService(GuiService)
local ReplicatedStorage = gameGetService(ReplicatedStorage)
-- CLEANUP
if CoreGuiFindFirstChild(SAMX_V4) then
    CoreGui.SAMX_V4Destroy()
end
local ScreenGui = Instance.new(ScreenGui)
ScreenGui.Name = SAMX_V4
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui
local Theme = {
    Main = Color3.fromRGB(12, 12, 18),
    Accent = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(255, 255, 255),
    Secondary = Color3.fromRGB(18, 18, 26),
    Stroke = Color3.fromRGB(38, 38, 48),
    GlassTrans = 0.06
}
local uiOpen = false
local exitOpen = false
local blackEnabled = false
local blurEnabled = false
local currentScale = 0.85
local animationsEnabled = true
local showFloatingHome = true
local MiniIcon

-- Auto Cash variables
local autoCashEnabled = false
local autoCashTask = nil
local autoCashInterval = 5 -- seconds (default 5)

-- WORLD BLUR
local BlurEffect = Instance.new(BlurEffect)
BlurEffect.Name = SAMX_Blur
BlurEffect.Size = 0
BlurEffect.Enabled = false
BlurEffect.Parent = Lighting
-- DIM OVERLAY
local Backdrop = Instance.new(Frame)
Backdrop.Name = Backdrop
Backdrop.Parent = ScreenGui
Backdrop.Size = UDim2.new(1, 0, 1, 0)
Backdrop.Position = UDim2.new(0, 0, 0, 0)
Backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Backdrop.BackgroundTransparency = 1
Backdrop.BorderSizePixel = 0
Backdrop.Visible = false
Backdrop.ZIndex = 1
-- BLACK SCREEN
local BlackScreen = Instance.new(Frame)
BlackScreen.Name = BlackScreen
BlackScreen.Parent = ScreenGui
BlackScreen.Size = UDim2.new(1, 0, 1, 0)
BlackScreen.Position = UDim2.new(0, 0, 0, 0)
BlackScreen.BackgroundColor3 = Color3.new(0, 0, 0)
BlackScreen.BackgroundTransparency = 1
BlackScreen.Visible = false
BlackScreen.BorderSizePixel = 0
BlackScreen.ZIndex = 1
-- ================================
-- HELPER FUNCTIONS (with animation control)
-- ================================
local function tween(obj, info, props, instantOnly)
    if not animationsEnabled then
        for prop, value in pairs(props) do
            obj[prop] = value
        end
        return {Completed = {Connect = function() end}}
    end
    local t = TweenServiceCreate(obj, info, props)
    tPlay()
    return t
end
local function ensureScale(obj, scaleValue)
    local s = objFindFirstChildOfClass(UIScale)
    if not s then
        s = Instance.new(UIScale)
        s.Parent = obj
    end
    if scaleValue ~= nil then
        s.Scale = scaleValue
    end
    return s
end
local function ensureCorner(obj, radius)
    local c = objFindFirstChildOfClass(UICorner)
    if not c then
        c = Instance.new(UICorner)
        c.Parent = obj
    end
    c.CornerRadius = radius or UDim.new(0, 12)
    return c
end
local function ensureStroke(obj, thickness, color, transparency)
    local s = objFindFirstChildOfClass(UIStroke)
    if not s then
        s = Instance.new(UIStroke)
        s.Parent = obj
    end
    s.Thickness = thickness or 1
    s.Color = color or Theme.Stroke
    s.Transparency = transparency or 0
    return s
end
local function buttonPress(button)
    if not animationsEnabled then return end
    local scale = ensureScale(button, 1)
    tween(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.92})
    task.delay(0.08, function()
        if button and button.Parent then
            tween(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
        end
    end)
end
local function addHover(button, enterProps, leaveProps)
    if not animationsEnabled then return end
    button.MouseEnterConnect(function()
        tween(button, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), enterProps)
    end)
    button.MouseLeaveConnect(function()
        tween(button, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), leaveProps)
    end)
end
local function hoverScale(button, grow)
    if not animationsEnabled then return end
    local scale = ensureScale(button, 1)
    button.MouseEnterConnect(function()
        tween(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = grow or 1.03})
    end)
    button.MouseLeaveConnect(function()
        tween(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1})
    end)
end
local function makeDraggable(gui)
    local dragging = false
    local dragStart
    local startPos
    local dragInput
    gui.InputBeganConnect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = gui.Position
            input.ChangedConnect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    gui.InputChangedConnect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChangedConnect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            gui.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end
local function modalOpen(frame, finalSize)
    if not animationsEnabled then
        frame.Visible = true
        frame.Size = finalSize
        frame.BackgroundTransparency = 0
        local scale = ensureScale(frame, 1)
        scale.Scale = 1
        return
    end
    frame.Visible = true
    frame.Size = UDim2.new(0, 0, 0, 0)
    frame.BackgroundTransparency = 1
    local scale = ensureScale(frame, 0.86)
    tween(scale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
    tween(frame, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = finalSize,
        BackgroundTransparency = 0
    })
end
local function modalClose(frame, onDone)
    if not animationsEnabled then
        frame.Visible = false
        local scale = ensureScale(frame, 1)
        scale.Scale = 1
        if onDone then onDone() end
        return
    end
    local scale = ensureScale(frame, 1)
    tween(scale, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.88})
    local t = tween(frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 0, 0)
    })
    t.CompletedOnce(function()
        frame.Visible = false
        scale.Scale = 1
        if onDone then onDone() end
    end)
end
local function softPulse(button)
    if not animationsEnabled then return end
    local scale = ensureScale(button, 1)
    tween(scale, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1.12})
    task.delay(0.10, function()
        if button and button.Parent then
            tween(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
        end
    end)
end
local function teleportTo(pos)
    local player = Players.LocalPlayer
    local char = player.Character
    if char and charFindFirstChild(HumanoidRootPart) then
        char.HumanoidRootPart.CFrame = CFrame.new(pos)
    end
end

-- ================================
-- Auto Cash Logic (with interval selection)
-- ================================
local function equipBestItems()
    local remote = ReplicatedStorageFindFirstChild(Remotes) and ReplicatedStorage.RemotesFindFirstChild(EquipBestItems)
    if remote then
        remoteFireServer()
    else
        warn(EquipBestItems remote not found!)
    end
end

local function startAutoCash()
    if autoCashTask then return end
    autoCashTask = task.spawn(function()
        while autoCashEnabled do
            equipBestItems()
            task.wait(autoCashInterval)
        end
    end)
end

local function stopAutoCash()
    if autoCashTask then
        task.cancel(autoCashTask)
        autoCashTask = nil
    end
end

local function restartAutoCash()
    if autoCashEnabled then
        stopAutoCash()
        startAutoCash()
    end
end

local function setAutoCashInterval(newInterval)
    autoCashInterval = newInterval
    if autoCashEnabled then
        restartAutoCash()
    end
    -- Update UI highlight for interval buttons (handled by refresh function)
end

local function toggleAutoCash()
    autoCashEnabled = not autoCashEnabled
    if autoCashEnabled then
        startAutoCash()
    else
        stopAutoCash()
    end
    return autoCashEnabled
end

-- ===================================
-- FLOATING HOME BUTTON (top center)
-- ===================================
local HomeFloating = Instance.new(TextButton)
HomeFloating.Name = HomeFloating
HomeFloating.Parent = ScreenGui
HomeFloating.Size = UDim2.new(0, 80, 0, 40)
HomeFloating.Position = UDim2.new(0.5, 0, 0, 20)
HomeFloating.AnchorPoint = Vector2.new(0.5, 0)
HomeFloating.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
HomeFloating.BackgroundTransparency = 0.1
HomeFloating.Text = HOME
HomeFloating.TextColor3 = Color3.fromRGB(0, 0, 0)
HomeFloating.TextSize = 16
HomeFloating.Font = Enum.Font.GothamBold
HomeFloating.AutoButtonColor = false
HomeFloating.Visible = false
HomeFloating.ZIndex = 10
ensureCorner(HomeFloating, UDim.new(0, 10))
ensureStroke(HomeFloating, 1.5, Color3.fromRGB(255, 255, 255), 0.2)
hoverScale(HomeFloating, 1.05)
addHover(HomeFloating, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.1})
HomeFloating.MouseButton1ClickConnect(function()
    buttonPress(HomeFloating)
    teleportTo(Vector3.new(-132, 54, -74))
end)

-- ================================
-- MAIN UI FRAME AND COMPONENTS
-- ================================
local MainFrame = Instance.new(Frame)
MainFrame.Name = MainFrame
MainFrame.Parent = ScreenGui
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Size = UDim2.new(0, 560, 0, 390)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
MainFrame.BackgroundColor3 = Theme.Main
MainFrame.BackgroundTransparency = Theme.GlassTrans
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = false
MainFrame.ZIndex = 2
ensureCorner(MainFrame, UDim.new(0, 18))
local MainStroke = ensureStroke(MainFrame, 1.4, Theme.Accent, 0.92)
local MainScale = ensureScale(MainFrame, currentScale)

-- Top Bar
local TopBar = Instance.new(Frame)
TopBar.Size = UDim2.new(1, -20, 0, 52)
TopBar.Position = UDim2.new(0, 10, 0, 10)
TopBar.BackgroundColor3 = Theme.Secondary
TopBar.BackgroundTransparency = 0.15
TopBar.Parent = MainFrame
ensureCorner(TopBar, UDim.new(0, 14))
ensureStroke(TopBar, 1, Theme.Stroke, 0.2)

local Title = Instance.new(TextLabel)
Title.Text = Transform to Fly Brainrot  SAMX
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18
Title.TextColor3 = Theme.Text
Title.Position = UDim2.new(0, 18, 0, 0)
Title.Size = UDim2.new(0, 280, 1, 0)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.BackgroundTransparency = 1
Title.Parent = TopBar

local BtnContainer = Instance.new(Frame)
BtnContainer.Size = UDim2.new(0, 80, 1, 0)
BtnContainer.Position = UDim2.new(1, -90, 0, 0)
BtnContainer.BackgroundTransparency = 1
BtnContainer.Parent = TopBar

local MinBtn = Instance.new(TextButton)
MinBtn.Text = -
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 22
MinBtn.Size = UDim2.new(0, 35, 0, 35)
MinBtn.Position = UDim2.new(0, 0, 0.5, -17)
MinBtn.BackgroundTransparency = 1
MinBtn.TextColor3 = Theme.Text
MinBtn.Parent = BtnContainer
MinBtn.AutoButtonColor = false
ensureScale(MinBtn, 1)

local CloseBtn = Instance.new(TextButton)
CloseBtn.Text = x
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 20
CloseBtn.Size = UDim2.new(0, 35, 0, 35)
CloseBtn.Position = UDim2.new(0, 42, 0.5, -17)
CloseBtn.BackgroundTransparency = 1
CloseBtn.TextColor3 = Theme.Text
CloseBtn.Parent = BtnContainer
CloseBtn.AutoButtonColor = false
ensureScale(CloseBtn, 1)

-- Sidebar
local Sidebar = Instance.new(Frame)
Sidebar.Size = UDim2.new(0, 150, 1, -82)
Sidebar.Position = UDim2.new(0, 10, 0, 72)
Sidebar.BackgroundColor3 = Theme.Secondary
Sidebar.BackgroundTransparency = 0.12
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
ensureCorner(Sidebar, UDim.new(0, 14))
ensureStroke(Sidebar, 1, Theme.Stroke, 0.15)

local SidebarPadding = Instance.new(UIPadding)
SidebarPadding.PaddingTop = UDim.new(0, 10)
SidebarPadding.PaddingLeft = UDim.new(0, 10)
SidebarPadding.PaddingRight = UDim.new(0, 10)
SidebarPadding.Parent = Sidebar

local SidebarLayout = Instance.new(UIListLayout)
SidebarLayout.Parent = Sidebar
SidebarLayout.Padding = UDim.new(0, 8)
SidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
SidebarLayout.VerticalAlignment = Enum.VerticalAlignment.Top

-- Back Home button inside sidebar (bottom)
local BackHomeSideBtn = Instance.new(TextButton)
BackHomeSideBtn.Size = UDim2.new(1, 0, 0, 40)
BackHomeSideBtn.BackgroundColor3 = Theme.Accent
BackHomeSideBtn.BackgroundTransparency = 0.2
BackHomeSideBtn.Text = BACK HOME
BackHomeSideBtn.TextColor3 = Color3.new(0,0,0)
BackHomeSideBtn.Font = Enum.Font.GothamBold
BackHomeSideBtn.TextSize = 13
BackHomeSideBtn.Parent = Sidebar
BackHomeSideBtn.AutoButtonColor = false
BackHomeSideBtn.LayoutOrder = 100
ensureCorner(BackHomeSideBtn, UDim.new(0, 12))
ensureStroke(BackHomeSideBtn, 1, Theme.Accent, 0)
hoverScale(BackHomeSideBtn, 1.03)
addHover(BackHomeSideBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.2})
BackHomeSideBtn.MouseButton1ClickConnect(function()
    buttonPress(BackHomeSideBtn)
    teleportTo(Vector3.new(-132, 54, -74))
end)

-- Page container
local Page = Instance.new(Frame)
Page.Size = UDim2.new(1, -170, 1, -82)
Page.Position = UDim2.new(0, 170, 0, 72)
Page.BackgroundColor3 = Theme.Secondary
Page.BackgroundTransparency = 0.08
Page.Parent = MainFrame
Page.ClipsDescendants = true
ensureCorner(Page, UDim.new(0, 14))
ensureStroke(Page, 1, Theme.Stroke, 0.12)

local ContentContainer = Instance.new(Frame)
ContentContainer.Size = UDim2.new(1, 0, 1, 0)
ContentContainer.BackgroundTransparency = 1
ContentContainer.Parent = Page

local Pages = {}
local function createPage(name)
    local frame = Instance.new(Frame)
    frame.Name = name .. Page
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 1
    frame.Visible = false
    frame.Parent = ContentContainer
    Pages[name] = frame
    return frame
end

local TeleportPage = createPage(Teleport)
local DiscordPage = createPage(Discord)
local KeybindsPage = createPage(Keybinds)
local SettingsPage = createPage(Settings)
local AutoCashPage = createPage(AutoCash)  -- NEW PAGE

-- Helper create a card
local function createCard(parent, x, y, w, h, titleText, descText)
    local card = Instance.new(Frame)
    card.Size = UDim2.new(0, w, 0, h)
    card.Position = UDim2.new(0, x, 0, y)
    card.BackgroundColor3 = Theme.Main
    card.BackgroundTransparency = 0.08
    card.BorderSizePixel = 0
    card.Parent = parent
    ensureCorner(card, UDim.new(0, 12))
    ensureStroke(card, 1, Theme.Stroke, 0.05)
    local inner = Instance.new(Frame)
    inner.Size = UDim2.new(1, -16, 1, -16)
    inner.Position = UDim2.new(0, 8, 0, 8)
    inner.BackgroundTransparency = 1
    inner.Parent = card
    local t = Instance.new(TextLabel)
    t.BackgroundTransparency = 1
    t.Size = UDim2.new(1, 0, 0, 20)
    t.Position = UDim2.new(0, 0, 0, 0)
    t.Text = titleText
    t.TextColor3 = Theme.Text
    t.Font = Enum.Font.GothamBold
    t.TextSize = 14
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = inner
    if descText and descText ~=  then
        local d = Instance.new(TextLabel)
        d.BackgroundTransparency = 1
        d.Size = UDim2.new(1, 0, 0, 34)
        d.Position = UDim2.new(0, 0, 0, 18)
        d.Text = descText
        d.TextWrapped = true
        d.TextColor3 = Color3.fromRGB(180, 180, 190)
        d.Font = Enum.Font.Gotham
        d.TextSize = 11
        d.TextXAlignment = Enum.TextXAlignment.Left
        d.TextYAlignment = Enum.TextYAlignment.Top
        d.Parent = inner
    end
    return card, inner
end

-- Helper create colored teleport button
local function createColoredTeleportButton(parent, text, x, y, w, h, color, gradient)
    local btn = Instance.new(TextButton)
    btn.Size = UDim2.new(0, w, 0, h)
    btn.Position = UDim2.new(0, x, 0, y)
    btn.BackgroundColor3 = color or Theme.Secondary
    btn.BackgroundTransparency = 0.2
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Theme.Text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = parent
    ensureCorner(btn, UDim.new(0, 10))
    ensureStroke(btn, 1, Theme.Stroke, 0.1)
    hoverScale(btn, 1.03)
    addHover(btn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.2})
    if gradient then
        local grad = Instance.new(UIGradient)
        grad.Rotation = 0
        grad.Color = gradient
        grad.Parent = btn
    end
    return btn
end

-- Teleport page
local teleScroll = Instance.new(ScrollingFrame)
teleScroll.Size = UDim2.new(1, -16, 1, -16)
teleScroll.Position = UDim2.new(0, 8, 0, 8)
teleScroll.BackgroundTransparency = 1
teleScroll.BorderSizePixel = 0
teleScroll.ScrollBarThickness = 0
teleScroll.CanvasSize = UDim2.new(0, 0, 0, 500)
teleScroll.ScrollingDirection = Enum.ScrollingDirection.Y
teleScroll.Parent = TeleportPage

local islands = {
    {name = Common Island, pos = Vector3.new(-194, 36, -388), color = Color3.fromRGB(128,128,128), gradient = nil},
    {name = Uncommon Island, pos = Vector3.new(-195, 475, -1810), color = Color3.fromRGB(0,100,0), gradient = nil},
    {name = Rare Island, pos = Vector3.new(-195, 1253, -3388), color = Color3.fromRGB(0,0,255), gradient = nil},
    {name = Epic Island, pos = Vector3.new(-195, 2434, -5366), color = Color3.fromRGB(75,0,130), gradient = nil},
    {name = Legendary Island, pos = Vector3.new(-195, 5263, -8396), color = Color3.fromRGB(255,215,0), gradient = nil},
    {name = Mythical Island, pos = Vector3.new(-195, 6612, -12265), color = Color3.fromRGB(255,0,0), gradient = nil},
    {name = Secret Island, pos = Vector3.new(-195, 8394, -14825), color = nil, gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255,255,255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0,0,0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255,255,255))
    }},
    {name = Celestial Island, pos = Vector3.new(-195, 11640, -19483), color = nil, gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(173,216,230)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255,192,203))
    }},
    {name = EVO Island, pos = Vector3.new(-145, 12890, -40557), color = nil, gradient = ColorSequence.new{
        ColorSequenceKeypoint.new(0, Color3.fromRGB(200,150,255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(150,100,255))
    }}
}
local yPos = 10
for _, island in ipairs(islands) do
    local btn
    if island.gradient then
        btn = createColoredTeleportButton(teleScroll, island.name, 0, yPos, 335, 36, Color3.fromRGB(50,50,50), island.gradient)
    else
        btn = createColoredTeleportButton(teleScroll, island.name, 0, yPos, 335, 36, island.color, nil)
    end
    btn.MouseButton1ClickConnect(function()
        buttonPress(btn)
        teleportTo(island.pos)
    end)
    yPos = yPos + 44
end

-- Discord Page
local discordCard, discordInner = createCard(DiscordPage, 15, 14, 335, 150, Join our Discord, Transform to fly brainrot Official Server)
local discordBtn = Instance.new(TextButton)
discordBtn.Size = UDim2.new(0, 250, 0, 42)
discordBtn.Position = UDim2.new(0.5, -125, 0, 50)
discordBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
discordBtn.BackgroundTransparency = 0
discordBtn.Text = Join Discord
discordBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
discordBtn.Font = Enum.Font.GothamBold
discordBtn.TextSize = 14
discordBtn.Parent = discordInner
discordBtn.AutoButtonColor = false
ensureCorner(discordBtn, UDim.new(0, 12))
hoverScale(discordBtn, 1.03)
addHover(discordBtn, {BackgroundTransparency = 0.1}, {BackgroundTransparency = 0})
discordBtn.MouseButton1ClickConnect(function()
    buttonPress(discordBtn)
    setclipboard(httpsdiscord.cominvitef8RvYc3XvW)
    gameGetService(StarterGui)SetCore(SendNotification, {
        Title = SAMX;
        Text = ? Discord link copied successfully!;
        Duration = 3;
    })
end)

-- Keybinds Page
local keybindsCard, keybindsInner = createCard(KeybindsPage, 20, 20, 335, 140, Keybinds, )
local keyText = Instance.new(TextLabel)
keyText.BackgroundTransparency = 1
keyText.Size = UDim2.new(1, 0, 0, 95)
keyText.Position = UDim2.new(0, 0, 0, 18)
keyText.Text = G - Open  Close UInH - Teleport to HomenX - Exit Script
keyText.TextColor3 = Theme.Text
keyText.Font = Enum.Font.GothamSemibold
keyText.TextSize = 14
keyText.TextXAlignment = Enum.TextXAlignment.Left
keyText.TextYAlignment = Enum.TextYAlignment.Top
keyText.LineHeight = 1.5
keyText.Parent = keybindsInner

-- Settings Page
local SettingsRoot = Instance.new(ScrollingFrame)
SettingsRoot.Size = UDim2.new(1, -16, 1, -16)
SettingsRoot.Position = UDim2.new(0, 8, 0, 8)
SettingsRoot.BackgroundTransparency = 1
SettingsRoot.BorderSizePixel = 0
SettingsRoot.ScrollBarThickness = 0
SettingsRoot.CanvasSize = UDim2.new(0, 0, 0, 450)
SettingsRoot.ScrollingDirection = Enum.ScrollingDirection.Y
SettingsRoot.Parent = SettingsPage

local SettingsHeader = Instance.new(TextLabel)
SettingsHeader.BackgroundTransparency = 1
SettingsHeader.Size = UDim2.new(1, 0, 0, 28)
SettingsHeader.Position = UDim2.new(0, 0, 0, 0)
SettingsHeader.Text = UI Settings
SettingsHeader.TextColor3 = Theme.Text
SettingsHeader.Font = Enum.Font.GothamBold
SettingsHeader.TextSize = 18
SettingsHeader.TextXAlignment = Enum.TextXAlignment.Left
SettingsHeader.Parent = SettingsRoot

local SettingsSub = Instance.new(TextLabel)
SettingsSub.BackgroundTransparency = 1
SettingsSub.Size = UDim2.new(1, 0, 0, 20)
SettingsSub.Position = UDim2.new(0, 0, 0, 24)
SettingsSub.Text = Customize size, effects, and animations.
SettingsSub.TextColor3 = Color3.fromRGB(190, 190, 200)
SettingsSub.Font = Enum.Font.Gotham
SettingsSub.TextSize = 12
SettingsSub.TextXAlignment = Enum.TextXAlignment.Left
SettingsSub.Parent = SettingsRoot

local leftCardSet, leftInnerSet = createCard(SettingsRoot, 0, 56, 335, 160, Appearance, Change UI scale and screen effects.)
local function createMiniLabel(parent, text, y)
    local label = Instance.new(TextLabel)
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, 0, 0, 18)
    label.Position = UDim2.new(0, 0, 0, y)
    label.Text = text
    label.TextColor3 = Color3.fromRGB(200, 200, 210)
    label.Font = Enum.Font.GothamSemibold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end
local function createMiniValue(parent, text, y)
    local label = Instance.new(TextLabel)
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(0, 90, 0, 18)
    label.Position = UDim2.new(1, -90, 0, y)
    label.Text = text
    label.TextColor3 = Theme.Accent
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Right
    label.Parent = parent
    return label
end

createMiniLabel(leftInnerSet, Current Scale, 58)
local ScaleValue = createMiniValue(leftInnerSet, 100%, 58)
createMiniLabel(leftInnerSet, Effect State, 84)
local EffectValue = createMiniValue(leftInnerSet, Plain, 84)

local SmallBtn = Instance.new(TextButton)
SmallBtn.Size = UDim2.new(0, 150, 0, 28)
SmallBtn.Position = UDim2.new(0, 0, 0, 110)
SmallBtn.BackgroundColor3 = Theme.Secondary
SmallBtn.BackgroundTransparency = 0.08
SmallBtn.Text = Small
SmallBtn.TextColor3 = Theme.Text
SmallBtn.Font = Enum.Font.GothamBold
SmallBtn.TextSize = 12
SmallBtn.Parent = leftInnerSet
SmallBtn.AutoButtonColor = false
ensureCorner(SmallBtn, UDim.new(0, 10))
ensureStroke(SmallBtn, 1, Theme.Stroke, 0.15)
hoverScale(SmallBtn, 1.03)
addHover(SmallBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local NormalBtn = Instance.new(TextButton)
NormalBtn.Size = UDim2.new(0, 150, 0, 28)
NormalBtn.Position = UDim2.new(0, 163, 0, 110)
NormalBtn.BackgroundColor3 = Theme.Secondary
NormalBtn.BackgroundTransparency = 0.08
NormalBtn.Text = Normal
NormalBtn.TextColor3 = Theme.Text
NormalBtn.Font = Enum.Font.GothamBold
NormalBtn.TextSize = 12
NormalBtn.Parent = leftInnerSet
NormalBtn.AutoButtonColor = false
ensureCorner(NormalBtn, UDim.new(0, 10))
ensureStroke(NormalBtn, 1, Theme.Stroke, 0.15)
hoverScale(NormalBtn, 1.03)
addHover(NormalBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local rightCardSet, rightInnerSet = createCard(SettingsRoot, 0, 226, 335, 220, Quick Actions, )
local QuickNote = Instance.new(TextLabel)
QuickNote.BackgroundTransparency = 1
QuickNote.Size = UDim2.new(1, 0, 0, 18)
QuickNote.Position = UDim2.new(0, 0, 0, 14)
QuickNote.Text = These options only affect the UI.
QuickNote.TextColor3 = Color3.fromRGB(180, 180, 190)
QuickNote.Font = Enum.Font.Gotham
QuickNote.TextSize = 11
QuickNote.TextXAlignment = Enum.TextXAlignment.Left
QuickNote.Parent = rightInnerSet

local BlackBtn = Instance.new(TextButton)
BlackBtn.Size = UDim2.new(0, 319, 0, 28)
BlackBtn.Position = UDim2.new(0, 0, 0, 34)
BlackBtn.BackgroundColor3 = Theme.Secondary
BlackBtn.BackgroundTransparency = 0.08
BlackBtn.Text = Black Screen OFF
BlackBtn.TextColor3 = Theme.Text
BlackBtn.Font = Enum.Font.GothamBold
BlackBtn.TextSize = 12
BlackBtn.Parent = rightInnerSet
BlackBtn.AutoButtonColor = false
ensureCorner(BlackBtn, UDim.new(0, 10))
ensureStroke(BlackBtn, 1, Theme.Stroke, 0.15)
hoverScale(BlackBtn, 1.03)
addHover(BlackBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local BlurBtn = Instance.new(TextButton)
BlurBtn.Size = UDim2.new(0, 319, 0, 28)
BlurBtn.Position = UDim2.new(0, 0, 0, 68)
BlurBtn.BackgroundColor3 = Theme.Secondary
BlurBtn.BackgroundTransparency = 0.08
BlurBtn.Text = Blur OFF
BlurBtn.TextColor3 = Theme.Text
BlurBtn.Font = Enum.Font.GothamBold
BlurBtn.TextSize = 12
BlurBtn.Parent = rightInnerSet
BlurBtn.AutoButtonColor = false
ensureCorner(BlurBtn, UDim.new(0, 10))
ensureStroke(BlurBtn, 1, Theme.Stroke, 0.15)
hoverScale(BlurBtn, 1.03)
addHover(BlurBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local ResetBtn = Instance.new(TextButton)
ResetBtn.Size = UDim2.new(0, 319, 0, 28)
ResetBtn.Position = UDim2.new(0, 0, 0, 102)
ResetBtn.BackgroundColor3 = Theme.Secondary
ResetBtn.BackgroundTransparency = 0.08
ResetBtn.Text = Reset Position
ResetBtn.TextColor3 = Theme.Text
ResetBtn.Font = Enum.Font.GothamBold
ResetBtn.TextSize = 12
ResetBtn.Parent = rightInnerSet
ResetBtn.AutoButtonColor = false
ensureCorner(ResetBtn, UDim.new(0, 10))
ensureStroke(ResetBtn, 1, Theme.Stroke, 0.15)
hoverScale(ResetBtn, 1.03)
addHover(ResetBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local DisableAnimBtn = Instance.new(TextButton)
DisableAnimBtn.Size = UDim2.new(0, 319, 0, 28)
DisableAnimBtn.Position = UDim2.new(0, 0, 0, 136)
DisableAnimBtn.BackgroundColor3 = Theme.Secondary
DisableAnimBtn.BackgroundTransparency = 0.08
DisableAnimBtn.Text = Disable Animations OFF
DisableAnimBtn.TextColor3 = Theme.Text
DisableAnimBtn.Font = Enum.Font.GothamBold
DisableAnimBtn.TextSize = 12
DisableAnimBtn.Parent = rightInnerSet
DisableAnimBtn.AutoButtonColor = false
ensureCorner(DisableAnimBtn, UDim.new(0, 10))
ensureStroke(DisableAnimBtn, 1, Theme.Stroke, 0.15)
hoverScale(DisableAnimBtn, 1.03)
addHover(DisableAnimBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local ShowHomeBtn = Instance.new(TextButton)
ShowHomeBtn.Size = UDim2.new(0, 319, 0, 28)
ShowHomeBtn.Position = UDim2.new(0, 0, 0, 170)
ShowHomeBtn.BackgroundColor3 = Theme.Secondary
ShowHomeBtn.BackgroundTransparency = 0.08
ShowHomeBtn.Text = Show Floating HOME ON
ShowHomeBtn.TextColor3 = Theme.Text
ShowHomeBtn.Font = Enum.Font.GothamBold
ShowHomeBtn.TextSize = 12
ShowHomeBtn.Parent = rightInnerSet
ShowHomeBtn.AutoButtonColor = false
ensureCorner(ShowHomeBtn, UDim.new(0, 10))
ensureStroke(ShowHomeBtn, 1, Theme.Stroke, 0.15)
hoverScale(ShowHomeBtn, 1.03)
addHover(ShowHomeBtn, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local function updateDisableAnimButton()
    DisableAnimBtn.Text = animationsEnabled and Disable Animations OFF or Disable Animations ON
end
local function updateShowHomeButton()
    ShowHomeBtn.Text = showFloatingHome and Show Floating HOME ON or Show Floating HOME OFF
end

DisableAnimBtn.MouseButton1ClickConnect(function()
    buttonPress(DisableAnimBtn)
    animationsEnabled = not animationsEnabled
    updateDisableAnimButton()
end)
ShowHomeBtn.MouseButton1ClickConnect(function()
    buttonPress(ShowHomeBtn)
    showFloatingHome = not showFloatingHome
    updateShowHomeButton()
    if not uiOpen and not MainFrame.Visible then
        HomeFloating.Visible = showFloatingHome
    end
end)

-- Settings logic
local function refreshScaleText()
    local pct = math.floor((currentScale or 1)  100 + 0.5)
    ScaleValue.Text = tostring(pct) .. %
end
local function refreshEffectText()
    if blackEnabled then
        EffectValue.Text = Black
    elseif blurEnabled then
        EffectValue.Text = Blur
    else
        EffectValue.Text = Plain
    end
end
local function updateBlackButton()
    BlackBtn.Text = blackEnabled and Black Screen ON or Black Screen OFF
end
local function updateBlurButton()
    BlurBtn.Text = blurEnabled and Blur ON or Blur OFF
end
local function applyUIScale(scale)
    currentScale = math.clamp(scale or 1, 0.75, 1.35)
    local s = ensureScale(MainFrame)
    if animationsEnabled then
        tween(s, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = currentScale})
    else
        s.Scale = currentScale
    end
    refreshScaleText()
end
local function resetUI()
    currentScale = 0.85
    MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    if MiniIcon then
        MiniIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    local s = ensureScale(MainFrame, 1)
    s.Scale = currentScale
    refreshScaleText()
end
local function toggleBlackScreen()
    blackEnabled = not blackEnabled
    if blackEnabled then
        BlackScreen.Visible = true
        if animationsEnabled then
            BlackScreen.BackgroundTransparency = 1
            tween(BlackScreen, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0})
        else
            BlackScreen.BackgroundTransparency = 0
        end
    else
        if animationsEnabled then
            local t = tween(BlackScreen, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
            t.CompletedOnce(function()
                if not blackEnabled then BlackScreen.Visible = false end
            end)
        else
            BlackScreen.BackgroundTransparency = 1
            BlackScreen.Visible = false
        end
    end
    refreshEffectText()
    updateBlackButton()
end
local function toggleBlur()
    blurEnabled = not blurEnabled
    if blurEnabled then
        BlurEffect.Enabled = true
        if animationsEnabled then
            tween(BlurEffect, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = 10})
        else
            BlurEffect.Size = 10
        end
    else
        if animationsEnabled then
            local t = tween(BlurEffect, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = 0})
            t.CompletedOnce(function()
                if not blurEnabled then BlurEffect.Enabled = false end
            end)
        else
            BlurEffect.Size = 0
            BlurEffect.Enabled = false
        end
    end
    refreshEffectText()
    updateBlurButton()
end

SmallBtn.MouseButton1ClickConnect(function() buttonPress(SmallBtn) applyUIScale(0.85) end)
NormalBtn.MouseButton1ClickConnect(function() buttonPress(NormalBtn) applyUIScale(1) end)
BlackBtn.MouseButton1ClickConnect(function() buttonPress(BlackBtn) toggleBlackScreen() end)
BlurBtn.MouseButton1ClickConnect(function() buttonPress(BlurBtn) toggleBlur() end)
ResetBtn.MouseButton1ClickConnect(function() buttonPress(ResetBtn) resetUI() end)

refreshScaleText()
refreshEffectText()
updateBlackButton()
updateBlurButton()
updateDisableAnimButton()
updateShowHomeButton()

-- ================================
-- Auto Cash Page (with interval selection)
-- ================================
local autoCashCard, autoCashInner = createCard(AutoCashPage, 20, 20, 335, 210, Auto Cash, Equip best items automatically)
-- Toggle button
local autoCashToggleBtn = Instance.new(TextButton)
autoCashToggleBtn.Size = UDim2.new(0, 250, 0, 42)
autoCashToggleBtn.Position = UDim2.new(0.5, -125, 0, 50)
autoCashToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
autoCashToggleBtn.BackgroundTransparency = 0
autoCashToggleBtn.Text = Auto Cash OFF
autoCashToggleBtn.TextColor3 = Theme.Text
autoCashToggleBtn.Font = Enum.Font.GothamBold
autoCashToggleBtn.TextSize = 14
autoCashToggleBtn.Parent = autoCashInner
autoCashToggleBtn.AutoButtonColor = false
ensureCorner(autoCashToggleBtn, UDim.new(0, 12))
hoverScale(autoCashToggleBtn, 1.03)
addHover(autoCashToggleBtn, {BackgroundTransparency = 0.1}, {BackgroundTransparency = 0})

-- Interval selection label
local intervalLabel = Instance.new(TextLabel)
intervalLabel.BackgroundTransparency = 1
intervalLabel.Size = UDim2.new(1, 0, 0, 20)
intervalLabel.Position = UDim2.new(0, 0, 0, 100)
intervalLabel.Text = Select interval
intervalLabel.TextColor3 = Theme.Text
intervalLabel.Font = Enum.Font.GothamSemibold
intervalLabel.TextSize = 12
intervalLabel.TextXAlignment = Enum.TextXAlignment.Left
intervalLabel.Parent = autoCashInner

-- Buttons for intervals
local btn1s = Instance.new(TextButton)
btn1s.Size = UDim2.new(0, 100, 0, 28)
btn1s.Position = UDim2.new(0, 0, 0, 125)
btn1s.BackgroundColor3 = Theme.Secondary
btn1s.BackgroundTransparency = 0.08
btn1s.Text = 1 second
btn1s.TextColor3 = Theme.Text
btn1s.Font = Enum.Font.GothamBold
btn1s.TextSize = 12
btn1s.Parent = autoCashInner
btn1s.AutoButtonColor = false
ensureCorner(btn1s, UDim.new(0, 10))
ensureStroke(btn1s, 1, Theme.Stroke, 0.15)
hoverScale(btn1s, 1.03)
addHover(btn1s, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local btn5s = Instance.new(TextButton)
btn5s.Size = UDim2.new(0, 100, 0, 28)
btn5s.Position = UDim2.new(0, 110, 0, 125)
btn5s.BackgroundColor3 = Theme.Secondary
btn5s.BackgroundTransparency = 0.08
btn5s.Text = 5 seconds
btn5s.TextColor3 = Theme.Text
btn5s.Font = Enum.Font.GothamBold
btn5s.TextSize = 12
btn5s.Parent = autoCashInner
btn5s.AutoButtonColor = false
ensureCorner(btn5s, UDim.new(0, 10))
ensureStroke(btn5s, 1, Theme.Stroke, 0.15)
hoverScale(btn5s, 1.03)
addHover(btn5s, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

local btn10s = Instance.new(TextButton)
btn10s.Size = UDim2.new(0, 100, 0, 28)
btn10s.Position = UDim2.new(0, 220, 0, 125)
btn10s.BackgroundColor3 = Theme.Secondary
btn10s.BackgroundTransparency = 0.08
btn10s.Text = 10 seconds
btn10s.TextColor3 = Theme.Text
btn10s.Font = Enum.Font.GothamBold
btn10s.TextSize = 12
btn10s.Parent = autoCashInner
btn10s.AutoButtonColor = false
ensureCorner(btn10s, UDim.new(0, 10))
ensureStroke(btn10s, 1, Theme.Stroke, 0.15)
hoverScale(btn10s, 1.03)
addHover(btn10s, {BackgroundTransparency = 0}, {BackgroundTransparency = 0.08})

-- Function to highlight active interval button
local function highlightIntervalButton(interval)
    local buttons = {btn1s, btn5s, btn10s}
    for _, btn in ipairs(buttons) do
        if tonumber(btn.Textmatch(%d+)) == interval then
            btn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
            btn.BackgroundTransparency = 0
        else
            btn.BackgroundColor3 = Theme.Secondary
            btn.BackgroundTransparency = 0.08
        end
    end
end

-- Interval button actions
btn1s.MouseButton1ClickConnect(function()
    buttonPress(btn1s)
    setAutoCashInterval(1)
    highlightIntervalButton(1)
end)
btn5s.MouseButton1ClickConnect(function()
    buttonPress(btn5s)
    setAutoCashInterval(5)
    highlightIntervalButton(5)
end)
btn10s.MouseButton1ClickConnect(function()
    buttonPress(btn10s)
    setAutoCashInterval(10)
    highlightIntervalButton(10)
end)

local function updateAutoCashUI()
    autoCashToggleBtn.Text = autoCashEnabled and Auto Cash ON or Auto Cash OFF
    autoCashToggleBtn.BackgroundColor3 = autoCashEnabled and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(30, 30, 40)
end

autoCashToggleBtn.MouseButton1ClickConnect(function()
    buttonPress(autoCashToggleBtn)
    toggleAutoCash()
    updateAutoCashUI()
end)

-- Initial highlight
highlightIntervalButton(autoCashInterval)

-- When script is destroyed, stop loop
ScreenGui.AncestryChangedConnect(function()
    if not ScreenGui.Parent then
        stopAutoCash()
    end
end)

-- ================================
-- Tabs system
-- ================================
local Tabs = {}
local ActiveTab = nil

local function showPage(name)
    for pageName, frame in pairs(Pages) do
        frame.Visible = (pageName == name)
    end
    for tabName, button in pairs(Tabs) do
        if tabName == name then
            if animationsEnabled then
                tween(button, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Color3.fromRGB(22, 22, 30),
                    TextColor3 = Theme.Accent
                })
            else
                button.BackgroundTransparency = 0
                button.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
                button.TextColor3 = Theme.Accent
            end
        else
            if animationsEnabled then
                tween(button, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 0.08,
                    BackgroundColor3 = Theme.Main,
                    TextColor3 = Theme.Text
                })
            else
                button.BackgroundTransparency = 0.08
                button.BackgroundColor3 = Theme.Main
                button.TextColor3 = Theme.Text
            end
        end
    end
    ActiveTab = name
end

local function AddTab(name)
    local Tab = Instance.new(TextButton)
    Tab.Size = UDim2.new(1, 0, 0, 40)
    Tab.BackgroundColor3 = Theme.Main
    Tab.BackgroundTransparency = 0.08
    Tab.Text = name
    Tab.TextColor3 = Theme.Text
    Tab.Font = Enum.Font.GothamBold
    Tab.TextSize = 13
    Tab.Parent = Sidebar
    Tab.AutoButtonColor = false
    ensureCorner(Tab, UDim.new(0, 12))
    ensureStroke(Tab, 1, Theme.Stroke, 0.18)
    ensureScale(Tab, 1)
    Tabs[name] = Tab
    Tab.MouseEnterConnect(function()
        if not animationsEnabled then return end
        if ActiveTab ~= name then
            tween(Tab, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundTransparency = 0,
                TextColor3 = Theme.Accent
            })
        end
        tween(ensureScale(Tab), TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1.03})
    end)
    Tab.MouseLeaveConnect(function()
        if not animationsEnabled then return end
        if ActiveTab ~= name then
            tween(Tab, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundTransparency = 0.08,
                TextColor3 = Theme.Text
            })
        end
        tween(ensureScale(Tab), TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1})
    end)
    Tab.MouseButton1ClickConnect(function()
        buttonPress(Tab)
        softPulse(Tab)
        showPage(name)
    end)
end

AddTab(Teleport)
AddTab(Discord)
AddTab(Keybinds)
AddTab(Settings)
AddTab(AutoCash)   -- NEW TAB

-- Mini Icon (when UI minimized)
MiniIcon = Instance.new(ImageButton)
MiniIcon.Size = UDim2.new(0, 55, 0, 55)
MiniIcon.AnchorPoint = Vector2.new(0.5, 0.5)
MiniIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
MiniIcon.BackgroundColor3 = Theme.Main
MiniIcon.Image = rbxthumbtype=Asset&id=11636146039&w=420&h=420
MiniIcon.ScaleType = Enum.ScaleType.Crop
MiniIcon.Visible = false
MiniIcon.Parent = ScreenGui
MiniIcon.AutoButtonColor = false
ensureCorner(MiniIcon, UDim.new(1, 0))
ensureStroke(MiniIcon, 2, Theme.Accent, 0)
ensureScale(MiniIcon, 1)

-- Exit confirmation
local ConfirmFrame = Instance.new(Frame)
ConfirmFrame.Size = UDim2.new(0, 300, 0, 150)
ConfirmFrame.AnchorPoint = Vector2.new(0.5, 0.5)
ConfirmFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
ConfirmFrame.BackgroundColor3 = Theme.Main
ConfirmFrame.Visible = false
ConfirmFrame.ZIndex = 20
ConfirmFrame.Parent = ScreenGui
ensureCorner(ConfirmFrame, UDim.new(0, 15))
ensureStroke(ConfirmFrame, 2, Theme.Accent, 0)
ensureScale(ConfirmFrame, 1)

local ConfTitle = Instance.new(TextLabel)
ConfTitle.Text = EXIT CONFIRMATION
ConfTitle.Size = UDim2.new(1, 0, 0, 40)
ConfTitle.TextColor3 = Theme.Accent
ConfTitle.Font = Enum.Font.GothamBold
ConfTitle.TextSize = 14
ConfTitle.BackgroundTransparency = 1
ConfTitle.Parent = ConfirmFrame

local ConfMsg = Instance.new(TextLabel)
ConfMsg.Text = Are you sure you want to close SAMX
ConfMsg.Size = UDim2.new(1, 0, 0, 40)
ConfMsg.Position = UDim2.new(0, 0, 0, 40)
ConfMsg.TextColor3 = Theme.Text
ConfMsg.Font = Enum.Font.Gotham
ConfMsg.TextSize = 13
ConfMsg.BackgroundTransparency = 1
ConfMsg.Parent = ConfirmFrame

local Yes = Instance.new(TextButton)
Yes.Text = YES, EXIT
Yes.Size = UDim2.new(0, 110, 0, 35)
Yes.Position = UDim2.new(0.1, 0, 0.65, 0)
Yes.BackgroundColor3 = Theme.Accent
Yes.TextColor3 = Color3.fromRGB(0, 0, 0)
Yes.Font = Enum.Font.GothamBold
Yes.TextSize = 12
Yes.Parent = ConfirmFrame
Yes.AutoButtonColor = false
ensureCorner(Yes, UDim.new(0, 8))
ensureScale(Yes, 1)

local No = Instance.new(TextButton)
No.Text = CANCEL
No.Size = UDim2.new(0, 110, 0, 35)
No.Position = UDim2.new(0.55, 0, 0.65, 0)
No.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
No.TextColor3 = Theme.Text
No.Font = Enum.Font.GothamBold
No.TextSize = 12
No.Parent = ConfirmFrame
No.AutoButtonColor = false
ensureCorner(No, UDim.new(0, 8))
ensureScale(No, 1)

-- Hovers
hoverScale(MinBtn, 1.04)
hoverScale(CloseBtn, 1.04)
hoverScale(Yes, 1.02)
hoverScale(No, 1.02)
hoverScale(MiniIcon, 1.06)
addHover(MinBtn, {TextTransparency = 0.05}, {TextTransparency = 0})
addHover(CloseBtn, {TextTransparency = 0.05}, {TextTransparency = 0})
addHover(Yes, {BackgroundTransparency = 0.08}, {BackgroundTransparency = 0})
addHover(No, {BackgroundTransparency = 0.15}, {BackgroundTransparency = 0})
addHover(MiniIcon, {Size = UDim2.new(0, 60, 0, 60)}, {Size = UDim2.new(0, 55, 0, 55)})
makeDraggable(MiniIcon)

-- OpenClose animations
local function AnimateOpen()
    if uiOpen then return end
    uiOpen = true
    HomeFloating.Visible = false
    Backdrop.Visible = true
    if animationsEnabled then
        Backdrop.BackgroundTransparency = 1
        tween(Backdrop, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.35})
        if blurEnabled then
            BlurEffect.Enabled = true
            tween(BlurEffect, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = 10})
        end
    else
        Backdrop.BackgroundTransparency = 0.35
        if blurEnabled then
            BlurEffect.Enabled = true
            BlurEffect.Size = 10
        end
    end
    MainFrame.Visible = true
    if animationsEnabled then
        MainFrame.Position = UDim2.new(0.5, 0, 0.5, 16)
        MainFrame.Size = UDim2.new(0, 0, 0, 0)
        MainFrame.BackgroundTransparency = 1
        MainScale.Scale = 0.78
        tween(MainScale, TweenInfo.new(0.58, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = currentScale})
        tween(MainFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 560, 0, 390),
            BackgroundTransparency = Theme.GlassTrans,
            Position = UDim2.new(0.5, 0, 0.5, 0)
        })
        tween(MainStroke, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0})
        tween(Title, TweenInfo.new(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0})
        tween(MinBtn, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0})
        tween(CloseBtn, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0})
    else
        MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        MainFrame.Size = UDim2.new(0, 560, 0, 390)
        MainFrame.BackgroundTransparency = Theme.GlassTrans
        MainScale.Scale = currentScale
        MainStroke.Transparency = 0
        Title.TextTransparency = 0
        MinBtn.TextTransparency = 0
        CloseBtn.TextTransparency = 0
    end
    showPage(Teleport)
end

local function AnimateClose(frame, callback)
    if not animationsEnabled then
        frame.Visible = false
        if callback then callback() end
        return
    end
    local scale = ensureScale(frame, 1)
    tween(scale, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.84})
    local t = tween(frame, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 0, 0, 0),
        BackgroundTransparency = 1
    })
    t.CompletedOnce(function()
        scale.Scale = 1
        if callback then callback() end
    end)
end

MinBtn.MouseButton1ClickConnect(function()
    buttonPress(MinBtn)
    uiOpen = false
    AnimateClose(MainFrame, function()
        MainFrame.Visible = false
        Backdrop.Visible = false
        Backdrop.BackgroundTransparency = 1
        BlurEffect.Enabled = false
        BlurEffect.Size = 0
        MiniIcon.Visible = true
        MiniIcon.Size = UDim2.new(0, 0, 0, 0)
        if animationsEnabled then
            local s = ensureScale(MiniIcon, 0.72)
            tween(s, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
            tween(MiniIcon, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, 55, 0, 55)})
        else
            ensureScale(MiniIcon, 1).Scale = 1
            MiniIcon.Size = UDim2.new(0, 55, 0, 55)
        end
        if showFloatingHome then
            HomeFloating.Visible = true
            if animationsEnabled then
                HomeFloating.Size = UDim2.new(0, 0, 0, 0)
                local fs = ensureScale(HomeFloating, 0.7)
                tween(fs, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
                tween(HomeFloating, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, 90, 0, 45)})
            else
                ensureScale(HomeFloating, 1).Scale = 1
                HomeFloating.Size = UDim2.new(0, 90, 0, 45)
            end
        else
            HomeFloating.Visible = false
        end
    end)
end)

MiniIcon.MouseButton1ClickConnect(function()
    buttonPress(MiniIcon)
    if animationsEnabled then
        local s = ensureScale(MiniIcon, 1)
        tween(s, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.72})
        local t = tween(MiniIcon, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.new(0, 0, 0, 0)})
        t.CompletedOnce(function()
            MiniIcon.Visible = false
            AnimateOpen()
        end)
    else
        MiniIcon.Size = UDim2.new(0, 0, 0, 0)
        MiniIcon.Visible = false
        AnimateOpen()
    end
end)

CloseBtn.MouseButton1ClickConnect(function()
    buttonPress(CloseBtn)
    exitOpen = true
    ConfirmFrame.Visible = true
    modalOpen(ConfirmFrame, UDim2.new(0, 300, 0, 150))
end)

No.MouseButton1ClickConnect(function()
    buttonPress(No)
    exitOpen = false
    modalClose(ConfirmFrame, function() ConfirmFrame.Visible = false end)
end)

Yes.MouseButton1ClickConnect(function()
    buttonPress(Yes)
    modalClose(ConfirmFrame, function()
        if animationsEnabled then
            tween(BlackScreen, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0})
        else
            BlackScreen.BackgroundTransparency = 0
        end
        BlackScreen.Visible = true
        if animationsEnabled then
            tween(Backdrop, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
            tween(MainScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.7})
            tween(MainFrame, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 0.5, 18)
            })
        else
            Backdrop.BackgroundTransparency = 1
            MainScale.Scale = 0.7
            MainFrame.BackgroundTransparency = 1
            MainFrame.Position = UDim2.new(0.5, 0, 0.5, 18)
        end
        task.wait(0.28)
        stopAutoCash() -- Stop loop when script is destroyed
        ScreenGuiDestroy()
        if BlurEffect and BlurEffect.Parent then BlurEffectDestroy() end
    end)
end)

-- Keybinds
UserInputService.InputBeganConnect(function(input, gameProcessed)
    if gameProcessed then return end
    local key = input.KeyCode
    if key == Enum.KeyCode.G then
        if uiOpen then
            buttonPress(MinBtn)
        else
            if MiniIcon.Visible then
                MiniIcon.MouseButton1ClickFire()
            else
                AnimateOpen()
            end
        end
    elseif key == Enum.KeyCode.H then
        if HomeFloating and HomeFloating.Visible then
            HomeFloating.MouseButton1ClickFire()
        else
            teleportTo(Vector3.new(-132, 54, -74))
        end
    elseif key == Enum.KeyCode.X then
        CloseBtn.MouseButton1ClickFire()
    end
end)

-- Start
AnimateOpen()
showPage(Teleport)
updateBlackButton()
updateBlurButton()
updateDisableAnimButton()
updateShowHomeButton()
updateAutoCashUI()
highlightIntervalButton(autoCashInterval)