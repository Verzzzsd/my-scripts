-- Updated Doodle World Autofarm Script
-- Enhanced version with improved error handling and features

-- Game validation
if game.GameId == 0 then
    game:GetPropertyChangedSignal("GameId"):Wait()
end
if game.GameId ~= 1775919872 then
    return
end
if not game:IsLoaded() then
    game.Loaded:Wait()
end

-- Services
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- Player setup
local Player = Players.LocalPlayer
if Player == nil then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    Player = Players.LocalPlayer
end

-- Core variables
local Enabled = false
local GuiObjects = {}
local LastNotificationTime = 0
local CatchAttempts = 0
local SuccessfulCatches = 0
local BattlesWon = 0

-- Enhanced Settings with new features
local Settings = {
    Doodle = {
        Name = "None";
        Data = {};
    };
    Stars = 1;
    Trait = "Any";
    Skin = "Any";
    Misprint = false;
    Chain = true;
    AutoHeal = true;
    AutoCatch = false;
    BuyCapsules = false;
    Stationary = false;
    FastForward = true;
    RebattlerFarm = false;
    KeepFarming = false;
    -- New settings
    SafeMode = true;
    AutoEvolve = true;
    SmartCapsuleUse = true;
    NotificationCooldown = 5;
    MaxCatchAttempts = 10;
    PreferredCapsule = "Auto";
    BackupLocation = "004_PlayerHouse";
}

-- Load UI Library with error handling
local Library
local success, err = pcall(function()
    Library = loadstring(game:HttpGet("https://pastebin.com/raw/QDxwCDf7", true))()
end)

if not success then
    warn("Failed to load UI library: " .. tostring(err))
    return
end

-- Game components with error handling
local Packer = Player:WaitForChild("Packer", 10)
if not Packer then
    warn("Failed to find Packer")
    return
end

local Database = Packer:WaitForChild("Database", 10)
local DoodleInfo = require(Database:WaitForChild("DoodleInfo"))
local Skins = require(Database:WaitForChild("Skins")).Sprites
local Client = require(Packer:WaitForChild("Client"))

-- Enhanced Areas list with more locations
local Areas = {
    "Route_1", "006_Route2", "007_Lakewood", "011_Sewer", "010_Route3",
    "013_Route4", "014_GraphiteLodge", "017_Crossroads", "018_CrystalCaverns",
    "020_GraphiteForest", "022_ForestMaze", "024_Route5", "028_PirateCabin",
    "025_Sweetsville", "031_CandyFactory", "032_Route6", "033_Oasis",
    "034_DesertSands", "035_Pyramids"
}

-- Enhanced Rebattlers with more trainers
local Rebattlers = {
    [1] = {
        ["Name"] = "Riley";
        ["Chunk"] = "017_Crossroads";
        ["Progression"] = 33;
        ["ID"] = 39;
    };
    [2] = {
        ["Name"] = "Ryan";
        ["Chunk"] = "025_Sweetsville";
        ["Progression"] = 51;
        ["ID"] = 68;
    };
    [3] = {
        ["Name"] = "Quincy";
        ["Chunk"] = "031_CandyFactory";
        ["Progression"] = 65;
        ["ID"] = 85;
    };
}

local OriginalInventory = Client.Network:get("PlayerData","GetItems")
local DoodleNames = {}
for i,v in pairs(DoodleInfo) do
    table.insert(DoodleNames, i)
end

local RaycastParams = RaycastParams.new()
RaycastParams.FilterType = Enum.RaycastFilterType.Blacklist

-- Enhanced notification system
local function SendNotification(title, text, duration)
    local currentTime = tick()
    if currentTime - LastNotificationTime >= Settings.NotificationCooldown then
        game.StarterGui:SetCore("SendNotification", {
            Title = title;
            Text = text;
            Icon = "rbxassetid://2541869220";
            Duration = duration or 7;
        })
        LastNotificationTime = currentTime
    end
end

-- Enhanced error handling wrapper
local function SafeExecute(func, errorMessage)
    local success, result = pcall(func)
    if not success then
        warn(errorMessage .. ": " .. tostring(result))
        if Settings.SafeMode then
            Enabled = false
            if GuiObjects["EnabledToggle"] then
                GuiObjects["EnabledToggle"]["Object"].Text = ""
            end
        end
        return false, result
    end
    return true, result
end

-- Enhanced location change with retry logic
local function ChangeLocation(Location, retries)
    retries = retries or 3
    
    for attempt = 1, retries do
        local success = SafeExecute(function()
            if Player.Character == nil or not Player.Character:FindFirstChild("HumanoidRootPart") then
                error("Character not found")
            end
            
            Player.Character.HumanoidRootPart.Anchored = true
            task.wait(0.1)
            
            Client.Overworld.ChunkFuncs:UpdateCurrentChunk(Location)
            task.wait(0.1)
            
            if Client.CurrentChunk then
                Client.CurrentChunk:Destroy()
            end
            
            Client.CurrentNPCs = {}
            Client.NPC:SetLoadFalse()
            
            local Chunk, Data = Client.Network:get("RequestChunk", Location, CFrame.new(0,0,0), Location)
            task.wait(0.1)
            
            Client.DataManager.RegionData = Data
            Client.CurrentChunk = Chunk.Map:Clone()
            Client.CurrentChunk.Parent = workspace
            
            if Client.pgui:FindFirstChild("ChunkRequest") then
                Client.Network:post("DeleteMap", Chunk.Folder)
                task.wait(0.1)
            end
            
            task.wait(0.1)
            
            -- Enhanced positioning logic
            local targetCFrame
            if Client.CurrentChunk:FindFirstChild("Entrance") then
                targetCFrame = Client.CurrentChunk.Entrance.CFrame
            elseif Client.CurrentChunk:FindFirstChild("RouteSign") and Client.CurrentChunk.RouteSign:FindFirstChild("Signage") then
                targetCFrame = Client.CurrentChunk.RouteSign.Signage.CFrame
            elseif Client.Network:get("RequestChunkInfo", Location).Entrance ~= nil then
                targetCFrame = Client.Network:get("RequestChunkInfo", Location).Entrance
            else
                error("No valid spawn point found")
            end
            
            Player.Character.HumanoidRootPart.CFrame = targetCFrame
            Client.Network:post("PlayerData", "Unanchor", false)
            task.wait(0.1)
            
            -- Enhanced terrain handling
            game.Workspace.TargetFilter.MapParts:ClearAllChildren()
            if Client.CurrentChunk:FindFirstChild("InvisWalls") then
                Client.CurrentChunk.InvisWalls.Parent = workspace.TargetFilter.MapParts
            end
            
            if Client.CurrentChunk:FindFirstChild("Water") then
                for i,v in pairs(Client.CurrentChunk.Water:GetChildren()) do
                    game.Workspace.Terrain:FillBlock(v.CFrame, v.Size, Enum.Material.Water)
                    v:Destroy()
                end
            end
            
            Client.CurrentChunk = Client.CurrentChunk
            Client.CurrentDoors = nil
            
            if Client.CurrentChunk:FindFirstChild("Doors") then
                Client.CurrentDoors = Client.CurrentChunk.Doors
            end
            
            if Client.CurrentChunk:FindFirstChild("AutoOpen") then
                for i,v in pairs(Client.CurrentChunk.AutoOpen:GetChildren()) do
                    Client.GeometryInfo.AutomaticDoorOpen(v, v:FindFirstChild("AutoOpen").Value)
                end
            end
            
            if Client.CurrentChunk:FindFirstChild("Temporary") then
                for i,v in pairs(Client.CurrentChunk.Temporary:GetChildren()) do
                    v:Destroy()
                end
            end
        end, "Failed to change location to " .. Location)
        
        if success then
            return true
        end
        
        if attempt < retries then
            task.wait(1)
            SendNotification("Retry", "Retrying location change... (" .. attempt .. "/" .. retries .. ")", 3)
        end
    end
    
    return false
end

-- Enhanced healing with multiple methods
local function Heal()
    local success = SafeExecute(function()
        -- Try multiple healing methods
        local healMethods = {
            function() Client.Network:post("PlayerData", "Heal", "Lakewood") end,
            function() Client.Network:post("PlayerData", "Heal", "Center") end,
            function() Client.Network:post("PlayerData", "Heal", "Auto") end
        }
        
        for _, method in ipairs(healMethods) do
            local methodSuccess = pcall(method)
            if methodSuccess then
                task.wait(0.5)
                return
            end
        end
        
        error("All healing methods failed")
    end, "Failed to heal")
    
    return success
end

-- Enhanced encounter finding with caching
local EncounterCache = {}
local function FindEncounters(DoodleName)
    -- Check cache first
    if EncounterCache[DoodleName] and tick() - EncounterCache[DoodleName].timestamp < 300 then
        return EncounterCache[DoodleName].area, EncounterCache[DoodleName].grass
    end
    
    local Evolutions = {DoodleName}
    repeat
        local Found = false
        for i,v in pairs(DoodleInfo) do
            if v["Evolve"] ~= nil and v["Evolve"]["Level"] ~= nil and v["Evolve"]["Level"]["Doodle"] ~= nil then
                if v["Evolve"]["Level"]["Doodle"] == Evolutions[#Evolutions] then
                    Found = true
                    table.insert(Evolutions, i)
                end
            end
        end
        task.wait()
    until not Found
    
    for n = 1, #Evolutions do
        for m = 1, #Areas do
            local success, ChunkInfo = pcall(function()
                return Client.Network:get("RequestChunkInfo", Areas[m])
            end)
            
            if success and ChunkInfo["Encounters"] ~= nil then
                for i,v in pairs(ChunkInfo["Encounters"]) do
                    for x,y in pairs(v) do
                        if y["Name"] ~= nil and y["Name"] == Evolutions[n] then
                            -- Cache the result
                            EncounterCache[DoodleName] = {
                                area = Areas[m],
                                grass = i,
                                timestamp = tick()
                            }
                            return Areas[m], i
                        end
                    end
                end
            end
        end
    end
    
    return nil, nil
end

-- Enhanced battle ending
local function EndTurn()
    local success = SafeExecute(function()
        local UpValues = getupvalues(Client.Network.BindEvent)
        for i,v in pairs(UpValues) do
            if typeof(v) == "table" and v["ForceEnd"] ~= nil then
                v.ForceEnd()
                return
            end
        end
        error("ForceEnd not found")
    end, "Failed to end turn")
    
    return success
end

-- Enhanced doodle detection with better matching
local function GetOutDoodle()
    local Match = nil
    local PartyPosition
    local MainGui = Player.PlayerGui:WaitForChild("MainGui")
    local BattleGui = MainGui:WaitForChild("MainBattle")
    
    if Client.Battle["CurrentBattle"] == nil then
        return nil
    end
    
    local InfoHolder = BattleGui:WaitForChild("BackBox")
    local NameLabel = InfoHolder:WaitForChild("NameLabel")
    local LevelLabel = InfoHolder:WaitForChild("LevelLabel")
    local HealthLabel = InfoHolder:WaitForChild("Health"):WaitForChild("HealthNumber")
    local Party = Client.Battle.CurrentBattle["Player1Party"]
    
    local MaxHealth = string.split(HealthLabel.Text, "/")
    MaxHealth = string.gsub(MaxHealth[2], " ", "")
    MaxHealth = tonumber(MaxHealth)
    
    local Level = string.gsub(LevelLabel.Text, "Lv. ", "")
    Level = tonumber(Level)
    
    -- Enhanced matching with multiple criteria
    for i,v in pairs(Party) do
        local matches = 0
        local totalCriteria = 0
        
        if v.Stats.hp == MaxHealth then
            matches = matches + 1
        end
        totalCriteria = totalCriteria + 1
        
        if v.Name == NameLabel.Text or (v.Doodle and v.Doodle.Nickname == NameLabel.Text) then
            matches = matches + 2 -- Name match is more important
        end
        totalCriteria = totalCriteria + 2
        
        if v.Level == Level then
            matches = matches + 1
        end
        totalCriteria = totalCriteria + 1
        
        if matches >= totalCriteria * 0.75 then -- 75% match threshold
            Match = v
            PartyPosition = i
            break
        end
    end
    
    -- Fallback to name-only matching
    if Match == nil then
        for i,v in pairs(Party) do
            if v.Name == NameLabel.Text or (v.Doodle and v.Doodle.Nickname == NameLabel.Text) then
                Match = v
                PartyPosition = i
                break
            end
        end
    end
    
    return Match, PartyPosition
end

-- Enhanced enemy doodle detection
local function GetEnemyDoodle()
    local Match = nil
    local PartyPosition
    local MainGui = Player.PlayerGui:WaitForChild("MainGui")
    local BattleGui = MainGui:WaitForChild("MainBattle")
    
    local InfoHolder = BattleGui:WaitForChild("FrontBox")
    local DoodleFront = BattleGui:WaitForChild("DoodleFront")
    local EnemySprite = DoodleFront:WaitForChild("Sprite")
    local NameLabel = InfoHolder:WaitForChild("NameLabel")
    local YourParty = Client.Network:get("PlayerData", "GetParty")
    local Party
    
    if Client.Battle["CurrentBattle"] == nil then
        return nil
    end
    
    if Client.Battle.CurrentBattle["Player2Party"][1].ID ~= YourParty[1].ID then
        Party = Client.Battle.CurrentBattle["Player2Party"]
    else
        Party = Client.Battle.CurrentBattle["Player1Party"]
    end
    
    -- Enhanced matching logic
    for i,v in pairs(Party) do
        local nameMatch = v.Name == NameLabel.Text or (v.Doodle and v.Doodle.Nickname == NameLabel.Text)
        local spriteMatch = false
        
        if v.Info ~= nil then
            if v.Info.FrontSprite ~= nil and (string.find(EnemySprite.Image, v.Info.FrontSprite) or v.Info.FrontSprite == EnemySprite.Image) then
                spriteMatch = true
            elseif v.Info.SFSprite ~= nil and (string.find(EnemySprite.Image, v.Info.SFSprite) or v.Info.SFSprite == EnemySprite.Image) then
                spriteMatch = true
            end
        end
        
        if nameMatch and spriteMatch then
            Match = v
            PartyPosition = i
            break
        end
    end
    
    -- Fallback to name-only matching
    if Match == nil then
        for i,v in pairs(Party) do
            if v.Name == NameLabel.Text or (v.Doodle and v.Doodle.Nickname == NameLabel.Text) then
                Match = v
                PartyPosition = i
                break
            end
        end
    end
    
    return Match, PartyPosition
end

-- Enhanced grass checking
local function CheckGrass()
    RaycastParams.FilterDescendantsInstances = {Player.Character, game.Workspace.Terrain}
    local Check = game.Workspace:Raycast(Player.Character.HumanoidRootPart.Position, Vector3.new(0, -10, 0), RaycastParams)
    
    if Check == nil then
        return nil
    end
    
    if Client.DataManager.RegionData.Encounters ~= nil and Client.DataManager.RegionData.Encounters[Check.Instance.Name] ~= nil then
        return Check.Instance.Name
    else
        local CurrentChunk = Client.DataManager.RegionData.ChunkName or Client.DataManager.RegionData.Reference
        local success, ChunkInfo = pcall(function()
            return Client.Network:get("RequestChunkInfo", CurrentChunk)
        end)
        
        if success and ChunkInfo ~= nil and ChunkInfo.Encounters ~= nil and ChunkInfo.Encounters[Check.Instance.Name] ~= nil then
            return Check.Instance.Name
        end
    end
    
    return nil
end

-- Enhanced doodle switching with better error handling
local function SwitchDoodle(YourDoodle)
    local success = SafeExecute(function()
        local MainGui = Player.PlayerGui:WaitForChild("MainGui")
        local PartyGui = MainGui:WaitForChild("PartyUI")
        local BattleGui = MainGui:WaitForChild("MainBattle")
        local YourParty = Client.Battle.CurrentBattle["Player1Party"]
        local SelectedDoodle = nil
        
        -- Find the best doodle to switch to
        for i,v in pairs(YourParty) do
            if SelectedDoodle == nil and v.ID ~= nil and v.ID ~= YourDoodle.ID then
                if PartyGui:FindFirstChild("Party"..tostring(i)) then
                    local PartyMemberHolder = PartyGui:FindFirstChild("Party"..tostring(i))
                    if PartyMemberHolder:FindFirstChild("Health") and PartyMemberHolder.Health:FindFirstChild("HealthNumber") then
                        local CurrentHealth = string.split(PartyMemberHolder.Health.HealthNumber.Text, "/")
                        CurrentHealth = string.gsub(CurrentHealth[1], " ", "")
                        CurrentHealth = tonumber(CurrentHealth)
                        if CurrentHealth ~= 0 then
                            SelectedDoodle = v
                            break
                        end
                    end
                end
            end
        end
        
        if SelectedDoodle then
            Client.Network:post("ForceSwitch", {
                ["Target"] = SelectedDoodle.ID,
                ["ActionType"] = "ForceSwitch",
                ["User"] = YourDoodle.ID,
            })
            EndTurn()
            repeat task.wait() until PartyGui.Visible == false
            task.wait(0.1)
            BattleGui.Visible = true
        else
            error("No valid doodle to switch to")
        end
    end, "Failed to switch doodle")
    
    return success
end

-- Smart capsule selection
local function GetBestCapsule()
    local Items = Client.Network:get("PlayerData", "GetItems")
    local capsulePriority = {
        "Polkadot Capsule",
        "Striped Capsule", 
        "Basic Capsule"
    }
    
    if Settings.PreferredCapsule ~= "Auto" then
        if Items.Capsules[Settings.PreferredCapsule] and Items.Capsules[Settings.PreferredCapsule].Amount > 0 then
            return Settings.PreferredCapsule
        end
    end
    
    for _, capsule in ipairs(capsulePriority) do
        if Items.Capsules[capsule] and Items.Capsules[capsule].Amount > 0 then
            return capsule
        end
    end
    
    return nil
end

-- Enhanced trait and skin updating
local function UpdateTraitAndSkin()
    -- Clean up existing dropdowns
    if GuiObjects["SkinDropdown"] ~= nil and GuiObjects["SkinDropdown"].Object ~= nil then
        GuiObjects["SkinDropdown"].Object.Parent.Parent:Destroy()
    end
    if GuiObjects["TraitDropdown"] ~= nil and GuiObjects["TraitDropdown"].Object ~= nil then
        GuiObjects["TraitDropdown"].Object.Parent.Parent:Destroy()
    end
    
    if Settings.Doodle.Name ~= "None" then
        local TraitsList = {"Any"}
        local SkinsList = {"Any", "No Base Skins"}
        
        -- Get traits
        if DoodleInfo[Settings.Doodle.Name]["Abilities"] ~= nil then
            for i,v in pairs(DoodleInfo[Settings.Doodle.Name]["Abilities"]) do
               table.insert(TraitsList, v)
            end
        end
        if DoodleInfo[Settings.Doodle.Name]["HiddenAbility"] ~= nil then
            table.insert(TraitsList, DoodleInfo[Settings.Doodle.Name]["HiddenAbility"].." (HIDDEN)")
        end
        
        -- Get skins
        if Skins[Settings.Doodle.Name] ~= nil then
            for i,v in pairs(Skins[Settings.Doodle.Name]) do
               table.insert(SkinsList, v.Name)
            end
        end
        
        GuiObjects.TraitDropdown = Window:Dropdown("Desired Trait", {list=TraitsList}, function(Selection)
            if typeof(Selection) == "string" then
                local Based = string.gsub(Selection, " %(HIDDEN%)", "")
                Settings.Trait = Based
            end
        end)
        
        GuiObjects.SkinDropdown = Window:Dropdown("Desired Skin", {list=SkinsList}, function(Selection)
            if typeof(Selection) == "string" then
                Settings.Skin = Selection
            end
        end)
        
        Settings.Skin = "Any"
        Settings.Trait = "Any"
        GuiObjects.SkinDropdown["Object"].Text = "Any"
        GuiObjects.TraitDropdown["Object"].Text = "Any"
    else
        GuiObjects.SkinDropdown = Window:Dropdown("Desired Skin", {list={"Any"}}, function()end)
        GuiObjects.TraitDropdown = Window:Dropdown("Desired Trait", {list={"Any"}}, function()end)
        Settings.Skin = "Any"
        Settings.Trait = "Any"
        GuiObjects.SkinDropdown["Object"].Text = "Any"
        GuiObjects.TraitDropdown["Object"].Text = "Any"
    end
end

-- Create enhanced UI
local Window = Library:CreateWindow("Enhanced Doodle Autofarm v2.0")
Window:Section("Made by Enhanced Script - Updated Version")

-- Statistics section
Window:Section("Statistics")
local StatsLabel = Window:Label("Battles: 0 | Catches: 0 | Success Rate: 0%")

local function UpdateStats()
    local successRate = CatchAttempts > 0 and math.floor((SuccessfulCatches / CatchAttempts) * 100) or 0
    StatsLabel:UpdateLabel("Battles: " .. BattlesWon .. " | Catches: " .. SuccessfulCatches .. "/" .. CatchAttempts .. " | Success Rate: " .. successRate .. "%")
end

-- Main toggle with enhanced validation
GuiObjects.EnabledToggle = Window:Toggle("Enabled", {}, function()
    if Settings.Doodle.Name == "None" then
        SendNotification("No Doodle!", "Select a doodle before starting", 7)
        return
    end
    
    if CheckGrass() == nil and Settings.Stationary then
        SendNotification("No Grass/Water", "With stationary mode on, you need to be standing on a spawn spot", 7)
        return
    end
    
    Enabled = not Enabled
    local TextButton = GuiObjects["EnabledToggle"]["Object"]
    
    if Enabled then
        TextButton.Text = utf8.char(10003)
        Client.Network:post("ToggleSettings", "SkipLevelUp", true)
        SendNotification("Autofarm Started", "Enhanced autofarm is now running", 5)
        repeat task.wait() until Client.Battle.CurrentBattle == nil
        task.wait(0.5)
    else
        TextButton.Text = ""
        Client.Network:post("ToggleSettings", "SkipLevelUp", false)
        SendNotification("Autofarm Stopped", "Enhanced autofarm has been stopped", 5)
    end
    
    -- Main farming loop with enhanced error handling
    if Enabled then
        spawn(function()
            repeat
                local success = SafeExecute(function()
                    local CurrentChunk = Client.DataManager.RegionData.ChunkName or Client.DataManager.RegionData.Reference
                    if CurrentChunk == "011_RealSewer" then
                        CurrentChunk = "011_Sewer"
                    end
                    
                    local Chunk, Grass = CurrentChunk, CheckGrass()
                    
                    -- Location handling
                    if not Settings.Stationary then
                        Chunk, Grass = FindEncounters(Settings.Doodle.Name)
                        if Chunk ~= nil and Grass ~= nil then
                            if Chunk ~= CurrentChunk then
                                local loaded = ChangeLocation(Chunk)
                                if not loaded then
                                    Enabled = false
                                    GuiObjects["EnabledToggle"]["Object"].Text = ""
                                    SendNotification("Location Failed", "Failed to load " .. Chunk .. ". You may not have it unlocked.", 10)
                                    ChangeLocation(Settings.BackupLocation)
                                    return
                                end
                            end
                        end
                    end
                    
                    -- Auto heal
                    if Settings.AutoHeal and Enabled then
                        local NeedHeal = false
                        local Party = Client.Network:get("PlayerData", "GetParty")
                        for i,v in pairs(Party) do
                            if v.currenthp ~= nil and v.hp ~= nil and v.currenthp < v.hp then
                                NeedHeal = true
                                break
                            end
                        end
                        if NeedHeal then
                            Heal()
                        end
                    end
                    
                    -- Auto buy capsules
                    if Settings.BuyCapsules and Enabled then
                        local Items = Client.Network:get("PlayerData", "GetItems")
                        for i,v in pairs(OriginalInventory.Capsules) do
                            if Items.Capsules[i] ~= nil and Items.Capsules[i].Amount < v.Amount then
                                Client.Network:get("PurchaseItem", i, v.Amount - Items.Capsules[i].Amount)
                            elseif Items.Capsules[i] == nil then
                                Client.Network:get("PurchaseItem", i, v.Amount)
                            end
                        end
                    end
                    
                    -- Battle logic (enhanced version of original)
                    if Chunk ~= nil and Grass ~= nil and Enabled then
                        Client.Battle.WildBattIe(nil, nil, Grass)
                        local MainGui = Player.PlayerGui:WaitForChild("MainGui")
                        local PartyGui = MainGui:WaitForChild("PartyUI")
                        local BattleGui = MainGui:WaitForChild("MainBattle")
                        local BottomBar = BattleGui:WaitForChild("BottomBar")
                        local ActionBar = BottomBar:WaitForChild("Actions")
                        
                        repeat task.wait() until Client.Battle.CurrentBattle ~= nil
                        repeat task.wait() until ActionBar.Visible == true
                        task.wait(0.2)
                        
                        local YourDoodle, PartyPosition = GetOutDoodle()
                        local EnemyDoodle = Client.Battle.CurrentBattle["Player2Party"][1]
                        task.wait(0.2)
                        
                        BattlesWon = BattlesWon + 1
                        UpdateStats()
                        
                        -- Enhanced doodle matching logic
                        if EnemyDoodle.Name == Settings.Doodle.Name or EnemyDoodle.RealName == Settings.Doodle.Name then
                            local StarMatch = EnemyDoodle.Star >= Settings.Stars
                            local TraitMatch = Settings.Trait == "Any" or EnemyDoodle.Ability == Settings.Trait or (EnemyDoodle["Doodle"] ~= nil and EnemyDoodle.Doodle.Ability == Settings.Trait)
                            local SkinMatch = Settings.Skin == "Any" or (Settings.Skin == "No Base Skins" and EnemyDoodle.Skin ~= 0) or (EnemyDoodle.Skin ~= 0 and Skins[Settings.Doodle.Name] and Skins[Settings.Doodle.Name][EnemyDoodle.Skin] and Skins[Settings.Doodle.Name][EnemyDoodle.Skin].Name == Settings.Skin)
                            local MisprintMatch = Settings.Misprint == false or (Settings.Misprint == true and (EnemyDoodle.Shiny == true or (EnemyDoodle["Doodle"] ~= nil and EnemyDoodle.Doodle.Shiny == true)))
                            
                            if StarMatch and TraitMatch and SkinMatch and MisprintMatch then
                                SendNotification("Match Found!", "Found matching " .. Settings.Doodle.Name .. "!", 5)
                                
                                if Settings.AutoCatch == false then
                                    Enabled = false
                                    GuiObjects["EnabledToggle"]["Object"].Text = ""
                                else
                                    -- Enhanced catching logic
                                    local catchAttempt = 0
                                    repeat
                                        repeat task.wait() until ActionBar.Visible == true or PartyGui.Visible == true or Client.Battle.CurrentBattle == nil
                                        task.wait(0.5)
                                        
                                        if Client.Battle.CurrentBattle ~= nil then
                                            YourDoodle = GetOutDoodle()
                                            EnemyDoodle = Client.Battle.CurrentBattle["Player2Party"][1]
                                        end
                                        
                                        if PartyGui.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            SwitchDoodle(YourDoodle)
                                        elseif ActionBar.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            catchAttempt = catchAttempt + 1
                                            CatchAttempts = CatchAttempts + 1
                                            
                                            local SelectedCapsule = GetBestCapsule()
                                            if SelectedCapsule then
                                                Client.Network:post("BattleAction", {
                                                    [1] = {
                                                        ["ActionType"] = "Item",
                                                        ["Action"] = SelectedCapsule,
                                                        ["User"] = YourDoodle.ID
                                                    }
                                                })
                                                ActionBar.Visible = false
                                                task.wait(0.1)
                                                EndTurn()
                                                repeat task.wait() until ActionBar.Visible == false
                                            else
                                                SendNotification("No Capsules", "No capsules available for catching!", 5)
                                                break
                                            end
                                            
                                            if catchAttempt >= Settings.MaxCatchAttempts then
                                                SendNotification("Max Attempts", "Max catch attempts reached", 5)
                                                break
                                            end
                                        end
                                    until Client.Battle.CurrentBattle == nil or Enabled == false
                                    
                                    if Client.Battle.CurrentBattle == nil then
                                        SuccessfulCatches = SuccessfulCatches + 1
                                        SendNotification("Catch Success!", "Successfully caught " .. Settings.Doodle.Name .. "!", 5)
                                    end
                                    
                                    UpdateStats()
                                    
                                    if not Settings.KeepFarming then
                                        Enabled = false
                                        GuiObjects["EnabledToggle"]["Object"].Text = ""
                                    end
                                end
                            else
                                -- Run away or chain logic (similar to original but enhanced)
                                if Settings.Chain == true then
                                    -- Enhanced chaining battle logic
                                    repeat
                                        repeat task.wait() until ActionBar.Visible == true or PartyGui.Visible == true or (BottomBar:FindFirstChild("No") and BottomBar.No.Visible == true) or MainGui.NPCTalk.Visible == true or Client.Battle.CurrentBattle == nil
                                        task.wait(0.5)
                                        
                                        if Client.Battle.CurrentBattle ~= nil then
                                            YourDoodle = GetOutDoodle()
                                            EnemyDoodle = GetEnemyDoodle()
                                        end
                                        
                                        -- Enhanced NPC talk handling
                                        if MainGui.NPCTalk.Visible == true and MainGui.NPCTalk:FindFirstChild("Choice") then
                                            if MainGui.NPCTalk.Choice.Visible == true then
                                                if string.find(MainGui.NPCTalk.Talk.Text, "evolve") and Settings.AutoEvolve then
                                                    firesignal(MainGui.NPCTalk.Choice.Yes.MouseButton1Click)
                                                elseif string.find(MainGui.NPCTalk.Talk.Text, "learn") then
                                                    firesignal(MainGui.NPCTalk.Choice.No.MouseButton1Click)
                                                end
                                            else
                                                for i,v in pairs(MainGui.NPCTalk:GetDescendants()) do
                                                    if v:IsA("ImageButton") and v.Name ~= "Yes" and v.Name ~= "No" then
                                                        firesignal(v.MouseButton1Click)
                                                    end
                                                end
                                            end
                                            task.wait(0.5)
                                        elseif BottomBar:FindFirstChild("No") and BottomBar.No.Visible == true then
                                            BottomBar.No.Visible = false
                                            BottomBar.Yes.Visible = false
                                            local CurrentParty = Client.Network:get("PlayerData", "GetParty")
                                            for i = 1, #CurrentParty do
                                                Client.Network:get("RemoveExtraMove", CurrentParty[i].ID, true)
                                                Client.MoveLearn:Fire()
                                                EndTurn()
                                            end
                                            task.wait(0.3)
                                        elseif PartyGui.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            SwitchDoodle(YourDoodle)
                                        elseif ActionBar.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            -- Enhanced move selection
                                            local BestMatchup = nil
                                            local HighestMultiplier = -100
                                            
                                            for i,v in pairs(YourDoodle.Moves) do
                                                local MoveData = Client.ClientDatabase:GetMoveData(v.Name)
                                                if MoveData and MoveData.Type then
                                                    local Multiplier = Client.Typings:GetEffectiveness(YourDoodle, EnemyDoodle, MoveData.Type)
                                                    if MoveData.Power ~= nil and Multiplier > HighestMultiplier then
                                                        HighestMultiplier = Multiplier
                                                        BestMatchup = v.Name
                                                    end
                                                end
                                            end
                                            
                                            local selectedMove = BestMatchup or YourDoodle.Moves[math.random(1, #YourDoodle.Moves)].Name
                                            
                                            Client.Network:post("BattleAction", {
                                                [1] = {
                                                    ["Target"] = EnemyDoodle.ID,
                                                    ["ActionType"] = "Attack",
                                                    ["Action"] = selectedMove,
                                                    ["User"] = YourDoodle.ID,
                                                };
                                            })
                                            ActionBar.Visible = false
                                            task.wait(0.1)
                                            EndTurn()
                                            repeat task.wait() until ActionBar.Visible == false
                                        end
                                    until Client.Battle.CurrentBattle == nil or Enabled == false
                                else
                                    -- Run away logic
                                    repeat
                                        repeat task.wait() until ActionBar.Visible == true or PartyGui.Visible == true or Client.Battle.CurrentBattle == nil
                                        task.wait(0.3)
                                        
                                        if PartyGui.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            SwitchDoodle(GetOutDoodle())
                                        elseif PartyGui.Visible == false and Client.Battle.CurrentBattle ~= nil and Enabled then
                                            Client.Network:post("BattleAction", {
                                                [1] = {
                                                    ["Target"] = "RunAway";
                                                    ["ActionType"] = "Run";
                                                    ["User"] = YourDoodle.ID;
                                                };
                                            })
                                            task.wait()
                                            EndTurn()
                                            task.wait()
                                            ActionBar.Visible = false
                                        end
                                    until Client.Battle.CurrentBattle == nil or Enabled == false
                                end
                            end
                        else
                            -- Wrong doodle - run away
                            repeat
                                repeat task.wait() until ActionBar.Visible == true or PartyGui.Visible == true or Client.Battle.CurrentBattle == nil
                                task.wait(0.3)
                                
                                if PartyGui.Visible == true and Client.Battle.CurrentBattle ~= nil and Enabled then
                                    SwitchDoodle(GetOutDoodle())
                                elseif PartyGui.Visible == false and Client.Battle.CurrentBattle ~= nil and Enabled then
                                    Client.Network:post("BattleAction", {
                                        [1] = {
                                            ["Target"] = "RunAway";
                                            ["ActionType"] = "Run";
                                            ["User"] = YourDoodle.ID;
                                        };
                                    })
                                    task.wait()
                                    EndTurn()
                                    task.wait()
                                    ActionBar.Visible = false
                                end
                            until Client.Battle.CurrentBattle == nil or Enabled == false
                        end
                    end
                end, "Main farming loop error")
                
                if not success then
                    task.wait(5) -- Wait before retrying
                end
                
                task.wait(3)
            until not Enabled
        end)
    end
end)

-- Enhanced Rebattler Farm (similar structure but with improvements)
GuiObjects.RebattlerFarmToggle = Window:Toggle("Rebattler Farm", {}, function()
    Settings.RebattlerFarm = not Settings.RebattlerFarm
    local TextButton = GuiObjects["RebattlerFarmToggle"]["Object"]
    
    if Settings.RebattlerFarm then
        TextButton.Text = utf8.char(10003)
        Enabled = false
        GuiObjects["EnabledToggle"]["Object"].Text = ""
        Client.Network:post("ToggleSettings", "SkipLevelUp", true)
        SendNotification("Rebattler Farm", "Rebattler farming started", 5)
        repeat task.wait() until Client.Battle.CurrentBattle == nil
        task.wait(0.5)
    else
        TextButton.Text = ""
        Client.Network:post("ToggleSettings", "SkipLevelUp", false)
        SendNotification("Rebattler Farm", "Rebattler farming stopped", 5)
    end
    
    -- Rebattler farming logic (enhanced version of original)
    if Settings.RebattlerFarm == true then
        spawn(function()
            repeat
                local success = SafeExecute(function()
                    local CurrentChunk = Client.DataManager.RegionData.ChunkName or Client.DataManager.RegionData.Reference
                    local Progression = Client.Network:get("PlayerData", "GetProgression")
                    local ToBattle = nil
                    
                    for i = 1, #Rebattlers do
                        if Progression[tostring(Rebattlers[i].Progression)] ~= nil then
                            ToBattle = Rebattlers[i]
                        end
                    end
                    
                    if ToBattle == nil then
                        Settings.RebattlerFarm = false
                        GuiObjects["RebattlerFarmToggle"]["Object"].Text = ""
                        SendNotification("No Rebattlers", "No rebattlers unlocked. Progress further!", 10)
                        return
                    end
                    
                    if CurrentChunk ~= ToBattle.Chunk then
                        local loaded = ChangeLocation(ToBattle.Chunk)
                        if not loaded then
                            Settings.RebattlerFarm = false
                            GuiObjects["RebattlerFarmToggle"]["Object"].Text = ""
                            SendNotification("Location Failed", "Failed to load " .. ToBattle.Chunk, 10)
                            ChangeLocation(Settings.BackupLocation)
                            return
                        end
                    end
                    
                    -- Auto heal and buy capsules (same as main farm)
                    if Settings.AutoHeal and Settings.RebattlerFarm then
                        local NeedHeal = false
                        local Party = Client.Network:get("PlayerData", "GetParty")
                        for i,v in pairs(Party) do
                            if v.currenthp ~= nil and v.hp ~= nil and v.currenthp < v.hp then
                                NeedHeal = true
                                break
                            end
                        end
                        if NeedHeal then
                            Heal()
                        end
                    end
                    
                    if Settings.BuyCapsules and Settings.RebattlerFarm then
                        local Items = Client.Network:get("PlayerData", "GetItems")
                        for i,v in pairs(OriginalInventory.Capsules) do
                            if Items.Capsules[i] ~= nil and Items.Capsules[i].Amount < v.Amount then
                                Client.Network:get("PurchaseItem", i, v.Amount - Items.Capsules[i].Amount)
                            elseif Items.Capsules[i] == nil then
                                Client.Network:get("PurchaseItem", i, v.Amount)
                            end
                        end
                    end
                    
                    -- Battle rebattler
                    if Settings.RebattlerFarm and ToBattle ~= nil and game.Workspace:FindFirstChild(ToBattle.Chunk) and game.Workspace[ToBattle.Chunk]:FindFirstChild("NPC") and game.Workspace[ToBattle.Chunk].NPC:FindFirstChild(ToBattle.Name) then
                        Client.Battle:TrainerBattle(ToBattle.ID, game.Workspace[ToBattle.Chunk].NPC:FindFirstChild(ToBattle.Name))
                        
                        local MainGui = Player.PlayerGui:WaitForChild("MainGui")
                        local PartyGui = MainGui:WaitForChild("PartyUI")
                        local BattleGui = MainGui:WaitForChild("MainBattle")
                        local BottomBar = BattleGui:WaitForChild("BottomBar")
                        local ActionBar = BottomBar:WaitForChild("Actions")
                        
                        repeat task.wait() until Client.Battle.CurrentBattle ~= nil
                        repeat task.wait() until ActionBar.Visible == true
                        task.wait(0.2)
                        
                        BattlesWon = BattlesWon + 1
                        UpdateStats()
                        
                        -- Enhanced rebattler battle logic (similar to chain battle but optimized for trainers)
                        repeat
                            repeat task.wait() until ActionBar.Visible == true or PartyGui.Visible == true or (BottomBar:FindFirstChild("No") and BottomBar.No.Visible == true) or MainGui.NPCTalk.Visible == true or Client.Battle.CurrentBattle == nil
                            task.wait(0.5)
                            
                            local YourDoodle, EnemyDoodle
                            if Client.Battle.CurrentBattle ~= nil then
                                YourDoodle = GetOutDoodle()
                                EnemyDoodle = GetEnemyDoodle()
                            end
                            
                            if MainGui.NPCTalk.Visible == true and MainGui.NPCTalk:FindFirstChild("Choice") then
                                if MainGui.NPCTalk.Choice.Visible == true then
                                    if string.find(MainGui.NPCTalk.Talk.Text, "evolve") and Settings.AutoEvolve then
                                        firesignal(MainGui.NPCTalk.Choice.Yes.MouseButton1Click)
                                    elseif string.find(MainGui.NPCTalk.Talk.Text, "learn") then
                                        firesignal(MainGui.NPCTalk.Choice.No.MouseButton1Click)
                                    end
                                else
                                    for i,v in pairs(MainGui.NPCTalk:GetDescendants()) do
                                        if v:IsA("ImageButton") and v.Name ~= "Yes" and v.Name ~= "No" then
                                            firesignal(v.MouseButton1Click)
                                        end
                                    end
                                end
                                task.wait(0.5)
                            elseif BottomBar:FindFirstChild("No") and BottomBar.No.Visible == true then
                                BottomBar.No.Visible = false
                                BottomBar.Yes.Visible = false
                                local CurrentParty = Client.Network:get("PlayerData", "GetParty")
                                for i = 1, #CurrentParty do
                                    Client.Network:get("RemoveExtraMove", CurrentParty[i].ID, true)
                                    Client.MoveLearn:Fire()
                                    EndTurn()
                                end
                                task.wait(0.3)
                            elseif PartyGui.Visible == true and Client.Battle.CurrentBattle ~= nil and Settings.RebattlerFarm then
                                SwitchDoodle(YourDoodle)
                            elseif ActionBar.Visible == true and Client.Battle.CurrentBattle ~= nil and Settings.RebattlerFarm then
                                local BestMatchup = nil
                                local HighestMultiplier = -100
                                
                                for i,v in pairs(YourDoodle.Moves) do
                                    local MoveData = Client.ClientDatabase:GetMoveData(v.Name)
                                    if MoveData and MoveData.Type then
                                        local Multiplier = Client.Typings:GetEffectiveness(YourDoodle, EnemyDoodle, MoveData.Type)
                                        if MoveData.Power ~= nil and Multiplier > HighestMultiplier then
                                            HighestMultiplier = Multiplier
                                            BestMatchup = v.Name
                                        end
                                    end
                                end
                                
                                local selectedMove = BestMatchup or YourDoodle.Moves[math.random(1, #YourDoodle.Moves)].Name
                                
                                Client.Network:post("BattleAction", {
                                    [1] = {
                                        ["Target"] = EnemyDoodle.ID,
                                        ["ActionType"] = "Attack",
                                        ["Action"] = selectedMove,
                                        ["User"] = YourDoodle.ID,
                                    };
                                })
                                ActionBar.Visible = false
                                task.wait(0.1)
                                EndTurn()
                                repeat task.wait() until ActionBar.Visible == false
                            end
                        until Client.Battle.CurrentBattle == nil or Settings.RebattlerFarm == false
                    end
                end, "Rebattler farm error")
                
                if not success then
                    task.wait(5)
                end
                
                task.wait(0.5)
            until Settings.RebattlerFarm == false
        end)
    end
end)
GuiObjects["RebattlerFarmToggle"]["Object"].Text = ""

-- Enhanced Settings Section
Window:Section("Enhanced Autofarm Options")

GuiObjects.SafeModeToggle = Window:Toggle("Safe Mode", {}, function()
    Settings.SafeMode = not Settings.SafeMode
    local TextButton = GuiObjects["SafeModeToggle"]["Object"]
    if Settings.SafeMode then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["SafeModeToggle"]["Object"].Text = utf8.char(10003)

GuiObjects.AutoEvolveToggle = Window:Toggle("Auto Evolve", {}, function()
    Settings.AutoEvolve = not Settings.AutoEvolve
    local TextButton = GuiObjects["AutoEvolveToggle"]["Object"]
    if Settings.AutoEvolve then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["AutoEvolveToggle"]["Object"].Text = utf8.char(10003)

GuiObjects.ChainToggle = Window:Toggle("Build Chain", {}, function()
    Settings.Chain = not Settings.Chain
    local TextButton = GuiObjects["ChainToggle"]["Object"]
    if Settings.Chain then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["ChainToggle"]["Object"].Text = utf8.char(10003)

GuiObjects.AutoHealToggle = Window:Toggle("Auto Heal Doodles", {}, function()
    Settings.AutoHeal = not Settings.AutoHeal
    local TextButton = GuiObjects["AutoHealToggle"]["Object"]
    if Settings.AutoHeal then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["AutoHealToggle"]["Object"].Text = utf8.char(10003)

GuiObjects.AutoCatchToggle = Window:Toggle("Try to Catch Matches", {}, function()
    Settings.AutoCatch = not Settings.AutoCatch
    local TextButton = GuiObjects["AutoCatchToggle"]["Object"]
    if Settings.AutoCatch then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["AutoCatchToggle"]["Object"].Text = ""

GuiObjects.BuyCapsulesToggle = Window:Toggle("Auto Buy Capsules", {}, function()
    Settings.BuyCapsules = not Settings.BuyCapsules
    local TextButton = GuiObjects["BuyCapsulesToggle"]["Object"]
    if Settings.BuyCapsules then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["BuyCapsulesToggle"]["Object"].Text = ""

GuiObjects.KeepFarmingToggle = Window:Toggle("Don't Stop Catching", {}, function()
    Settings.KeepFarming = not Settings.KeepFarming
    local TextButton = GuiObjects["KeepFarmingToggle"]["Object"]
    if Settings.KeepFarming then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["KeepFarmingToggle"]["Object"].Text = ""

GuiObjects.StationaryToggle = Window:Toggle("Only Farm in Current Spot", {}, function()
    Settings.Stationary = not Settings.Stationary
    local TextButton = GuiObjects["StationaryToggle"]["Object"]
    if Settings.Stationary then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["StationaryToggle"]["Object"].Text = ""

GuiObjects.FastForwardToggle = Window:Toggle("Fast Forward", {}, function()
    Settings.FastForward = not Settings.FastForward
    local TextButton = GuiObjects["FastForwardToggle"]["Object"]
    if Settings.FastForward then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)
GuiObjects["FastForwardToggle"]["Object"].Text = utf8.char(10003)

-- Enhanced Catch Options
Window:Section("Enhanced Catch Options")

GuiObjects.StarSlider = Window:Slider("Minimum Stars", {min=1, max=6}, function(Amount)
    if tonumber(Amount) == 6 and Settings.Stars ~= 6 then
        SendNotification("6 Star Warning", "6 Stars only appear after completing the doodle's quest!", 15)
    end
    Settings.Stars = tonumber(Amount)
end)

GuiObjects.MaxAttemptsSlider = Window:Slider("Max Catch Attempts", {min=1, max=20}, function(Amount)
    Settings.MaxCatchAttempts = tonumber(Amount)
end)

GuiObjects.MisprintToggle = Window:Toggle("Only Catch Misprints", {}, function()
    Settings.Misprint = not Settings.Misprint
    local TextButton = GuiObjects["MisprintToggle"]["Object"]
    if Settings.Misprint then
        TextButton.Text = utf8.char(10003)
    else
        TextButton.Text = ""
    end
end)

GuiObjects.CapsuleDropdown = Window:Dropdown("Preferred Capsule", {list={"Auto", "Basic Capsule", "Striped Capsule", "Polkadot Capsule"}}, function(Selection)
    Settings.PreferredCapsule = Selection
end)

GuiObjects.DoodleSelection = Window:SearchBox("Doodle to Catch", {list=DoodleNames}, function(Input)
    local TextBox = GuiObjects["DoodleSelection"]["Object"]
    if DoodleInfo[Input] ~= nil then
        Settings.Doodle = {
            Name = Input;
            Data = DoodleInfo[Input];
        }
        
        -- Check if mythic
        for i,v in pairs(DoodleInfo) do
            if i == Input and v["Roulette"] ~= nil and v["Roulette"] == "Legendary" then
                Settings.Stationary = true
                GuiObjects["StationaryToggle"]["Object"].Text = utf8.char(10003)
                SendNotification("Mythic Detected", "Stationary mode enabled for mythic doodle", 7)
            end
        end
        
        SendNotification("Doodle Selected", "Now hunting for " .. Input, 5)
    end
    
    if Input == "None" or DoodleInfo[Input] == nil then
        TextBox.Text = ""
        Settings.Doodle = {
            Name = "None";
            Data = {};
        };
        Enabled = false
        GuiObjects["EnabledToggle"]["Object"].Text = ""
    end
    
    UpdateTraitAndSkin()
end)

-- Initialize trait and skin dropdowns
UpdateTraitAndSkin()

-- Enhanced anti-idle
for i,v in pairs(getconnections(game:GetService("Players").LocalPlayer.Idled)) do
    v:Disable()
end

-- Enhanced fast forward system
repeat task.wait() until Client.Utilities ~= nil and Client.Utilities.Halt ~= nil

local OriginalHalt = Client.Utilities.Halt
Client.Utilities.Halt = function(ToWait)
    if Settings.FastForward == true and Player.PlayerGui:FindFirstChild("MainGui") and Player.PlayerGui.MainGui:FindFirstChild("MainBattle") and Player.PlayerGui.MainGui.MainBattle.Visible == true then
        if Enabled or Settings.RebattlerFarm then
            if ToWait ~= 0.033 and ToWait ~= 0.26 and ToWait ~= 0.2 and ToWait ~= 0.6 and ToWait ~= 1 then
                if Settings.RebattlerFarm then
                    task.wait(0.025)
                else
                    task.wait()
                end
            end
            return
        end
    end
    
    if Settings.FastForward == true then
        if Enabled or Settings.RebattlerFarm then
            if ToWait ~= nil and ToWait >= 2 then
                ToWait = 0.01
            end
        end
    end
    
    if ToWait == nil then
        ToWait = 0.03
    end
    task.wait(ToWait)
end

local OriginalZoom = Client.Camera.Zoom
Client.Camera.Zoom = function()
    if Settings.FastForward == true then
        if Enabled or Settings.RebattlerFarm then
            return
        end
    end
    
    for i = 70, 120, 2 do
        game.Workspace.CurrentCamera.FieldOfView = i
        task.wait(0.03)
    end
    for i = 110, 10, -10 do
        game.Workspace.CurrentCamera.FieldOfView = i
        task.wait(0.03)
    end
end

-- Final notification
SendNotification("Script Loaded", "Enhanced Doodle Autofarm v2.0 loaded successfully!", 10)

print("Enhanced Doodle World Autofarm v2.0 loaded successfully!")
print("New features: Enhanced error handling, statistics tracking, smart capsule selection, auto-evolve, safe mode, and more!")
