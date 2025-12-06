--[[
    InteractionServer.lua
    Script - Place in ServerScriptService

    Handles server-side logic for player interactions:
    - Rob: Steal money from another player (Criminal team only)
    - Give Money: Transfer money to another player
    - Ask Job: Request to see another player's job/role
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

-- Configuration
local CONFIG = {
    CriminalTeamName = "Criminal",
    RobCooldown = 30, -- Seconds between rob attempts
    RobSuccessChance = 0.6, -- 60% success rate
    RobMinAmount = 10,
    RobMaxAmount = 100,
    MaxInteractionDistance = 15, -- Studs (server-side validation)
}

-- Data storage (in production, use DataStore)
local playerMoney = {}
local playerJobs = {}
local robCooldowns = {}

-- Create RemoteEvents folder
local interactionEvents = Instance.new("Folder")
interactionEvents.Name = "InteractionEvents"
interactionEvents.Parent = ReplicatedStorage

local robEvent = Instance.new("RemoteEvent")
robEvent.Name = "Rob"
robEvent.Parent = interactionEvents

local giveMoneyEvent = Instance.new("RemoteEvent")
giveMoneyEvent.Name = "GiveMoney"
giveMoneyEvent.Parent = interactionEvents

local askJobEvent = Instance.new("RemoteEvent")
askJobEvent.Name = "AskJob"
askJobEvent.Parent = interactionEvents

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "NotifyPlayer"
notifyEvent.Parent = interactionEvents

-- Helper: Get distance between two players
local function getPlayerDistance(player1, player2)
    local char1 = player1.Character
    local char2 = player2.Character
    if not char1 or not char2 then return math.huge end

    local hrp1 = char1:FindFirstChild("HumanoidRootPart")
    local hrp2 = char2:FindFirstChild("HumanoidRootPart")
    if not hrp1 or not hrp2 then return math.huge end

    return (hrp1.Position - hrp2.Position).Magnitude
end

-- Helper: Check if player is on Criminal team
local function isCriminal(player)
    return player.Team and player.Team.Name == CONFIG.CriminalTeamName
end

-- Helper: Notify a player
local function notifyPlayer(player, message, messageType)
    notifyEvent:FireClient(player, message, messageType or "info")
end

-- Initialize player data
local function initializePlayer(player)
    playerMoney[player] = 500 -- Starting money
    playerJobs[player] = "Unemployed" -- Default job
    robCooldowns[player] = 0
end

-- Clean up player data
local function cleanupPlayer(player)
    playerMoney[player] = nil
    playerJobs[player] = nil
    robCooldowns[player] = nil
end

-- Handle Rob action
robEvent.OnServerEvent:Connect(function(attacker, target)
    -- Validate target
    if not target or not target:IsA("Player") then
        notifyPlayer(attacker, "Invalid target!", "error")
        return
    end

    -- Check if attacker is criminal
    if not isCriminal(attacker) then
        notifyPlayer(attacker, "Only criminals can rob!", "error")
        return
    end

    -- Check distance
    if getPlayerDistance(attacker, target) > CONFIG.MaxInteractionDistance then
        notifyPlayer(attacker, "Target is too far away!", "error")
        return
    end

    -- Check cooldown
    local currentTime = tick()
    if robCooldowns[attacker] and currentTime < robCooldowns[attacker] then
        local remaining = math.ceil(robCooldowns[attacker] - currentTime)
        notifyPlayer(attacker, "Rob on cooldown! Wait " .. remaining .. " seconds.", "error")
        return
    end

    -- Set cooldown
    robCooldowns[attacker] = currentTime + CONFIG.RobCooldown

    -- Determine success
    local success = math.random() <= CONFIG.RobSuccessChance

    if success then
        -- Calculate stolen amount
        local targetMoney = playerMoney[target] or 0
        local maxSteal = math.min(targetMoney, CONFIG.RobMaxAmount)
        local stolenAmount = math.random(CONFIG.RobMinAmount, math.max(CONFIG.RobMinAmount, maxSteal))

        if stolenAmount > 0 and targetMoney >= stolenAmount then
            -- Transfer money
            playerMoney[target] = (playerMoney[target] or 0) - stolenAmount
            playerMoney[attacker] = (playerMoney[attacker] or 0) + stolenAmount

            notifyPlayer(attacker, "Success! You stole $" .. stolenAmount .. " from " .. target.Name, "success")
            notifyPlayer(target, "You were robbed by " .. attacker.Name .. "! Lost $" .. stolenAmount, "warning")
        else
            notifyPlayer(attacker, target.Name .. " has no money to steal!", "info")
        end
    else
        notifyPlayer(attacker, "Rob failed! " .. target.Name .. " caught you!", "error")
        notifyPlayer(target, attacker.Name .. " tried to rob you but failed!", "warning")
    end
end)

-- Handle Give Money action
giveMoneyEvent.OnServerEvent:Connect(function(giver, receiver, amount)
    -- Validate receiver
    if not receiver or not receiver:IsA("Player") then
        notifyPlayer(giver, "Invalid target!", "error")
        return
    end

    -- Validate amount
    amount = tonumber(amount)
    if not amount or amount <= 0 then
        notifyPlayer(giver, "Invalid amount!", "error")
        return
    end

    amount = math.floor(amount) -- Whole numbers only

    -- Check distance
    if getPlayerDistance(giver, receiver) > CONFIG.MaxInteractionDistance then
        notifyPlayer(giver, "Target is too far away!", "error")
        return
    end

    -- Check if giver has enough money
    local giverMoney = playerMoney[giver] or 0
    if giverMoney < amount then
        notifyPlayer(giver, "You don't have enough money! You have $" .. giverMoney, "error")
        return
    end

    -- Transfer money
    playerMoney[giver] = giverMoney - amount
    playerMoney[receiver] = (playerMoney[receiver] or 0) + amount

    notifyPlayer(giver, "You gave $" .. amount .. " to " .. receiver.Name, "success")
    notifyPlayer(receiver, giver.Name .. " gave you $" .. amount .. "!", "success")
end)

-- Handle Ask Job action
askJobEvent.OnServerEvent:Connect(function(asker, target)
    -- Validate target
    if not target or not target:IsA("Player") then
        notifyPlayer(asker, "Invalid target!", "error")
        return
    end

    -- Check distance
    if getPlayerDistance(asker, target) > CONFIG.MaxInteractionDistance then
        notifyPlayer(asker, "Target is too far away!", "error")
        return
    end

    -- Get target's job/role
    local targetJob = playerJobs[target] or "Unknown"
    local targetTeam = "No Team"

    if target.Team then
        targetTeam = target.Team.Name
    end

    notifyPlayer(asker, target.Name .. "'s Role: " .. targetJob .. " | Team: " .. targetTeam, "info")
    notifyPlayer(target, asker.Name .. " asked about your role.", "info")
end)

-- Player connections
Players.PlayerAdded:Connect(initializePlayer)
Players.PlayerRemoving:Connect(cleanupPlayer)

-- Initialize existing players (for studio testing)
for _, player in pairs(Players:GetPlayers()) do
    initializePlayer(player)
end

print("[InteractionServer] Loaded successfully!")
