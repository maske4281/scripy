-- VehicleSettingsHandler.server.lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotesFolder = ReplicatedStorage:FindFirstChild("VehicleAirRemotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "VehicleAirRemotes"
	remotesFolder.Parent = ReplicatedStorage
end

local settingsEvent = remotesFolder:FindFirstChild("VehicleSettings")
if not settingsEvent then
	settingsEvent = Instance.new("RemoteEvent")
	settingsEvent.Name = "VehicleSettings"
	settingsEvent.Parent = remotesFolder
end

local MIN_SPEED_PCT = 50
local MAX_SPEED_PCT = 200
local BASE_SUSPENSION_HEIGHT = 2

local function getVehicleFromPlayer(player)
	local character = player.Character
	if not character then return nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local seat = humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") then return nil end
	return seat:FindFirstAncestorOfClass("Model"), seat
end

local function applySuspension(vehicleModel, enabled)
	local primaryPart = vehicleModel.PrimaryPart
	if not primaryPart then return end

	local existing = primaryPart:FindFirstChild("AirSuspensionForce")
	if enabled then
		if not existing then
			local bodyPosition = Instance.new("BodyPosition")
			bodyPosition.Name = "AirSuspensionForce"
			bodyPosition.MaxForce = Vector3.new(0, 15000, 0)
			bodyPosition.P = 3000
			bodyPosition.D = 500
			bodyPosition.Position = primaryPart.Position + Vector3.new(0, BASE_SUSPENSION_HEIGHT, 0)
			bodyPosition.Parent = primaryPart
		end
	else
		if existing then existing:Destroy() end
	end
end

local function applySpeed(vehicleModel, percent)
	percent = math.clamp(percent, MIN_SPEED_PCT, MAX_SPEED_PCT)
	for _, descendant in ipairs(vehicleModel:GetDescendants()) do
		if descendant:IsA("VehicleSeat") then
			local baseSpeed = descendant:GetAttribute("BaseMaxSpeed")
			if not baseSpeed then
				baseSpeed = descendant.MaxSpeed
				descendant:SetAttribute("BaseMaxSpeed", baseSpeed)
			end
			descendant.MaxSpeed = baseSpeed * (percent / 100)
		end
	end
end

settingsEvent.OnServerEvent:Connect(function(player, data)
	if typeof(data) ~= "table" then return end

	local vehicleModel = getVehicleFromPlayer(player)
	if not vehicleModel then return end

	if data.type == "suspension" then
		applySuspension(vehicleModel, data.enabled == true)
	elseif data.type == "speed" then
		local percent = tonumber(data.percent)
		if percent then
			applySpeed(vehicleModel, percent)
		end
	end
end)