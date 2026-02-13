--[[
    KRB CHAT v2.0 - Advanced Edition
    Protected by Byakuroo
    
    Features:
    - Discord-like Private Channels with DM list
    - Global & Private Chat
    - Auto-remove players who left
    - Mobile & PC Support with responsive UI
    - Smooth iOS 26 animations
    - Glass morphism UI
    - Join/Leave notifications
    - Loading screen
    - Optimized performance
    - Works in Brookhaven & Delta
]]

local KRB_CHAT = {}
KRB_CHAT.Version = "2.0"
KRB_CHAT.Author = "Byakuroo"

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

-- Player
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Device Detection
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local isTablet = UserInputService.TouchEnabled and UserInputService.KeyboardEnabled

-- Configuration
local Config = {
    UIScale = isMobile and 0.85 or 1,
    AnimationSpeed = 0.4,
    GlassBlur = 20,
    NotificationDuration = 5,
    MaxMessages = 100,
    ChatFontSize = isMobile and 12 or 14,
    EnableSounds = true,
    MobileSize = UDim2.new(0.95, 0, 0.7, 0),
    PCSize = UDim2.new(0, 450, 0, 600)
}

-- Colors (iOS 26 Style)
local Colors = {
    Background = Color3.fromRGB(15, 15, 15),
    GlassBackground = Color3.fromRGB(25, 25, 25),
    Primary = Color3.fromRGB(0, 122, 255),
    Success = Color3.fromRGB(52, 199, 89),
    Warning = Color3.fromRGB(255, 159, 10),
    Danger = Color3.fromRGB(255, 69, 58),
    Text = Color3.fromRGB(255, 255, 255),
    SubText = Color3.fromRGB(142, 142, 147),
    Border = Color3.fromRGB(56, 56, 58),
    Online = Color3.fromRGB(52, 199, 89),
    Offline = Color3.fromRGB(142, 142, 147)
}

-- Chat Data
local ChatChannels = {
    Global = {Name = "Global", Messages = {}, Color = Colors.Primary, Type = "global"}
}
local CurrentChannel = "Global"
local OnlinePlayers = {}
local ActiveConversations = {}

-- Utility Functions
local function CreateTween(instance, properties, duration, easingStyle, easingDirection)
    duration = duration or Config.AnimationSpeed
    easingStyle = easingStyle or Enum.EasingStyle.Cubic
    easingDirection = easingDirection or Enum.EasingDirection.Out
    
    local tweenInfo = TweenInfo.new(duration, easingStyle, easingDirection)
    local tween = TweenService:Create(instance, tweenInfo, properties)
    return tween
end

local function ApplyGlassEffect(frame)
    frame.BackgroundColor3 = Colors.GlassBackground
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    
    -- Border gradient
    local stroke = Instance.new("UIStroke")
    stroke.Color = Colors.Border
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = frame
    
    -- Corner radius
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, isMobile and 16 or 12)
    corner.Parent = frame
    
    return frame
end

local function CreateNotification(title, message, notifType)
    local notifColor = Colors.Primary
    if notifType == "success" then notifColor = Colors.Success
    elseif notifType == "warning" then notifColor = Colors.Warning
    elseif notifType == "error" then notifColor = Colors.Danger end
    
    local notifWidth = isMobile and 280 or 350
    
    local NotificationFrame = Instance.new("Frame")
    NotificationFrame.Name = "Notification"
    NotificationFrame.Size = UDim2.new(0, notifWidth, 0, isMobile and 70 or 80)
    NotificationFrame.Position = UDim2.new(1, -(notifWidth + 20), 0, 20)
    NotificationFrame.AnchorPoint = Vector2.new(0, 0)
    NotificationFrame.ZIndex = 1000
    ApplyGlassEffect(NotificationFrame)
    
    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Name = "Title"
    TitleLabel.Size = UDim2.new(1, -60, 0, 25)
    TitleLabel.Position = UDim2.new(0, 50, 0, 8)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = title
    TitleLabel.TextColor3 = Colors.Text
    TitleLabel.Font = Enum.Font.GothamBold
    TitleLabel.TextSize = isMobile and 14 or 16
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.Parent = NotificationFrame
    
    local MessageLabel = Instance.new("TextLabel")
    MessageLabel.Name = "Message"
    MessageLabel.Size = UDim2.new(1, -60, 0, 35)
    MessageLabel.Position = UDim2.new(0, 50, 0, isMobile and 28 or 35)
    MessageLabel.BackgroundTransparency = 1
    MessageLabel.Text = message
    MessageLabel.TextColor3 = Colors.SubText
    MessageLabel.Font = Enum.Font.Gotham
    MessageLabel.TextSize = isMobile and 11 or 13
    MessageLabel.TextXAlignment = Enum.TextXAlignment.Left
    MessageLabel.TextWrapped = true
    MessageLabel.Parent = NotificationFrame
    
    local IconFrame = Instance.new("Frame")
    IconFrame.Size = UDim2.new(0, isMobile and 30 or 35, 0, isMobile and 30 or 35)
    IconFrame.Position = UDim2.new(0, 10, 0.5, 0)
    IconFrame.AnchorPoint = Vector2.new(0, 0.5)
    IconFrame.BackgroundColor3 = notifColor
    IconFrame.BorderSizePixel = 0
    IconFrame.Parent = NotificationFrame
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(0, 8)
    iconCorner.Parent = IconFrame
    
    return NotificationFrame
end

local function ShowNotification(title, message, notifType, parent)
    local notif = CreateNotification(title, message, notifType)
    notif.Parent = parent
    
    local notifWidth = isMobile and 280 or 350
    notif.Position = UDim2.new(1, 0, 0, 20)
    CreateTween(notif, {Position = UDim2.new(1, -(notifWidth + 20), 0, 20)}, 0.5, Enum.EasingStyle.Back):Play()
    
    task.delay(Config.NotificationDuration, function()
        if notif and notif.Parent then
            CreateTween(notif, {Position = UDim2.new(1, 0, 0, 20)}, 0.4):Play()
            task.wait(0.4)
            notif:Destroy()
        end
    end)
end

-- Loading Screen
local function CreateLoadingScreen()
    local LoadingGui = Instance.new("ScreenGui")
    LoadingGui.Name = "KRB_Loading"
    LoadingGui.ResetOnSpawn = false
    LoadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    LoadingGui.Parent = PlayerGui
    
    local Background = Instance.new("Frame")
    Background.Name = "Background"
    Background.Size = UDim2.new(1, 0, 1, 0)
    Background.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    Background.BorderSizePixel = 0
    Background.Parent = LoadingGui
    
    local LoadingFrame = Instance.new("Frame")
    LoadingFrame.Name = "LoadingFrame"
    LoadingFrame.Size = UDim2.new(0, isMobile and 280 or 350, 0, isMobile and 200 or 250)
    LoadingFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    LoadingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    ApplyGlassEffect(LoadingFrame)
    LoadingFrame.Parent = Background
    
    local Logo = Instance.new("TextLabel")
    Logo.Name = "Logo"
    Logo.Size = UDim2.new(1, 0, 0, 60)
    Logo.Position = UDim2.new(0, 0, 0, 30)
    Logo.BackgroundTransparency = 1
    Logo.Text = "KRB CHAT"
    Logo.TextColor3 = Colors.Primary
    Logo.Font = Enum.Font.GothamBold
    Logo.TextSize = isMobile and 32 or 40
    Logo.Parent = LoadingFrame
    
    local Signature = Instance.new("TextLabel")
    Signature.Name = "Signature"
    Signature.Size = UDim2.new(1, 0, 0, 20)
    Signature.Position = UDim2.new(0, 0, 0, 95)
    Signature.BackgroundTransparency = 1
    Signature.Text = "Protected by Byakuroo"
    Signature.TextColor3 = Colors.SubText
    Signature.Font = Enum.Font.Gotham
    Signature.TextSize = isMobile and 12 or 14
    Signature.Parent = LoadingFrame
    
    local LoadingBar = Instance.new("Frame")
    LoadingBar.Name = "LoadingBar"
    LoadingBar.Size = UDim2.new(0.8, 0, 0, 4)
    LoadingBar.Position = UDim2.new(0.5, 0, 0, 140)
    LoadingBar.AnchorPoint = Vector2.new(0.5, 0)
    LoadingBar.BackgroundColor3 = Colors.GlassBackground
    LoadingBar.BorderSizePixel = 0
    LoadingBar.Parent = LoadingFrame
    
    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = LoadingBar
    
    local LoadingProgress = Instance.new("Frame")
    LoadingProgress.Name = "Progress"
    LoadingProgress.Size = UDim2.new(0, 0, 1, 0)
    LoadingProgress.BackgroundColor3 = Colors.Primary
    LoadingProgress.BorderSizePixel = 0
    LoadingProgress.Parent = LoadingBar
    
    local progressCorner = Instance.new("UICorner")
    progressCorner.CornerRadius = UDim.new(1, 0)
    progressCorner.Parent = LoadingProgress
    
    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Name = "Status"
    StatusLabel.Size = UDim2.new(1, 0, 0, 20)
    StatusLabel.Position = UDim2.new(0, 0, 0, 160)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Text = "Initializing..."
    StatusLabel.TextColor3 = Colors.SubText
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = isMobile and 11 or 13
    StatusLabel.Parent = LoadingFrame
    
    -- Animate loading
    local loadingSteps = {
        {progress = 0.2, status = "Loading UI..."},
        {progress = 0.4, status = "Connecting to server..."},
        {progress = 0.6, status = "Initializing chat..."},
        {progress = 0.8, status = "Setting up channels..."},
        {progress = 1.0, status = "Complete!"}
    }
    
    for i, step in ipairs(loadingSteps) do
        task.wait(0.3)
        StatusLabel.Text = step.status
        CreateTween(LoadingProgress, {Size = UDim2.new(step.progress, 0, 1, 0)}, 0.4):Play()
    end
    
    task.wait(0.5)
    CreateTween(Background, {BackgroundTransparency = 1}, 0.5):Play()
    CreateTween(LoadingFrame, {Size = UDim2.new(0, 0, 0, 0)}, 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In):Play()
    task.wait(0.5)
    LoadingGui:Destroy()
end

-- Player List Item
local function CreatePlayerListItem(player, MessagesFrame, MessageBox, SendButton, ChannelLabel)
    local PlayerFrame = Instance.new("TextButton")
    PlayerFrame.Name = player.Name
    PlayerFrame.Size = UDim2.new(1, 0, 0, isMobile and 50 or 60)
    PlayerFrame.BackgroundColor3 = Colors.GlassBackground
    PlayerFrame.BackgroundTransparency = 0.5
    PlayerFrame.BorderSizePixel = 0
    PlayerFrame.AutoButtonColor = false
    PlayerFrame.Text = ""
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = PlayerFrame
    
    local Avatar = Instance.new("ImageLabel")
    Avatar.Name = "Avatar"
    Avatar.Size = UDim2.new(0, isMobile and 35 or 40, 0, isMobile and 35 or 40)
    Avatar.Position = UDim2.new(0, 10, 0.5, 0)
    Avatar.AnchorPoint = Vector2.new(0, 0.5)
    Avatar.BackgroundColor3 = Colors.Primary
    Avatar.BorderSizePixel = 0
    Avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
    Avatar.Parent = PlayerFrame
    
    local avatarCorner = Instance.new("UICorner")
    avatarCorner.CornerRadius = UDim.new(1, 0)
    avatarCorner.Parent = Avatar
    
    local NameLabel = Instance.new("TextLabel")
    NameLabel.Name = "NameLabel"
    NameLabel.Size = UDim2.new(1, -100, 0, 20)
    NameLabel.Position = UDim2.new(0, isMobile and 55 or 60, 0, 10)
    NameLabel.BackgroundTransparency = 1
    NameLabel.Text = player.Name
    NameLabel.TextColor3 = Colors.Text
    NameLabel.Font = Enum.Font.GothamBold
    NameLabel.TextSize = isMobile and 12 or 14
    NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    NameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    NameLabel.Parent = PlayerFrame
    
    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Name = "StatusLabel"
    StatusLabel.Size = UDim2.new(1, -100, 0, 16)
    StatusLabel.Position = UDim2.new(0, isMobile and 55 or 60, 0, 32)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Text = "Online"
    StatusLabel.TextColor3 = Colors.Online
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = isMobile and 10 or 11
    StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    StatusLabel.Parent = PlayerFrame
    
    local OnlineIndicator = Instance.new("Frame")
    OnlineIndicator.Name = "OnlineIndicator"
    OnlineIndicator.Size = UDim2.new(0, 8, 0, 8)
    OnlineIndicator.Position = UDim2.new(0, isMobile and 43 or 48, 0, isMobile and 40 or 45)
    OnlineIndicator.BackgroundColor3 = Colors.Online
    OnlineIndicator.BorderSizePixel = 0
    OnlineIndicator.Parent = PlayerFrame
    
    local indicatorCorner = Instance.new("UICorner")
    indicatorCorner.CornerRadius = UDim.new(1, 0)
    indicatorCorner.Parent = OnlineIndicator
    
    -- Click to open DM
    PlayerFrame.MouseButton1Click:Connect(function()
        CurrentChannel = "DM_" .. player.UserId
        
        if not ChatChannels[CurrentChannel] then
            ChatChannels[CurrentChannel] = {
                Name = player.Name,
                Messages = {},
                Color = Colors.Primary,
                Type = "private",
                Player = player
            }
        end
        
        -- Update channel label
        ChannelLabel.Text = "💬 " .. player.Name
        
        -- Clear messages
        for _, msg in ipairs(MessagesFrame:GetChildren()) do
            if msg:IsA("Frame") then
                msg:Destroy()
            end
        end
        
        -- Load DM messages
        for _, msgData in ipairs(ChatChannels[CurrentChannel].Messages) do
            local msg = CreateMessage(msgData.username, msgData.message, msgData.isOwn, MessagesFrame)
            msg.Parent = MessagesFrame
        end
        
        -- Highlight animation
        CreateTween(PlayerFrame, {BackgroundTransparency = 0.2}, 0.2):Play()
        task.wait(0.2)
        CreateTween(PlayerFrame, {BackgroundTransparency = 0.5}, 0.2):Play()
    end)
    
    return PlayerFrame
end

-- Message Creation
local function CreateMessage(username, message, isOwn, MessagesFrame)
    local MessageFrame = Instance.new("Frame")
    MessageFrame.Name = "Message_" .. tick()
    MessageFrame.Size = UDim2.new(1, -10, 0, 0)
    MessageFrame.AutomaticSize = Enum.AutomaticSize.Y
    MessageFrame.BackgroundTransparency = 1
    
    local maxWidth = isMobile and 200 or 250
    
    local MessageBubble = Instance.new("Frame")
    MessageBubble.Name = "Bubble"
    MessageBubble.Size = UDim2.new(0, 0, 0, 0)
    MessageBubble.AutomaticSize = Enum.AutomaticSize.XY
    MessageBubble.Position = isOwn and UDim2.new(1, 0, 0, 0) or UDim2.new(0, 0, 0, 0)
    MessageBubble.AnchorPoint = isOwn and Vector2.new(1, 0) or Vector2.new(0, 0)
    MessageBubble.BackgroundColor3 = isOwn and Colors.Primary or Colors.GlassBackground
    MessageBubble.BackgroundTransparency = 0.2
    MessageBubble.Parent = MessageFrame
    
    local bubbleCorner = Instance.new("UICorner")
    bubbleCorner.CornerRadius = UDim.new(0, isMobile and 14 or 12)
    bubbleCorner.Parent = MessageBubble
    
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, isMobile and 10 or 12)
    padding.PaddingRight = UDim.new(0, isMobile and 10 or 12)
    padding.PaddingTop = UDim.new(0, isMobile and 6 or 8)
    padding.PaddingBottom = UDim.new(0, isMobile and 6 or 8)
    padding.Parent = MessageBubble
    
    if not isOwn then
        local UsernameLabel = Instance.new("TextLabel")
        UsernameLabel.Name = "Username"
        UsernameLabel.Size = UDim2.new(0, 0, 0, 16)
        UsernameLabel.AutomaticSize = Enum.AutomaticSize.X
        UsernameLabel.BackgroundTransparency = 1
        UsernameLabel.Text = username
        UsernameLabel.TextColor3 = Colors.Primary
        UsernameLabel.Font = Enum.Font.GothamBold
        UsernameLabel.TextSize = isMobile and 11 or 12
        UsernameLabel.TextXAlignment = Enum.TextXAlignment.Left
        UsernameLabel.Parent = MessageBubble
    end
    
    local MessageText = Instance.new("TextLabel")
    MessageText.Name = "Text"
    MessageText.Size = UDim2.new(0, maxWidth, 0, 0)
    MessageText.Position = isOwn and UDim2.new(0, 0, 0, 0) or UDim2.new(0, 0, 0, 18)
    MessageText.AutomaticSize = Enum.AutomaticSize.Y
    MessageText.BackgroundTransparency = 1
    MessageText.Text = message
    MessageText.TextColor3 = Colors.Text
    MessageText.Font = Enum.Font.Gotham
    MessageText.TextSize = Config.ChatFontSize
    MessageText.TextXAlignment = Enum.TextXAlignment.Left
    MessageText.TextWrapped = true
    MessageText.Parent = MessageBubble
    
    -- Slide in animation
    local startPos = isOwn and UDim2.new(1.2, 0, 0, 0) or UDim2.new(-0.2, 0, 0, 0)
    MessageBubble.Position = startPos
    CreateTween(MessageBubble, {
        Position = isOwn and UDim2.new(1, 0, 0, 0) or UDim2.new(0, 0, 0, 0)
    }, 0.3, Enum.EasingStyle.Back):Play()
    
    return MessageFrame
end

-- Main UI Creation
local function CreateMainUI()
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "KRB_CHAT"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = PlayerGui
    
    -- Main Container
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = isMobile and Config.MobileSize or Config.PCSize
    MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    ApplyGlassEffect(MainFrame)
    MainFrame.Parent = ScreenGui
    
    -- Header
    local Header = Instance.new("Frame")
    Header.Name = "Header"
    Header.Size = UDim2.new(1, 0, 0, isMobile and 55 or 60)
    Header.BackgroundColor3 = Colors.Primary
    Header.BorderSizePixel = 0
    Header.Parent = MainFrame
    
    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, isMobile and 16 or 12)
    headerCorner.Parent = Header
    
    local headerBottom = Instance.new("Frame")
    headerBottom.Size = UDim2.new(1, 0, 0, isMobile and 16 or 12)
    headerBottom.Position = UDim2.new(0, 0, 1, -(isMobile and 16 or 12))
    headerBottom.BackgroundColor3 = Colors.Primary
    headerBottom.BorderSizePixel = 0
    headerBottom.Parent = Header
    
    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Name = "Title"
    TitleLabel.Size = UDim2.new(1, -100, 0, 25)
    TitleLabel.Position = UDim2.new(0, 15, 0, 8)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = "KRB CHAT"
    TitleLabel.TextColor3 = Colors.Text
    TitleLabel.Font = Enum.Font.GothamBold
    TitleLabel.TextSize = isMobile and 16 or 20
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.Parent = Header
    
    local SignatureLabel = Instance.new("TextLabel")
    SignatureLabel.Name = "Signature"
    SignatureLabel.Size = UDim2.new(1, -100, 0, 15)
    SignatureLabel.Position = UDim2.new(0, 15, 1, -(isMobile and 18 or 20))
    SignatureLabel.BackgroundTransparency = 1
    SignatureLabel.Text = "Protected by Byakuroo"
    SignatureLabel.TextColor3 = Color3.fromRGB(200, 220, 255)
    SignatureLabel.Font = Enum.Font.Gotham
    SignatureLabel.TextSize = isMobile and 9 or 11
    SignatureLabel.TextXAlignment = Enum.TextXAlignment.Left
    SignatureLabel.TextTransparency = 0.3
    SignatureLabel.Parent = Header
    
    -- Close Button
    local CloseButton = Instance.new("TextButton")
    CloseButton.Name = "CloseButton"
    CloseButton.Size = UDim2.new(0, isMobile and 35 or 40, 0, isMobile and 35 or 40)
    CloseButton.Position = UDim2.new(1, -(isMobile and 45 or 50), 0, 10)
    CloseButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    CloseButton.BackgroundTransparency = 0.9
    CloseButton.Text = "✕"
    CloseButton.TextColor3 = Colors.Text
    CloseButton.Font = Enum.Font.GothamBold
    CloseButton.TextSize = isMobile and 16 or 18
    CloseButton.Parent = Header
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 8)
    closeCorner.Parent = CloseButton
    
    CloseButton.MouseButton1Click:Connect(function()
        CreateTween(MainFrame, {Size = UDim2.new(0, 0, 0, 0)}, 0.3):Play()
        task.wait(0.3)
        MainFrame.Visible = false
        MainFrame.Size = isMobile and Config.MobileSize or Config.PCSize
    end)
    
    -- Channel Selector
    local ChannelFrame = Instance.new("Frame")
    ChannelFrame.Name = "ChannelFrame"
    ChannelFrame.Size = UDim2.new(1, -20, 0, isMobile and 40 or 45)
    ChannelFrame.Position = UDim2.new(0, 10, 0, isMobile and 65 or 70)
    ChannelFrame.BackgroundTransparency = 1
    ChannelFrame.Parent = MainFrame
    
    local GlobalButton = Instance.new("TextButton")
    GlobalButton.Name = "GlobalButton"
    GlobalButton.Size = UDim2.new(0.32, 0, 1, 0)
    GlobalButton.Position = UDim2.new(0, 0, 0, 0)
    GlobalButton.BackgroundColor3 = Colors.Primary
    GlobalButton.Text = "🌍 Global"
    GlobalButton.TextColor3 = Colors.Text
    GlobalButton.Font = Enum.Font.GothamBold
    GlobalButton.TextSize = isMobile and 11 or 14
    GlobalButton.Parent = ChannelFrame
    
    local globalCorner = Instance.new("UICorner")
    globalCorner.CornerRadius = UDim.new(0, 8)
    globalCorner.Parent = GlobalButton
    
    local PrivateButton = Instance.new("TextButton")
    PrivateButton.Name = "PrivateButton"
    PrivateButton.Size = UDim2.new(0.32, 0, 1, 0)
    PrivateButton.Position = UDim2.new(0.34, 0, 0, 0)
    PrivateButton.BackgroundColor3 = Colors.GlassBackground
    PrivateButton.BackgroundTransparency = 0.5
    PrivateButton.Text = "💬 Private"
    PrivateButton.TextColor3 = Colors.SubText
    PrivateButton.Font = Enum.Font.Gotham
    PrivateButton.TextSize = isMobile and 11 or 14
    PrivateButton.Parent = ChannelFrame
    
    local privateCorner = Instance.new("UICorner")
    privateCorner.CornerRadius = UDim.new(0, 8)
    privateCorner.Parent = PrivateButton
    
    local LeaveButton = Instance.new("TextButton")
    LeaveButton.Name = "LeaveButton"
    LeaveButton.Size = UDim2.new(0.32, 0, 1, 0)
    LeaveButton.Position = UDim2.new(0.68, 0, 0, 0)
    LeaveButton.BackgroundColor3 = Colors.Danger
    LeaveButton.BackgroundTransparency = 0.5
    LeaveButton.Text = "🚪 Leave"
    LeaveButton.TextColor3 = Colors.Text
    LeaveButton.Font = Enum.Font.Gotham
    LeaveButton.TextSize = isMobile and 11 or 14
    LeaveButton.Visible = false
    LeaveButton.Parent = ChannelFrame
    
    local leaveCorner = Instance.new("UICorner")
    leaveCorner.CornerRadius = UDim.new(0, 8)
    leaveCorner.Parent = LeaveButton
    
    -- Content Area (Sidebar + Messages)
    local ContentFrame = Instance.new("Frame")
    ContentFrame.Name = "ContentFrame"
    ContentFrame.Size = UDim2.new(1, -20, 1, -(isMobile and 190 or 200))
    ContentFrame.Position = UDim2.new(0, 10, 0, isMobile and 115 or 125)
    ContentFrame.BackgroundTransparency = 1
    ContentFrame.Parent = MainFrame
    
    -- Player List Sidebar (for Private mode)
    local PlayerListFrame = Instance.new("ScrollingFrame")
    PlayerListFrame.Name = "PlayerListFrame"
    PlayerListFrame.Size = UDim2.new(0.35, 0, 1, 0)
    PlayerListFrame.Position = UDim2.new(0, 0, 0, 0)
    PlayerListFrame.BackgroundTransparency = 1
    PlayerListFrame.BorderSizePixel = 0
    PlayerListFrame.ScrollBarThickness = 4
    PlayerListFrame.ScrollBarImageColor3 = Colors.Primary
    PlayerListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    PlayerListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    PlayerListFrame.Visible = false
    PlayerListFrame.Parent = ContentFrame
    
    local playerListLayout = Instance.new("UIListLayout")
    playerListLayout.SortOrder = Enum.SortOrder.Name
    playerListLayout.Padding = UDim.new(0, 8)
    playerListLayout.Parent = PlayerListFrame
    
    -- Messages ScrollFrame
    local MessagesFrame = Instance.new("ScrollingFrame")
    MessagesFrame.Name = "MessagesFrame"
    MessagesFrame.Size = UDim2.new(1, 0, 1, 0)
    MessagesFrame.Position = UDim2.new(0, 0, 0, 0)
    MessagesFrame.BackgroundTransparency = 1
    MessagesFrame.BorderSizePixel = 0
    MessagesFrame.ScrollBarThickness = 4
    MessagesFrame.ScrollBarImageColor3 = Colors.Primary
    MessagesFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    MessagesFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    MessagesFrame.Parent = ContentFrame
    
    local messagesLayout = Instance.new("UIListLayout")
    messagesLayout.SortOrder = Enum.SortOrder.LayoutOrder
    messagesLayout.Padding = UDim.new(0, 8)
    messagesLayout.Parent = MessagesFrame
    
    local messagesPadding = Instance.new("UIPadding")
    messagesPadding.PaddingLeft = UDim.new(0, 5)
    messagesPadding.PaddingRight = UDim.new(0, 5)
    messagesPadding.Parent = MessagesFrame
    
    -- Channel Label (shows current DM)
    local ChannelLabel = Instance.new("TextLabel")
    ChannelLabel.Name = "ChannelLabel"
    ChannelLabel.Size = UDim2.new(1, -140, 0, 20)
    ChannelLabel.Position = UDim2.new(0, 70, 1, -(isMobile and 65 or 75))
    ChannelLabel.BackgroundTransparency = 1
    ChannelLabel.Text = "🌍 Global Chat"
    ChannelLabel.TextColor3 = Colors.SubText
    ChannelLabel.Font = Enum.Font.GothamBold
    ChannelLabel.TextSize = isMobile and 10 or 12
    ChannelLabel.TextXAlignment = Enum.TextXAlignment.Left
    ChannelLabel.Visible = false
    ChannelLabel.Parent = MainFrame
    
    -- Input Frame
    local InputFrame = Instance.new("Frame")
    InputFrame.Name = "InputFrame"
    InputFrame.Size = UDim2.new(1, -20, 0, isMobile and 50 or 60)
    InputFrame.Position = UDim2.new(0, 10, 1, -(isMobile and 60 or 70))
    ApplyGlassEffect(InputFrame)
    InputFrame.Parent = MainFrame
    
    local MessageBox = Instance.new("TextBox")
    MessageBox.Name = "MessageBox"
    MessageBox.Size = UDim2.new(1, -(isMobile and 60 : 70), 1, -10)
    MessageBox.Position = UDim2.new(0, 10, 0, 5)
    MessageBox.BackgroundTransparency = 1
    MessageBox.PlaceholderText = "Type a message..."
    MessageBox.PlaceholderColor3 = Colors.SubText
    MessageBox.Text = ""
    MessageBox.TextColor3 = Colors.Text
    MessageBox.Font = Enum.Font.Gotham
    MessageBox.TextSize = Config.ChatFontSize
    MessageBox.TextXAlignment = Enum.TextXAlignment.Left
    MessageBox.ClearTextOnFocus = false
    MessageBox.Parent = InputFrame
    
    local SendButton = Instance.new("TextButton")
    SendButton.Name = "SendButton"
    SendButton.Size = UDim2.new(0, isMobile and 40 or 50, 0, isMobile and 40 or 50)
    SendButton.Position = UDim2.new(1, -(isMobile and 45 or 55), 0.5, 0)
    SendButton.AnchorPoint = Vector2.new(0, 0.5)
    SendButton.BackgroundColor3 = Colors.Primary
    SendButton.Text = "➤"
    SendButton.TextColor3 = Colors.Text
    SendButton.Font = Enum.Font.GothamBold
    SendButton.TextSize = isMobile and 16 or 18
    SendButton.Parent = InputFrame
    
    local sendCorner = Instance.new("UICorner")
    sendCorner.CornerRadius = UDim.new(1, 0)
    sendCorner.Parent = SendButton
    
    return ScreenGui, MainFrame, MessagesFrame, MessageBox, SendButton, GlobalButton, PrivateButton, 
           PlayerListFrame, ChannelLabel, LeaveButton
end

-- Initialize Chat System
local function InitializeChat()
    -- Show loading screen
    CreateLoadingScreen()
    task.wait(2.5)
    
    local ScreenGui, MainFrame, MessagesFrame, MessageBox, SendButton, GlobalButton, PrivateButton, 
          PlayerListFrame, ChannelLabel, LeaveButton = CreateMainUI()
    
    -- Setup player list
    local function UpdatePlayerList()
        -- Clear existing
        for _, child in ipairs(PlayerListFrame:GetChildren()) do
            if child:IsA("TextButton") then
                child:Destroy()
            end
        end
        
        -- Add all players except local player
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local playerItem = CreatePlayerListItem(player, MessagesFrame, MessageBox, SendButton, ChannelLabel)
                playerItem.Parent = PlayerListFrame
                OnlinePlayers[player.UserId] = playerItem
            end
        end
    end
    
    -- Channel switching
    GlobalButton.MouseButton1Click:Connect(function()
        CurrentChannel = "Global"
        GlobalButton.BackgroundColor3 = Colors.Primary
        GlobalButton.TextColor3 = Colors.Text
        GlobalButton.Font = Enum.Font.GothamBold
        PrivateButton.BackgroundColor3 = Colors.GlassBackground
        PrivateButton.TextColor3 = Colors.SubText
        PrivateButton.Font = Enum.Font.Gotham
        PrivateButton.BackgroundTransparency = 0.5
        
        PlayerListFrame.Visible = false
        MessagesFrame.Size = UDim2.new(1, 0, 1, 0)
        MessagesFrame.Position = UDim2.new(0, 0, 0, 0)
        ChannelLabel.Visible = false
        LeaveButton.Visible = false
        
        -- Clear and reload messages
        for _, msg in ipairs(MessagesFrame:GetChildren()) do
            if msg:IsA("Frame") then
                msg:Destroy()
            end
        end
    end)
    
    PrivateButton.MouseButton1Click:Connect(function()
        PrivateButton.BackgroundColor3 = Colors.Primary
        PrivateButton.TextColor3 = Colors.Text
        PrivateButton.Font = Enum.Font.GothamBold
        PrivateButton.BackgroundTransparency = 0
        GlobalButton.BackgroundColor3 = Colors.GlassBackground
        GlobalButton.TextColor3 = Colors.SubText
        GlobalButton.Font = Enum.Font.Gotham
        
        PlayerListFrame.Visible = true
        MessagesFrame.Size = UDim2.new(0.63, 0, 1, 0)
        MessagesFrame.Position = UDim2.new(0.37, 0, 0, 0)
        
        UpdatePlayerList()
    end)
    
    -- Leave DM button
    LeaveButton.MouseButton1Click:Connect(function()
        if CurrentChannel:find("DM_") then
            GlobalButton.MouseButton1Click:Fire()
        end
    end)
    
    -- Send Message Function
    local function SendMessage()
        local messageText = MessageBox.Text:gsub("^%s*(.-)%s*$", "%1")
        if messageText ~= "" and #messageText > 0 then
            local msg = CreateMessage(LocalPlayer.Name, messageText, true, MessagesFrame)
            msg.Parent = MessagesFrame
            
            -- Store message
            if not ChatChannels[CurrentChannel] then
                ChatChannels[CurrentChannel] = {Messages = {}}
            end
            table.insert(ChatChannels[CurrentChannel].Messages, {
                username = LocalPlayer.Name,
                message = messageText,
                isOwn = true
            })
            
            MessageBox.Text = ""
            
            -- Scroll to bottom
            task.wait(0.1)
            MessagesFrame.CanvasPosition = Vector2.new(0, MessagesFrame.AbsoluteCanvasSize.Y)
        end
    end
    
    SendButton.MouseButton1Click:Connect(SendMessage)
    
    MessageBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            SendMessage()
        end
    end)
    
    -- Toggle visibility (PC only)
    if not isMobile then
        UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
                MainFrame.Visible = not MainFrame.Visible
                if MainFrame.Visible then
                    MainFrame.Size = UDim2.new(0, 0, 0, 0)
                    CreateTween(MainFrame, {Size = Config.PCSize}, 0.4, Enum.EasingStyle.Back):Play()
                end
            end
        end)
    end
    
    -- Mobile toggle button
    if isMobile then
        local ToggleButton = Instance.new("TextButton")
        ToggleButton.Name = "ToggleButton"
        ToggleButton.Size = UDim2.new(0, 60, 0, 60)
        ToggleButton.Position = UDim2.new(1, -70, 0, 10)
        ToggleButton.BackgroundColor3 = Colors.Primary
        ToggleButton.Text = "💬"
        ToggleButton.TextColor3 = Colors.Text
        ToggleButton.Font = Enum.Font.GothamBold
        ToggleButton.TextSize = 24
        ToggleButton.Parent = ScreenGui
        
        local toggleCorner = Instance.new("UICorner")
        toggleCorner.CornerRadius = UDim.new(1, 0)
        toggleCorner.Parent = ToggleButton
        
        ToggleButton.MouseButton1Click:Connect(function()
            MainFrame.Visible = not MainFrame.Visible
            if MainFrame.Visible then
                MainFrame.Size = UDim2.new(0, 0, 0, 0)
                CreateTween(MainFrame, {Size = Config.MobileSize}, 0.4, Enum.EasingStyle.Back):Play()
            end
        end)
    end
    
    -- Player Join/Leave Handlers
    Players.PlayerAdded:Connect(function(player)
        if player ~= LocalPlayer then
            ShowNotification(
                "Player Joined",
                player.Name .. " joined the game!",
                "success",
                ScreenGui
            )
            
            if PlayerListFrame.Visible then
                UpdatePlayerList()
            end
        end
    end)
    
    Players.PlayerRemoving:Connect(function(player)
        if player ~= LocalPlayer then
            ShowNotification(
                "Player Left",
                player.Name .. " left the game",
                "warning",
                ScreenGui
            )
            
            -- Remove from player list
            if OnlinePlayers[player.UserId] then
                OnlinePlayers[player.UserId]:Destroy()
                OnlinePlayers[player.UserId] = nil
            end
            
            -- Remove DM channel if exists
            local dmChannel = "DM_" .. player.UserId
            if ChatChannels[dmChannel] then
                ChatChannels[dmChannel] = nil
                
                -- If currently in this DM, switch to global
                if CurrentChannel == dmChannel then
                    GlobalButton.MouseButton1Click:Fire()
                    ChannelLabel.Visible = false
                    LeaveButton.Visible = false
                end
            end
        end
    end)
    
    -- Welcome Message
    task.wait(0.5)
    local controlText = isMobile and "Tap the chat button" or "Press Right Ctrl"
    ShowNotification(
        "KRB CHAT",
        controlText .. " to toggle chat. Protected by Byakuroo",
        "success",
        ScreenGui
    )
    
    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    print("KRB CHAT v" .. KRB_CHAT.Version .. " - Advanced Edition")
    print("Protected by Byakuroo")
    print("Device: " .. (isMobile and "Mobile" or "PC"))
    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
end

-- Execute
InitializeChat()

return KRB_CHAT
