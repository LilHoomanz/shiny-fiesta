--[[
    InteractionClient.lua
    LocalScript - Place in StarterPlayerScripts

    Handles player interaction system:
    - Press E near a player to show interaction menu
    - Options: Rob (Criminal only), Give Money, Ask Job/Role
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Teams = game:GetService("Teams")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Configuration
local CONFIG = {
    InteractionDistance = 10, -- Studs
    InteractionKey = Enum.KeyCode.E,
    CriminalTeamName = "Criminal", -- Name of the criminal team
}

-- RemoteEvents (will be created by server)
local RemoteEvents = ReplicatedStorage:WaitForChild("InteractionEvents")
local RobEvent = RemoteEvents:WaitForChild("Rob")
local GiveMoneyEvent = RemoteEvents:WaitForChild("GiveMoney")
local AskJobEvent = RemoteEvents:WaitForChild("AskJob")

-- Variables
local currentTarget = nil
local interactionGui = nil
local promptGui = nil

-- Create the interaction prompt (Press E)
local function createPromptGui()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "InteractionPrompt"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = PlayerGui

    local billboardGui = Instance.new("BillboardGui")
    billboardGui.Name = "PromptBillboard"
    billboardGui.Size = UDim2.new(0, 100, 0, 40)
    billboardGui.StudsOffset = Vector3.new(0, 3, 0)
    billboardGui.AlwaysOnTop = true
    billboardGui.Enabled = false
    billboardGui.Parent = screenGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    frame.Parent = billboardGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local label = Instance.new("TextLabel")
    label.Name = "PromptLabel"
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "[E] Interact"
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = frame

    return billboardGui
end

-- Create the interaction menu GUI
local function createInteractionGui()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "InteractionMenu"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = PlayerGui

    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0, 200, 0, 180)
    mainFrame.Position = UDim2.new(0.5, -100, 0.5, -90)
    mainFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 0
    mainFrame.Visible = false
    mainFrame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = mainFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(80, 80, 80)
    stroke.Thickness = 2
    stroke.Parent = mainFrame

    -- Title
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Size = UDim2.new(1, 0, 0, 35)
    titleLabel.Position = UDim2.new(0, 0, 0, 5)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Interact with Player"
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextScaled = true
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.Parent = mainFrame

    -- Button container
    local buttonContainer = Instance.new("Frame")
    buttonContainer.Name = "ButtonContainer"
    buttonContainer.Size = UDim2.new(1, -20, 1, -50)
    buttonContainer.Position = UDim2.new(0, 10, 0, 45)
    buttonContainer.BackgroundTransparency = 1
    buttonContainer.Parent = mainFrame

    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, 8)
    listLayout.Parent = buttonContainer

    -- Helper function to create buttons
    local function createButton(name, text, order, color)
        local button = Instance.new("TextButton")
        button.Name = name
        button.Size = UDim2.new(1, 0, 0, 35)
        button.BackgroundColor3 = color or Color3.fromRGB(60, 60, 60)
        button.BorderSizePixel = 0
        button.Text = text
        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.TextScaled = true
        button.Font = Enum.Font.GothamSemibold
        button.LayoutOrder = order
        button.Parent = buttonContainer

        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 8)
        btnCorner.Parent = button

        -- Hover effect
        button.MouseEnter:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.2), {
                BackgroundColor3 = Color3.fromRGB(80, 80, 80)
            }):Play()
        end)

        button.MouseLeave:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.2), {
                BackgroundColor3 = color or Color3.fromRGB(60, 60, 60)
            }):Play()
        end)

        return button
    end

    -- Create buttons
    local robButton = createButton("RobButton", "Rob", 1, Color3.fromRGB(150, 50, 50))
    local giveMoneyButton = createButton("GiveMoneyButton", "Give Money", 2, Color3.fromRGB(50, 150, 50))
    local askJobButton = createButton("AskJobButton", "Ask Job/Role", 3, Color3.fromRGB(50, 100, 150))

    -- Close button
    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(0, 25, 0, 25)
    closeButton.Position = UDim2.new(1, -30, 0, 5)
    closeButton.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    closeButton.BorderSizePixel = 0
    closeButton.Text = "X"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.TextScaled = true
    closeButton.Font = Enum.Font.GothamBold
    closeButton.Parent = mainFrame

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeButton

    return screenGui, mainFrame, robButton, giveMoneyButton, askJobButton, closeButton
end

-- Check if local player is on Criminal team
local function isCriminal()
    if LocalPlayer.Team and LocalPlayer.Team.Name == CONFIG.CriminalTeamName then
        return true
    end
    return false
end

-- Find nearest player within interaction distance
local function findNearestPlayer()
    local character = LocalPlayer.Character
    if not character then return nil end

    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoidRootPart then return nil end

    local nearestPlayer = nil
    local nearestDistance = CONFIG.InteractionDistance

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local otherCharacter = player.Character
            if otherCharacter then
                local otherHRP = otherCharacter:FindFirstChild("HumanoidRootPart")
                if otherHRP then
                    local distance = (humanoidRootPart.Position - otherHRP.Position).Magnitude
                    if distance < nearestDistance then
                        nearestDistance = distance
                        nearestPlayer = player
                    end
                end
            end
        end
    end

    return nearestPlayer
end

-- Show/Hide interaction prompt
local function updatePrompt()
    local nearestPlayer = findNearestPlayer()

    if nearestPlayer and nearestPlayer.Character then
        local hrp = nearestPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            promptGui.Adornee = hrp
            promptGui.Enabled = true
            currentTarget = nearestPlayer
        end
    else
        promptGui.Enabled = false
        currentTarget = nil
    end
end

-- Show interaction menu
local function showInteractionMenu(targetPlayer)
    if not targetPlayer then return end

    local screenGui, mainFrame, robButton, giveMoneyButton, askJobButton, closeButton =
        interactionGui,
        interactionGui:FindFirstChild("MainFrame"),
        interactionGui.MainFrame.ButtonContainer:FindFirstChild("RobButton"),
        interactionGui.MainFrame.ButtonContainer:FindFirstChild("GiveMoneyButton"),
        interactionGui.MainFrame.ButtonContainer:FindFirstChild("AskJobButton"),
        interactionGui.MainFrame:FindFirstChild("CloseButton")

    -- Update title with target player name
    mainFrame.Title.Text = "Interact: " .. targetPlayer.Name

    -- Show/hide rob button based on team
    robButton.Visible = isCriminal()

    -- Show menu
    mainFrame.Visible = true
end

-- Hide interaction menu
local function hideInteractionMenu()
    local mainFrame = interactionGui:FindFirstChild("MainFrame")
    if mainFrame then
        mainFrame.Visible = false
    end
end

-- Initialize
local function init()
    -- Create GUIs
    promptGui = createPromptGui()
    interactionGui = createInteractionGui()

    local mainFrame = interactionGui:FindFirstChild("MainFrame")
    local robButton = mainFrame.ButtonContainer:FindFirstChild("RobButton")
    local giveMoneyButton = mainFrame.ButtonContainer:FindFirstChild("GiveMoneyButton")
    local askJobButton = mainFrame.ButtonContainer:FindFirstChild("AskJobButton")
    local closeButton = mainFrame:FindFirstChild("CloseButton")

    -- Button click handlers
    robButton.MouseButton1Click:Connect(function()
        if currentTarget and isCriminal() then
            RobEvent:FireServer(currentTarget)
            hideInteractionMenu()
        end
    end)

    giveMoneyButton.MouseButton1Click:Connect(function()
        if currentTarget then
            -- Could add amount input here, for now sends default
            GiveMoneyEvent:FireServer(currentTarget, 100) -- Default amount
            hideInteractionMenu()
        end
    end)

    askJobButton.MouseButton1Click:Connect(function()
        if currentTarget then
            AskJobEvent:FireServer(currentTarget)
            hideInteractionMenu()
        end
    end)

    closeButton.MouseButton1Click:Connect(function()
        hideInteractionMenu()
    end)

    -- Input handling for E key
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end

        if input.KeyCode == CONFIG.InteractionKey then
            if currentTarget then
                if mainFrame.Visible then
                    hideInteractionMenu()
                else
                    showInteractionMenu(currentTarget)
                end
            end
        end
    end)

    -- Update loop for prompt
    game:GetService("RunService").Heartbeat:Connect(function()
        if not mainFrame.Visible then
            updatePrompt()
        end
    end)

    -- Listen for server responses
    RemoteEvents:WaitForChild("NotifyPlayer").OnClientEvent:Connect(function(message, messageType)
        -- Simple notification (could be improved with a proper notification system)
        local notification = Instance.new("Message")
        notification.Text = message
        notification.Parent = workspace
        task.delay(3, function()
            notification:Destroy()
        end)
    end)
end

init()
