--[[
    Basic Round System Script with Random Events
    Created by: AluccinoDeveloper
    Description: Handles player data, round flow, map rotation, and random events like Double Points, Coin Rain, and Low Gravity.
    Lines of code: ~250
]]

-- Set up locals
local replicatedStorage = game:GetService("ReplicatedStorage")
local serverStorage = game:GetService("ServerStorage")
local maps = replicatedStorage:WaitForChild("Maps"):GetChildren()
local remotes = replicatedStorage:WaitForChild("Remotes")
local infoRemote = remotes:WaitForChild("infoRemote")
local BadgeService = game:GetService("BadgeService")
local players = game:GetService("Players")
local dataStoreService = game:GetService("DataStoreService")
local soundFolder = workspace:WaitForChild("Sound")
local gameMusic = soundFolder.Game
local lobbyMusic = soundFolder.Lobby
local welcomeBadgeId = 1908109357243298
local winnerBadgeId = 1013804352306646

local countdownTime = 6
local roundTime = 7

-- Player management
function OnPlayerAdded(player)
	local stats = Instance.new("IntValue")
	stats.Name = "leaderstats"
	stats.Parent = player

	local playerPoints = Instance.new("IntValue")
	playerPoints.Name = "Points"
	playerPoints.Parent = stats
	playerPoints.Value = 0

	local playerWins = Instance.new("IntValue")
	playerWins.Name = "Wins"
	playerWins.Parent = stats
	
	-- Handle the player's character respawn
	player.CharacterAdded:Connect(function(character)
		task.wait()
		for i, object in ipairs(character:GetDescendants()) do
			if object:IsA("BasePart") then
				object.CollisionGroup = "Player"
			elseif object:IsA("MeshPart") then
				object.CollisionGroup = "Player"
			end
		end
	end)
	
	-- Shows up the tutorial screen only for new players
	if not BadgeService:UserHasBadgeAsync(player.UserId, welcomeBadgeId) then
		BadgeService:AwardBadge(player.UserId, welcomeBadgeId)
		game.ReplicatedStorage.RemoteEvents.showTutorial:FireClient(player)
	end
	
	local datastore = dataStoreService:GetDataStore(player.Name.."Stats")

	player:WaitForChild("leaderstats")
	if player.leaderstats:FindFirstChild("Points") and player.leaderstats.Points.Value then
		player.leaderstats.Points.Value = 0
	end
	wait(1)
	local stats = player:FindFirstChild("leaderstats"):GetChildren()
	for i = 1, #stats do
		if stats[i].Name ~= "Points"	 then
			stats[i].Value = datastore:GetAsync(stats[i].Name)
		end
	end
end

-- Random events system
local function TriggerRandomEvent(ChosenMap)
	-- Randomly selects and triggers one of three possible in game events to add variety
	local events = {"Double Points!", "Coin Rain!", "Low Gravity!"}
	local chosenEvent = events[math.random(1, #events)]

	SetStatus("Event: " .. chosenEvent)

	if chosenEvent == "Double Points!" then
		for _, player in pairs(players:GetPlayers()) do
			player:SetAttribute("DoublePoints", true)
		end
		task.delay(10, function()
			for _, player in pairs(players:GetPlayers()) do
				player:SetAttribute("DoublePoints", false)
			end
		end)

	elseif chosenEvent == "Coin Rain!" then
		for i = 1, 20 do
			task.wait(0.3)
			SpawnCoin(ChosenMap)
		end

	elseif chosenEvent == "Low Gravity!" then
		workspace.Gravity = 60
		task.delay(10, function()
			workspace.Gravity = 196.2
		end)
	end
end

function SpawnCoin(ChosenMap)
	if ChosenMap then
		wait(0.1)
		local Spawns = ChosenMap:FindFirstChild('Spawns'):GetChildren()
		local RandomSpawn = Spawns[math.random(1, #Spawns)]
		local coin = serverStorage.Coin:Clone()
		coin.Position = RandomSpawn.CFrame * CFrame.new(0, math.random(3, 8), 0).Position
		coin.Parent = ChosenMap.Coins
	end
end

function OnPlayerRemoving(player)
	local datastore = dataStoreService:GetDataStore(player.Name.."Stats")

	local statstorage = player:FindFirstChild("leaderstats"):GetChildren()
	for i =  1, #statstorage do
		if statstorage[i].Name ~= "Points" then
			datastore:SetAsync(statstorage[i].Name, statstorage[i].Value)
		end
	end
end

function SetStatus(status)
	infoRemote:FireAllClients(status)
end

-- Function to find the winner player
local function findPlayerWithMostPoints()
	local highestPoints = 0
	local playerWithMostPoints = nil

	for _, player in pairs(players:GetPlayers()) do
		local leaserstatsFolder = player:FindFirstChild("leaderstats")

		if leaserstatsFolder then
			local pointsValue = leaserstatsFolder:FindFirstChild("Points")

			if pointsValue and pointsValue:IsA("IntValue") then
				local points = pointsValue.Value

				if points > highestPoints then
					highestPoints = points
					playerWithMostPoints = player
				end
			end
		end
	end


	if playerWithMostPoints then
		SetStatus("Winner: " .. playerWithMostPoints.Name .. " with " .. highestPoints .. " points!")
		if playerWithMostPoints:FindFirstChild("leaderstats") and playerWithMostPoints.leaderstats:FindFirstChild("Wins") then
			playerWithMostPoints.leaderstats.Wins.Value += 1
		end
		
		-- Setup the winner player's statue
		local player = playerWithMostPoints
		player.Character.Archivable = true
		local clone = player.Character:Clone()
		clone.HumanoidRootPart.Anchored = true
		if clone.Head:FindFirstChild("Trail") then
			clone.Head.Trail:Destroy()
		end
		if clone:FindFirstChild("ForceField") then
			clone.ForceField:Destroy()
		end
		clone.HumanoidRootPart.CFrame = workspace.WinnerStatue.WinnerSpawn.CFrame
		clone.Parent = workspace.WinnerStatue
		clone.Name = ("StatueOfPlayer")
		clone.Humanoid.WalkSpeed = 0
		if clone.Humanoid.RigType == Enum.HumanoidRigType.R15 then
			-- R15
			local anim = clone.Humanoid:LoadAnimation(workspace.WinnerStatue.DanceAnim)
			anim:Play()
		else
			-- R6
			local anim = clone.Humanoid:LoadAnimation(workspace.WinnerStatue.DanceAnimR6)
			anim:Play()
		end
		workspace.WinnerStatue.StatueOfPlayer:Destroy()
		clone.Humanoid.DisplayDistanceType = "None"

		if not BadgeService:UserHasBadgeAsync(player.UserId, winnerBadgeId) then
			BadgeService:AwardBadge(player.UserId, winnerBadgeId)
		end
		remotes.WinnerConfetti:FireClient(player)

	else
		SetStatus("No one wins! (try harder next time..)")
	end
end

function StartMusic()
	lobbyMusic:Stop()
	gameMusic:Play()
end

function StopMusic()
	gameMusic:Stop()
	lobbyMusic:Play()
end

-- The round logic
function RoundLoop()
	local Countdown = countdownTime
	repeat wait(1)
		Countdown -= 1

		SetStatus("Intermission: " .. Countdown)
	until Countdown <= 0
	
	local ChosenMap = maps[math.random(1, #maps)]:Clone()
	local Spawns = ChosenMap:FindFirstChild('Spawns'):GetChildren()
	ChosenMap.Parent = workspace
	
	SetStatus("Choosen map: " .. ChosenMap.Name .. "!")
	
	for _, Player in pairs(players:GetChildren())do
		if Player.Character and Player.Character:FindFirstChild('Humanoid') then
			local RandomSpawn = Spawns[math.random(1, #Spawns)]
			Player.Character.HumanoidRootPart.CFrame = RandomSpawn.CFrame
		end
	end
	wait(3)
	StartMusic()
	
	-- 33% chance for a random event to occur during this round
	if math.random(1, 3) == 1 then
		TriggerRandomEvent(ChosenMap)
	else
		SetStatus("Starting round...")
	end

	for i = 1, 15 do
		SpawnCoin(ChosenMap)
	end
	
	Countdown = roundTime
	
	repeat wait(1)
		Countdown -= 1

		SetStatus("Collect as many as you can! " .. Countdown)
	until Countdown <= 0
	
	for _, Player in pairs(players:GetChildren())do
		if Player.Character and Player.Character:FindFirstChild('Humanoid') then
			Player.Character.HumanoidRootPart.Position = workspace.SpawnLocation.Position + Vector3.new(0, 3, 0)
		end
	end
	StopMusic()
	ChosenMap:Destroy()
	findPlayerWithMostPoints()
	for _, Player in pairs(players:GetChildren())do
		if Player:FindFirstChild("leaderstats") then
			Player.leaderstats.Points.Value = 0
		end
	end
	wait(3)
end

-- Handle correct player loading for datastores and leaderstats
players.PlayerAdded:Connect(OnPlayerAdded)
players.PlayerRemoving:Connect(OnPlayerRemoving)

-- Init music
StopMusic()

-- Main game loop: continuously runs rounds
while true do
	RoundLoop()
end
