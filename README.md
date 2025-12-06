# Roblox Player Interaction System

A Roblox script system that allows players to interact with each other by pressing E.

## Features

- **Press E** near another player to open the interaction menu
- **Rob** - Steal money from another player (only available for Criminal team)
- **Give Money** - Transfer money to another player
- **Ask Job/Role** - See another player's job and team

## Installation

### 1. Client Script (LocalScript)
Copy `src/client/InteractionClient.lua` and place it in:
- `StarterPlayer > StarterPlayerScripts`

### 2. Server Script (Script)
Copy `src/server/InteractionServer.lua` and place it in:
- `ServerScriptService`

### 3. Teams Setup
Create a team named **"Criminal"** in the Teams service for the rob feature to work:
1. In Explorer, find the `Teams` service
2. Add a new Team
3. Name it exactly `Criminal`

## Configuration

### Client Configuration (InteractionClient.lua)
```lua
local CONFIG = {
    InteractionDistance = 10,        -- How close to be to interact (studs)
    InteractionKey = Enum.KeyCode.E, -- Key to press
    CriminalTeamName = "Criminal",   -- Team name for criminals
}
```

### Server Configuration (InteractionServer.lua)
```lua
local CONFIG = {
    CriminalTeamName = "Criminal",
    RobCooldown = 30,           -- Seconds between rob attempts
    RobSuccessChance = 0.6,     -- 60% success rate
    RobMinAmount = 10,          -- Minimum amount stolen
    RobMaxAmount = 100,         -- Maximum amount stolen
    MaxInteractionDistance = 15, -- Server validation distance
}
```

## How It Works

1. Player walks near another player
2. "[E] Interact" prompt appears above the nearby player
3. Press E to open the interaction menu
4. Choose an action:
   - **Rob**: Attempts to steal money (60% success chance, 30s cooldown)
   - **Give Money**: Gives $100 to the target
   - **Ask Job/Role**: Shows target's job and team

## Notes

- The Rob option only appears if you're on the "Criminal" team
- Money system is in-memory only (resets on server restart)
- For persistence, integrate with Roblox DataStore

## File Structure

```
src/
  client/
    InteractionClient.lua  -- LocalScript for UI and input
  server/
    InteractionServer.lua  -- Server script for game logic
```
